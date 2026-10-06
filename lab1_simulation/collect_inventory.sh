#!/usr/bin/env bash
set -u
source "$(dirname -- "${BASH_SOURCE[0]}")/env.sh"
trial="${1:-interfaces_$(date +%Y%m%d_%H%M%S)}"
if [[ ! "$trial" =~ ^[a-zA-Z0-9_-]+$ ]]; then echo 'Use a simple trial name.'; exit 1; fi
destination="$LAB1_RUNS_DIR/$trial/interfaces"
mkdir -p "$(dirname -- "$destination")"
if ! mkdir "$destination"; then echo 'Destination exists; use a new trial name.' >&2; exit 1; fi
failed=0
{
    date --iso-8601=seconds
    echo "ROS_DISTRO=$ROS_DISTRO ROS_DOMAIN_ID=$ROS_DOMAIN_ID TURTLEBOT3_MODEL=$TURTLEBOT3_MODEL"
    uname -a
    echo '--- local network (single-computer simulation) ---'
    ip -brief address
    echo '--- nodes ---'
    ros2 node list
    echo '--- topics and types ---'
    ros2 topic list -t
    echo '--- services and types ---'
    ros2 service list -t
    echo '--- actions ---'
    ros2 action list -t
    for topic in /scan /imu /odom /cmd_vel; do
        echo "--- $topic endpoints ---"
        ros2 topic info "$topic" --verbose
    done
    echo '--- interfaces ---'
    ros2 interface show sensor_msgs/msg/LaserScan
    ros2 interface show sensor_msgs/msg/Imu
    ros2 interface show geometry_msgs/msg/Twist
    echo '--- each node interfaces ---'
    while IFS= read -r node; do ros2 node info "$node"; done < <(ros2 node list)
} > "$destination/inventory.txt" 2>&1
for topic in scan imu odom; do
    if ! timeout --signal=INT --kill-after=3s 12s ros2 topic echo "/$topic" --once --full-length \
        > "$destination/${topic}_sample.yaml" 2> "$destination/${topic}_sample.stderr"; then
        echo "Could not capture /$topic; see ${topic}_sample.stderr" >&2
        failed=1
    fi
done
echo "Saved inventory to $destination"
exit "$failed"
