class uart_change_test extends base_test;
  `uvm_component_utils(uart_change_test)

  function new(string name = "uart_change_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction
  
  // TX-6：发到一半关 tx_en
  task test_tx_off();
    uvm_status_e status;
    env.regmodel.CTRL.write(status, 'h0);
    env.regmodel.TXDATA.write(status, 'hA3);
    env.regmodel.TXDATA.write(status, 'h5C);
    env.regmodel.CTRL.write(status, 'h1);
    #800ns;                                       // 第 1 帧发到一半
    check_status("TX-6 mid", st_val(0, 1, 1));    // 剩 1 个，正在发
    env.regmodel.CTRL.write(status, 'h0);
    #3us;
    check_status("TX-6 stop", st_val(0, 1));              // 空 2
    env.regmodel.CTRL.write(status, 'h1);
    wait_tx_done();
  endtask

  // TX-8：发到一半清空 FIFO
  task test_tx_clr();
    uvm_status_e status;
    env.regmodel.CTRL.write(status, 'h0);
    for (int i = 0; i < 4; i++)
      env.regmodel.TXDATA.write(status, 'hD1 + i);
    env.regmodel.CTRL.write(status, 'h1);
    #2400ns;                                      // 第 2 帧发到一半
    check_status("TX-8 mid", st_val(0, 2, 1));               // 空 3
    env.regmodel.CTRL.write(status, 'h101);
    check_status("TX-8 clr", st_val(0, 0, 1));               // 空 4：刚清空，但还在发
    #3us;
    check_status("TX-8 end", st_val(0, 0));
  endtask

  // TX-7：发到一半改配置
  task test_tx_cfg(string name, int div, bit pen, bit podd, bit st2);
    uvm_status_e status;
    // 先回到默认配置
    env.regmodel.CTRL.write(status, 'h0);
    env.regmodel.BAUD.write(status, 'h1);
    env.cfg.div = 1;  
    env.cfg.parity_en = 0;  
    env.cfg.parity_odd = 0;  
    env.cfg.stop2 = 0;

    for (int i = 0; i < 4; i++)
      env.regmodel.TXDATA.write(status, 'hD1 + i);
    env.regmodel.CTRL.write(status, 'h1);
    #2400ns;                                          // 第 2 帧发到一半
    check_status(name, st_val(0, 2, 1));                         // 空 1：和 TX-8 mid 一样

    env.regmodel.BAUD.write(status, div);             // 改 DUT
    env.regmodel.CTRL.write(status, {st2, podd, pen, 2'b01});   // 空 2：高位在前
    env.cfg.div = div;                                // 环境也跟着改
    env.cfg.parity_en = pen;  
    env.cfg.parity_odd = podd;  
    env.cfg.stop2 = st2;
    wait_tx_done();
  endtask

  // 回到默认配置
  task set_default();
    uvm_status_e status;
    env.regmodel.CTRL.write(status, 'h0);
    env.regmodel.BAUD.write(status, 'h1);
    env.cfg.div = 1;  env.cfg.parity_en = 0;  env.cfg.parity_odd = 0;  env.cfg.stop2 = 0;
  endtask

  // RX-10：收到一半关 rx_en
  task test_rx_off();
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    set_default();
    env.regmodel.CTRL.write(status, 'h2);
    send_frame(8'h11, 0, 0);
    send_frame(8'h22, 0, 0);
    env.regmodel.INT_STAT.write(status, 'h3F);        // 清掉前两帧留下的标志
    fork
      begin
        send_frame(8'h33, 0, 0);
        send_frame(8'h44, 0, 0);
      end
      begin
        #800ns;                                       // 第 3 帧收到一半
        env.regmodel.CTRL.write(status, 'h0);
      end
    join
    check_status("RX-10", st_val(2, 0));                      // 空 2
    check_int("RX-10", 'h0);                         // 空 3
    repeat (2) env.regmodel.RXDATA.read(status, rdata);

    env.regmodel.CTRL.write(status, 'h2);             // 重新打开，还能收
    send_frame(8'h55, 0, 0);
    env.regmodel.RXDATA.read(status, rdata);
  endtask

  // RX-14：收到一半清空 FIFO
  task test_rx_clr();
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    set_default();
    env.regmodel.CTRL.write(status, 'h2);
    fork
      for (int i = 0; i < 4; i++) send_frame(8'h61 + i, 0, 0);
      begin
        #4us;                                         // 第 3 帧收到一半
        check_status("RX-14 mid", st_val(2, 0));
        env.regmodel.CTRL.write(status, 'h202);
        check_status("RX-14 clr", st_val(0, 0));              // 空 4：刚清空
      end
    join
    check_status("RX-14 end", st_val(2, 0));                  // 空 5：4 帧都发完了
    repeat (2) env.regmodel.RXDATA.read(status, rdata);
  endtask

  // RX-11：收到一半改配置
  task test_rx_cfg(string name, int div0, int div1, bit pen);
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    set_default();
    env.regmodel.INT_STAT.write(status, 'h3F);        // 清掉以前的标志
    env.regmodel.BAUD.write(status, div0);            // 开始时的波特率
    env.cfg.div = div0;
    env.regmodel.CTRL.write(status, 'h2);
    fork
      for (int i = 0; i < 4; i++) send_frame(8'h71 + i, 0, 0);
      begin
        #(2400ns * div0);                             // 一帧半：第 2 帧收到一半
        check_status(name, st_val(1, 0));                     // 空 1：这时 FIFO 里有几个？
        env.regmodel.BAUD.write(status, div1);        // 改 DUT
        env.regmodel.CTRL.write(status, {pen, 2'b10});   // 空 2：bit2 是 parity_en
        env.cfg.div = div1;                           // 空 3
        env.cfg.parity_en = pen;
      end
    join
    check_status(name, st_val(4, 0));                         // 空 4：4 帧都收完了
    check_int(name, 'h02);                            // 空 5：没有错误标志
    repeat (4) env.regmodel.RXDATA.read(status, rdata);
  endtask

  virtual task main_seq();
    test_tx_off();
    test_tx_clr();
    test_tx_cfg("TX-7 baud",   2, 0, 0, 0);
    test_tx_cfg("TX-7 parity", 1, 1, 0, 0);                 // 空 3：只打开偶校验
    test_tx_cfg("TX-7 stop",   1, 0, 0, 1);                 // 空 4：只打开 2 个停止位
    test_rx_off();
    test_rx_clr();
    test_rx_cfg("RX-11 baud",   2, 1, 0);             // 波特率从 2 改成 1
    test_rx_cfg("RX-11 parity", 1, 1, 1);                // 空 6：波特率一直是 1，改成打开校验
  endtask

endclass