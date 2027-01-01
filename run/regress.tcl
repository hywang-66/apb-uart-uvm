# Regression: 11 tests, uart_rand_test with 10 seeds, results in a table
# Usage, in the Vivado Tcl Console:  source {path/to/regress.tcl}
 
# 1. tests and seeds
set runs {}
foreach t {smoke reg tx rx rx_err irq loopback reset change collision} {
  lappend runs [list uart_${t}_test 1]
}
for {set s 1} {$s <= 10} {incr s} {
  lappend runs [list uart_rand_test $s]
}
 
# 2. compile once, so the latest code is used
set out_dir [file normalize [file dirname [info script]]]
catch {close_sim -quiet}
launch_simulation
close_sim -quiet
 
# 3. find the compiled snapshot
set sim_dir [file join [get_property DIRECTORY [current_project]] \
                       [get_property NAME [current_project]].sim sim_1 behav xsim]
set snap [get_property TOP [get_filesets sim_1]]_behav
set xsim [file join $::env(XILINX_VIVADO) bin xsim.bat]
if {![file exists $xsim]} { error "xsim not found: $xsim" }
 
# 4. run one by one
set old_dir [pwd]
cd $sim_dir
file delete -force regress_cov regress_cov_merge regress_cov_report
set rows {}
set n_fail 0
foreach r $runs {
  lassign $r test seed
  set log regress_${test}_${seed}.log
  file delete -force $log
  puts "RUN  $test  seed=$seed"
  # options go in a file: cmd.exe would split NAME=value at the "="
  set f [open regress.opt w]
  puts $f "-testplusarg UVM_TESTNAME=$test"
  puts $f "-sv_seed $seed"
  puts $f "-log $log"
  puts $f "-cov_db_dir ./regress_cov"
  puts $f "-cov_db_name ${test}_${seed}"
  close $f
  catch {exec cmd.exe /c [file nativename $xsim] $snap -runall -f regress.opt} msg
 
  # get the results from the log
  set txt ""
  if {[file exists $log]} {
    set f [open $log r]; set txt [read $f]; close $f
  }
  set err "-"; set fat "-"; set tx "-"; set rx "-"
  regexp {UVM_ERROR\s*:\s*(\d+)} $txt -> err
  regexp {UVM_FATAL\s*:\s*(\d+)} $txt -> fat
  regexp {tx_ok=(\d+), rx_ok=(\d+)} $txt -> tx rx
  set ran [regexp "Running test $test" $txt]
 
  # PASS needs: this test really ran, no errors, and some data was compared
  if {$ran && $err eq "0" && $fat eq "0" && $tx ne "-" && $tx + $rx > 0} {
    set res PASS
  } else {
    set res FAIL
    incr n_fail
  }
  if {!$ran} {
    puts "     test did not run: [string range $msg 0 300]"
  }
  puts "     $res  UVM_ERROR=$err UVM_FATAL=$fat tx_ok=$tx rx_ok=$rx"
  lappend rows "| $test | $seed | $res | $err | $fat | $tx | $rx |"
}
 
cd $old_dir
 
# 5. merge the functional coverage of all runs into one report
source [file join $out_dir cov_merge.tcl]
 
# 6. write the table
set f [open [file join $out_dir regress_result.md] w]
puts $f "| test | seed | result | UVM_ERROR | UVM_FATAL | tx_ok | rx_ok |"
puts $f "|---|---|---|---|---|---|---|"
foreach row $rows { puts $f $row }
close $f
puts "DONE: [llength $runs] runs, $n_fail failed. See [file join $out_dir regress_result.md]"
 