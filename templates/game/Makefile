#---------------------------------------------------------------------------------
# GP32 game Makefile
#
# Uses the devkitPro GP32 build rules ($(DEVKITARM)/gp32_rules) which provide
# the full chain: C -> ARM objects -> ELF -> binary -> FXE (b2fxec).
#
# Primary targets:
#   make            build the release FXE
#   make debug      build the debug FXE (unoptimized, with debug symbols)
#   make run        build and run in the browser emulator (interactive)
#   make headless   build and run in the headless emulator
#   make smc        build a SmartMedia card image (FXE + assets/, GPMM layout)
#   make run-smc    build the card image and run it in the browser emulator
#   make test       build, then validate ELF/FXE and emulator output
#   make doctor     check the development environment
#   make clean      remove all build artifacts
#   make rebuild    clean + release build
#
# Assets: every .bmp and .bin file in assets/ is compiled INTO the FXE
# (default) and can be read with the asset API (include/asset.h):
#   foo.bmp  -> foo.bin (bmp2bin, with the libmirko sprite header)
#   foo.bin  -> foo.o    + foo_bin.h (bin2s; symbols foo_bin[], foo_bin_size)
#   asset_read("foo.bin", buf, sizeof buf) / asset_size("foo.bin")
# Set ASSET_SRC=smc to read the same files at runtime from the SmartMedia
# card instead (builds into build/<config>-smc; see assets/README.md).
#
# Optional variables:
#   CONFIG=debug|release   configuration for run/headless/test (default release)
#   GP32_FRAMES=N           frames for 'make headless' (default 600)
#---------------------------------------------------------------------------------
.SUFFIXES:

ifeq ($(strip $(DEVKITARM)),)
$(error "Please set DEVKITARM in your environment. export DEVKITARM=<path to>devkitARM")
endif

# Emit compile_commands.json (used by VS Code IntelliSense). Must be set
# before the devkitPro rules are included.
GENERATE_COMPILE_COMMANDS := 1

include $(DEVKITARM)/gp32_rules

#---------------------------------------------------------------------------------
# Application identity (written into the FXE header)
#---------------------------------------------------------------------------------
# APP_ID is the output file name; keep it filesystem-safe.
APP_ID     ?= $(notdir $(CURDIR))
APP_TITLE  ?= GP32 Game
APP_AUTHOR ?= Homebrew Developer

TITLE     := $(APP_TITLE)
AUTHOR    := $(APP_AUTHOR)
TARGET    := $(APP_ID)

CONFIG     ?= release
GP32_FRAMES ?= 600
ifeq ($(filter $(CONFIG),debug release),)
$(error CONFIG must be 'debug' or 'release')
endif

# Asset mode (see assets/README.md and include/asset.h):
#   embedded - assets compiled into the FXE (default; works in the emulator)
#   smc      - assets read at runtime from the SmartMedia card (hardware;
#              the emulator does not implement the libmirko card protocol).
# smc builds get their own build directory (build/<config>-smc).
ASSET_SRC ?= embedded
ifeq ($(filter $(ASSET_SRC),embedded smc),)
$(error ASSET_SRC must be 'embedded' or 'smc')
endif

BUILD    := build/$(CONFIG)
ifeq ($(ASSET_SRC),smc)
BUILD    := build/$(CONFIG)-smc
endif
# assets/ is scanned for .bmp/.bin files that get compiled into the FXE.
SOURCES  := src assets
INCLUDES := include
LIBS     := -lmirkoSDK -lm
LIBDIRS  := $(LIBMIRKO)

#---------------------------------------------------------------------------------
# Code generation flags
#---------------------------------------------------------------------------------
COMMON_CFLAGS := -Wall -Wextra -mtune=arm9tdmi
OPT_release   := -O2 -fomit-frame-pointer -ffast-math
OPT_debug     := -O0 -g

CFLAGS   := $(COMMON_CFLAGS) $(OPT_$(CONFIG))
CXXFLAGS := $(CFLAGS) -fno-rtti -fno-exceptions
AFLAGS   :=
# Recursive expansion: $(notdir $@) must resolve to the linked ELF name.
LDFLAGS  = -Wl,-Map,$(notdir $@).map

export PATH := $(DEVKITARM)/bin:$(PATH)

.PHONY: all release debug run smc run-smc headless test doctor clean rebuild build-config $(BUILD)

ifeq ($(INSIDE_BUILD),)

#---------------------------------------------------------------------------------
# First pass: dispatch into the per-configuration build directory
#---------------------------------------------------------------------------------
all: release

release:
	@$(MAKE) --no-print-directory CONFIG=release build-config

debug:
	@$(MAKE) --no-print-directory CONFIG=debug build-config

run:
	@$(MAKE) --no-print-directory CONFIG=$(CONFIG) build-config
	@gp32-run "$(CURDIR)/$(BUILD)/$(TARGET).fxe"

smc: build-config
	@gp32-smc "$(CURDIR)" "$(CURDIR)/$(BUILD)/$(TARGET).fxe"

run-smc: smc
	@gp32-run "$(CURDIR)/$(BUILD)/$(TARGET).smc"

headless:
	@$(MAKE) --no-print-directory CONFIG=$(CONFIG) build-config
	@gp32-run --headless --frames $(GP32_FRAMES) "$(CURDIR)/$(BUILD)/$(TARGET).fxe"

test:
	@$(MAKE) --no-print-directory CONFIG=$(CONFIG) build-config
	@gp32-test --elf "$(CURDIR)/$(BUILD)/$(TARGET).elf" --fxe "$(CURDIR)/$(BUILD)/$(TARGET).fxe"

