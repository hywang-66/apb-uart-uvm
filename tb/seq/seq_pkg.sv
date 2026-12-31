`timescale 1ns/1ps
package seq_pkg;
  import uvm_pkg::*;
  import uart_pkg::*;
  import ral_pkg::*;
  import env_pkg::*;
  `include "uvm_macros.svh"
  `include "uart_duplex_vseq.sv"
  `include "uart_rand_vseq.sv"
endpackage