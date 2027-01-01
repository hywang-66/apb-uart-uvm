# Code coverage: every test once, merged into one report.
# Usage, in the Vivado Tcl Console:  source {path/to/code_cov.tcl}
set tests {smoke reg tx rx rx_err irq loopback reset change collision rand}
set old_dir [pwd]
set sim_dir [file join [get_property DIRECTORY [current_project]] \
                       [get_property NAME [current_project]].sim sim_1 behav xsim]
set fs   [get_filesets sim_1]
set snap [get_property TOP $fs]_behav
set xsim [file nativename [file join $::env(XILINX_VIVADO) bin xsim.bat]]
set xcrg [file nativename [file join $::env(XILINX_VIVADO) bin xcrg.bat]]
 
# 1. compile with code coverage: statement, branch, condition, toggle
catch {close_sim -quiet}
file delete -force $sim_dir/cc_fix $sim_dir/cc_all $sim_dir/cc_report
set_property -name {xsim.elaborate.coverage.type} -value {sbct}   -objects $fs
set_property -name {xsim.elaborate.coverage.dir}  -value {cc_fix} -objects $fs
set_property -name {xsim.elaborate.coverage.name} -value {base}   -objects $fs
set rc [catch {launch_simulation} msg]
catch {close_sim -quiet}
# restore, so that normal runs are not slowed down
foreach p {type dir name} {
  reset_property xsim.elaborate.coverage.$p $fs
}
if {$rc} { error "compile failed: $msg" }
 
# 2. run every test, keep one code coverage database for each
cd $sim_dir
# returns every database folder: <dir>/xsim.codeCov/<name>, any upper/lower case
proc cc_dbs {dir} {
  set r {}
  foreach d [glob -nocomplain -type d -directory $dir *] {
    if {[string equal -nocase [file tail $d] xsim.codecov]} {
      foreach n [glob -nocomplain -type d -directory $d *] { lappend r $n }
    }
  }
  return $r
}
foreach t $tests {
  puts "RUN  uart_${t}_test"
  set f [open cc.opt w]
  puts $f "-testplusarg UVM_TESTNAME=uart_${t}_test"
  puts $f "-sv_seed 1"
  puts $f "-log cc_$t.log"
  puts $f "-cov_db_dir ./cc_all"
  puts $f "-cov_db_name $t"
  close $f
  catch {exec cmd.exe /c $xsim $snap -runall -f cc.opt} msg
  # if xsim wrote into the compile-time database instead, copy it away
  set mine 0
  foreach d [cc_dbs cc_all] { if {[file tail $d] eq $t} { set mine 1 } }
  if {!$mine} {
    foreach d [cc_dbs cc_fix] {
      if {[file tail $d] eq "base"} {
        set to [file join cc_all [file tail [file dirname $d]]]
        file mkdir $to
        file copy -force $d [file join $to $t]
      }
    }
  }
}
set dbs {}
foreach d [cc_dbs cc_all] { lappend dbs [file tail $d] }
puts "MERGE code coverage: [llength $dbs] databases"
 
# 3. merge
set a {}
foreach d $dbs { lappend a -cov_db_dir ./cc_all -cov_db_name $d }
catch {exec cmd.exe /c $xcrg {*}$a -merge_dir ./cc_merge -merge_db_name all \
         -cc_report ./cc_report -report_dir ./cc_func_report -report_format html} cc_msg
if {[file exists cc_report]} {
  puts "CODE COVERAGE REPORT: [file join $sim_dir cc_report]"
  catch {exec explorer.exe [file nativename [file join $sim_dir cc_report]] &}
} else {
  puts "no code coverage report. Databases: $dbs"
  puts "folders: [glob -nocomplain cc_fix/* cc_all/* cc_fix/*/* cc_all/*/*]"
  puts "xcrg said: $cc_msg"
}
cd $old_dir
 