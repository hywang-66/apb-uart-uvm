# Bug hunt: run the whole regression on the DUT that has hidden bugs.
# Usage, in the Vivado Tcl Console:
#   source {path/to/bug_run.tcl}     load the commands, once per Vivado session
#   bug_run 0                        regression with BUG=0, all tests should pass
#   bug_run 3                        regression with BUG=3, table in bug_3.md
#   use_bug 3                        only switch the project to BUG=3, to look at waves
#   use_good                         switch the project back to the correct DUT
set ::bug_dir [file normalize [file dirname [info script]]]
 
proc find_src {name} {
  set r {}
  foreach f [get_files -quiet *$name] {
    if {[file tail $f] eq $name} { lappend r $f }
  }
  return $r
}
 
proc use_bug {n} {
  set fs  [get_filesets sim_1]
  set src [file normalize [file join $::bug_dir .. rtl apb_uart_bug.sv]]
  if {![file exists $src]} { error "file not found: $src" }
  if {[llength [find_src apb_uart.sv]] == 0} { error "apb_uart.sv is not in the project" }
  catch {close_sim -quiet}
  if {[llength [find_src apb_uart_bug.sv]] == 0} {
    add_files -quiet -fileset sim_1 -norecurse $src
  }
  foreach f [find_src apb_uart_bug.sv] { set_property IS_ENABLED 1 [get_files $f] }
  foreach f [find_src apb_uart.sv]     { set_property IS_ENABLED 0 [get_files $f] }
  set_property verilog_define "BUG_ID=$n" $fs
  set_property top tb_top $fs
  puts "DUT: apb_uart_bug.sv, BUG=$n"
}
 
proc use_good {} {
  set fs [get_filesets sim_1]
  catch {close_sim -quiet}
  foreach f [find_src apb_uart.sv]     { set_property IS_ENABLED 1 [get_files $f] }
  foreach f [find_src apb_uart_bug.sv] { remove_files -quiet -fileset sim_1 [get_files $f] }
  set_property verilog_define {} $fs
  set_property top tb_top $fs
  puts "DUT: apb_uart.sv, the correct one"
}
 
proc read_all {path} {
  if {![file exists $path]} { return "" }
  set f [open $path r]; set t [read $f]; close $f
  return $t
}
 
proc bug_run {n} {
  set old [pwd]
  use_bug $n
  set rc [catch {bug_regress $n} msg]
  cd $old
  use_good
  if {$rc} { error $msg }
}
 
proc bug_regress {n} {
  set sim_dir [file join [get_property DIRECTORY [current_project]] \
                         [get_property NAME [current_project]].sim sim_1 behav xsim]
  # compile from zero, so the old DUT cannot be reused
  catch {file delete -force [file join $sim_dir xsim.dir]}
  catch {file delete -force [file join $sim_dir elaborate.log]}
  launch_simulation
  close_sim -quiet
  # BUG=n must have reached the DUT, else every test would pass for nothing
  if {$n != 0 && ![regexp "BUG=$n\\M" [read_all [file join $sim_dir elaborate.log]]]} {
    error "BUG=$n did not reach the DUT. Check the `ifdef BUG_ID lines in tb_top.sv"
  }
 
  set runs {}
  foreach t {smoke reg tx rx rx_err irq loopback reset change collision} {
    lappend runs [list uart_${t}_test 1]
  }
  for {set s 1} {$s <= 10} {incr s} { lappend runs [list uart_rand_test $s] }
 
  set xsim [file nativename [file join $::env(XILINX_VIVADO) bin xsim.bat]]
  cd $sim_dir
  # a bug can make a test wait forever, so stop at 20 ms of simulated time
  set f [open bug_run_time.tcl w]; puts $f "run 20 ms\nquit"; close $f
 
  set rows {}
  set n_fail 0
  foreach r $runs {
    lassign $r test seed
    set log bug${n}_${test}_${seed}.log
    file delete -force $log
    set f [open bug.opt w]
    puts $f "-testplusarg UVM_TESTNAME=$test"
    puts $f "-sv_seed $seed"
    puts $f "-log $log"
    puts $f "-tclbatch bug_run_time.tcl"
    close $f
    catch {exec cmd.exe /c $xsim tb_top_behav -f bug.opt} msg
    set txt [read_all $log]
 
    # count the error lines themselves, a stopped test has no summary
    set errs 0
    set first ""
    foreach line [split $txt \n] {
      if {[regexp {^(UVM_ERROR|UVM_FATAL) .*@ *(\d+): (.*)$} $line -> sev t rest]} {
        incr errs
        if {$first eq ""} {
          regexp {\[.*$} $rest rest
          set first "[expr {$t / 1000}] ns: [string trim $rest]"
        }
      }
    }
    set ran  [regexp "Running test $test" $txt]
    set sum  [regexp {tx_ok=(\d+), rx_ok=(\d+)} $txt -> tx rx]
    if {!$sum} { set tx "-"; set rx "-" }
    if {!$ran} {
      set res "NOT RUN"
      puts "     [string range $msg 0 300]"
    } elseif {$errs > 0 && !$sum} { set res "FAIL, HANG"
    } elseif {$errs > 0}          { set res FAIL
    } elseif {!$sum}              { set res HANG
    } elseif {$tx + $rx == 0}     { set res "FAIL, no data"
    } else                        { set res PASS }
    if {$res ne "PASS"} { incr n_fail }
    puts "$res  $test seed=$seed  errors=$errs tx_ok=$tx rx_ok=$rx  $first"
    lappend rows "| $test | $seed | $res | $errs | $tx | $rx | [string map {| /} $first] |"
  }
 
  set out [file join $::bug_dir bug_$n.md]
  set f [open $out w]
  puts $f "| test | seed | result | errors | tx_ok | rx_ok | first error |"
  puts $f "|---|---|---|---|---|---|---|"
  foreach row $rows { puts $f $row }
  close $f
  puts "DONE BUG=$n: [llength $runs] runs, $n_fail failed. See $out"
}
puts "ready: bug_run N, use_bug N, use_good"
 