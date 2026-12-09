.PHONY: focal-rt-ros2 jammy-rt-ros2 noble-rt-ros2 noble-rt par6 clean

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

# The RCB robot box image: noble-rt plus the par6 layer (image_builder/data/par6).
par6:
	sudo ./ros-rt-img build noble-rt par6

clean:
	sudo ./ros-rt-img teardown
	sudo rm -rf out cache
