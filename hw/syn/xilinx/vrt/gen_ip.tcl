# Copyright © 2019-2023
# Licensed under the Apache License, Version 2.0
#
# gen_ip.tcl - Generate IP-XACT directory for SLASH (no XO packaging)
# Usage: <krnl_name> <vcs_file> <build_dir> <platform_path>

if { $::argc != 4 } {
    puts "ERROR: Program \"$::argv0\" requires 4 arguments!\n"
    puts "Usage: $::argv0 <krnl_name> <vcs_file> <build_dir> <platform_path>\n"
    exit
}

set krnl_name     [lindex $::argv 0]
set vcs_file      [lindex $::argv 1]
set build_dir     [lindex $::argv 2]
set platform_path [lindex $::argv 3]

set tool_dir  $::env(TOOL_DIR)
set script_dir [file dirname [file normalize [info script]]]

# Step 1: Generate floating point IPs (same as gen_xo.tcl)
set argv [list ${build_dir}/ip]
set argc 1
source ${tool_dir}/xilinx_ip_gen.tcl

# Clean any stale packaging artifacts from previous runs
if {[file exists "${build_dir}/xo"]} {
    puts "INFO: Removing stale xo/ directory from previous run"
    file delete -force "${build_dir}/xo"
}

# Step 2: Package the RTL kernel into IP-XACT (same as gen_xo.tcl)
set argv [list ${krnl_name} ${vcs_file} ${build_dir} "xcv80-lsva4737-2MHP-e-S"]
set argc 4
source ${script_dir}/package_kernel.tcl

# Step 3: For SLASH - copy IP-XACT directory to expected output location.
#         package_kernel.tcl produces IP-XACT at ${build_dir}/xo/packaged_kernel
#         package_xo is NOT called - SLASH linker consumes IP-XACT directly.
set ip_src "${build_dir}/xo/packaged_kernel"
set ip_dst "${build_dir}/${krnl_name}_ip"

if {![file exists "${ip_src}/component.xml"]} {
    puts "ERROR: package_kernel.tcl did not produce component.xml at ${ip_src}"
    exit 1
}

file mkdir ${ip_dst}
foreach f [glob -nocomplain ${ip_src}/*] {
    file copy -force $f ${ip_dst}
}

if {![file exists "${ip_dst}/component.xml"]} {
    puts "ERROR: Failed to copy component.xml to ${ip_dst}"
    exit 1
}

puts "INFO: IP-XACT directory for SLASH ready at: ${ip_dst}"
puts "INFO: Pass ${ip_dst}/component.xml to add_vbin() KERNELS parameter"
