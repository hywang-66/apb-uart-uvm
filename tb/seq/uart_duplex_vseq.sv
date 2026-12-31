class uart_duplex_vseq extends uvm_sequence;
  `uvm_object_utils(uart_duplex_vseq)
  `uvm_declare_p_sequencer(uart_vsqr)              // 空 1：在哪个 sequencer 上跑
  // new
  function new(string name = "uart_duplex_vseq");
    super.new(name);
  endfunction

  virtual task body();
    config_dut();
    fork                                      // 空 2：下面两个同时开始
      send();
      recv();
    join                                      // 空 3：两个都做完才往下走
  endtask

  virtual task config_dut();
    uvm_status_e status;
    p_sequencer.cfg.div       = 1;
    p_sequencer.cfg.parity_en = 1;
    p_sequencer.cfg.stop2     = 1;
    p_sequencer.regmodel.BAUD.write(status, 1);
    p_sequencer.regmodel.INT_EN.write(status, 'h3F);
    p_sequencer.regmodel.CTRL.write(status, 'h17);   // stop2 parity_en rx_en tx_en
  endtask

  task send();
    uvm_status_e   status;
    uvm_reg_data_t st;
    repeat (5) begin
      repeat (4) p_sequencer.regmodel.TXDATA.write(status, $urandom_range(0, 255));
      do begin                                  // 每 500 ns 问一次：发完了吗？
        #500ns;
        p_sequencer.regmodel.STATUS.read(status, st);
      end while (st[4] || !st[0]);              // 还在发，或者 FIFO 不空
    end
  endtask

  task recv();
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    uart_seq       rx_seq = uart_seq::type_id::create("rx_seq");
    repeat (5) begin
      rx_seq.start(p_sequencer.uart_sqr);                     // 空 4：在哪个 sequencer 上发 rxd
      repeat (4) p_sequencer.regmodel.RXDATA.read(status, rdata);
    end
  endtask
endclass