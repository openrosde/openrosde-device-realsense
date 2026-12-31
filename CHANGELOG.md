# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/2.0.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed

- The check on ROS 2 no longer reports a running driver as one that does not start (#12).

## [4.0.0] - 2026-12-31

Version 4 of the RealSense cameras runs on ROS 2 beside ROS 1.
It goes with the core 4.0 of OpenRoSDE.
On ROS 2 it is experimental, and has streamed one real D435i, never two cameras together nor another model.

### Added

- The RealSense cameras run on ROS 2 Lyrical, with the arguments, the topics, and the frames of ROS 1 (#5).
- The launch file of ROS 2 finds a camera that a killed driver of ROS 1 kept (#5).

### Changed

- **Breaking:** The parts for ROS 1 end with `ros1`, beside those for ROS 2, which end with `ros2` (#5).
  Migration: update the core and this repository together, and name the parts by their new names in a setup of your own.

## [3.1.0] - 2026-12-31

The first version of the RealSense cameras in their own repository.
It goes with the core 3.1 of OpenRoSDE.

### Added

- The RealSense depth cameras run on ROS 1 Noetic, with a launch file that starts one camera by its name and its serial number.

[Unreleased]: https://github.com/openrosde/openrosde-device-realsense/compare/v4.0.0...dev
[4.0.0]: https://github.com/openrosde/openrosde-device-realsense/compare/v3.1.0...v4.0.0
[3.1.0]: https://github.com/openrosde/openrosde-device-realsense/releases/tag/v3.1.0
