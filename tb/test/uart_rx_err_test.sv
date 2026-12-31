class uart_rx_err_test extends base_test;
  `uvm_component_utils(uart_rx_err_test)

  function new(string name = "uart_rx_err_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // RX-5：发一帧，查 INT_STAT 和 RXDATA
  task check_err(bit [7:0] data, bit pe, bit fe);
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    env.regmodel.INT_STAT.write(status, 'h3F);         // 先清掉旧标志
    send_frame(data, pe, fe);

    env.regmodel.INT_STAT.read(status, rdata);
    if (rdata !== {fe, pe, 4'b0010})                   // 空 4：第 3～0 位，哪一位是 1？
      `uvm_error("RX5", $sformatf("pe=%0b fe=%0b INT_STAT=%0h", pe, fe, rdata))

    env.regmodel.RXDATA.read(status, rdata);
    if (rdata !== {fe, pe, data})                  // 空 5：RXDATA 第 9 位、第 8 位
      `uvm_error("RX5", $sformatf("pe=%0b fe=%0b RXDATA=%0h", pe, fe, rdata))
    else
      `uvm_info("RX5", $sformatf("pe=%0b fe=%0b RXDATA=%0h OK", pe, fe, rdata), UVM_LOW)
  endtask

  // RX-12：rxd 拉低 3 帧的时间
  task test_break();
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    env.cfg.parity_en = 0;
    env.regmodel.CTRL.write(status, 'h2);              // 只开 rx_en，无校验

    fork
      low_pulse(480);                                  // 480 拍 = 4800ns = 3 帧
      begin
        #4us;                                          // 还在拉低的时候查
        check_status("RX-12 low", st_val(1, 0));               // 空 1：收到了几个？
      end
    join
    #500ns;                                            // 线回到 1，等一会
    send_frame(8'h53, 0, 0);                           // 再发一个正常的
    check_status("RX-12 end", st_val(2, 0));                   // 空 2

    env.regmodel.RXDATA.read(status, rdata);
    if (rdata !== 'h200)                                // 空 3：数据 00，停止位错 = 1
      `uvm_error("RX12", $sformatf("rdata=%0h", rdata))
    env.regmodel.RXDATA.read(status, rdata);
    if (rdata !== 'h53)
      `uvm_error("RX12", $sformatf("rdata=%0h", rdata))
  endtask

  // RX-9：FIFO 满了，再来错误的帧
  task check_drop(bit pe, bit fe);
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    env.regmodel.INT_STAT.write(status, 'h3F);
    send_frame(8'hEE, pe, fe);
    env.regmodel.INT_STAT.read(status, rdata);
    if (rdata !== 'h8)                                // 空 4：只有 rx_ovf 是 1
      `uvm_error("RX9", $sformatf("pe=%0b fe=%0b INT_STAT=%0h", pe, fe, rdata))
    check_status("RX-9", st_val(8, 0));                        // 空 5：FIFO 里还是几个？
  endtask

  task test_full_err();
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    env.cfg.parity_en = 1;
    env.regmodel.CTRL.write(status, 'h6);
    for (int i = 0; i < 8; i++) send_frame('h10 + i, 0, 0);   // 先装满
    check_drop(1, 0);                                  // 校验错的帧
    check_drop(0, 1);                                  // 停止位错的帧
    repeat (8) env.regmodel.RXDATA.read(status, rdata);
    check_status("RX-9 empty", st_val(0, 0));
  endtask

  virtual task main_seq();
    uvm_status_e status;
    env.cfg.parity_en = 1;
    env.regmodel.CTRL.write(status, 'h6);              // rx_en、parity_en
    check_err(8'h53, 0, 0);                            // 全对
    check_err(8'hA6, 1, 0);                            // 校验错
    check_err(8'h3C, 0, 1);                            // 停止位错
    check_err(8'h81, 1, 1);                            // 两个都错
    test_break();
    test_full_err();
  endtask
endclass