`timescale 1ns/1ps
module uart_cov (
  input logic        PCLK, PRESETn, PSEL, PENABLE, PWRITE, apb_wr,
  input logic [7:0]  PADDR,
  input logic [31:0] PWDATA,
  input logic        tx_en, tx_busy, tx_empty, tx_full, tx_push, tx_pop, tx_clr,
  input logic        rx_empty, rx_full, rx_done, rx_push, rx_pop, rx_clr, rx_perr, rx_ferr,
  input logic [4:0]  tx_level, rx_level,
  input logic [5:0]  int_set, int_clr
);
  logic acc_d, wr_d;                       // 上一拍是不是 access，是读还是写
  always @(posedge PCLK) begin
    acc_d <= PSEL && PENABLE;
    wr_d  <= PWRITE;
  end

  covergroup cg_dut;
    option.per_instance = 1;
    option.name = "dut";

    // FIFO 里有过几个
    cp_tx_level: coverpoint tx_level { bins l[] = {[0:8]}; }
    cp_rx_level: coverpoint rx_level { bins l[] = {[0:8]}; }

    // APB：每个地址的读和写
    cp_addr: coverpoint PADDR iff (PSEL && PENABLE) {
      bins regs[]    = {8'h00, 8'h04, 8'h08, 8'h0C, 8'h10, 8'h14, 8'h18};
      bins unaligned = {[8'h01:8'h03], [8'h05:8'h07], [8'h09:8'h0B],
                        [8'h0D:8'h0F], [8'h11:8'h13], [8'h15:8'h17]};
      bins out       = {[8'h19:8'hFF]};
    }
    cp_rw: coverpoint PWRITE iff (PSEL && PENABLE);
    x_apb: cross cp_addr, cp_rw;

    // APB-5：access 的下一拍就是 setup，{上一笔, 这一笔}
    cp_b2b: coverpoint {wr_d, PWRITE} iff (acc_d && PSEL && !PENABLE);      // 空 1

    // 6 个中断事件都发生过
    cp_i0: coverpoint int_set[0] { bins hit = {1}; }
    cp_i1: coverpoint int_set[1] { bins hit = {1}; }
    cp_i2: coverpoint int_set[2] { bins hit = {1}; }
    cp_i3: coverpoint int_set[3] { bins hit = {1}; }
    cp_i4: coverpoint int_set[4] { bins hit = {1}; }
    cp_i5: coverpoint int_set[5] { bins hit = {1}; }

    // 收到的帧：{停止位错, 校验错}
    cp_err: coverpoint {rx_ferr, rx_perr} iff (rx_push);
    // RX-9：满了，丢掉的帧本身还有错
    cp_drop_err: coverpoint (rx_done && rx_full && (rx_perr || rx_ferr)) { bins hit = {1}; }

    // 发到一半，FIFO 里还有数据
    cp_tx_off: coverpoint (apb_wr && PADDR == 0 && tx_en && !PWDATA[0] && tx_busy && !tx_empty) { bins hit = {1}; }
    cp_tx_clr: coverpoint (tx_clr && tx_busy && !tx_empty) { bins hit = {1}; }

    // 撞在同一拍
    cp_int3: coverpoint (int_set[1] && int_clr[1])              { bins hit = {1}; }
    cp_int7: coverpoint (tx_push && tx_pop && tx_level == 1)    { bins hit = {1}; }
    cp_rx15: coverpoint (rx_clr && rx_done)                     { bins hit = {1}; }
    cp_tx_full: coverpoint (tx_full && tx_pop && tx_push)            { bins hit = {1}; }   // 空 2
    cp_rx_full: coverpoint (rx_full && rx_done && rx_pop)            { bins hit = {1}; }   // 空 3
  endgroup

  cg_dut cg = new();
  always @(posedge PCLK) if (PRESETn) cg.sample();
endmodule