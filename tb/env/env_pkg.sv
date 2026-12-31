`timescale 1ns/1ps
package env_pkg;
  import uvm_pkg::*;
  import apb_pkg::*;           // uart_env 用到了 apb_agent
  import ral_pkg::*;
  import uart_pkg::*;
  `include "uvm_macros.svh"
  `include "uart_vsqr.sv"
  `include "uart_scoreboard.sv"
  `include "uart_coverage.sv"
  `include "uart_env.sv"
endpackage