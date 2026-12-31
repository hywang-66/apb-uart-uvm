class uart_smoke_test extends base_test;        // 空 1
  `uvm_component_utils(uart_smoke_test)

  function new(string name = "uart_smoke_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task main_seq();
    uvm_status_e     status;
    uart_duplex_vseq vseq;

    env.regmodel.CTRL.write(status, 'h20);  // 打开 loopback
    env.regmodel.CTRL.write(status, 'h00);  // 关掉

    vseq = uart_duplex_vseq::type_id::create("vseq");
    vseq.start(env.vsqr);                       // 空 2
  endtask
endclass