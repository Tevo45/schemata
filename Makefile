SUDO := sudo
SYS  := $(shell hostname)

all: home system

home: schemata/home/config.scm
	guix home reconfigure -L . schemata/home/config.scm

system: schemata/systems/$(SYS).scm
	$(SUDO) guix system reconfigure -L . "schemata/systems/$(SYS).scm"

.PHONY: all home reconfigure
