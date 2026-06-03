# platforms_slash.mk — V80/SLASH platform configuration for Vortex
# Replaces VPP_FLAGS with SLASH linker config and CMake build

# V80 has both DDR and HBM. Use 512-bit AXI to match native controller width.
CONFIGS += -DPLATFORM_MEMORY_DATA_WIDTH=512

# V80 memory: configure based on your chosen memory mapping (see config.cfg)
# If using HBM in merged-interface mode (single m_axi port):
CONFIGS += -DPLATFORM_MEMORY_NUM_BANKS=1 -DPLATFORM_MEMORY_ADDR_WIDTH=35
CONFIGS += -DPLATFORM_MERGED_MEMORY_INTERFACE

# V80 SLASH-specific variables
SLASH_DEVICE  := xcv80-lsva4737-2MHP-e-S
SLASH_CFG     := $(SRC_DIR)/config.cfg
SLASH_CMAKE   := $(SRC_DIR)/CMakeLists.txt
VBIN_CONTAINER := $(BIN_DIR)/vortex_afu.vbin

SLASH_BUILD_DIR := $(BUILD_DIR)/slash_build

.PHONY: gen-ip gen-vbin

# Step 1: gen-ip  — run Vivado to produce IP-XACT directory (not XO)
#   Uses a modified TCL that calls package_ip instead of package_xo
gen-ip: $(BUILD_DIR)/vortex_afu_ip/component.xml
$(BUILD_DIR)/vortex_afu_ip/component.xml: $(BUILD_DIR)/sources.txt
	mkdir -p $(BUILD_DIR)
	cd $(BUILD_DIR); TOOL_DIR=$(SCRIPT_DIR) $(VIVADO) -mode batch \
	    -source $(SRC_DIR)/gen_ip.tcl \
	    -tclargs vortex_afu sources.txt . $(PLATFORM)

# Step 2: gen-vbin — invoke SLASH linker via v80++
# Defaulting to the path derived from your earlier platform context
V80PP_PATH ?= /home/skontraros/Projects/SLASH/deploy/base_pdi/deploy_project_compute/build/v80-vitis-flow
VPP_DIR := $(BUILD_DIR)/v80-vitis-flow

gen-vbin: $(VBIN_CONTAINER)
$(VBIN_CONTAINER): $(BUILD_DIR)/vortex_afu_ip/component.xml
	mkdir -p $(BIN_DIR)
	rm -rf $(VPP_DIR)
	cp -r $(V80PP_PATH) $(VPP_DIR)
	cd $(VPP_DIR) && \
	./scripts/v80++ --design-name vortex_afu \
			--cfg $(shell realpath $(SLASH_CFG)) \
			--platform $(TARGET) \
			--segmented \
			--kernels $(shell realpath $(BUILD_DIR)/vortex_afu_ip)
	cp $(VPP_DIR)/build/vortex_afu_$(TARGET).vrtbin $(VBIN_CONTAINER)

# # Step 2 (for newer SLASH Platform): gen-vbin — invoke SLASH linker via CMake
# gen-vbin: $(VBIN_CONTAINER)
# $(VBIN_CONTAINER): $(BUILD_DIR)/vortex_afu_ip/component.xml
# 	mkdir -p $(BIN_DIR)
# 	cmake -B $(SLASH_BUILD_DIR) -S $(SRC_DIR)/slash -G Ninja \
# 	    -DSLASH_DEVICE=$(SLASH_DEVICE) \
# 	    -DIP_XACT_DIR=$(BUILD_DIR)/vortex_afu_ip \
# 	    -DCFG_FILE=$(SLASH_CFG)
# 	cmake --build $(SLASH_BUILD_DIR) --target vortex_afu_hw
# 	cp $(SLASH_BUILD_DIR)/vortex_afu_hw.vbin $(VBIN_CONTAINER)
