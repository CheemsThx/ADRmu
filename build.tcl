# Portable Vivado build script
# Usage:
#   vivado -mode batch -source build.tcl -tclargs \
#     -project_name proj \
#     -part xc7z020clg400-1 \
#     -board_part xilinx.com:zc702:part0:1.4 \
#     -src_dir ./src/hdl \
#     -xdc_dir ./constraints \
#     -bd_tcl ./bd/system.tcl \
#     -out_dir ./export \
#     -run_bit true

proc parse_args {argv} {
  set opts {
    {-project_name.arg "proj"}
    {-part.arg ""}
    {-board_part.arg ""}
    {-src_dir.arg ""}
    {-xdc_dir.arg ""}
    {-bd_tcl.arg ""}
    {-out_dir.arg "./export"}
    {-run_synth.arg "false"}
    {-run_impl.arg "false"}
    {-run_bit.arg "false"}
  }
  array set params {}
  foreach {k v} [::cmdline::getoptions argv $opts] { set params($k) $v }
  return [array get params]
}

if {[catch {package require cmdline}]} {
  puts "INFO: cmdline package not found; using defaults."
  set argv {}
}

array set P [parse_args $argv]

set project_name [expr {[info exists P(-project_name)] ? $P(-project_name) : "proj"}]
set part         [expr {[info exists P(-part)] ? $P(-part) : ""}]
set board_part   [expr {[info exists P(-board_part)] ? $P(-board_part) : ""}]
set src_dir      [expr {[info exists P(-src_dir)] ? $P(-src_dir) : ""}]
set xdc_dir      [expr {[info exists P(-xdc_dir)] ? $P(-xdc_dir) : ""}]
set bd_tcl       [expr {[info exists P(-bd_tcl)] ? $P(-bd_tcl) : ""}]
set out_dir      [expr {[info exists P(-out_dir)] ? $P(-out_dir) : "./export"}]
set run_synth    [expr {[info exists P(-run_synth)] ? $P(-run_synth) : "false"}]
set run_impl     [expr {[info exists P(-run_impl)] ? $P(-run_impl) : "false"}]
set run_bit      [expr {[info exists P(-run_bit)] ? $P(-run_bit) : "false"}]

file mkdir $out_dir

if {[file exists $project_name]} { file delete -force $project_name }
create_project $project_name ./$project_name -force

if {$part ne ""} { set_property part $part [current_project] }
if {$board_part ne ""} { catch { set_property board_part $board_part [current_project] } }

if {$src_dir ne "" && [file isdirectory $src_dir]} {
  set hdl_list [glob -nocomplain -types f -directory $src_dir *.{v,sv,vhd,vhdl}]
  if {[llength $hdl_list] > 0} { add_files -norecurse $hdl_list }
}

if {$xdc_dir ne "" && [file isdirectory $xdc_dir]} {
  set xdc_list [glob -nocomplain -types f -directory $xdc_dir *.xdc]
  if {[llength $xdc_list] > 0} { add_files -fileset constrs_1 -norecurse $xdc_list }
}

if {$bd_tcl ne "" && [file exists $bd_tcl]} {
  source $bd_tcl
  catch { validate_bd_design }
  catch { generate_target all [get_files *.bd] }
  catch { assign_bd_address }
}

if {$run_synth eq "true" || $run_impl eq "true" || $run_bit eq "true"} {
  launch_runs synth_1 -quiet
  wait_on_run synth_1
}
if {$run_impl eq "true" || $run_bit eq "true"} {
  launch_runs impl_1 -to_step write_bitstream -quiet
  wait_on_run impl_1
}

set xsa_path [file normalize [file join $out_dir system_wrapper.xsa]]
set include_bit [expr {$run_bit eq "true"}]
if {$include_bit} {
  write_hw_platform -fixed -include_bit -force -file $xsa_path
} else {
  write_hw_platform -fixed -force -file $xsa_path
}

puts "INFO: XSA written to $xsa_path"
