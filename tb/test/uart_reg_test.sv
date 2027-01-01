class uart_reg_test extends base_test;
  `uvm_component_utils(uart_reg_test)

  function new(string name = "uart_reg_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // 写一个值，读回来，和应有的值比
  task check_reg(uvm_reg rg, uvm_reg_data_t wdata, uvm_reg_data_t exp);
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    rg.write(status, wdata);
    rg.read(status, rdata);                                  // 空 1：读回来，放进 rdata
    if (rdata !== exp)                              // 空 2：什么情况下报错？
      `uvm_error("REG", $sformatf("%s: write=%0h read=%0h exp=%0h", rg.get_name(), wdata, rdata, exp))
    else
      `uvm_info("REG", $sformatf("%s: write=%0h read=%0h OK", rg.get_name(), wdata, rdata), UVM_LOW)
  endtask

  // REG-1：保留位读回 0
  task test_reserved();
    check_reg(env.regmodel.CTRL,   'hFFFF_FFDF, 'h0000_001F);   // 空 3
    check_reg(env.regmodel.CTRL,   'h0,         'h0);
    check_reg(env.regmodel.CTRL,   'h20,        'h20);   // loopback 单独测
    check_reg(env.regmodel.CTRL,   'h0,         'h0);
    check_reg(env.regmodel.BAUD,   'hFFFF_FFFF, 'h0000_FFFF);   // 空 4
    check_reg(env.regmodel.BAUD,   'h1,         'h1);    // 恢复
    check_reg(env.regmodel.INT_EN, 'hFFFF_FFFF, 'h0000_003F);   // 空 5
    check_reg(env.regmodel.INT_EN, 'h0,         'h0);    // 恢复
  endtask

    // 访问一个错误地址
  task check_bad(bit write, logic [7:0] addr);
    apb_single_seq s = apb_single_seq::type_id::create("s");
    s.write = write;
    s.addr  = addr;
    s.wdata = 'hFFFF_FFFF;
    s.start(env.apb_agt.sqr);                                   // 空 2
    if (s.slverr !== 'b1)                           // 空 3
      `uvm_error("BAD_ADDR", $sformatf("addr=%0h write=%0b slverr=%0b", addr, write, s.slverr))
    if (!write && s.rdata !== 'h0)                  // 空 4
      `uvm_error("BAD_ADDR", $sformatf("addr=%0h rdata=%0h", addr, s.rdata))
  endtask

  // APB-6
  task test_bad_addr();
    uvm_status_e   status;
    uvm_reg_data_t st;
    logic [7:0] bad[$] = '{8'h1C, 8'h20, 8'hFC, 8'h01, 8'h06, 8'h0D, 8'h11};
    foreach (bad[i]) begin
      check_bad(1, bad[i]);
      check_bad(0, bad[i]);
    end
    // 确认什么都没有被改
    env.regmodel.STATUS.read(status, st);
    if (st !== 'h05)                                 // 空 5：两个 FIFO 都空时是多少？
      `uvm_error("BAD_ADDR", $sformatf("STATUS=%0h", st))
    env.regmodel.CTRL.mirror(status, UVM_CHECK);
    env.regmodel.BAUD.mirror(status, UVM_CHECK);
    env.regmodel.INT_EN.mirror(status, UVM_CHECK);
    `uvm_info("BAD_ADDR", "test_bad_addr done", UVM_LOW)
  endtask


  // APB-8：不算错误，读回 0
  task check_no_effect(bit write, logic [7:0] addr);
    apb_single_seq s = apb_single_seq::type_id::create("s");
    s.write = write;
    s.addr  = addr;
    s.wdata = 'hFFFF_FFFF;
    s.start(env.apb_agt.sqr);
    if (s.slverr !== 'b0)                             // 空 1：和 check_bad 一样吗？
      `uvm_error("APB8", $sformatf("addr=%0h slverr=%0b", addr, s.slverr))
    if (!write && s.rdata !== 'h0)
      `uvm_error("APB8", $sformatf("addr=%0h rdata=%0h", addr, s.rdata))
  endtask

  task test_fifo_access();
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    uart_seq       rx_seq = uart_seq::type_id::create("rx_seq");

    env.regmodel.CTRL.write(status, 'h02);             // 只开 rx_en，不开 tx_en
    env.regmodel.TXDATA.write(status, 'h11);
    env.regmodel.TXDATA.write(status, 'h22);
    env.regmodel.TXDATA.write(status, 'h33);
    rx_seq.start(env.uart_agt.sqr);                    // rxd 上发 4 帧
    check_status("APB-1", 'h40300);                       // 空 2

    check_no_effect(1, 8'h08);                         // 写 STATUS
    check_no_effect(1, 8'h10);                         // 写 RXDATA
    check_no_effect(0, 8'h0C);                         // 读 TXDATA
    check_status("APB-8", 'h40300);                       // 空 3

    env.regmodel.RXDATA.read(status, rdata);
    check_status("APB-3", 'h30300);                       // 空 4
  endtask

  task test_clear();
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    uart_seq       rx_seq = uart_seq::type_id::create("rx_seq");

    // REG-2：同一次写里，第 0～4 位都写 1，两个清除位也写 1
    check_reg(env.regmodel.CTRL, 'h31F, 'h1F);      // 空 3
    #5us;                                          // 等一会，看有没有字节被发出来
    check_status("REG-2", 'h05);                   // 空 4：两个 FIFO 都空了

    // REG-5：空的时候读，读回 0，FIFO 不变
    env.regmodel.RXDATA.read(status, rdata);
    if (rdata !== 'h0) `uvm_error("REG5", $sformatf("rdata=%0h", rdata))
    check_status("REG-5", 'h05);                   // 空 5

    // 之后还能正常收
    env.regmodel.CTRL.write(status, 'h02);
    rx_seq.start(env.uart_agt.sqr);
    repeat (4) env.regmodel.RXDATA.read(status, rdata);   // 空 6：发了几帧就读几次
    check_status("REG-5 after", 'h5);
  endtask

  // APB-5：背靠背访问
  task test_b2b();
    uvm_status_e status;
    apb_b2b_seq  s = apb_b2b_seq::type_id::create("s");
    s.add(1, 8'h00, 'h0);                                  // 第 0 笔：先关着
    for (int i = 0; i < 8; i++) 
      s.add(1, 8'h0C, 'h30 + i); // 第 1～8 笔：写写
    s.add(0, 8'h08);                                       // 第 9 笔：写读，STATUS
    s.add(0, 8'h04);                                       // 第 10 笔：读读，BAUD
    s.add(1, 8'h18, 'h15);                                 // 第 11 笔：读写，INT_EN
    s.add(0, 8'h18);                                       // 第 12 笔
    s.add(1, 8'h00, 'h1);                                  // 第 13 笔：打开发送
    s.start(env.apb_agt.sqr);

    if (s.rdata[9]  !== st_val(0, 8)) `uvm_error("APB5", $sformatf("STATUS=%0h", s.rdata[9]))   // 空 3：用 st_val
    if (s.rdata[10] !== 'h1)  `uvm_error("APB5", $sformatf("BAUD=%0h", s.rdata[10]))
    if (s.rdata[12] !== 'h15) `uvm_error("APB5", $sformatf("INT_EN=%0h", s.rdata[12]))  // 空 4
    wait_tx_done();
    env.regmodel.INT_EN.write(status, 'h0);
  endtask
  
  virtual task main_seq();
    test_reserved();
    test_bad_addr();
    test_fifo_access();
    test_clear();
    test_b2b();
  endtask


endclass