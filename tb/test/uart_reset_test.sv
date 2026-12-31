  class uart_reset_test extends base_test;
  `uvm_component_utils(uart_reset_test)

  function new(string name = "uart_reset_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction
  
  // RST-1、RST-2
  task test_idle_reset();
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    apb_reset_seq  rst_seq = apb_reset_seq::type_id::create("rst_seq");

    // 先把寄存器和 FIFO 都弄成“不是复位值”
    env.regmodel.INT_EN.write(status, 'h2);           // 打开 rx_avail
    env.regmodel.CTRL.write(status, 'h2);
    send_frame(8'h5A, 0, 0);                          // 接收 FIFO 1 个
    repeat (3) env.regmodel.TXDATA.write(status, 'h11);   // 发送 FIFO 3 个
    env.regmodel.BAUD.write(status, 'h3);
    env.regmodel.CTRL.write(status, 'h1E);
    check_irq("before reset", 1);

    reset_on();
    check_irq("RST-1", 0);                         // 空 3：不等时钟沿，马上变成几？
    reset_off();

    rst_seq.start(env.apb_agt.sqr);                              // 空 4：查 7 个寄存器的复位值

    // 复位以后还能正常收发
    env.regmodel.CTRL.write(status, 'h3);
    env.regmodel.TXDATA.write(status, 'h53);
    send_frame(8'h35, 0, 0);
    wait_tx_done();
    env.regmodel.RXDATA.read(status, rdata);
  endtask

  // RST-3：发到一半复位
  task test_tx_reset();
    uvm_status_e status;
    env.regmodel.CTRL.write(status, 'h0);
    repeat (9) env.regmodel.TXDATA.write(status, 'h00);  // 溢出一次，让 irq=1
    env.regmodel.INT_EN.write(status, 'h4);
    env.regmodel.CTRL.write(status, 'h1);
    #800ns;                                              // 发到半帧，正在发数据位
    check_txd("TX before", 0);
    check_irq("TX before", 1);

    reset_on();
    check_txd("TX reset", 1);                         // 空 2：马上变成几？
    check_irq("TX reset", 0);                         // 空 3
    reset_off();

    #2us;                                                // 超过一帧，不应该接着发
    check_status("TX after", st_val(0, 0));                      // 空 4
  endtask

  // RST-3：收到一半复位
  task test_rx_reset();
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    env.regmodel.CTRL.write(status, 'h2);
    fork
      send_frame(8'h5A, 0, 0);
      begin
        #800ns;                                          // 收到半帧
        reset_on();
      end
    join
    reset_off();                                         // 这一帧在线上走完了，再松开
    #2us;
    check_status("RX after", st_val(0, 0));                      // 空 5：那一帧算不算收到？

    env.regmodel.CTRL.write(status, 'h2);                // 之后还能正常收
    send_frame(8'h35, 0, 0);
    env.regmodel.RXDATA.read(status, rdata);
  endtask

  virtual task main_seq();
    test_idle_reset();
    test_tx_reset();
    test_rx_reset();
  endtask

endclass