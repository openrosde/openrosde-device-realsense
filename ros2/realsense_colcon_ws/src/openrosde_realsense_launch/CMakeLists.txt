cmake_minimum_required(VERSION 3.10)
project(openrosde_realsense_launch)

find_package(ament_cmake REQUIRED)

# Install the launch files.
install(DIRECTORY launch
  DESTINATION share/${PROJECT_NAME}
)

ament_package()
