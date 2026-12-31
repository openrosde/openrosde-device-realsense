#!/bin/bash

# This script checks the RealSense device inside the container of a setup that activates it, as part of the CI of OpenRoSDE.
# 'ci/run-extension-checks.bash' of OpenRoSDE runs it once the workspaces of the setup are built and sourced, in a container without any network.
# On ROS 1, it resolves every launch file of 'openrosde_realsense_launch' with 'roslaunch --files' and '--dump-params', which start no node, for a test camera with a made-up serial number, since no camera is connected.
# On ROS 2, it starts the driver with the same made-up serial number, so that it opens no camera, and reads the name and the parameters that the driver received.
# 'ci/check-no-motion.bash' of the core allows this launch file, since 'ci/allowed-simulation-launches.txt' names it and a camera moves nothing.
#
# Usage: bash ./ci/check-in-container.bash <robot-setup>
#
# <robot-setup>: The setup whose container runs the check, such as 'ur5e-ros1' or 'ur5e-ros2'.

################################################################################

# Name the test camera, whose serial number matches no real camera.
OPENROSDE_REALSENSE_TEST_ARGUMENTS=(camera:=test_camera serial_no:=000000000000)

# Find the package of the device in the sourced workspaces, with the tool of the ROS that they run, whose setup files set 'ROS_VERSION'.
if [ "${ROS_VERSION}" = "2" ]; then
  OPENROSDE_REALSENSE_LAUNCH_DIR="$(ros2 pkg prefix --share openrosde_realsense_launch)"
else
  OPENROSDE_REALSENSE_LAUNCH_DIR="$(rospack find openrosde_realsense_launch)"
fi
if [ -z "${OPENROSDE_REALSENSE_LAUNCH_DIR}" ]; then
  echo "Error: The package 'openrosde_realsense_launch' is not in the sourced workspaces of the setup '$1'."
  exit 1
fi
echo "Checking the RealSense device in the setup '$1' on ROS ${ROS_VERSION}."

################################################################################

# Remember the checks that fail, and go on with the next ones.
OPENROSDE_REALSENSE_FAILED_CHECKS=""

