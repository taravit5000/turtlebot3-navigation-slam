# Teacher question → action → evidence

Source `env.sh`, set a unique `LAB_RUN`, then use the commands below. Output goes to `lab1_evidence/runs/$LAB_RUN/`. Commands listed here are not proof that the experiment has been completed.

| Handout point | Run | Read / observe |
|---|---|---|
| 2.1 Network/IP/ping | `lab setup` | `setup_*.log`, `ros_settings.txt`; physical robot ping is unavailable |
| 2.2 Domain/model | `lab setup` | Burger, domain 42, localhost-only simulation |
| 2.3 SSH/bringup | `lab gazebo` | `gazebo_*.log`; Gazebo interfaces replace physical drivers; SSH unavailable |
| 3.1 Nodes | `lab interfaces` | `interfaces/inventory.txt` node list and node details |
| 3.2 Topics/types | `lab interfaces` | `interfaces/inventory.txt` |
| 3.2.1 Sensor fields/units | `lab interfaces`, `lab rates` | Full `interfaces/*_sample.yaml`, message definitions, `rate_*.log` |
| 3.2.2 Subscriptions/arguments | `lab interfaces` | `/cmd_vel` endpoints and Twist definition in inventory |
| 3.2.2 Spin 0.1 rad/s | `lab record basic` in A; `lab spin` in B | `bag/`, `spin_*.log`, `stop_*.log`; actual odometry and commands |
| 3.2.3 Services/tune | `lab sound` | `services_*.log`, `sound_interface_*.log`; no simulator buzzer service |
| 4.1 Keyboard and communication | `lab record basic`, `lab teleop`, `lab graph` | Recorded commands/odometry, teleop log, exported graph |
| 4.2 IMU off/on SLAM | `lab slam off` / `lab slam on`; `lab record slam`; `lab teleop` | Separate runs/bags and saved maps; compare route coverage and stated driving duration |
| 4.3 Save/explain map | `lab save imu_off_run1` / `lab save imu_on_run1` | `lab1_evidence/maps/` PGM and YAML pairs |
| 5 Green cloud | `lab particles` | Particle topic/sample logs; AMCL hypotheses, distinct from LiDAR points |
| 5.1 Initial pose | RViz 2D Pose Estimate or `lab pose X Y YAW` | Scan/map alignment; `lab frames`; initial pose does not physically move the robot |
| 5.2 Goal | `lab record nav`, `lab goal X Y YAW` | `goal_*.log` action status and feedback; recorded poses/plans |
| 5.2 Added obstacle/logs | While moving, `lab box WORLD_X WORLD_Y box_run1`; later `lab delete-box box_run1` | Box/goal/Nav2 logs and navigation bag; retain failed outcomes |
| 5.2 Four inflation values | `lab inflation 0.25`, then 0.35, 0.55, 1.0, one run each | Same verified start/goal; `lab params`, goal logs and navigation bags |
| 6 Assessment/report | Deferred | No report generation; teacher's declaration/submission requirements remain for later |
| 7 Simulation | `lab gazebo` | TurtleBot3 World; simulation time enabled |

For all recordings, start the bag before moving, stop it after the result, and check `lab bag-info`. Keep each repeat in a separate LAB_RUN. X/Y in pose/goal are MAP coordinates; X/Y in box are WORLD coordinates. Replace X/Y/YAW with actual measured numbers. Do not assume map/world translation or rotation.
