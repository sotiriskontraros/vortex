cmake_minimum_required(VERSION 3.20)
project(vortex_slash LANGUAGES CXX)

find_package(SlashTools REQUIRED)

# IP_XACT_DIR is passed in from the Makefile (-DIP_XACT_DIR=...)
# It points to the Vivado package_ip output containing component.xml
set(IP_XACT_DIR "" CACHE PATH "Path to Vortex IP-XACT directory")
if(NOT EXISTS "${IP_XACT_DIR}/component.xml")
    message(FATAL_ERROR "IP_XACT_DIR does not contain component.xml: ${IP_XACT_DIR}")
endif()

set(CFG_FILE "" CACHE PATH "Path to SLASH linker config.cfg")

# Pass the IP-XACT directory directly as the kernel — no XO packaging needed
add_vbin(
    TARGET   "vortex_afu_hw"
    PLATFORM "hw"
    CFG      "${CFG_FILE}"
    KERNELS  "${IP_XACT_DIR}/component.xml"
)
