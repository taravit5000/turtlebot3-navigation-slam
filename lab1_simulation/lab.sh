#!/usr/bin/env bash
# Lab 1 actions using the installed ROS 2 / Gazebo command-line tools.
set -eo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/env.sh"

help_text() {
    cat <<'EOF'
Usage: bash ~/AdvRobotics/lab1_simulation/lab.sh ACTION [arguments]

  check                         Check installed packages, tools and interfaces
  setup                         Show model/domain/network settings (handout 2)
  gazebo                        Start one TurtleBot3 World simulator
  interfaces                    Save nodes, topics, services and sensor samples (3)
  rates                         Measure scan, IMU and odometry rates
  sound                         Inspect Sound interface/service availability (3.2.3)
  record basic|slam|nav          Record a bag; Ctrl+C closes it
  bag-info                      Show the current run's recorded topic counts
  spin                          Publish 0.1 rad/s for 10 s, then stop (3.2.2)
  stop                          Publish zero velocity
  teleop                        Start the real keyboard teleop node (4.1)
  graph                         Open rqt_graph (4.1)
  slam off|on                   Launch Cartographer with selected IMU setting (4.2)
  save MAP_NAME                 Save a new PGM/YAML map pair (4.3)
  nav MAP_NAME                  Start Nav2 with that saved map (5)
  pose X Y YAW                  Set AMCL initial pose in map coordinates (5.1)
  particles                     Save AMCL particle sample and topic information (5)
  goal X Y YAW                  Send a map-frame goal, save action feedback (5.2)
  cancel                        Cancel active navigation and send zero velocity
  inflation 0.25|0.35|0.55|1.0  Change global inflation and save readback (5.2)
  params                        Save controller and both costmap parameters
  frames                        Save map/odom transform, odometry and Gazebo pose
  box X Y NAME                  Spawn a box at WORLD coordinates (5.2)
  delete-box NAME               Remove that box

YAW is in radians. Map names have no file extension.
Set LAB_RUN to the same unique name in every terminal for one experiment:
  export LAB_RUN=02_spin_run1
Evidence is saved under lab1_evidence/runs/$LAB_RUN.
LAB_RUN is required for recording and experiment actions.
EOF
}

fail() { echo "$*" >&2; exit 2; }
name_ok() { [[ "$1" =~ ^[A-Za-z0-9_-]+$ ]] || fail 'Use letters, numbers, underscores or hyphens in names.'; }
number_ok() { [[ "$1" =~ ^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)([eE][+-]?[0-9]+)?$ ]] || fail "Invalid number: $1"; }
need_count() { [[ "$#" == "$expected" ]] || fail "Expected $expected argument(s). Run lab.sh help."; }
select_run() {
    run_name="${LAB_RUN:-}"
    if [[ -z "$run_name" ]]; then
        case "$action" in
            stop|cancel|graph) run_name="${action}_$(date +%Y%m%d_%H%M%S_%N)" ;;
            *) fail 'Choose an experiment first: export LAB_RUN=01_interfaces_run1' ;;
        esac
    fi
    name_ok "$run_name"
    run_dir="$LAB1_RUNS_DIR/$run_name"
    mkdir -p "$run_dir"
    echo "Evidence: $run_dir" >&2
}
logged() {
    local log="$run_dir/${label}_$(date +%Y%m%d_%H%M%S_%N).log" code
    { date --iso-8601=ns; printf 'Command:'; printf ' %q' "$@"; printf '\n'; } > "$log"
    if "$@" 2>&1 | tee -a "$log"; then code=0; else code=$?; fi
    printf 'Exit status: %s\nFinished: %s\n' "$code" "$(date --iso-8601=ns)" >> "$log"
    return "$code"
}
live() {
    timeout --signal=INT --kill-after=3s 8s ros2 topic echo /clock rosgraph_msgs/msg/Clock --once >/dev/null 2>&1 \
        || fail 'No live simulation clock. Start Gazebo and leave it running.'
}
stop_robot() {
    timeout --signal=INT --kill-after=3s 8s ros2 topic pub --times 5 --rate 10 /cmd_vel geometry_msgs/msg/Twist '{}'
}
cancel_goal() {
    timeout --signal=INT --kill-after=3s 8s ros2 service call /navigate_to_pose/_action/cancel_goal action_msgs/srv/CancelGoal '{}'
}
particle_sample() (
    # AMCL may stop publishing clouds while the robot is stationary.
    timeout --signal=INT --kill-after=3s 10s ros2 topic echo /particle_cloud \
        --qos-reliability best_effort --once --full-length &
    sample_pid=$!
    trap 'kill "$sample_pid" 2>/dev/null || true' EXIT
    sleep 1
    timeout 5s ros2 service call /request_nomotion_update std_srvs/srv/Empty '{}' \
        > "$run_dir/particle_refresh_$(date +%Y%m%d_%H%M%S_%N).log" 2>&1
    wait "$sample_pid"
)

