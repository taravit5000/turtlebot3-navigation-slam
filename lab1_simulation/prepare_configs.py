"""Copy installed Cartographer settings, changing only the requested IMU flag."""
from pathlib import Path
from ament_index_python.packages import get_package_share_directory

root = Path(__file__).resolve().parent
source = Path(get_package_share_directory('turtlebot3_cartographer')) / 'config'
destination = root / 'config'
destination.mkdir(exist_ok=True)
for file in source.glob('*.lua'):
    (destination / file.name).write_bytes(file.read_bytes())
base = (source / 'turtlebot3_lds_2d.lua').read_text()
import re
for label, setting in [('off', 'false'), ('on', 'true')]:
    text, count = re.subn(r'TRAJECTORY_BUILDER_2D\.use_imu_data\s*=\s*(?:true|false)',
                         f'TRAJECTORY_BUILDER_2D.use_imu_data = {setting}', base)
    if count != 1:
        raise RuntimeError('Expected exactly one IMU flag; inspect installed configuration.')
    (destination / f'imu_{label}.lua').write_text(text)
print('Prepared IMU off/on configs from', source)
