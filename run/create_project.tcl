# Build the Vivado project from this repository (simulation only).
# Tested with Vivado 2025.2. Use a path without spaces.
# Usage, in the Tcl Console of a Vivado window with no project open:
#   source {path/to/run/create_project.tcl}
# The project is created in <repo>/vivado, which is not stored in git.
set repo [file normalize [file join [file dirname [info script]] ..]]
set prj  [file join $repo vivado]
if {[file exists $prj]} { error "already exists, delete it first: $prj" }

create_project apb_uart_uvm $prj
set fs [get_filesets sim_1]

# the correct DUT. bug_run.tcl adds apb_uart_bug.sv only when it is needed
set files [list [file join $repo rtl apb_uart.sv]]
set dirs {}
foreach d {apb_agent uart_agent ral env seq test} {
  lappend dirs [file join $repo tb $d]
}
foreach d [concat [list [file join $repo tb]] $dirs] {
  foreach f [lsort [glob -directory $d *.sv]] { lappend files $f }
}
add_files -fileset sim_1 -norecurse $files

# packages, interfaces and modules are compiled by themselves,
# every other file is a class that its package includes
foreach f $files {
  set t [file tail $f]
  if {[string match *_pkg.sv $t] || [string match *_if.sv $t] ||
      $t in {apb_uart.sv tb_top.sv uart_sva.sv uart_cov.sv}} {
    set type SystemVerilog
  } else {
    set type {Verilog Header}
  }
  set_property file_type $type [get_files $f]
}

set_property include_dirs $dirs $fs
set_property top tb_top $fs
set_property -name {xsim.simulate.xsim.more_options} \
  -value {-testplusarg UVM_TESTNAME=uart_smoke_test} -objects $fs
update_compile_order -fileset sim_1
puts "DONE: [llength $files] files added. Next: launch_simulation, then run all"
