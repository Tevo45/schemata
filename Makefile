SUDO := sudo
SYS  := $(shell hostname)

all: home system

home: home/config.scm
	guix home reconfigure -L .. home/config.scm

system: systems/$(SYS).scm
	$(SUDO) guix system reconfigure -L .. "systems/$(SYS).scm"

.PHONY: all home reconfigure
