# Source this file in every experiment terminal.
# ROS setup scripts reference optional variables and do not support nounset.
case $- in *u*) _lab_restore_nounset=1; set +u ;; *) _lab_restore_nounset=0 ;; esac
source /opt/ros/humble/setup.bash
if [[ "$_lab_restore_nounset" == 1 ]]; then set -u; fi
unset _lab_restore_nounset
export LAB1_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
export LAB1_EVIDENCE_DIR="$(dirname -- "$LAB1_DIR")/lab1_evidence"
export LAB1_RUNS_DIR="$LAB1_EVIDENCE_DIR/runs"
export TURTLEBOT3_MODEL=burger
export ROS_DOMAIN_ID=42
export ROS_LOCALHOST_ONLY=1
unset GTK_PATH GTK_EXE_PREFIX GTK_MODULES GTK_IM_MODULE_FILE GIO_MODULE_DIR
export ROS_LOG_DIR="$LAB1_EVIDENCE_DIR/ros_logs"
export FASTRTPS_DEFAULT_PROFILES_FILE="$LAB1_DIR/config/fastdds_udp.xml"
mkdir -p "$ROS_LOG_DIR" "$LAB1_RUNS_DIR" "$LAB1_EVIDENCE_DIR/maps" "$LAB1_DIR/config"

# Short entry point after sourcing this environment in an interactive terminal.
lab() { bash "$LAB1_DIR/lab.sh" "$@"; }