# Check the device on ROS 1: resolve every launch file and dump its parameters, which starts no node and needs no ROS master, and check that the test camera takes the serial number.
function openrosde-realsense-check-ros1 () {
  for OPENROSDE_REALSENSE_LAUNCH_FILE in "${OPENROSDE_REALSENSE_LAUNCH_DIR}"/launch/*.launch; do
    if roslaunch --files "${OPENROSDE_REALSENSE_LAUNCH_FILE}" "${OPENROSDE_REALSENSE_TEST_ARGUMENTS[@]}" > /dev/null \
      && roslaunch --dump-params "${OPENROSDE_REALSENSE_LAUNCH_FILE}" "${OPENROSDE_REALSENSE_TEST_ARGUMENTS[@]}" | grep -q -x -F -e "/test_camera/realsense2_camera/serial_no: '000000000000'"; then
      echo "Resolved '$(basename "${OPENROSDE_REALSENSE_LAUNCH_FILE}")' for the test camera."
    else
      echo "Error: '$(basename "${OPENROSDE_REALSENSE_LAUNCH_FILE}")' does not resolve its files or its parameters for the test camera."
      OPENROSDE_REALSENSE_FAILED_CHECKS="${OPENROSDE_REALSENSE_FAILED_CHECKS}"$'\n'"  - $(basename "${OPENROSDE_REALSENSE_LAUNCH_FILE}")"
    fi
  done
}

# Check the device on ROS 2: start the driver for the test camera, whose serial number matches no camera, then check its name and the parameters that the launch file gave it.
function openrosde-realsense-check-ros2 () {
  local OPENROSDE_REALSENSE_LOG_FILE OPENROSDE_REALSENSE_LAUNCH_PID OPENROSDE_REALSENSE_DRIVER_PID OPENROSDE_REALSENSE_PARAMETERS OPENROSDE_REALSENSE_PARAMETER OPENROSDE_REALSENSE_WAITED_SECONDS OPENROSDE_REALSENSE_NODE_FOUND
  export ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST
  export ROS_DOMAIN_ID=77
  unset ROS_STATIC_PEERS
  OPENROSDE_REALSENSE_LOG_FILE="$(mktemp /tmp/openrosde-realsense-XXXXXX.log)"

  # Check that the image brings the tool that the documentation names for the serial numbers.
  if ! command -v rs-enumerate-devices > /dev/null; then
    echo "Error: 'rs-enumerate-devices' is not in the image."
    OPENROSDE_REALSENSE_FAILED_CHECKS="${OPENROSDE_REALSENSE_FAILED_CHECKS}"$'\n'"  - rs-enumerate-devices"
  fi

  # Start the driver in a process group of its own, wait until its node answers, and read the parameters that it received.
  # Keep the first answer, since every 'ros2 node list' looks for the nodes anew and can miss one that the call before it saw.
  setsid ros2 launch openrosde_realsense_launch realsense_camera.launch.xml "${OPENROSDE_REALSENSE_TEST_ARGUMENTS[@]}" color_width:=640 color_height:=480 color_fps:=15 align_depth:=true < /dev/null > "${OPENROSDE_REALSENSE_LOG_FILE}" 2>&1 &
  OPENROSDE_REALSENSE_LAUNCH_PID=$!
  OPENROSDE_REALSENSE_NODE_FOUND=false
  for OPENROSDE_REALSENSE_WAITED_SECONDS in $(seq 1 15); do
    if ros2 node list --no-daemon 2> /dev/null | grep -q -x -e "/test_camera"; then
      OPENROSDE_REALSENSE_NODE_FOUND=true
      break
    fi
    sleep 1
  done
  OPENROSDE_REALSENSE_DRIVER_PID="$(pgrep -g "${OPENROSDE_REALSENSE_LAUNCH_PID}" -f "/realsense2_camera_node" | head -n 1)"
  if [ "${OPENROSDE_REALSENSE_NODE_FOUND}" = "true" ] && [ -n "${OPENROSDE_REALSENSE_DRIVER_PID}" ]; then
    echo "The driver of the test camera runs as '/test_camera'."
    OPENROSDE_REALSENSE_PARAMETERS="$(tr '\0' '\n' < "/proc/${OPENROSDE_REALSENSE_DRIVER_PID}/cmdline" | grep -A 1 -x -e "--params-file" | grep -v -e "^--" | xargs cat)"
    for OPENROSDE_REALSENSE_PARAMETER in "camera_name: test_camera" "serial_no: _000000000000" "pointcloud.enable: true" "rgb_camera.color_profile: 640,480,15" "depth_module.depth_profile: 0,0,0" "align_depth.enable: true"; do
      if ! tr -d "'\"" <<< "${OPENROSDE_REALSENSE_PARAMETERS}" | grep -q -F -e "    ${OPENROSDE_REALSENSE_PARAMETER}"; then
        echo "Error: The driver did not receive the parameter '${OPENROSDE_REALSENSE_PARAMETER}'."
        OPENROSDE_REALSENSE_FAILED_CHECKS="${OPENROSDE_REALSENSE_FAILED_CHECKS}"$'\n'"  - ${OPENROSDE_REALSENSE_PARAMETER%%:*}"
      fi
    done
  else
    echo "Error: The driver of the test camera does not start. End of its log:"
    tail -n 40 "${OPENROSDE_REALSENSE_LOG_FILE}"
    OPENROSDE_REALSENSE_FAILED_CHECKS="${OPENROSDE_REALSENSE_FAILED_CHECKS}"$'\n'"  - realsense_camera.launch.xml"
  fi

  # Stop the driver, then its whole process group if it does not stop.
  kill -INT -- "-${OPENROSDE_REALSENSE_LAUNCH_PID}" > /dev/null 2>&1
  for OPENROSDE_REALSENSE_WAITED_SECONDS in $(seq 1 15); do
    kill -0 -- "-${OPENROSDE_REALSENSE_LAUNCH_PID}" > /dev/null 2>&1 || break
    sleep 1
  done
  kill -KILL -- "-${OPENROSDE_REALSENSE_LAUNCH_PID}" > /dev/null 2>&1
  rm -f "${OPENROSDE_REALSENSE_LOG_FILE}"
}

# Run the checks of the ROS of the setup.
if [ "${ROS_VERSION}" = "2" ]; then
  openrosde-realsense-check-ros2
else
  openrosde-realsense-check-ros1
fi

################################################################################

# Report the result, and fail if any check failed.
if [ -n "${OPENROSDE_REALSENSE_FAILED_CHECKS}" ]; then
  echo "These checks of the RealSense device failed:${OPENROSDE_REALSENSE_FAILED_CHECKS}"
  exit 1
fi
echo "Every check of the RealSense device passed."
