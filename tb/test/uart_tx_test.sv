class uart_tx_test extends base_test;
  `uvm_component_utils(uart_tx_test)

  function new(string name = "uart_tx_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // TX-1、2、5
  task test_overflow();
    uvm_status_e   status;
    uvm_reg_data_t rdata;

    env.regmodel.CTRL.write(status, 'h0);                 // tx_en=0
    for (int i = 0; i < 10; i++)
      env.regmodel.TXDATA.write(status, 'h10 + i);
    check_status("TX-2", 'h0806);                           // 空 2
    env.regmodel.INT_STAT.read(status, rdata);
    if (rdata !== 'h04)                                   // 空 3：只有 tx_ovf 是 1
      `uvm_error("TX2", $sformatf("INT_STAT=%0h", rdata))

    #5us;                                                 // TX-5：没打开，就不该发
    check_status("TX-5", 'h0806);                           // 空 4

    env.regmodel.CTRL.write(status, 'h1);                 // 打开 tx_en
    wait_tx_done();
    check_status("TX done", 'h5);
  endtask

    // FRM-4、REG-3：发一个 0x55，量每一位的长度
  task check_bit_time(int unsigned div);
    uvm_status_e    status;
    uvm_reg_data_t  rdata;
    virtual uart_if vif = env.uart_agt.mon.vif;     // 借用 monitor 的 vif
    realtime        t0, exp;

    exp = (div == 0 ? 1 : div) * 16 * 10ns;                              // 空 1：一位几个 PCLK？div=0 时按 1 算
    env.cfg.div = div;
    env.regmodel.CTRL.write(status, 'h0);
    env.regmodel.BAUD.write(status, div);
    env.regmodel.BAUD.read(status, rdata);
    if (rdata !== div)
      `uvm_error("REG3", $sformatf("BAUD read=%0h exp=%0h", rdata, div))
    env.regmodel.TXDATA.write(status, 'h55);

    fork
      env.regmodel.CTRL.write(status, 'h1);         // 打开 tx_en，开始发
      begin
        @(negedge vif.txd);                         // 起始位开始
        t0 = $realtime;
        repeat (9) begin
          @(vif.txd);                               // 等下一次变化
          if ($realtime - t0 != exp)
            `uvm_error("BIT_TIME", $sformatf("div=%0d: %0t exp=%0t", div, $realtime - t0, exp))
          t0 = $realtime;
        end
      end
    join
    wait_tx_done();
    `uvm_info("BIT_TIME", $sformatf("div=%0d done", div), UVM_LOW)
  endtask

  // TX-4：连续发 4 个字节，量相邻两个起始位的距离
  task check_no_gap();
    uvm_status_e    status;
    virtual uart_if vif = env.uart_agt.mon.vif;
    realtime        t0;

    env.cfg.div = 1;
    env.regmodel.CTRL.write(status, 'h0);
    env.regmodel.BAUD.write(status, 'h1);
    repeat (4) env.regmodel.TXDATA.write(status, 'hFF);
    fork
      env.regmodel.CTRL.write(status, 'h1);
      begin
        @(negedge vif.txd);
        t0 = $realtime;
        repeat (3) begin                         // 空 2：4 帧之间有几个间隔？
          @(negedge vif.txd);
          if ($realtime - t0 != 1600)               // 空 3：一帧多长？无校验、1 停止位、div=1
            `uvm_error("TX4", $sformatf("gap: %0t", $realtime - t0))
          t0 = $realtime;
        end
      end
    join
    wait_tx_done();
    `uvm_info("TX4", "check_no_gap done", UVM_LOW)
  endtask


  virtual task main_seq();
    test_overflow();
    for (int d = 0; d <= 4; d++) check_bit_time(d);
    check_bit_time(341);     // 大分频，让 cnt 的高位也动起来
    check_no_gap();
  endtask
endclass