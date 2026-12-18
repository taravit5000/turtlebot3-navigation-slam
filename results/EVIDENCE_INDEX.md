# Recorded Lab 1 evidence — start here

Author: Phor Taravit. Genuine TurtleBot3 Burger simulation runs, ROS 2 Humble and Gazebo Classic, recorded on 6 October 2026. Automation drove the installed ROS tools and official teleop node. No report has been written.

## Useful files first

| Teacher point | Open / read |
|---|---|
| Network/model/domain/software | [Setup](runs/00_setup_run1/ros_settings.txt), [software versions](runs/00_setup_run1/software_versions.txt) and setup logs |
| Nodes, topics, services, subscriptions, Twist and sensor definitions | [Interface inventory](runs/01_interfaces_run1/interfaces/inventory.txt) |
| Actual full LiDAR and IMU messages | [LiDAR YAML](runs/01_interfaces_run1/interfaces/scan_sample.yaml), [IMU YAML](runs/01_interfaces_run1/interfaces/imu_sample.yaml), [sensor structure](runs/01_interfaces_run1/interfaces/sensor_structure.json) |
| Actual rates / music availability | `runs/01_interfaces_run1/rate_*.log`, `sound_interface_*.log`, `services_*.log` |
| Spin at 0.1 rad/s | [Verified spin measurements](runs/02_spin_run1/spin_measurements.json), spin/stop command logs and its raw bag |
| Keyboard communication | [Teleop measurements](runs/03_teleop_run2/measurements.json), its terminal log and raw bag |
| Correct simple rqt_graph | [Actual teleop graph screenshot](runs/03_teleop_graph/rqt_graph_lab1_screenshot.png), [SVG](runs/03_teleop_graph/rqt_graph_lab1.svg), [live source endpoints](runs/03_teleop_graph/rqt_graph_lab1_source.json) |
| IMU off versus on | [Maps together](maps/imu_comparison.png), [comparison CSV](maps/imu_comparison.csv), `04_slam_off_run1/` and `05_slam_on_run2/` |
| Saved map file roles | `maps/imu_off_run1.pgm` + `.yaml`, `maps/imu_on_run2.pgm` + `.yaml`; YAML stores resolution, origin, thresholds and image reference |
| Genuine RViz screenshot | [Completed IMU-on map](runs/05_slam_on_run2/completed_map_desktop.png) |
| Initial pose, green particles and goals | Selected navigation runs below: `pose_*.log`, `pose_topic_*.log`, `particle_sample_*.log`, `map_odom_*.log`, `goal_*.log` |
| Four inflation values | [Navigation CSV](navigation_comparison.csv), [recorded paths](navigation_paths.png), [comparison validation](comparison_validation.json) |
| Correct readable Nav2 velocity graph | [Actual Nav2 graph screenshot](runs/06_inflation_100_run2/rqt_graph_lab1_screenshot.png), [SVG](runs/06_inflation_100_run2/rqt_graph_lab1.svg), [source endpoints](runs/06_inflation_100_run2/rqt_graph_lab1_source.json) |
| Obstacle while moving | [Actual path around the box](runs/07_obstacle_run1/obstacle_path.png), `box_*.log`, `goal_*.log`, `nav_*.log` and the raw bag in `07_obstacle_run1/` |

## Validated navigation trials

| Global inflation (m) | Action outcome | Nonzero command span (simulation s) | Odometry path (m) | Stopped Gazebo goal error (m) | Selected run |
|---|---|---|---|---|---|
| 0.25 | succeeded | 16.2 | 3.406 | 0.151 | `06_inflation_025_run5` |
| 0.35 | succeeded | 16.3 | 3.400 | 0.163 | `06_inflation_035_run4` |
| 0.55 | succeeded | 16.4 | 3.402 | 0.171 | `06_inflation_055_run2` |
| 1.0 | succeeded | 16.5 | 3.446 | 0.117 | `06_inflation_100_run2` |

All four final trials use the same map, prescribed physical start `(-2.0, -0.5) m`, world goal `(1.55, -0.5) m`, map-frame start/goal, controller parameters and UDP communication profile. Local inflation stays at 1.0 m. Full parameter dumps were compared: only the global inflation radius differs. Each setting has one selected trial; these observations do not establish a general performance ranking or statistical significance.

Every selected navigation folder contains:

- `validated_result.json`: measurements and validation checks; read this first.
- `trial_setup.json`: prescribed start/goal and parameter setting.
- `trial_result.json` and `goal_*.log`: actual action outcome and feedback.
- `measurements.json`: measurements calculated from the bag, with source hashes.
- `bag/`: raw recorded ROS messages, with `metadata.yaml` and SQLite database.
- Parameter, frame, pose and particle logs: supporting evidence.

The obstacle trial used a separate lower-lane start/goal and a 0.35 m square box inserted after forward odometry velocity was observed. It succeeded and its recorded path passes around the box. The laser reached its minimum range during this run; without contact measurements, zero physical contact cannot be certified. This is a separate demonstration, not another row of the four-radius comparison.

## Mapping and spin results

Both mapping trials completed the same 20 waypoints. IMU off: 297.306 seconds of active automation; IMU on: 297.430 seconds. Total bag durations include additional idle and saving time, so use the active-control durations for this comparison. Both saved maps are 125 × 116 pixels at 0.05 m/pixel. The live graphs confirm Cartographer subscribes to IMU only in the enabled trial. Read the two `control_summary.json` files, raw bags and copied Lua configurations for the sources.

The steady spin measured 0.09997 rad/s in odometry while commands requested 0.1 rad/s. Its last recorded command was zero. The 10-second CLI timeout includes publisher startup; the actual nonzero-command span is recorded separately.

## What the images and numbers mean

Desktop and rqt_graph screenshots capture actual running software. PGM maps are saved occupancy data. Map, trajectory and comparison PNGs are plots calculated from actual maps or bags; they are not desktop screenshots or AI-generated scene illustrations. Graph exports include filter settings and actual publisher/subscriber endpoints.

Command-to-result wall time includes CLI startup and result handling. Nonzero-command span uses simulation timestamps and includes any intervening pauses. Path length sums odometry displacements. Gazebo endpoint error uses the stopped model position and the prescribed world goal. AMCL's last published pose can be stale and is listed separately. Minimum laser range is not robot-body clearance.

## Scope and records to exclude

Physical RoboticLab Wi-Fi, robot ping, SSH, hardware bringup and buzzer/music remain unavailable without a physical robot. The installed Sound interface and actual service inventory were recorded; no simulated music result is claimed.

Interrupted, invalid and superseded attempts are kept in `diagnostics/` (or its verified ZIP archive) and excluded from the selected comparison. This includes the trial affected by additional RViz goals. Use the selected run names above for the report. No test fixture data or invented observations are included in those runs.

[Recording instructions](../lab1_simulation/RECORDING.md) explain how to repeat the exercises with new names. [Teacher-question data plan](../lab1_simulation/DATA_PLAN.md) maps each question to commands. [Code check](code_check.txt) records installed-tool checks. `SHA256SUMS.txt` records the final evidence file checksums.
