# gp32-devbox top-level Makefile
#
# Host-side helper targets. The GP32 toolchain itself lives inside the Docker
# image; these targets only drive Docker from the host (Windows PowerShell,
# cmd, bash, ... all work).

IMAGE ?= gp32-devbox:local
DOCKERFILE := docker/Dockerfile

.PHONY: image smoke doctor-shell help

help:
	@echo "targets:"
	@echo "  make image        build the shared image $(IMAGE)"
	@echo "  make smoke        run the automated smoke tests inside $(IMAGE)"
	@echo "  make doctor-shell run gp32-doctor inside $(IMAGE)"

image:
	docker build -t $(IMAGE) -f $(DOCKERFILE) .

smoke:
	docker run --rm -v "$(CURDIR):/workspace:rw" -w /workspace $(IMAGE) \
		bash tests/smoke/run.sh

doctor-shell:
	docker run --rm -it $(IMAGE) gp32-doctor
