class uart_rand_test extends base_test;
  `uvm_component_utils(uart_rand_test)

  function new(string name = "uart_rand_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task main_seq();
    uart_rand_vseq vseq;
    repeat (10) begin
      vseq = uart_rand_vseq::type_id::create("vseq");                          // 空 1：用 factory 创建
      if (!vseq.randomize())                       // 空 2：随机出一种帧格式
        `uvm_error("RAND", "randomize failed")
      `uvm_info("RAND", $sformatf("div=%0d parity_en=%0d parity_odd=%0d stop2=%0d",
                vseq.div, vseq.parity_en, vseq.parity_odd, vseq.stop2), UVM_LOW)
      vseq.start(env.vsqr);                                 // 空 3：启动它
    end
  endtask
endclass