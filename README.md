# TurtleBot3 Navigation & SLAM Benchmark (ROS 2 Humble)

Reproducible ROS 2 Humble simulation workflow and verified experimental dataset for **TurtleBot3 Burger** 2D SLAM (Cartographer) and autonomous navigation (Nav2 + AMCL) in Gazebo Classic.

---

## Project Overview

This repository implements an automated CLI workflow (`lab1_simulation/`) to run, record, and evaluate TurtleBot3 Burger SLAM and Nav2 experiments in simulation, alongside curated plots, screenshots, maps, and verified metrics from recorded trials (`results/`).

Key objectives:
- Compare **Cartographer 2D SLAM** with IMU fusion disabled vs. enabled along an identical 20-waypoint path.
- Benchmark **Nav2 global costmap inflation radius** across four settings (`0.25 m`, `0.35 m`, `0.55 m`, `1.00 m`) under matched start/goal poses and parameters.
- Validate **dynamic obstacle avoidance** by spawning a `0.35 m` box into the robot's path during live navigation.
- Compute reproducible trajectory, duration, and goal-error metrics offline directly from recorded ROS 2 SQLite bags (`analyze_bag.py`).

---

## System Architecture

```mermaid
flowchart LR
    GZ["Gazebo Classic<br/>TurtleBot3 Burger World"] -->|"/scan, /imu, /odom"| SLAM["Cartographer 2D SLAM<br/>(IMU off vs. IMU on)"]
    SLAM -->|"nav2_map_server"| MAP["Saved Occupancy Map<br/>(.pgm + .yaml)"]
    MAP --> NAV["Nav2 Stack + AMCL<br/>(Global/Local Costmaps)"]
    GZ -->|"/scan, /odom, /tf"| NAV
    NAV -->|"/cmd_vel"| GZ
    GZ -->|"ros2 bag record"| BAG["SQLite ROS 2 Bag<br/>(local raw recordings)"]
    NAV --> BAG
    BAG -->|"analyze_bag.py"| RES["Verified CSV / JSON<br/>& Trajectory Plots"]
```

---

## Technologies & Algorithms

- **ROS 2 Humble** (Ubuntu 22.04), **Gazebo Classic**, **RViz2**, **`rqt_graph`**
- **SLAM:** Google Cartographer (`turtlebot3_cartographer`) with configurable IMU tracking (`TRAJECTORY_BUILDER_2D.use_imu_data`)
- **Localization & Navigation:** Nav2 (`turtlebot3_navigation2`), AMCL particle filter, configurable global/local costmap inflation layers
- **Automation & Analysis:** Bash task runner (`lab.sh`), Python 3 (`prepare_configs.py`, `analyze_bag.py`), Fast DDS UDP transport profile (`fastdds_udp.xml`)

---

## Repository Structure

```text
turtlebot3_navigation/
├── lab1_simulation/
│   ├── env.sh                 # Dynamic workspace environment & `lab` helper
│   ├── lab.sh                 # Unified CLI for Gazebo, SLAM, Nav2, bags & box spawn
│   ├── slam.sh                # Cartographer IMU off/on launcher
│   ├── navigation.sh          # Nav2 + saved map launcher
│   ├── save_map.sh            # Map saver helper
│   ├── prepare_configs.py     # Generates IMU-off / IMU-on Cartographer Lua configs
│   ├── analyze_bag.py         # Offline ROS 2 SQLite bag metrics extractor
│   ├── collect_inventory.sh   # ROS nodes/topics/services & sensor dump
│   ├── RECORDING.md           # Step-by-step experiment replay guide
│   └── DATA_PLAN.md           # Mapping from experiment goals to commands
├── results/
│   ├── EVIDENCE_INDEX.md      # Full traceability index of recorded trials
│   ├── navigation_comparison.csv
│   ├── navigation_paths.png   # Verified 4-radius Nav2 trajectory plot
│   ├── maps/                  # Saved PGM/YAML maps & IMU comparison plot/CSV
│   ├── screenshots/           # Genuine RViz, rqt_graph & dynamic obstacle plots
│   └── validated_trials/      # Per-run validated JSON summaries
└── LICENSE                    # Apache-2.0
```

*(Large raw `.db3` simulation bags are excluded from Git to keep the repository lightweight; all summary metrics and plots in `results/` were generated directly from those recordings.)*

---

## Installation & Execution

### Prerequisites (Ubuntu 22.04 + ROS 2 Humble)

```bash
sudo apt update
sudo apt install -y \
  ros-humble-gazebo-ros-pkgs \
  ros-humble-turtlebot3-gazebo \
  ros-humble-turtlebot3-cartographer \
  ros-humble-turtlebot3-navigation2 \
  ros-humble-nav2-bringup \
  ros-humble-nav2-map-server \
  ros-humble-rqt-graph
```