doctor:
	@gp32-doctor

clean:
	@echo clean ...
	@rm -fr build

rebuild: clean all

.PHONY: build-config
build-config: $(BUILD)
	@echo "$(TARGET).fxe -> $(CURDIR)/$(BUILD)"

$(BUILD):
	@[ -d $@ ] || mkdir -p $@
	@$(MAKE) --no-print-directory -C $(BUILD) -f $(CURDIR)/Makefile \
		INSIDE_BUILD=1 CONFIG=$(CONFIG) TOPDIR=$(CURDIR) TARGET=$(TARGET)

else

#---------------------------------------------------------------------------------
# Second pass: run inside build/<config>; objects, ELF and FXE land here
#---------------------------------------------------------------------------------
ifeq ($(strip $(TOPDIR)),)
$(error internal error: TOPDIR is not set (do not run the second pass directly))
endif

export OUTPUT  := $(CURDIR)/$(TARGET)
export VPATH   := $(foreach dir,$(SOURCES),$(TOPDIR)/$(dir))
export DEPSDIR := $(CURDIR)

CFILES   := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(TOPDIR)/$(dir)/*.c)))
CPPFILES := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(TOPDIR)/$(dir)/*.cpp)))
SFILES   := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(TOPDIR)/$(dir)/*.s)))
BINFILES := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(TOPDIR)/$(dir)/*.bin)))
BMPFILES := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(TOPDIR)/$(dir)/*.bmp)))

ifeq ($(strip $(CPPFILES)),)
export LD := $(CC)
else
export LD := $(CXX)
endif

export OFILES  := $(CPPFILES:.cpp=.o) $(CFILES:.c=.o) $(SFILES:.s=.o)
DEPENDS := $(CFILES:.c=.d) $(CPPFILES:.cpp=.d) $(SFILES:.s=.d)

# Generated asset headers (foo.bin -> foo_bin.h), used by the rule below.
BIN_TARGETS := $(BMPFILES:.bmp=.bin) $(BINFILES)
GEN_HEADERS := $(BIN_TARGETS:.bin=_bin.h)

ifeq ($(ASSET_SRC),embedded)
# Assets are compiled into the FXE: bin2s objects plus the lookup table
# generated by gp32-assettable (declares gp32_asset_table / _count).
ASSET_SRCS := $(wildcard $(TOPDIR)/assets/*.bmp) $(wildcard $(TOPDIR)/assets/*.bin)
asset_table.c: $(ASSET_SRCS)
	$(SILENTMSG) asset_table.c
	$(SILENTCMD)gp32-assettable $@ $(BIN_TARGETS)
asset_table.o: asset_table.c $(GEN_HEADERS)
export OFILES += $(BIN_TARGETS:.bin=.o) asset_table.o
else
# SmartMedia mode: asset.c talks to the card through libmirko smc_*.
CFLAGS += -DGP32_ASSETS_SMC -DGP32_APP_ID=\"$(TARGET)\"
endif

export INCLUDE := $(foreach dir,$(INCLUDES),-I$(TOPDIR)/$(dir)) \
                  $(foreach dir,$(LIBDIRS),-I$(dir)/include) \
                  -I$(CURDIR)
export LIBPATHS := $(foreach dir,$(LIBDIRS),-L$(dir)/lib)

# base_rules compiles with $(CFLAGS)/$(CXXFLAGS); append the include paths.
CFLAGS   += $(INCLUDE)
CXXFLAGS += $(INCLUDE)

#---------------------------------------------------------------------------------
# Main targets (recipes come from gp32_rules: ELF -> bin -> b2fxe FXE)
#---------------------------------------------------------------------------------
# Must be set explicitly: the asset-header rule further down would otherwise
# become the default goal, being the first rule of this pass.
.DEFAULT_GOAL := $(OUTPUT).fxe

$(OUTPUT).fxe : $(OUTPUT).bin
$(OUTPUT).bin : $(OUTPUT).elf
$(OUTPUT).elf : $(OFILES)

# C/C++ objects depend on the generated asset headers so that a source
# doing #include "foo_bin.h" always finds them already generated.
$(CPPFILES:.cpp=.o) $(CFILES:.c=.o): $(GEN_HEADERS)

#---------------------------------------------------------------------------------
# Asset pipeline
#---------------------------------------------------------------------------------
# BMP -> raw 16-bit data. bmp2bin -x prepends the libmirko sprite header
# (magic 'MR.M' + width + height + 2 reserved u16, see sprite.h) so the data
# works with gp_drawSpriteH/HT/HTB. Drop -x for headerless data and use
# gp_drawSprite/gp_drawSpriteT with explicit sizes instead.
%.bin: %.bmp
	$(SILENTMSG) $(notdir $<)
	$(SILENTCMD)bmp2bin -x $< $@

# Binary data -> object. bin2s emits <name>_bin[] / <name>_bin_end[] /
# <name>_bin_size plus a <name>_bin.h header (written to the build dir, which
# is already on the include path). Written with an explicit -o $@ because the
# upstream bin2o macro names the output <file>.bin.o.
%.o: %.bin
	$(SILENTMSG) $(notdir $<)
	$(SILENTCMD)bin2s -a 4 -H `(echo $(<F) | tr . _)`.h $< > $@.s
	$(SILENTCMD)$(CC) -x assembler-with-cpp $(ASFLAGS) -c $@.s -o $@
	$(SILENTCMD)rm $@.s

# Standalone rule for the generated headers (see GEN_HEADERS above).
%_bin.h: %.bin
	$(SILENTCMD)bin2s -a 4 -H $@ $< > /dev/null

-include $(DEPENDS)

endif
