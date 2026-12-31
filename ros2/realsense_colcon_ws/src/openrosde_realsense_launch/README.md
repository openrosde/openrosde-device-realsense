# openrosde_realsense_launch

The `openrosde_realsense_launch` package provides the launch files of the RealSense depth cameras in OpenRoSDE on ROS 2, around the `realsense2_camera` driver of [`realsense-ros`](https://github.com/realsenseai/realsense-ros).
It stands beside the package of the same name in `ros1/realsense_catkin_ws/` for ROS 1, with the same arguments and the same names of topics and frames.

- Maintainer: Lotfi El Hafi ([lotfi@coarobo.com](mailto:lotfi@coarobo.com)).
- Author: Lotfi El Hafi ([lotfi@coarobo.com](mailto:lotfi@coarobo.com)).
- License: [Apache License 2.0](../../../../LICENSE).

## Launch Files

| Launch File                   | Description                                                                             |
| ----------------------------- | --------------------------------------------------------------------------------------- |
| `realsense_camera.launch.xml` | One RealSense camera, by its name and its serial number, with the point cloud filter on |

## One Camera

```shell
ros2 launch openrosde_realsense_launch realsense_camera.launch.xml camera:=wrist_camera serial_no:=<serial-number>
```

The [README of the package on ROS 1](../../../../ros1/realsense_catkin_ws/src/openrosde_realsense_launch/README.md) describes every argument.
On ROS 2, these points differ:

- The launch file starts the driver itself, as the node `/<camera>`, so that the topics keep their names of ROS 1, such as `/<camera>/color/image_raw`, where the upstream launch file adds a namespace before them.
- `filters` turns on the point cloud alone, and an empty value turns it off.
- The width, the height, and the frame rate of a stream go together, since the driver keeps the default profile when one of them is missing.
- The launch file starts the driver through `attach_camera_driver.py`, which first gives back to the kernel every camera that a killed driver of ROS 1 kept, since the driver of ROS 2 would not find it.
- Every other parameter of the driver keeps its upstream default, and `ros2 param` changes it while the camera runs.
