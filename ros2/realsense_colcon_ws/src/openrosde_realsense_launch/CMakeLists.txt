cmake_minimum_required(VERSION 3.10)
project(openrosde_realsense_launch)

find_package(ament_cmake REQUIRED)

# Install the script that gives the cameras back to the kernel, which the launch file starts as an executable of the package.
install(PROGRAMS
  scripts/attach_camera_driver.py
  DESTINATION lib/${PROJECT_NAME}
)

# Install the launch files.
install(DIRECTORY launch
  DESTINATION share/${PROJECT_NAME}
)

ament_package()
