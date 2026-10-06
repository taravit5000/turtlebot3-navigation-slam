#!/usr/bin/env bash
set -e
source "$(dirname -- "${BASH_SOURCE[0]}")/env.sh"
configuration="${1:-on}"
if [[ "$configuration" != on && "$configuration" != off ]]; then
    echo 'Usage: bash slam.sh [on|off]' >&2
    exit 2
fi
python3 "$LAB1_DIR/prepare_configs.py"
exec ros2 launch turtlebot3_cartographer cartographer.launch.py \
    use_sim_time:=True \
    cartographer_config_dir:="$LAB1_DIR/config" \
    configuration_basename:="imu_${configuration}.lua"
