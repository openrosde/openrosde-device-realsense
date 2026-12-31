# RealSense Cameras

Documentation of the RealSense device of OpenRoSDE, which packages the `realsense2_camera` driver of [`realsense-ros`](https://github.com/realsenseai/realsense-ros) for the RealSense depth cameras, such as the D435 and the D435i.

> [!WARNING]
> **On ROS 2, this device is experimental: it has only streamed one real D435i, and never two cameras together nor another model.**

## 🔗 External Resources

- RealSense depth cameras: [https://realsenseai.com/](https://realsenseai.com/)
- RealSense ROS: [https://github.com/realsenseai/realsense-ros](https://github.com/realsenseai/realsense-ros)
- RealSense SDK: [https://github.com/realsenseai/librealsense](https://github.com/realsenseai/librealsense)

## ⚙️ Configuration

Activate the device in `.env.custom`, or in the template of a setup, beside the other extensions:

```shell
OPENROSDE_ROBOT_EXTENSIONS="openrosde-device-realsense"
```

The Docker layer of the device installs `realsense2_camera` and `realsense2_description` from the ROS repositories, for ROS 1 Noetic or for ROS 2 Lyrical.
OpenRoSDE picks the layer and the workspace of the ROS of the platform, so the setting above is the same on both.
On ROS 2, the layer builds `realsense2_camera` `4.59.2` again with a [correction of its maker](https://github.com/realsenseai/realsense-ros/pull/3607), since the released package starts no camera with the current `rclcpp` of Lyrical, until the ROS repositories hold `4.59.3` or later.
The container of OpenRoSDE already sees every USB device of the Ubuntu development machine, so the device needs no Docker Compose overlay.

## 🔢 Serial Numbers

The device holds no serial number: each launch takes the serial number of its camera as an argument, so that a setup keeps the serial numbers of its own cameras.
`rs-enumerate-devices` of the RealSense SDK lists the serial number of every connected camera:

```shell
rs-enumerate-devices --short
```

On ROS 2, the command is in the container.
On ROS 1, the Docker layer installs the libraries of the ROS distribution without the tools of the SDK, so run the command on the Ubuntu development machine, where it comes with `librealsense2-utils`.
On both, the driver also logs the serial number of every camera it finds when it starts without `serial_no`, as `Device with serial number <serial-number> was found.`

## 📷 One Camera

To start one camera by its name and its serial number, with point cloud generation, on ROS 1 or on ROS 2:

```shell
roslaunch openrosde_realsense_launch realsense_camera.launch camera:=wrist_camera serial_no:=<serial-number>
ros2 launch openrosde_realsense_launch realsense_camera.launch.xml camera:=wrist_camera serial_no:=<serial-number>
```

- `camera` names the topics and the frames of the camera, such as `/wrist_camera/color/image_raw` and `wrist_camera_link`, so give the camera the name it has in the robot description.
- `serial_no` selects the camera, and an empty serial number connects to any available camera.
- `filters` defaults to `pointcloud`, which publishes `/<camera>/depth/color/points`.
- `color_width`, `color_height`, `color_fps`, `depth_width`, `depth_height`, and `depth_fps` default to `-1`, the default profile of the camera, and lower values cut the USB, CPU, and network load, such as `color_width:=640 color_height:=480 color_fps:=15`.
- The three values of a stream go together on ROS 2, whose driver keeps the default profile when one of them is missing or names a profile that the camera does not have.
- `align_depth:=true` also publishes the depth aligned to the color image on `/<camera>/aligned_depth_to_color/image_raw`.

## 🎥 Several Cameras

Start the launch file once for each camera, with a different name and serial number each time, as here on ROS 1, or with `ros2 launch` and `realsense_camera.launch.xml` on ROS 2:

```shell
roslaunch openrosde_realsense_launch realsense_camera.launch camera:=wrist_camera serial_no:=<wrist-serial-number>
roslaunch openrosde_realsense_launch realsense_camera.launch camera:=external_camera serial_no:=<external-serial-number>
```

A setup usually wraps these in a launch file of its own, which reads the serial numbers from its environment template and includes `realsense_camera.launch`, or `realsense_camera.launch.xml`, once for each camera.

> [!WARNING]
> Connect two cameras to two different USB host controllers of the Ubuntu development machine, never to two ports of the same controller.
> With two cameras streaming through one controller, the controller can stop responding and disconnect every USB device on it until the Ubuntu development machine is rebooted.
> This command prints the PCI address of the controller behind each camera, and the two addresses must differ:
>
> ```shell
> for d in /sys/bus/usb/devices/*; do if [ "$(cat ${d}/idVendor 2>/dev/null)" = 8086 ]; then echo "$(cat ${d}/product): $(basename $(dirname $(readlink -f /sys/bus/usb/devices/usb$(cat ${d}/busnum))))"; fi; done
> ```

## 🔄 Between ROS 1 & ROS 2

The driver of ROS 1 talks to the camera over USB and takes it from the video driver of the Linux kernel, through which the driver of ROS 2 finds it.
A driver of ROS 1 that stops cleanly, as with `Ctrl+C`, gives the camera back, while a driver that was killed, such as with its container, keeps it, and `/dev/video*` stays empty.
The launch file of ROS 2 therefore starts the driver through `attach_camera_driver.py`, which first gives back every RealSense camera that no driver holds, so nobody has to connect the camera again.
The driver then resets the camera before it streams, which takes about six seconds more, and only after such a kill.

On ROS 2, read the images and the point clouds with the `reliable` quality of service, since a `best effort` reader loses most of these large messages while several streams run together.

## 🌳 TF Frames

The driver publishes the transforms between the frames of the camera, from `<camera>_link` to its optical frames.
The pose of the camera on the robot comes from the robot description, which mounts the camera with the `sensor_d435` or `sensor_d435i` macro of `realsense2_description` under the same name, so that `robot_state_publisher` publishes the transform from the robot to `<camera>_link`.

## 📋 Launch Files Reference

The launch files of the device are in the package `openrosde_realsense_launch`:

| Launch File | Description |
| --- | --- |
| `realsense_camera.launch`, or `realsense_camera.launch.xml` on ROS 2 | One RealSense camera by its name and its serial number, with the point cloud filter on |

A device ships no `tmux` panes, so the setup that activates it starts this launch file from its own panes.
