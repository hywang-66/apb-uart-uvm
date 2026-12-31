`uvm_analysis_imp_decl(_apb)      // 收到数据时调用 write_apb
`uvm_analysis_imp_decl(_tx)       // 调用 write_tx
`uvm_analysis_imp_decl(_rx)       // 调用 write_rx

class uart_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(uart_scoreboard)

  uvm_analysis_imp_apb #(apb_txn,  uart_scoreboard) apb_imp;
  uvm_analysis_imp_tx  #(uart_txn, uart_scoreboard) tx_imp;
  uvm_analysis_imp_rx  #(uart_txn, uart_scoreboard) rx_imp;

  uart_monitor tx_mon;

  bit [7:0] tx_q[$];              // 只存数据
  bit [9:0] rx_q[$];              // 存 {frame_err, parity_err, data}
  int       tx_ok, rx_ok;         // 比对成功几个

  bit [9:0] ctrl;                 // 记住最近一次写进 CTRL 的值

  function new(string name, uvm_component parent);
    super.new(name, parent);
    apb_imp = new("apb_imp", this);
    tx_imp  = new("tx_imp", this);
    rx_imp  = new("rx_imp", this);
  endfunction

  // APB 口：发送的入口，也是接收的出口
  virtual function void write_apb(apb_txn t);
    if (!t.write && t.addr == 'h10)
      check_rx(t.rdata[9:0]);
    
    if (t.write && t.addr == 'h00) begin
      ctrl = t.wdata[9:0];
      if (t.wdata[9]) rx_q.delete();
      if (t.wdata[8]) begin                  // 软件要清空发送 FIFO
        if (tx_mon.busy)                     // 正在发一个字节
          while (tx_q.size() > 1)            // 队列里多于 1 个，就一直删
            void'(tx_q.pop_back());          // 每次删最后面的一个
        else                                 // 没有在发
          tx_q.delete();                     // 全删
      end
    end

    if (t.write && t.addr == 'h0C) begin
      if (!ctrl[5]) begin                                // 空 1：loopback 是第几位
        if (tx_q.size() < 8) tx_q.push_back(t.wdata);       // 正常：等 txd
      end
      else if (ctrl[1:0] == 2'b11) begin                    // 环回，收发都打开
        if (rx_q.size() < 8) rx_q.push_back({2'b00, t.wdata[7:0]}); // 空 2：等 RXDATA 读回来
      end
    end

  endfunction

  // rxd 上看到一帧：接收的入口
  virtual function void write_rx(uart_txn t);
        if (ctrl[5] || !ctrl[1]) return;                  // 空 1：rx_en 是 ctrl 的第几位？关着时才 return

    if(rx_q.size() < 8)
    rx_q.push_back({t.frame_err, t.parity_err, t.data}); // 空 2、3
  endfunction

  // txd 上看到一帧：发送的出口
  virtual function void write_tx(uart_txn t);
    bit [7:0] exp;
    if (tx_q.size() == 0) begin
      `uvm_error("SB_TX", "txd 上多了一帧")
      return;
    end
    exp = tx_q.pop_front();                             // 空 4：拿出最早的
    //exp = tx_q.pop_back();      // 临时改错，跑完改回 pop_front
    if (t.data === exp && !t.parity_err && !t.frame_err) tx_ok++;
    else `uvm_error("SB_TX", $sformatf("exp=%0h, got %s", exp, t.convert2string()))
  endfunction

  function void check_rx(bit [9:0] act);
    bit [9:0] exp;
    if (rx_q.size() == 0) begin
      if (act != 0) `uvm_error("SB_RX", "没收到帧，却读到了数据")
      return;                                 // 空的时候读回 0，是对的
    end
    exp = rx_q.pop_front();                             // 空 5
    if (exp == act) rx_ok++;                      // 空 6
    else `uvm_error("SB_RX", $sformatf("exp=%0h, act=%0h", exp, act))
  endfunction

  function void reset();
    tx_q.delete();
    rx_q.delete();
    ctrl = 0;                          // 空 2：CTRL 的复位值
  endfunction

  // 仿真最后：队列里不应该有剩的
  virtual function void check_phase(uvm_phase phase);
    super.check_phase(phase);
    if (tx_q.size() != 0) `uvm_error("SB_TX", $sformatf("还有 %0d 个没发出来", tx_q.size()))
    if (rx_q.size() != 0) `uvm_error("SB_RX", $sformatf("还有 %0d 个没读走", rx_q.size()))
  endfunction

  virtual function void report_phase(uvm_phase phase);
    `uvm_info("SB", $sformatf("tx_ok=%0d, rx_ok=%0d", tx_ok, rx_ok), UVM_LOW)
  endfunction
endclass