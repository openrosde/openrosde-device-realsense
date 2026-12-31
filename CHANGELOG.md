# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/2.0.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- The RealSense cameras run on ROS 2 Lyrical, with the arguments, the topics, and the frames of ROS 1 (#5).
- The launch file of ROS 2 finds a camera that a killed driver of ROS 1 kept (#5).

### Changed

- **Breaking:** The parts for ROS 1 end with `ros1`, beside those for ROS 2, which end with `ros2` (#5).
  Migration: update the core and this repository together, and name the parts by their new names in a setup of your own.

[Unreleased]: https://github.com/openrosde/openrosde-device-realsense/commits/dev
