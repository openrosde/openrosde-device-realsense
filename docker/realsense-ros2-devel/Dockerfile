# General guidelines and recommendations for writing 'Dockerfile':
# https://docs.docker.com/engine/userguide/eng-image/dockerfile_best-practices/

################################################################################

# Inherit from the image below this layer, given by 'BUILD-DOCKER-IMAGE.bash' of OpenRoSDE.
ARG OPENROSDE_PARENT_IMAGE
FROM ${OPENROSDE_PARENT_IMAGE}

################################################################################

# Install the RealSense cameras ROS dependencies.
# https://github.com/realsenseai/realsense-ros

# Gather the RealSense camera packages from the ROS repositories, whose library also brings the tools of the SDK, such as 'rs-enumerate-devices'.
RUN apt-get update && apt-get install -y --no-install-recommends \
  ros-lyrical-realsense2-camera \
  ros-lyrical-realsense2-description \
  && apt-get clean && rm -rf /var/lib/apt/lists/*

# Build 'realsense2_camera' again with the correction of its maker, since the released '4.59.2' starts no camera with the current 'rclcpp' of Lyrical, which refuses its description of the on and off options.
# https://github.com/realsenseai/realsense-ros/pull/3607
# It installs over the package of the distribution, and this step builds nothing once the distribution releases '4.59.3' or later, so remove it with its patch at that point.
ARG OPENROSDE_REALSENSE_ROS_VERSION=4.59.2
ARG OPENROSDE_REALSENSE_ROS_COMMIT=960306819f45006ca3f903aa046bed32c509679a
COPY ./docker/realsense-ros2-devel/patches/realsense-ros/ /tmp/realsense-ros-patches/
RUN if dpkg --compare-versions "$(dpkg-query -W -f '${Version}' ros-lyrical-realsense2-camera)" lt 4.59.3; then \
    git clone --quiet --depth 1 --filter=blob:none --no-checkout --branch ${OPENROSDE_REALSENSE_ROS_VERSION} https://github.com/realsenseai/realsense-ros.git /tmp/realsense-ros \
    && test "$(git -C /tmp/realsense-ros rev-parse HEAD)" = "${OPENROSDE_REALSENSE_ROS_COMMIT}" \
    && git -C /tmp/realsense-ros checkout --quiet HEAD -- realsense2_camera \
    && for OPENROSDE_PATCH in /tmp/realsense-ros-patches/*.patch; do git -C /tmp/realsense-ros apply "${OPENROSDE_PATCH}" || exit 1; done \
    && . /opt/ros/lyrical/setup.sh \
    && cmake -S /tmp/realsense-ros/realsense2_camera -B /tmp/realsense-ros/build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/opt/ros/lyrical -DBUILD_TESTING=OFF \
    && cmake --build /tmp/realsense-ros/build --parallel "$(nproc)" \
    && cmake --install /tmp/realsense-ros/build; \
  fi \
  && rm -rf /tmp/realsense-ros /tmp/realsense-ros-patches

################################################################################

# Embed the commit hash of this Dockerfile for traceability.
ARG OPENROSDE_DOCKERFILE_COMMIT_SHORT_SHA
