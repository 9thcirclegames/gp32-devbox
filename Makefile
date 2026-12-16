# gp32-devbox top-level Makefile
#
# Host-side helper targets. The GP32 toolchain itself lives inside the Docker
# image; these targets only drive Docker from the host (Windows PowerShell,
# cmd, bash, ... all work).

IMAGE ?= gp32-devbox:local
DOCKERFILE := docker/Dockerfile

.PHONY: image smoke doctor-shell install-bios list-bios help

help:
	@echo "targets:"
	@echo "  make image            build the shared image $(IMAGE)"
	@echo "  make smoke            run the automated smoke tests inside $(IMAGE)"
	@echo "  make doctor-shell     run gp32-doctor inside $(IMAGE)"
	@echo "  make install-bios FILE=path/to/gp32166m.bin"
	@echo "                        install a BIOS into the shared gp32-bios volume"
	@echo "                        (used automatically by every gp32 container)"
	@echo "  make list-bios        show the BIOS files in the shared volume"

image:
	docker build -t $(IMAGE) -f $(DOCKERFILE) .

smoke:
	docker run --rm -v "$(CURDIR):/workspace:ro" -w /tmp $(IMAGE) \
		bash /workspace/tests/smoke/run.sh

doctor-shell:
	docker run --rm -it $(IMAGE) gp32-doctor

# --- Shared BIOS volume ---------------------------------------------------
# The BIOS lives in the Docker volume gp32-bios, mounted at /opt/gp32/bios
# by every gp32 devcontainer. Install your own firmware dump (e.g. the
# European 1.6.6 image, conventionally named gp32166m.bin) once per
# machine; it is never copied into the image or into any Git repository,
# and it survives container rebuilds. Any *.bin in the volume is picked
# up automatically by gp32-run.
install-bios:
	@if [ -z "$(FILE)" ]; then \
	    echo "usage: make install-bios FILE=path/to/gp32166m.bin" >&2; exit 1; fi
	docker run --rm --user 0:0 -v gp32-bios:/bios \
	    -v "$(abspath $(dir $(FILE))):/src:ro" $(IMAGE) \
	    sh -c 'cp "/src/$(notdir $(FILE))" "/bios/$(notdir $(FILE))" && chmod 0644 "/bios/$(notdir $(FILE))"'
	@echo "Installed $(notdir $(FILE)) into the gp32-bios volume."
	@echo "Every gp32 container now uses it automatically (gp32-run / make run)."

list-bios:
	docker run --rm -v gp32-bios:/bios:ro $(IMAGE) ls -la /bios
