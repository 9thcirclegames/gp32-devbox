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
#   make test       build, then validate ELF/FXE and emulator output
#   make doctor     check the development environment
#   make clean      remove all build artifacts
#   make rebuild    clean + release build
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

BUILD    := build/$(CONFIG)
SOURCES  := src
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

.PHONY: all release debug run headless test doctor clean rebuild build-config $(BUILD)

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

ifeq ($(strip $(CPPFILES)),)
export LD := $(CC)
else
export LD := $(CXX)
endif

export OFILES  := $(BINFILES:.bin=.o) $(CPPFILES:.cpp=.o) $(CFILES:.c=.o) $(SFILES:.s=.o)
DEPENDS := $(OFILES:.o=.d)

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
$(OUTPUT).fxe : $(OUTPUT).bin
$(OUTPUT).bin : $(OUTPUT).elf
$(OUTPUT).elf : $(OFILES)

-include $(DEPENDS)

endif
