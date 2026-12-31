#!/usr/bin/env python3

"""Give the connected RealSense cameras back to the video driver of the kernel, then start the driver of ROS 2.

The driver of ROS 2 finds a camera through the video driver of the kernel, while the driver of
ROS 1 takes the camera from the kernel to talk to it over USB, and gives it back only when it
stops cleanly. After a driver of ROS 1 that was killed, such as with its container, a camera would
stay invisible on ROS 2 until somebody connects it again.
A camera that any driver holds, such as one that streams on ROS 1 right now, is left alone.

Usage: attach_camera_driver.py [driver] [arguments]

The driver of ROS 2, with the arguments that its launch file gives it, takes the place of this
script once the cameras are back. It then resets its camera first, since a camera whose driver was
killed refuses a new stream until its firmware starts again.
"""

import fcntl
import os
import pathlib
import struct
import sys

USB_DEVICES = pathlib.Path("/sys/bus/usb/devices")
INTEL_VENDOR = "8086"

# Class and subclass of the interface that the video driver of the kernel attaches to, before it claims the streams of the same camera by itself.
VIDEO_CONTROL = ("0e", "01")

# Requests of 'linux/usbdevice_fs.h', where the first one hands the second one to an interface.
USBDEVFS_IOCTL = 0xC0105512
USBDEVFS_CONNECT = 0x5517


def read(path):
    try:
        return path.read_text().strip()
    except OSError:
        return ""


def find_free_cameras():
    """List the RealSense cameras with video interfaces that no driver holds, as the device and these interfaces."""
    cameras = []
    for device in sorted(USB_DEVICES.glob("*")):
        if read(device / "idVendor") != INTEL_VENDOR:
            continue
        interfaces = []
        for interface in sorted(device.glob(device.name + ":*")):
            kind = (read(interface / "bInterfaceClass"), read(interface / "bInterfaceSubClass"))
            if kind == VIDEO_CONTROL and not (interface / "driver").exists():
                interfaces.append(interface)
        if interfaces:
            cameras.append((device, interfaces))
    return cameras


def attach(device, interfaces):
    node = "/dev/bus/usb/%03d/%03d" % (int(read(device / "busnum")), int(read(device / "devnum")))
    numbers = [int(read(interface / "bInterfaceNumber"), 16) for interface in interfaces]
    descriptor = os.open(node, os.O_RDWR)
    try:
        for number in numbers:
            fcntl.ioctl(descriptor, USBDEVFS_IOCTL, struct.pack("iiP", number, USBDEVFS_CONNECT, 0))
    finally:
        os.close(descriptor)


def main():
    attached = False
    for device, interfaces in find_free_cameras():
        name = "%s on the USB port %s" % (read(device / "product") or "RealSense camera", device.name)
        try:
            attach(device, interfaces)
        except OSError as error:
            print("Could not give the %s back to the kernel (%s), so connect the camera again if the driver does not find it." % (name, error), file=sys.stderr, flush=True)
        else:
            print("Gave the %s back to the kernel, which another driver had taken." % name, flush=True)
            attached = True
    driver = sys.argv[1:]
    if driver:
        if attached:
            driver += ["--ros-args", "-p", "initial_reset:=true"]
        os.execvp(driver[0], driver)


if __name__ == "__main__":
    main()
