.PHONY: focal-rt-ros2 jammy-rt-ros2 noble-rt-ros2 noble-rt clean

jammy-rt-ros2:
	sudo ./ros-rt-img build jammy-rt jammy-rt-humble

# TODO: eventually the build.py should be a command line script that takes
#       arguments
focal-rt-ros2:
	sudo ./ros-rt-img build focal-rt focal-rt-galactic

noble-rt-ros2:
	sudo ./ros-rt-img build noble-rt noble-rt-jazzy

# The real-time Ubuntu 24.04 image alone, without the ROS layer.
noble-rt:
	sudo ./ros-rt-img build noble-rt

clean:
	sudo ./ros-rt-img teardown
	sudo rm -rf out cache
