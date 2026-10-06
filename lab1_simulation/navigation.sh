#!/usr/bin/env bash
set -e
source "$(dirname -- "${BASH_SOURCE[0]}")/env.sh"
map_file="${1:-}"
if [[ -z "$map_file" ]]; then
    echo 'Usage: bash navigation.sh /path/to/new/map.yaml' >&2
    exit 2
fi
if [[ ! -f "$map_file" ]]; then
    echo "Saved map missing: $map_file"
    exit 1
fi
exec ros2 launch turtlebot3_navigation2 navigation2.launch.py \
    use_sim_time:=True use_composition:=False map:="$map_file"
