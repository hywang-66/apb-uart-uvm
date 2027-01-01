class uart_collision_test extends base_test;
  `uvm_component_utils(uart_collision_test)

  int irq_cnt = 0;                       // irq 从 0 变 1 过几次

  function new(string name = "uart_collision_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // 一直在后台数 irq 的上升沿
  task count_irq();
    virtual apb_if vif = env.apb_agt.mon.vif;
    forever begin
      @(posedge vif.irq);
      irq_cnt++;
    end
  endtask

  // INT-3：置 1 和清零撞在同一拍
  task test_set_clr();
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    int            cnt0;
    env.regmodel.INT_STAT.write(status, 'h3F);
    env.regmodel.INT_EN.write(status, 'h02);            // 空 1：只打开 rx_avail
    env.regmodel.CTRL.write(status, 'h2);

    for (int i = 0; i < 30; i++) begin
      cnt0 = irq_cnt;                                 // 记住这一轮开始时的次数
      fork
        send_frame(8'h80 + i, 0, 0);
        begin
          #(1400ns + i*10ns);                             // 空 2：每轮多等 1 拍，1 拍是 10ns
          env.regmodel.INT_STAT.write(status, 'h2);     // 清零
        end
      join
      if (irq_cnt == cnt0)                              // 空 3：次数没变，说明 irq 没来过
        `uvm_error("INT3", $sformatf("i=%0d: irq 丢了", i))
      env.regmodel.INT_STAT.read(status, rdata);
      if (i == 0  && rdata !== 'h2) 
        `uvm_error("INT3", "第一轮就晚了，没扫到")
      if (i == 29 && rdata !== 'h0) 
        `uvm_error("INT3", "最后一轮还是早，没扫到")
      `uvm_info("INT3", $sformatf("i=%0d: INT_STAT=%0h", i, rdata), UVM_LOW)

      env.regmodel.RXDATA.read(status, rdata);          // 读走，准备下一轮
      env.regmodel.INT_STAT.write(status, 'h3F);
    end
    env.regmodel.INT_EN.write(status, 'h0);
  endtask

  // RX-15：清空和进 FIFO 撞在同一拍
  task test_clr_push();
    uvm_status_e   status;
    uvm_reg_data_t st, flag;
    int            hit = 0;                             // (0, 0) 出现过几次
    env.regmodel.INT_STAT.write(status, 'h3F);
    env.regmodel.CTRL.write(status, 'h2);

    for (int i = 0; i < 30; i++) begin
      fork
        send_frame(8'hA0 + i, 0, 0);
        begin
          #(1400ns + i * 10ns);
          env.regmodel.CTRL.write(status, 'h202);        // 空 1：清空接收 FIFO，rx_en 保持 1
        end
      join
      env.regmodel.STATUS.read(status, st);
      env.regmodel.INT_STAT.read(status, flag);
      `uvm_info("RX15", $sformatf("i=%0d: rx_level=%0d INT_STAT=%0h", i, st[20:16], flag), UVM_LOW)
      if (st[20:16] == 0 && flag == 0) hit++;     // 空 2、3：撞上的那一轮

      env.regmodel.CTRL.write(status, 'h202);           // 不读，直接清空，准备下一轮
      env.regmodel.INT_STAT.write(status, 'h3F);
    end
    if (hit != 1)                                    // 空 4
      `uvm_error("RX15", $sformatf("hit=%0d", hit))
  endtask

    // INT-7：取走最后一个和写入撞在同一拍
  task test_push_pop();
    uvm_status_e   status;
    uvm_reg_data_t flag;
    for (int i = 0; i < 30; i++) begin
      env.regmodel.CTRL.write(status, 'h0);             // 先关着，存 A、B
      env.regmodel.TXDATA.write(status, 'hA0 + i);
      env.regmodel.TXDATA.write(status, 'hB0 + i);
      env.regmodel.INT_STAT.write(status, 'h3F);
      env.regmodel.CTRL.write(status, 'h01);            // 空 2：打开发送

      #(1400ns + i * 10ns);
      env.regmodel.TXDATA.write(status, 'hC0 + i);      // A 快发完时写 C
      #300ns;                                           // 等 B 一定已经被取走
      check_status("INT-7", st_val(0, 1, 1));        // 空 3：正在发 B，FIFO 里有几个？
      env.regmodel.INT_STAT.read(status, flag);
      `uvm_info("INT7", $sformatf("i=%0d: tx_empty=%0b", i, flag[0]), UVM_LOW)
      if (i == 0  && flag[0] !== 0) `uvm_error("INT7", "too late")    // 空 4
      if (i == 29 && flag[0] !== 1) `uvm_error("INT7", "too early")   // 空 5
      wait_tx_done();
    end
  endtask

  // TX-2：满的时候，写入和取走撞在同一拍
  task test_tx_full();
    uvm_status_e   status;
    uvm_reg_data_t st, flag;
    for (int i = 0; i < 30; i++) begin
      env.regmodel.CTRL.write(status, 'h0);
      for (int j = 0; j < 8; j++) 
        env.regmodel.TXDATA.write(status, 'h10 + j);
      env.regmodel.CTRL.write(status, 'h1);             // 第 1 个马上被取走，剩 7 个
      #100ns;
      env.regmodel.TXDATA.write(status, 'h18);          // 补 1 个，又满了
      env.regmodel.INT_STAT.write(status, 'h3F);

      #(1300ns + i * 10ns);
      env.regmodel.TXDATA.write(status, 'hEE);          // 第 2 个快被取走时，再写
      #200ns;
      env.regmodel.STATUS.read(status, st);
      env.regmodel.INT_STAT.read(status, flag);
      `uvm_info("TXFULL", $sformatf("i=%0d: tx_level=%0d tx_ovf=%0b", i, st[12:8], flag[2]), UVM_LOW)
      if (i == 0  && flag[2] !== 1) `uvm_error("TXFULL", "too late")    // 空 3
      if (i == 29 && flag[2] !== 0) `uvm_error("TXFULL", "too early")   // 空 4

      env.regmodel.CTRL.write(status, 'h101);           // 剩下的清掉，不发了
      wait_tx_done();
    end
  endtask

  // RX-8：满的时候，收完和读走撞在同一拍
  task test_rx_full();
    uvm_status_e   status;
    uvm_reg_data_t st, flag, rdata;
    for (int i = 0; i < 30; i++) begin
      env.regmodel.CTRL.write(status, 'h202);           // 清空，打开接收
      for (int j = 0; j < 8; j++) 
        send_frame(8'h20 + j, 0, 0);   // 收满
      env.regmodel.INT_STAT.write(status, 'h3F);
      fork
        send_frame(8'hEE, 0, 0);                        // 第 9 帧
        begin
          #(1400ns + i * 10ns);
          env.regmodel.RXDATA.read(status, rdata);      // 快收完时读走一个
        end
      join
      env.regmodel.STATUS.read(status, st);
      env.regmodel.INT_STAT.read(status, flag);
      `uvm_info("RXFULL", $sformatf("i=%0d: rx_level=%0d rx_ovf=%0b", i, st[20:16], flag[3]), UVM_LOW)
      if (i == 0  && flag[3] !== 0) `uvm_error("RXFULL", "too late")    // 空 5
      if (i == 29 && flag[3] !== 1) `uvm_error("RXFULL", "too early")   // 空 6
    end
    env.regmodel.CTRL.write(status, 'h200);             // 清空，关掉
  endtask

  virtual task main_seq();
    fork
      count_irq();
    join_none                                                // 空 4：在后台跑，不等它
    test_set_clr();
    test_clr_push();
    test_push_pop();
    test_tx_full();
    test_rx_full();
  endtask
endclass