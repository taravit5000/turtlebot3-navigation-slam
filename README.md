# Advanced Robotics — Lab 1

Author: Phor Taravit. TurtleBot3 Burger, ROS 2 Humble, Gazebo Classic.

The project contains genuine simulation recordings and runnable Lab 1 commands. The report remains deferred.

| Folder | Purpose |
|---|---|
| `lab1_simulation/` | Runnable task code, configuration and instructions |
| `lab1_evidence/runs/` | One named folder per new experiment |
| `lab1_evidence/maps/` | New PGM/YAML maps |
| `lab1_evidence/ros_logs/` | Automatic ROS debug logs |
| `lab1_report/` | Reserved for later; contains only instructions |
| `src/`, `include/`, `Makefile` | Separate C++ tutorial |

Read [the evidence index](lab1_evidence/EVIDENCE_INDEX.md) first to find the recordings, maps, screenshots and measurements.

## Run

```bash
source ~/AdvRobotics/lab1_simulation/env.sh
lab check
lab help
```

Before an experiment, choose a name in every terminal:

```bash
export LAB_RUN=01_interfaces_run1
```

See [RECORDING.md](lab1_simulation/RECORDING.md) for all steps and which files to read. [DATA_PLAN.md](lab1_simulation/DATA_PLAN.md) maps each teacher question to a command and output.

The task runner covers the simulation exercises. Physical robot Wi-Fi, ping, SSH, hardware bringup and buzzer/music cannot be demonstrated without a physical robot. The report and submission are deferred.

Code checks include installed packages/interfaces, launch argument parsing, shell/Python syntax, SDF/config validation and mocked action/recording/stop behavior. Live Gazebo trials are recorded under `lab1_evidence/runs/`; see the evidence index for validation and experiment status.

Old data was removed from this project at the student's request. A verified recovery backup remains outside the project:
`/home/vit/Downloads/AdvRobotics_before_cleanup_20261006_060955.zip`.
