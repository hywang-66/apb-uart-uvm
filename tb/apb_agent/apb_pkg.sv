`timescale 1ns/1ps
package apb_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  // 按依赖顺序 include 4 个文件
  `include "apb_txn.sv"
  `include "apb_driver.sv"
  `include "apb_monitor.sv"
  `include "apb_agent.sv"
  `include "apb_reset_seq.sv"
  `include "apb_single_seq.sv"
  `include "apb_b2b_seq.sv"
endpackage