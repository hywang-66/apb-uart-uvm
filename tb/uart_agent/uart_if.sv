`timescale 1ns / 1ps

interface uart_if (input logic PCLK, input logic PRESETn);
  logic        rxd    = 1;
  logic        txd;


  clocking drv_cb @(posedge PCLK);     // driver 用
    default input #1step output #1;
    output rxd;
    input  txd;
  endclocking

  clocking mon_cb @(posedge PCLK);     // monitor 用
    default input #1step;
    input rxd, txd;
  endclocking
endinterface
