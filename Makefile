.PHONY: par6 noble-rt clean

# The RCB robot box image: noble-rt plus the par6 layer (image_builder/data/par6).
par6:
	sudo ./ros-rt-img build noble-rt par6

# The real-time Ubuntu 24.04 base alone, without the robot box layer (for looking into the base).
noble-rt:
	sudo ./ros-rt-img build noble-rt

clean:
	sudo ./ros-rt-img teardown
	sudo rm -rf out cache
