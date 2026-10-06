#!/usr/bin/env bash
set -e
source "$(dirname -- "${BASH_SOURCE[0]}")/env.sh"
destination="${1:-$LAB1_EVIDENCE_DIR/maps/map_$(date +%Y%m%d_%H%M%S_%N)}"
destination="${destination%.yaml}"
mkdir -p "$(dirname -- "$destination")"
if [[ -e "$destination.yaml" || -e "$destination.pgm" ]]; then
    echo 'Map files already exist; use a new name before saving another trial.'
    exit 1
fi
exec ros2 run nav2_map_server map_saver_cli -f "$destination" \
    --ros-args -p use_sim_time:=true
