class uart_irq_test extends base_test;
  `uvm_component_utils(uart_irq_test)

  function new(string name = "uart_irq_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction


  task test_stat();
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    uart_seq       rx_seq = uart_seq::type_id::create("rx_seq");

    // INT-5：没打开的中断也要记录
    env.regmodel.CTRL.write(status, 'h0);
    env.regmodel.INT_EN.write(status, 'h0);
    repeat (9) env.regmodel.TXDATA.write(status, 'h5A);   // 第 9 个溢出
    check_int("INT-5", 'h04);                             // 空 1
    check_irq("INT-5 off", 0);
    env.regmodel.INT_EN.write(status, 'h4);               // 打开 tx_ovf
    check_irq("INT-5 on",'h1);                          // 空 2

    // INT-2：写 1 清零
    env.regmodel.CTRL.write(status, 'h1);                 // 发完，FIFO 变空
    wait_tx_done();
    check_int("INT-2 a", 'h5);                            // tx_ovf 和 tx_empty
    check_int("INT-2 b", 'h5);                            // 读不会清零
    env.regmodel.INT_STAT.write(status, 'h0);
    check_int("INT-2 c", 'h5);                            // 写 0 不变
    env.regmodel.INT_STAT.write(status, 'h4);
    check_int("INT-2 d", 'h1);                           // 空 3：只清了 tx_ovf
    check_irq("INT-2 d", 'h0);                           // 空 4：现在 INT_EN 还是 4
    env.regmodel.INT_STAT.write(status, 'h1);
    check_int("INT-2 e", 'h0);

    // INT-1：字节读走以后，标志还在
    env.regmodel.CTRL.write(status, 'h2);
    rx_seq.n = 1;
    rx_seq.start(env.uart_agt.sqr);
    env.regmodel.RXDATA.read(status, rdata);              // 读空 FIFO
    #2us;
    check_int("INT-1", 'h2);                             // 空 5
    env.regmodel.INT_STAT.write(status, 'h3F);

    // INT-6：用 tx_clr 清空，不算“变空”事件
    env.regmodel.CTRL.write(status, 'h0);
    repeat (3) env.regmodel.TXDATA.write(status, 'h5A);
    env.regmodel.CTRL.write(status, 'h100);               // tx_clr
    check_status("INT-6", st_val(0, 0));
    check_int("INT-6", 'h0);                             // 空 6
  endtask

    // 让第 i 个中断对应的事件发生一次
  task trigger(int i);
    uvm_status_e status;
    case (i)
      0: begin                                             // tx_empty：发一个字节
           env.regmodel.CTRL.write(status, 'h5);           // tx_en、parity_en
           env.regmodel.TXDATA.write(status, 'h5A);
           wait_tx_done();
         end
      1: begin                                             // rx_avail：收一个正确的帧
           env.regmodel.CTRL.write(status, 'h6);           // rx_en、parity_en
           send_frame('h5A, 0, 0);
         end
      2: repeat (9) env.regmodel.TXDATA.write(status, 'h5A);   // 空 1：tx_ovf，最少写几次？
      3: begin                                             // rx_ovf
           env.regmodel.CTRL.write(status, 'h6);
           repeat (9) send_frame('h5A, 0, 0);           // 空 2：最少发几帧？
         end
      4: begin                                             // parity_err
           env.regmodel.CTRL.write(status, 'h6);
           send_frame('h5A, 'h1, 'h0);                   // 空 3
         end
      5: begin                                             // frame_err
           env.regmodel.CTRL.write(status, 'h6);
           send_frame('h5A, 'h0, 'h1);                   // 空 4
         end
    endcase
  endtask

  // INT-4
  task test_each_irq();
    uvm_status_e status;
    env.cfg.parity_en = 1;
    for (int i = 0; i < 6; i++) begin
      env.regmodel.CTRL.write(status, 'h300);              // 收发都关，两个 FIFO 清空
      env.regmodel.INT_STAT.write(status, 'h3F);           // 清掉所有旧标志
      env.regmodel.INT_EN.write(status, 1 << i);             // 空 5：只打开第 i 位
      check_irq($sformatf("bit%0d before", i), 0);
      trigger(i);
      check_irq($sformatf("bit%0d on", i), 1);
      env.regmodel.INT_EN.write(status, 'h0);
      check_irq($sformatf("bit%0d off", i), 0);         // 空 6
    end
    env.regmodel.CTRL.write(status, 'h300);                // 收拾干净
  endtask

  virtual task main_seq();
    test_stat();
    test_each_irq();
  endtask
endclass