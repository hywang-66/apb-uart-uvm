class uart_rand_test extends base_test;
  `uvm_component_utils(uart_rand_test)

  function new(string name = "uart_rand_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task main_seq();
    uart_rand_vseq vseq;
    int            order[$];
    for (int i = 0; i < 24; i++) order.push_back(i);     // 空 1：一共几种格式
    order.shuffle();                                       // 打乱顺序

    foreach (order[k]) begin
      int id = order[k];
      vseq = uart_rand_vseq::type_id::create("vseq");
      if (!vseq.randomize() with {
            div        == id % 4 + 1;                      // 1～4
            stop2      == (id / 4) % 2;                    // 0、1
            parity_en  == (id / 8 != 0);                   // id/8：0 无校验，1 偶，2 奇
            parity_odd == (id / 8 == 2);                // 空 2：什么时候是奇校验
          })
        `uvm_error("RAND", "randomize failed")
      `uvm_info("RAND", $sformatf("div=%0d parity_en=%0d parity_odd=%0d stop2=%0d",
                vseq.div, vseq.parity_en, vseq.parity_odd, vseq.stop2), UVM_LOW)
      vseq.start(env.vsqr);
    end
  endtask
endclass