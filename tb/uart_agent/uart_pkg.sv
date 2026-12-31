`timescale 1ns/1ps
package uart_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  // 按依赖顺序 include 4 个文件
  `include "uart_cfg.sv"
  `include "uart_txn.sv"
  `include "uart_frame_seq.sv"
  `include "uart_seq.sv"
  `include "uart_monitor.sv"
  `include "uart_driver.sv"
  `include "uart_agent.sv"
endpackage