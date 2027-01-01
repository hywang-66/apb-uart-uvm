# Merge the functional coverage of all regression runs into one report.
# regress.tcl calls this. It can also be sourced alone after a regression.
set sim_dir [file join [get_property DIRECTORY [current_project]] \
                       [get_property NAME [current_project]].sim sim_1 behav xsim]
set old_dir2 [pwd]
cd $sim_dir
set xcrg [file nativename [file join $::env(XILINX_VIVADO) bin xcrg.bat]]
 
# every run has its own database: regress_cov/xsim.covdb/<test>_<seed>
set dbs {}
foreach d [lsort [glob -nocomplain -type d -directory regress_cov/xsim.covdb *]] {
  lappend dbs [file tail $d]
}
puts "MERGE coverage: [llength $dbs] databases"
 
# try 1: one directory, many names.  try 2: one directory for each name
set try1 {-cov_db_dir ./regress_cov}
set try2 {}
foreach d $dbs {
  lappend try1 -cov_db_name $d
  lappend try2 -cov_db_dir ./regress_cov -cov_db_name $d
}
set done 0
foreach a [list $try1 $try2] {
  if {$done} break
  file delete -force regress_cov_merge regress_cov_report
  catch {exec cmd.exe /c $xcrg {*}$a -merge_dir ./regress_cov_merge -merge_db_name all \
           -report_dir ./regress_cov_report -report_format all} cov_msg
  set done [file exists regress_cov_report]
}
if {$done} {
  puts "COVERAGE REPORT: [file join $sim_dir regress_cov_report]"
} else {
  puts "no coverage report. Databases: $dbs"
  puts "xcrg said: $cov_msg"
}
cd $old_dir2
 