### Quick Start

Source the environment in each terminal:

```bash
source lab1_simulation/env.sh
lab check
lab help
```

Run a named experiment (e.g., SLAM or Nav2):

```bash
export LAB_RUN=slam_demo_01
lab gazebo           # Terminal 1: start TurtleBot3 world
lab slam on          # Terminal 2: launch Cartographer with IMU enabled
lab teleop           # Terminal 3: drive robot to map arena
lab save my_map      # Terminal 4: save occupancy map
```

See [`lab1_simulation/RECORDING.md`](lab1_simulation/RECORDING.md) for the complete multi-terminal workflow (recording bags, AMCL initial pose, Nav2 goals, inflation updates, and dynamic box spawning).

---

## Verified Simulation Results

All values below come directly from recorded Gazebo Classic trials (`results/maps/imu_comparison.csv`, `results/navigation_comparison.csv`, and `results/EVIDENCE_INDEX.md`).

### 1. Cartographer 2D SLAM — IMU Off vs. IMU On

Both runs traversed the same 20 waypoints and produced `125 × 116 px` occupancy grids at `0.05 m/pixel`:

| Setting | Run ID | Waypoints | Active Control (s) | Odometry Path (m) | Min Valid Scan (m) |
| --- | --- | --- | --- | --- | --- |
| IMU Off | `04_slam_off_run1` | 20 | 297.31 | 20.85 | 0.243 |
| IMU On | `05_slam_on_run2` | 20 | 297.43 | 20.83 | 0.237 |

![IMU Off vs IMU On Occupancy Maps](results/maps/imu_comparison.png)

![Completed IMU-On SLAM Map in RViz](results/screenshots/slam_imu_on_rviz.png)

### 2. Nav2 Global Costmap Inflation Comparison

All four trials used the same map, start pose `(-2.0, -0.5) m`, world goal `(1.55, -0.5) m`, local inflation `1.0 m`, and UDP transport profile:

| Global Inflation (m) | Outcome | Nonzero Cmd Span (sim s) | Odometry Path (m) | Stopped Gazebo Goal Error (m) | Run ID |
| --- | --- | --- | --- | --- | --- |
| 0.25 | Succeeded | 16.2 | 3.406 | 0.151 | `06_inflation_025_run5` |
| 0.35 | Succeeded | 16.3 | 3.400 | 0.163 | `06_inflation_035_run4` |
| 0.55 | Succeeded | 16.4 | 3.402 | 0.171 | `06_inflation_055_run2` |
| 1.00 | Succeeded | 16.5 | 3.446 | 0.117 | `06_inflation_100_run2` |

*Single selected trial per radius; results document observed behavior rather than a statistical ranking.*

![Recorded Nav2 Paths Across Global Inflation Radii](results/navigation_paths.png)

![Nav2 Computation Graph](results/screenshots/rqt_graph_nav2.png)

### 3. Dynamic Obstacle Avoidance

A `0.35 m` box was spawned in front of the robot after forward odometry motion began (`07_obstacle_run1`, global inflation `0.35 m`). Nav2 replanned around the obstacle and reached the goal (`3.283 m` odometry path, `0.045 m` Gazebo goal error, `18.8 s` nonzero command span).

![Dynamic Obstacle Avoidance Trajectory](results/screenshots/dynamic_obstacle_path.png)

---

## Engineering Challenges & Solutions

| Challenge | Engineering Solution |
| --- | --- |
| **Fair comparison across trials** | Locked identical start/goal poses, map file, local inflation (`1.0 m`), and Fast DDS UDP settings while dumping full ROS 2 parameter trees per run to verify only the target parameter changed. |
| **Stale AMCL pose vs. true robot stop position** | Logged both AMCL's last published pose and Gazebo ground-truth model pose separately so endpoint error is measured accurately even when AMCL stops updating at rest. |
| **Bag duration skew from setup/teardown idle time** | Separated active-control / nonzero-command simulation span from total wall-clock bag duration inside `analyze_bag.py`. |
| **Offline verifiability without live Gazebo** | Built `analyze_bag.py` to read raw SQLite `.db3` bags directly without publishing messages or calling ROS services. |

---

## Individual Contributions & License

- **Author:** Phor Taravit (`taravit5000`) — designed and implemented the simulation automation CLI (`lab1_simulation/`), offline ROS 2 bag analyzer (`analyze_bag.py`), Cartographer configuration generator (`prepare_configs.py`), and executed/validated all recorded Gazebo SLAM and Nav2 trials.
- **Third-Party Packages Used (Not Claimed as Own):** Official ROS 2 Humble, Gazebo Classic, TurtleBot3, Cartographer, and Nav2 packages.
- **License:** [Apache-2.0](LICENSE)
