"""Read a saved ROS 2 SQLite bag; never publish messages or call ROS services."""
import argparse
from collections import Counter
import hashlib
import json
import math
from pathlib import Path
import sqlite3
import sys


def yaw(q):
    return math.atan2(2 * (q.w * q.z + q.x * q.y),
                      1 - 2 * (q.y * q.y + q.z * q.z))


def path_length(points):
    return sum(math.hypot(b[0] - a[0], b[1] - a[1])
               for a, b in zip(points, points[1:]))


def yaw_change(angles):
    return sum(math.atan2(math.sin(b - a), math.cos(b - a))
               for a, b in zip(angles, angles[1:]))


def inspect_bag(directory, required=(), goal=None, spin_window=None):
    # Import only on demand so calculation helpers work without a ROS environment.
    import rosbag2_py
    from rclpy.serialization import deserialize_message
    from rosidl_runtime_py.utilities import get_message
    import yaml

    directory = directory.resolve()
    metadata = directory / 'metadata.yaml'
    info = yaml.safe_load(metadata.read_text())['rosbag2_bagfile_information']
    if info['storage_identifier'] != 'sqlite3':
        raise ValueError('This tool supports SQLite3 bags only.')
    inputs = [metadata]
    for name in info['relative_file_paths']:
        file = (directory / name).resolve()
        if directory not in file.parents:
            raise ValueError('Bag metadata points outside the bag directory.')
        inputs.append(file)
    hashes = {str(p): hashlib.sha256(p.read_bytes()).hexdigest() for p in inputs}
    # SequentialReader can sort by timestamp and hide a simulation reset.
    # Inspect insertion order first, across all split files.
    previous_recorded_stamp = None
    for file in inputs[1:]:
        connection = sqlite3.connect(file.as_uri() + '?mode=ro', uri=True)
        try:
            for (stamp,) in connection.execute('SELECT timestamp FROM messages ORDER BY id'):
                if previous_recorded_stamp is not None and stamp < previous_recorded_stamp:
                    raise ValueError('Bag timestamps move backwards in recording order; split/reset-check this run.')
                previous_recorded_stamp = stamp
        finally:
            connection.close()
    reader = rosbag2_py.SequentialReader()
    reader.open(rosbag2_py.StorageOptions(uri=str(directory), storage_id='sqlite3'),
                rosbag2_py.ConverterOptions('', ''))
    types = {t.name: t.type for t in reader.get_all_topics_and_types()}
    counts = Counter()
    decoders = {}
    first = last = None
    previous_stamp = {}
    backwards = Counter()
    odom = []
    commands = []
    scan_min = None
    final_amcl = None
    wanted = {'/odom', '/cmd_vel', '/scan', '/amcl_pose'}
    while reader.has_next():
        topic, data, stamp = reader.read_next()
        counts[topic] += 1
        if first is None:
            first = stamp
        last = stamp
        if topic in previous_stamp and stamp < previous_stamp[topic]:
            backwards[topic] += 1
        previous_stamp[topic] = stamp
        if topic not in wanted:
            continue
        if topic not in decoders:
            decoders[topic] = get_message(types[topic])
        msg = deserialize_message(data, decoders[topic])
        elapsed = (stamp - first) / 1e9
        if topic == '/odom':
            p = msg.pose.pose.position
            odom.append((elapsed, p.x, p.y, yaw(msg.pose.pose.orientation),
                         msg.twist.twist.angular.z, msg.header.frame_id))
        elif topic == '/cmd_vel':
            commands.append((elapsed, msg.linear.x, msg.angular.z))
        elif topic == '/scan':
            values = [r for r in msg.ranges if math.isfinite(r)
                      and msg.range_min <= r <= msg.range_max]
            if values:
                value = min(values)
                scan_min = value if scan_min is None else min(scan_min, value)
        elif topic == '/amcl_pose':
            p = msg.pose.pose.position
            final_amcl = {'x_m': p.x, 'y_m': p.y, 'frame': msg.header.frame_id}
    if sum(counts.values()) == 0:
        raise ValueError('Bag contains zero messages; it is not experiment evidence.')
    missing = [t for t in required if counts[t] == 0]
    if missing:
        raise ValueError('Required topics have no recorded messages: ' + ', '.join(missing))
    if backwards:
        raise ValueError('Timestamps move backwards; split/reset-check this run: '
                         + json.dumps(dict(backwards)))
    odom_frames = {r[5] for r in odom}
    if len(odom_frames) > 1:
        raise ValueError('Odometry frame changed within the recording.')
    # A pose reset at increasing timestamps can otherwise inflate path length.
    pose_jumps = [r[0] for a, r in zip(odom, odom[1:])
                  if math.hypot(r[1] - a[1], r[2] - a[2]) > 0.5]
    result = {
        'bag': str(directory), 'source_sha256': hashes,
        'topic_message_counts': dict(counts), 'topic_types': types,
        'bag_recorded_span_s': (last - first) / 1e9,
        'whole_bag_odom_path_m': None if not odom or pose_jumps else
            path_length([(r[1], r[2]) for r in odom]),
        'whole_bag_odom_yaw_change_rad': None if not odom or pose_jumps else
            yaw_change([r[3] for r in odom]),
        'odom_frame': next(iter(odom_frames), None),
        'possible_pose_reset_elapsed_s': pose_jumps,
        'whole_bag_min_valid_scan_m': scan_min,
        'last_amcl_pose': final_amcl,
        'action_outcome': None,
        'definitions': {
            'bag_recorded_span_s': 'Last minus first bag timestamp, including idle time.',
            'whole_bag_odom_path_m': 'Sum of consecutive recorded odometry displacements; includes all movement in the bag.',
            'whole_bag_min_valid_scan_m': 'Minimum finite range within the sensor limits; not robot-body clearance.',
            'action_outcome': 'Not inferred from topic data. Verify recorded action output separately.',
        },
    }
    if commands:
        active = [r for r in commands if abs(r[1]) > 1e-9 or abs(r[2]) > 1e-9]
        result['first_to_last_nonzero_command_span_s'] = (
            active[-1][0] - active[0][0] if active else 0.0)
        span = commands[-1][0] - commands[0][0]
        result['cmd_vel_observed_rate_hz'] = (
            (len(commands) - 1) / span if span > 0 else None)
    if goal is not None:
        if final_amcl is None or final_amcl['frame'] != 'map':
            raise ValueError('Map-frame /amcl_pose is required for map goal error.')
        result['last_amcl_goal_error_m'] = math.hypot(
            final_amcl['x_m'] - goal[0], final_amcl['y_m'] - goal[1])
    if spin_window is not None:
        start, end = spin_window
        samples = [r[4] for r in odom if start <= r[0] <= end]
        if not samples or not commands or commands[-1][0] < end:
            raise ValueError('Spin window lacks recorded odometry/command coverage.')
        relevant = [r for r in commands if start <= r[0] <= end]
        previous = [r for r in commands if r[0] < start]
        if previous:
            relevant.insert(0, previous[-1])
        if not relevant or any(abs(r[1]) > 1e-9 or abs(r[2] - 0.1) > 1e-6
                               for r in relevant):
            raise ValueError('Spin window is not consistently commanded at zero linear speed and 0.1 rad/s.')
        result['spin_sample_mean_rad_s'] = sum(samples) / len(samples)
        result['spin_window_elapsed_s'] = [start, end]
        result['spin_samples'] = len(samples)
    if any(hashlib.sha256(p.read_bytes()).hexdigest() != hashes[str(p)] for p in inputs):
        raise ValueError('Bag changed while being read; stop recording before analysis.')
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('bag', type=Path)
    parser.add_argument('--require', nargs='*', default=[])
    parser.add_argument('--goal', nargs=2, type=float, metavar=('X', 'Y'))
    parser.add_argument('--spin-window', nargs=2, type=float, metavar=('START', 'END'),
                        help='Seconds from first bag message; choose a steady commanded interval.')
    parser.add_argument('--output', type=Path)
    args = parser.parse_args()
    if args.spin_window and not (0 <= args.spin_window[0] < args.spin_window[1]):
        parser.error('Spin window must satisfy 0 <= START < END.')
    try:
        result = inspect_bag(args.bag, args.require, args.goal, args.spin_window)
        text = json.dumps(result, indent=2, allow_nan=False) + '\n'
        if args.output:
            args.output.parent.mkdir(parents=True, exist_ok=True)
            with args.output.open('x') as file:
                file.write(text)
        print(text, end='')
    except (OSError, ValueError, KeyError, ImportError, RuntimeError, sqlite3.Error) as error:
        print(f'Analysis failed: {error}', file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
