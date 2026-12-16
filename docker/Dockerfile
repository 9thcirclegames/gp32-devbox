# gp32-devbox development image
#
# Builds the complete, self-contained GamePark GP32 development environment:
#   - devkitPro devkitARM toolchain + GP32 packages (libmirko, gp32-tools, ...)
#   - gp32emu (gameblabla fork) headless runner + WebAssembly frontend
#   - devbox helper scripts and the game project template
#
# Build (from the repository root):
#   docker build -t gp32-devbox:local -f docker/Dockerfile .
#
# The base image is the official devkitPro devkitARM image (Debian 12), which
# already ships the complete gp32-dev package group. It is multi-arch
# (linux/amd64 and linux/arm64), so the same Dockerfile serves Windows 11
# x64 hosts and Apple Silicon hosts.

# Keep the dated tag literal here so dependency update tools can discover it.
FROM devkitpro/devkitarm:20260610
# Reject the retired override rather than silently building with the pinned tag.
ARG DEVKITPRO_TAG=__retired__

# gp32emu source pin (gameblabla fork). See patches/gp32emu/ for the small,
# documented compatibility patches applied on top of this commit.
ARG GP32EMU_COMMIT=6e5091f115fb1976f128a9696f59b2e421eb62b0

ARG DEBIAN_FRONTEND=noninteractive

# ---------------------------------------------------------------------------
# Host-side build and development tools
# ---------------------------------------------------------------------------
RUN if [ "$DEVKITPRO_TAG" != "__retired__" ]; then \
        echo >&2 "DEVKITPRO_TAG is retired; edit the pinned FROM tag in docker/Dockerfile instead."; \
        exit 1; \
    fi \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        bash \
        binutils \
        build-essential \
        bzip2 \
        ca-certificates \
        clang \
        cmake \
        curl \
        file \
        g++ \
        gcc \
        gdb \
        git \
        less \
        lld \
        make \
        mtools \
        ninja-build \
        openssh-client \
        patch \
        pkg-config \
        procps \
        python3 \
        sudo \
        unzip \
        wget \
        xz-utils \
        zip \
    && rm -rf /var/lib/apt/lists/*

# ---------------------------------------------------------------------------
# Non-root development user (standard devcontainer conventions)
# ---------------------------------------------------------------------------
RUN useradd --uid 1000 --create-home --shell /bin/bash vscode \
    && echo 'vscode ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/vscode \
    && chmod 0440 /etc/sudoers.d/vscode

# ---------------------------------------------------------------------------
# GP32emu (pinned commit + compat patches)
#
# Patches (see patches/gp32emu/*.patch and docs/emulator.md):
#   0001 - synthesize LCDCON5[18:17] VSTATUS so libmirko vsync polls finish
#   0002 - run the ARM core in small slices so live LCD status is observable
#   0003 - browser frontend: auto-load BIOS/media via window.GP32_AUTOLOAD / ?bios=/?load=
#   0004 - browser frontend: do not block machine start on the audio autoplay policy
#
# The headless build must use the host cc, not the ARM cross compiler, so CC/AR
# are pinned. The WASM link drops --export-memory because Debian 12's lld-14
# predates that flag and already exports memory implicitly.
# ---------------------------------------------------------------------------
COPY patches/gp32emu/ /tmp/gp32emu-patches/
RUN git clone https://github.com/gameblabla/gp32emu.git /opt/gp32/gp32emu \
    && cd /opt/gp32/gp32emu \
    && git fetch --depth 1 origin ${GP32EMU_COMMIT} \
    && git checkout --detach ${GP32EMU_COMMIT} \
    && git rev-parse HEAD > /opt/gp32/gp32emu-commit.txt \
    && for p in /tmp/gp32emu-patches/*.patch; do \
           echo "applying $p"; patch -Np1 --fuzz=0 < "$p" || exit 1; \
       done \
    && make -f Makefile.sdl clean \
    && make -f Makefile.sdl -j"$(nproc)" CC=gcc AR=ar \
           CFLAGS="-std=c11 -O3 -g -Wall -Wextra -Wpedantic -D_DEFAULT_SOURCE" \
    && make -f Makefile.wasm \
           WASM_LDFLAGS="--no-entry --initial-memory=134217728 --max-memory=268435456 --allow-undefined --gc-sections" \
    && rm -rf .git build-wasm src/*.o src/*/*.o src/*/*/*.o src/*/*/*/*.o \
    && rm -rf /tmp/gp32emu-patches

# Optional user-supplied BIOS files may be mounted here (see docs/emulator.md).
# No proprietary BIOS is shipped with this image.
RUN mkdir -p /opt/gp32/bios

# ---------------------------------------------------------------------------
# devbox scripts and project template
# ---------------------------------------------------------------------------
COPY scripts/ /usr/local/bin/
RUN chmod 0755 /usr/local/bin/gp32-*

COPY templates/game/ /opt/gp32/template/
RUN chmod -R a+rX /opt/gp32/template

# ---------------------------------------------------------------------------
# Environment and version manifest
# ---------------------------------------------------------------------------
ENV DEVKITPRO=/opt/devkitpro \
    DEVKITARM=/opt/devkitpro/devkitARM \
    GP32EMU_HOME=/opt/gp32/gp32emu \
    GP32_TEMPLATE=/opt/gp32/template \
    PATH=/opt/devkitpro/devkitARM/bin:/opt/devkitpro/tools/bin:/usr/local/bin:$PATH

RUN { \
        echo "gp32-devbox image manifest"; \
        echo "--------------------------------"; \
        echo "devkitpro/devkitarm base image: tag pinned in docker/Dockerfile"; \
        echo "gp32emu commit: $(cat /opt/gp32/gp32emu-commit.txt)"; \
        echo "gp32emu patches: 0001-lcdcon5-vstatus 0002-fine-run-slice 0003-web-url-autoload 0004-audio-autoplay-fix"; \
        echo "--------------------------------"; \
        dkp-pacman -Q devkitARM devkitarm-gcc devkitarm-binutils devkitARM-gdb \
                   devkitarm-crtls devkitarm-newlib libmirko gp32-tools \
                   gp32-examples general-tools devkit-env 2>/dev/null; \
    } > /opt/gp32/versions.txt \
    && chmod 0644 /opt/gp32/versions.txt

USER vscode
WORKDIR /workspace
