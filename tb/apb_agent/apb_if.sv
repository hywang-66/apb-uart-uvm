`timescale 1ns / 1ps

interface apb_if (input logic PCLK, input logic PRESETn);
  logic        PSEL    = 0;
  logic        PENABLE = 0;
  logic        PWRITE;
  logic [7:0]  PADDR;
  logic [31:0] PWDATA;
  logic [31:0] PRDATA;
  logic        PREADY;
  logic        PSLVERR;
  logic        irq;

  logic        rst_req = 0;       // test 把它写成 1，就会复位

  clocking drv_cb @(posedge PCLK);     // driver 用
    default input #1step output #1;
    output PSEL, PENABLE, PWRITE, PADDR, PWDATA;
    input  PRDATA, PREADY, PSLVERR, irq;
  endclocking

  clocking mon_cb @(posedge PCLK);     // monitor 用
    default input #1step;
    input PSEL, PENABLE, PWRITE, PADDR, PWDATA, PRDATA, PREADY, PSLVERR, irq;
  endclocking
endinterface
