class uart_rand_vseq extends uart_duplex_vseq;             // 空 2：想直接用现成的 send() 和 recv()
  `uvm_object_utils(uart_rand_vseq)

  rand int unsigned div;
  rand bit          parity_en, parity_odd, stop2;

  constraint c_div { div inside {[1:4]}; }     // 和覆盖率里的 cp_div 一样

  function new(string name = "uart_rand_vseq");
    super.new(name);
  endfunction

  virtual task config_dut();
    uvm_status_e status;
    // 先改 cfg
    p_sequencer.cfg.div        = div;
    p_sequencer.cfg.parity_en  = parity_en;
    p_sequencer.cfg.parity_odd = parity_odd;
    p_sequencer.cfg.stop2      = stop2;
    // 再改 DUT
    p_sequencer.regmodel.BAUD.write(status, div);      // 空 3
    p_sequencer.regmodel.INT_EN.write(status, 'h3F);
    p_sequencer.regmodel.CTRL.write(status, {stop2, parity_odd, parity_en, 1'b1, 1'b1});  // 空 4
  endtask
endclass