`timescale 1ns/1ps
module uart_sva (
  input logic       PCLK, PRESETn, PSEL, PENABLE, PREADY, PSLVERR,
  input logic [7:0] PADDR,
  input logic       txd, irq,
  input logic       tx_en, tx_empty, tx_busy, loopback,   // DUT 内部信号
  input logic [5:0] int_stat, int_en,
  input logic       tx_push, tx_pop,        // 写进 FIFO、从 FIFO 取走
  input logic [4:0] tx_level,
  input logic       tx_full, rx_full, rx_done, rx_pop,
  input logic [4:0] rx_level
);
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  // APB-4：PREADY 一直是 1
  a_pready: assert property (@(posedge PCLK) disable iff (!PRESETn)
    PREADY)
    else `uvm_error("SVA", "APB-4: PREADY != 1")

  // APB-7：不在 access 拍，或者地址正确时，PSLVERR = 0
  a_slverr: assert property (@(posedge PCLK) disable iff (!PRESETn)
    (!(PSEL && PENABLE) || (PADDR <= 'h18 && PADDR[1:0] == 0)) |-> !PSLVERR)
    else `uvm_error("SVA", "APB-7: PSLVERR")

  // TX-9：没在发送时，txd 是 1
  a_tx_idle: assert property (@(posedge PCLK) disable iff (!PRESETn)
    !tx_busy |-> txd)
    else `uvm_error("SVA", "TX-9: txd != 1 when idle")

  // TX-3：可以发送时，1～4 拍以内 txd 变 0
  a_tx_start: assert property (@(posedge PCLK) disable iff (!PRESETn)
    (tx_en && !tx_empty && !tx_busy && !loopback) |-> ##[1:4] !txd)
    else `uvm_error("SVA", "TX-3: start too late")

  // INT-4：同一位既发生了又打开了，irq 就是 1
  a_irq: assert property (@(posedge PCLK) disable iff (!PRESETn)
    irq == |(int_stat & int_en))
    else `uvm_error("SVA", "INT-4: irq")

  // LB-2：环回时，txd 引脚保持 1
  a_loopback: assert property (@(posedge PCLK) disable iff (!PRESETn)
    loopback |-> txd)
    else `uvm_error("SVA", "LB-2: txd != 1 in loopback")

  // INT-7：取走最后一个的同时又写进来，个数不变，tx_empty 标志不置 1
  a_int7: assert property (@(posedge PCLK) disable iff (!PRESETn)
    (tx_push && tx_pop && tx_level == 1) |=> (tx_level == 1 && !$rose(int_stat[0])))  // 空 1
    else `uvm_error("SVA", "INT-7")

  // 撞上时打印一行，证明真的发生过
  always @(posedge PCLK)
    if (PRESETn && tx_push && tx_pop && tx_level == 1)
      `uvm_info("INT7_HIT", "push and pop at the same edge", UVM_LOW)

  // TX-2：满的时候又写又取，写的丢掉
  a_tx_full: assert property (@(posedge PCLK) disable iff (!PRESETn)
    (tx_full && tx_push && tx_pop) |=> (tx_level == 7 && int_stat[2]))    // 空 1
    else `uvm_error("SVA", "TX-2 full")

  // RX-8：满的时候又收完又读走，新的丢掉
  a_rx_full: assert property (@(posedge PCLK) disable iff (!PRESETn)
    (rx_full && rx_done && rx_pop) |=> (rx_level == 7 && int_stat[3]))    // 空 2：rx_ovf 是第几位
    else `uvm_error("SVA", "RX-8 full")

endmodule