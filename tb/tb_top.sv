`timescale 1ns/1ps
module tb_top;
  import uvm_pkg::*;
  import test_pkg::*;

  localparam FIFO_DEPTH = 8;

  // (1) 时钟 PCLK：周期 10ns
  // (2) 复位 PRESETn：先为 0，2 个上升沿之后再过 1ns 变 1
  // (3) 例化 apb_if 和 uart_if
  // (4) 例化 apb_uart，端口接到两个 interface 上
  // (5) initial 里：两个 vif 放进 config_db，然后 run_test("base_test")
    logic         PCLK;
    logic         PRESETn;
    logic         por_n;                                  // 新加

    always #5 PCLK = ~PCLK;

    assign PRESETn = por_n && !u_apb_if.rst_req;          // 新加

    initial begin
      PCLK = 0;
      por_n = 0;                                          // 原来是 PRESETn = 0
      repeat(2) @(posedge PCLK);
      #1;
      por_n = 1;                                          // 原来是 PRESETn = 1
    end

    uart_if u_uart_if(.PCLK(PCLK), .PRESETn(PRESETn));
    apb_if u_apb_if(.PCLK(PCLK), .PRESETn(PRESETn));

    apb_uart #( .FIFO_DEPTH(FIFO_DEPTH)
                `ifdef BUG_ID
                , .BUG(`BUG_ID)
                `endif
              )
    u_apb_uart(
        .PCLK          (PCLK              ),
        .PRESETn       (PRESETn           ),
        .PSEL          (u_apb_if.PSEL     ),
        .PENABLE       (u_apb_if.PENABLE  ),
        .PWRITE        (u_apb_if.PWRITE   ),
        .PADDR         (u_apb_if.PADDR    ),
        .PWDATA        (u_apb_if.PWDATA   ),
        .PRDATA        (u_apb_if.PRDATA   ),
        .PREADY        (u_apb_if.PREADY   ),
        .PSLVERR       (u_apb_if.PSLVERR  ),   
        .rxd           (u_uart_if.rxd     ),
        .txd           (u_uart_if.txd     ),    
        .irq           (u_apb_if.irq      )
);
    bind apb_uart uart_sva u_sva (.*);
    bind apb_uart uart_cov u_cov (.*);

    initial begin
      uvm_config_db #(virtual uart_if)::set(null, "uvm_test_top.env*", "uart_if", u_uart_if);
      uvm_config_db #(virtual apb_if)::set(null, "uvm_test_top.env*", "apb_if", u_apb_if);
      run_test("base_test");
    end


endmodule