action="${1:-help}"
[[ $# == 0 ]] || shift
case "$action" in
    help|-h|--help) help_text; exit 0 ;;
    check)
        expected=0; need_count "$@"
        for package in turtlebot3_gazebo turtlebot3_teleop turtlebot3_cartographer turtlebot3_navigation2 nav2_map_server gazebo_ros rqt_graph tf2_ros; do
            ros2 pkg prefix "$package" >/dev/null || fail "Missing ROS package: $package"
        done
        for command in ros2 gz gzserver gzclient python3 timeout ip awk tee date pgrep; do command -v "$command" >/dev/null || fail "Missing tool: $command"; done
        for interface in geometry_msgs/msg/Twist geometry_msgs/msg/PoseWithCovarianceStamped sensor_msgs/msg/LaserScan sensor_msgs/msg/Imu nav2_msgs/action/NavigateToPose nav2_msgs/srv/SetInitialPose std_srvs/srv/Empty gazebo_msgs/srv/DeleteEntity action_msgs/srv/CancelGoal; do
            ros2 interface show "$interface" >/dev/null || fail "Missing interface: $interface"
        done
        python3 -c 'import rosbag2_py, yaml; from rclpy.serialization import deserialize_message; from rosidl_runtime_py.utilities import get_message'
        python3 -c 'import sys, xml.etree.ElementTree as ET; ET.parse(sys.argv[1])' "$FASTRTPS_DEFAULT_PROFILES_FILE"
        echo 'PASS: installed tools, task packages, message interfaces and bag-analysis dependencies.'; exit 0 ;;
    setup)
        expected=0; need_count "$@"; select_run; label=setup
        logged ip -brief address
        printf 'TURTLEBOT3_MODEL=%s\nROS_DOMAIN_ID=%s\nROS_LOCALHOST_ONLY=%s\n' "$TURTLEBOT3_MODEL" "$ROS_DOMAIN_ID" "$ROS_LOCALHOST_ONLY" | tee "$run_dir/ros_settings.txt"
        echo 'Simulation uses local Gazebo plugins. Physical RoboticLab Wi-Fi, robot ping, SSH and hardware bringup are not tested.'; exit 0 ;;
    gazebo)
        expected=0; need_count "$@"; select_run; label=gazebo
        if pgrep -x gzserver >/dev/null; then fail 'A Gazebo server is already running; use its existing terminal.'; fi
        logged ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py use_sim_time:=True; exit $? ;;
    interfaces)
        expected=0; need_count "$@"; live; select_run
        bash "$LAB1_DIR/collect_inventory.sh" "$run_name"; exit $? ;;
    sound)
        expected=0; need_count "$@"; select_run; label=sound_interface
        logged ros2 interface show turtlebot3_msgs/srv/Sound
        label=services; logged ros2 service list -t
        echo 'Only call a Sound service if its exact name/type appears in the inventory. Gazebo normally has no robot buzzer.'; exit 0 ;;
esac

