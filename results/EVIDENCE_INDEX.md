# Recorded Simulation Evidence Index

**Author:** Phor Taravit (`taravit5000`) · TurtleBot3 Burger · ROS 2 Humble · Gazebo Classic (recorded 6 October 2026)

> **Storage note:** Large raw ROS 2 SQLite bags (`*.db3`) and per-run raw console logs are archived offline to keep this Git repository lightweight. This `results/` directory contains the curated maps, plots, screenshots, and verified CSV/JSON summaries produced directly from those recordings.

---

## Included Artifacts in `results/`

| Topic | Verified Files in This Repository |
| --- | --- |
| **IMU Off vs. IMU On SLAM** | [`maps/imu_comparison.png`](maps/imu_comparison.png), [`maps/imu_comparison.csv`](maps/imu_comparison.csv), [`maps/imu_off_run1.pgm`](maps/imu_off_run1.pgm) + [`.yaml`](maps/imu_off_run1.yaml), [`maps/imu_on_run2.pgm`](maps/imu_on_run2.pgm) + [`.yaml`](maps/imu_on_run2.yaml), [`maps/imu_off_run1_map_measurements.json`](maps/imu_off_run1_map_measurements.json), [`maps/imu_on_run2_map_measurements.json`](maps/imu_on_run2_map_measurements.json) |
| **RViz Completed SLAM Map** | [`screenshots/slam_imu_on_rviz.png`](screenshots/slam_imu_on_rviz.png) |
| **Computation Graphs (`rqt_graph`)** | Teleop graph: [`screenshots/rqt_graph_teleop.png`](screenshots/rqt_graph_teleop.png) · Nav2 graph: [`screenshots/rqt_graph_nav2.png`](screenshots/rqt_graph_nav2.png) |
| **Nav2 Global Inflation Comparison (4 Radii)** | [`navigation_comparison.csv`](navigation_comparison.csv), [`navigation_paths.png`](navigation_paths.png), [`comparison_validation.json`](comparison_validation.json), [`SELECTED_RUNS.json`](SELECTED_RUNS.json) |
| **Per-Trial Validated Summaries** | [`validated_trials/06_inflation_025.json`](validated_trials/06_inflation_025.json), [`validated_trials/06_inflation_035.json`](validated_trials/06_inflation_035.json), [`validated_trials/06_inflation_055.json`](validated_trials/06_inflation_055.json), [`validated_trials/06_inflation_100.json`](validated_trials/06_inflation_100.json) |
| **Dynamic Obstacle Avoidance Trial** | [`screenshots/dynamic_obstacle_path.png`](screenshots/dynamic_obstacle_path.png), [`validated_trials/07_obstacle_run1.json`](validated_trials/07_obstacle_run1.json) |

---

## Validated Navigation Trials

| Global Inflation (m) | Action Outcome | Nonzero Command Span (sim s) | Odometry Path (m) | Stopped Gazebo Goal Error (m) | Selected Run |
| --- | --- | --- | --- | --- | --- |
| 0.25 | succeeded | 16.2 | 3.406 | 0.151 | `06_inflation_025_run5` |
| 0.35 | succeeded | 16.3 | 3.400 | 0.163 | `06_inflation_035_run4` |
| 0.55 | succeeded | 16.4 | 3.402 | 0.171 | `06_inflation_055_run2` |
| 1.00 | succeeded | 16.5 | 3.446 | 0.117 | `06_inflation_100_run2` |

All four trials used the same saved map, prescribed start `(-2.0, -0.5) m`, world goal `(1.55, -0.5) m`, map-frame start/goal, controller parameters, local inflation (`1.0 m`), and Fast DDS UDP profile. Full parameter dumps confirmed only the global inflation radius differed. Each setting has one selected trial; these measurements document observed simulation runs rather than a statistical ranking.

In the separate dynamic obstacle trial (`07_obstacle_run1`, global inflation `0.35 m`), a `0.35 m` square box was spawned after forward odometry velocity began. Nav2 replanned around the box and reached the goal (`3.283 m` odometry path, `0.045 m` Gazebo endpoint error). Because no contact sensor was active in Lab 1, minimum laser range does not certify zero physical contact.

---

## Mapping & Spin Summary

- **Cartographer 2D SLAM (20 identical waypoints):**
  - IMU off (`04_slam_off_run1`): `297.306 s` active control, `20.848 m` odometry path, `125 × 116 px` at `0.05 m/pixel`.
  - IMU on (`05_slam_on_run2`): `297.430 s` active control, `20.830 m` odometry path, `125 × 116 px` at `0.05 m/pixel`.
- **Steady Spin Check (`02_spin_run1`):** Measured `0.09997 rad/s` in odometry for a `0.1 rad/s` command; final published command was zero.

---

## Measurement Definitions & Scope

- **Screenshots vs. Plots:** `slam_imu_on_rviz.png`, `rqt_graph_teleop.png`, and `rqt_graph_nav2.png` capture actual running ROS 2 tools; `navigation_paths.png`, `imu_comparison.png`, and `dynamic_obstacle_path.png` are plots calculated directly from recorded maps and bags.
- **Endpoint Error:** Gazebo endpoint error uses the stopped simulation model pose relative to the prescribed world goal, kept separate from AMCL's last published pose (which can be stale when stationary).
- **Hardware Scope:** Physical robot Wi-Fi, ping, SSH, hardware bringup, and buzzer/music remain unverified without a physical TurtleBot3 robot.

See [`../lab1_simulation/RECORDING.md`](../lab1_simulation/RECORDING.md) to replay experiments locally and [`../lab1_simulation/DATA_PLAN.md`](../lab1_simulation/DATA_PLAN.md) for the command reference.
