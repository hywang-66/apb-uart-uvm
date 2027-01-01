class uart_rx_test extends base_test;
  `uvm_component_utils(uart_rx_test)

  function new(string name = "uart_rx_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // RX-8：满了，新字节被丢
  task test_overflow();
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    uart_seq       rx_seq = uart_seq::type_id::create("rx_seq");

    env.regmodel.CTRL.write(status, 'h2);                    // 只开 rx_en
    rx_seq.n = 10;
    rx_seq.start(env.uart_agt.sqr);
    check_status("RX-8 full", 'h80009);                         // 空 2
    env.regmodel.INT_STAT.read(status, rdata);
    if (rdata !== 'hA)                                      // 空 3：哪两位是 1？
      `uvm_error("RX8", $sformatf("INT_STAT=%0h", rdata))

    repeat (8) env.regmodel.RXDATA.read(status, rdata);
    check_status("RX-8 empty", 'h5);                        // 空 4
  endtask

  // RX-2
  task test_glitch();
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    uart_seq       rx_seq = uart_seq::type_id::create("rx_seq");

    env.regmodel.INT_STAT.write(status, 'h3F);         // 写 1 清零，清掉上一步留下的标志

    // ① 低 4 拍：毛刺，什么都不该发生
    low_pulse(4);
    #2us;                                              // 等超过一帧
    check_status("RX-2 glitch", st_val(0, 0));                 // 空 2
    env.regmodel.INT_STAT.read(status, rdata);
    if (rdata !== 'h0)                                // 空 3
      `uvm_error("RX2", $sformatf("INT_STAT=%0h", rdata))

    // 之后的正常字节能收对
    rx_seq.n = 1;
    rx_seq.start(env.uart_agt.sqr);
    env.regmodel.RXDATA.read(status, rdata);

    // ② 低 12 拍：超过半位，要当成起始位
    low_pulse(12);
    #2us;
    check_status("RX-2 start", st_val(1, 0));                  // 空 4：收到了 1 个
    env.regmodel.RXDATA.read(status, rdata);
    if (rdata !== 'hff)                                // 空 5：收到的字节是多少？
      `uvm_error("RX2", $sformatf("rdata=%0h", rdata))
  endtask

  // 用指定的位宽发一帧，带偶校验、1 个停止位
  task send_async(bit [7:0] data, realtime t_bit);
    virtual uart_if vif = env.uart_agt.drv.vif;
    vif.rxd = 1'b0;     #t_bit;                    // 起始位
    for (int i = 0; i < 8; i++) begin
      vif.rxd = data[i]; #t_bit;                   // 数据，低位先发
    end
    vif.rxd = ^data;     #t_bit;                    // 空 1：偶校验位
    vif.rxd = 'b1;     #t_bit;                    // 空 2：停止位
  endtask

  // RX-13
  task test_baud_error(realtime t_bit);
    uvm_status_e   status;
    uvm_reg_data_t rdata;

    env.cfg.parity_en  = 1;
    env.cfg.parity_odd = 0;
    env.regmodel.CTRL.write(status, 'h6);         // 空 3：rx_en=1，parity_en=1，其他是 0
    env.regmodel.INT_STAT.write(status, 'h3F);
    #3ns;                                          // 故意和时钟沿错开
    repeat (3) begin
      repeat (8) send_async($urandom, t_bit);      // 连续 8 帧，中间没有空闲
      repeat (8) env.regmodel.RXDATA.read(status, rdata);
    end
    check_status($sformatf("RX-13 %0t", t_bit), st_val(0, 0));   // 空 4
    env.regmodel.INT_STAT.read(status, rdata);
    if (rdata[5:4] !== 2'b00)                  // 第 4 位校验错，第 5 位停止位错
      `uvm_error("RX13", $sformatf("INT_STAT=%0h", rdata))
  endtask

  // 大分频，让接收端 cnt 的高位也动起来
  task test_big_div();
    uvm_status_e   status;
    uvm_reg_data_t rdata;

    env.regmodel.CTRL.write(status, 'h0);        // 先关掉，再改配置
    env.cfg.parity_en = 0;                       // 上一个测试打开过校验
    env.cfg.div       = 341;                    // 空 1：环境用的分频
    env.regmodel.BAUD.write(status, 341);        // DUT 用的分频
    env.regmodel.CTRL.write(status, 'h2);       // 空 2：只开接收，无校验

    send_frame('hA5, 0, 0);
    check_status("RX big div", st_val(1, 0)); // 空 3：接收 FIFO 里有几个？
    env.regmodel.RXDATA.read(status, rdata);
    if (rdata !== 'hA5)
      `uvm_error("BIGDIV", $sformatf("rdata=%0h", rdata))
  endtask


  virtual task main_seq();
    test_overflow();
    test_glitch();
    test_baud_error(157ns);
    test_baud_error(160ns);
    test_baud_error(163ns);
    test_big_div();
  endtask
endclass