select_run
label="$action"
case "$action" in
    rates)
        expected=0; need_count "$@"; live
        for topic in scan imu odom; do
            label="rate_$topic"
            if logged timeout --signal=INT --kill-after=3s 12s ros2 topic hz "/$topic"; then :
            else code=$?; [[ "$code" == 124 ]] || exit "$code"; fi
        done ;;
    bag-info)
        expected=0; need_count "$@"
        [[ -f "$run_dir/bag/metadata.yaml" ]] || fail 'No finalized bag in this LAB_RUN. Stop its recorder with Ctrl+C first.'
        logged ros2 bag info "$run_dir/bag" ;;
    record)
        expected=1; need_count "$@"; live
        case "$1" in
            basic) topics=(/clock /cmd_vel /odom /scan /imu) ;;
            slam) topics=(/clock /cmd_vel /odom /scan /imu /tf /tf_static /map) ;;
            nav) topics=(/clock /cmd_vel /cmd_vel_nav /odom /scan /imu /amcl_pose /particle_cloud /initialpose /goal_pose /plan /local_plan /tf /tf_static /global_costmap/costmap /global_costmap/costmap_updates /local_costmap/costmap /local_costmap/costmap_updates /rosout /parameter_events) ;;
            *) fail 'Recording mode must be basic, slam or nav.' ;;
        esac
        [[ ! -e "$run_dir/bag" ]] || fail 'Bag already exists. Choose a new LAB_RUN name.'
        qos_arguments=()
        if [[ "$1" == nav ]]; then
            qos_arguments=(--qos-profile-overrides-path "$LAB1_DIR/config/record_qos.yaml")
        fi
        logged ros2 bag record --use-sim-time "${qos_arguments[@]}" -o "$run_dir/bag" "${topics[@]}" ;;
    spin)
        expected=0; need_count "$@"; live
        trap 'stop_robot || true' EXIT
        trap 'exit 130' INT; trap 'exit 143' TERM
        if logged timeout --signal=INT --kill-after=3s 10s ros2 topic pub --rate 10 /cmd_vel geometry_msgs/msg/Twist '{linear: {x: 0.0}, angular: {z: 0.1}}'; then :
        else code=$?; [[ "$code" == 124 ]] || exit "$code"; fi
        label=stop; logged stop_robot; trap - EXIT INT TERM ;;
    stop) expected=0; need_count "$@"; logged stop_robot ;;
    teleop) expected=0; need_count "$@"; live; [[ -t 0 ]] || fail 'Keyboard teleop needs an interactive terminal.'; logged ros2 run turtlebot3_teleop teleop_keyboard ;;
    graph) expected=0; need_count "$@"; logged ros2 run rqt_graph rqt_graph ;;
    slam) expected=1; need_count "$@"; live; logged bash "$LAB1_DIR/slam.sh" "$1" ;;
    save) expected=1; need_count "$@"; name_ok "$1"; live; logged bash "$LAB1_DIR/save_map.sh" "$LAB1_EVIDENCE_DIR/maps/$1" ;;
    nav) expected=1; need_count "$@"; name_ok "$1"; live; logged bash "$LAB1_DIR/navigation.sh" "$LAB1_EVIDENCE_DIR/maps/$1.yaml" ;;
    pose|goal)
        expected=3; need_count "$@"; for value in "$@"; do number_ok "$value"; done; live
        qz=$(awk -v angle="$3" 'BEGIN {printf "%.12g", sin(angle/2)}')
        qw=$(awk -v angle="$3" 'BEGIN {printf "%.12g", cos(angle/2)}')
        pose="{position: {x: $1, y: $2, z: 0.0}, orientation: {z: $qz, w: $qw}}"
        if [[ "$action" == pose ]]; then
            covariance='[0.25,0,0,0,0,0, 0,0.25,0,0,0,0, 0,0,0,0,0,0, 0,0,0,0,0,0, 0,0,0,0,0,0, 0,0,0,0,0,0.06853891945]'
            # The service acknowledges delivery; a recorder alone can satisfy
            # topic pub's subscriber wait before AMCL discovers the publisher.
            logged timeout --signal=INT --kill-after=3s 10s ros2 service call /set_initial_pose nav2_msgs/srv/SetInitialPose "{pose: {header: {frame_id: map}, pose: {pose: $pose, covariance: $covariance}}}"
            label=pose_topic
            logged timeout --signal=INT --kill-after=3s 10s ros2 topic pub --times 3 --rate 2 --keep-alive 1 --qos-reliability best_effort /initialpose geometry_msgs/msg/PoseWithCovarianceStamped "{header: {frame_id: map}, pose: {pose: $pose, covariance: $covariance}}"
        else
            # Ctrl+C of an action CLI does not establish that its accepted goal stopped.
            trap 'cancel_goal || true; stop_robot || true' EXIT
            trap 'exit 130' INT; trap 'exit 143' TERM
            logged ros2 action send_goal /navigate_to_pose nav2_msgs/action/NavigateToPose "{pose: {header: {frame_id: map}, pose: $pose}}" --feedback
            trap - EXIT INT TERM
        fi ;;
    cancel) expected=0; need_count "$@"; logged cancel_goal; label=stop; logged stop_robot ;;
    particles)
        expected=0; need_count "$@"; label=particle_info; logged ros2 topic info /particle_cloud --verbose
        label=particle_sample; logged particle_sample ;;
    inflation)
        expected=1; need_count "$@"
        case "$1" in 0.25|0.35|0.55|1.0) ;; *) fail 'Use 0.25, 0.35, 0.55 or 1.0.' ;; esac
        live; logged timeout 10s ros2 param set /global_costmap/global_costmap inflation_layer.inflation_radius "$1"
        label=inflation_readback; logged timeout 10s ros2 param get /global_costmap/global_costmap inflation_layer.inflation_radius ;;
    params)
        expected=0; need_count "$@"
        for node in /controller_server /global_costmap/global_costmap /local_costmap/local_costmap; do
            label="params_${node//\//_}"; logged timeout 10s ros2 param dump "$node"
        done ;;
    frames)
        expected=0; need_count "$@"; live
        label=gazebo_pose; logged gz model -m burger -p
        label=odom_pose; logged timeout --signal=INT --kill-after=3s 10s ros2 topic echo /odom --field pose.pose --once
        label=map_odom
        if logged timeout --signal=INT --kill-after=3s 5s ros2 run tf2_ros tf2_echo map odom; then :
        else code=$?; [[ "$code" == 124 ]] || exit "$code"; fi ;;
    box)
        expected=3; need_count "$@"; number_ok "$1"; number_ok "$2"; name_ok "$3"; live
        logged timeout --signal=INT --kill-after=3s 15s ros2 run gazebo_ros spawn_entity.py -entity "$3" -file "$LAB1_DIR/config/obstacle.sdf" -x "$1" -y "$2" -z 0.3 ;;
    delete-box) expected=1; need_count "$@"; name_ok "$1"; logged timeout 10s ros2 service call /delete_entity gazebo_msgs/srv/DeleteEntity "{name: $1}" ;;
    *) fail "Unknown action: $action. Run lab.sh help." ;;
esac
