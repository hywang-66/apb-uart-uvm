class uart_loopback_test extends base_test;
  `uvm_component_utils(uart_loopback_test)

  function new(string name = "uart_loopback_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // LB-1、LB-2
  task test_basic();
    uvm_status_e   status;
    uvm_reg_data_t rdata;

    env.regmodel.CTRL.write(status, 'h0);
    env.regmodel.CTRL.write(status, 'h23);            // 空 4：loopback、rx_en、tx_en 都是 1
    fork
      begin                                           // 环回发 4 个字节
        for (int i = 0; i < 4; i++)
          env.regmodel.TXDATA.write(status, 'hA0 + i);
        wait_tx_done();
      end
      send_frame(8'h3C, 0, 0);                        // 同时在 rxd 引脚上捣乱
    join
    check_status("LB-1", st_val(4, 0));                       // 空 5：接收 FIFO 里几个？
    repeat (4) env.regmodel.RXDATA.read(status, rdata);
    check_status("LB-1 end", st_val(0, 0));
    env.regmodel.CTRL.write(status, 'h20);     // 先关收发，loopback 还是 1
    env.regmodel.CTRL.write(status, 'h0);      // 再关 loopback
  endtask

  // LB-3：只开一边
  task test_one_side();
    uvm_status_e status;
    // 只开 tx_en：发完了，但没人收
    env.regmodel.CTRL.write(status, 'h21);
    env.regmodel.TXDATA.write(status, 'h5A);
    wait_tx_done();
    check_status("LB-3 tx only", st_val(0, 0));              // 空 1
    env.regmodel.CTRL.write(status, 'h20);
    // 只开 rx_en：没人发
    env.regmodel.CTRL.write(status, 'h22);
    env.regmodel.TXDATA.write(status, 'h5A);
    #2us;
    check_status("LB-3 rx only", st_val(0, 1));              // 空 2：字节在哪里？
    env.regmodel.CTRL.write(status, 'h120);          // 关收发，清掉发送 FIFO
    env.regmodel.CTRL.write(status, 'h0);
  endtask

  // LB-3：随机帧格式
  task test_rand_fmt();
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    bit [2:0]      fmt;                              // {stop2, parity_odd, parity_en}
    repeat (10) begin
      fmt = $urandom;
      env.regmodel.BAUD.write(status, $urandom_range(1, 4));
      env.regmodel.CTRL.write(status, {1'b1, fmt, 2'b11});   // 空 3：loopback 在最左，rx_en、tx_en 在最右
      repeat (4) env.regmodel.TXDATA.write(status, $urandom_range(0, 255));
      wait_tx_done();
      check_status("LB-3 rand", st_val(4, 0));
      repeat (4) env.regmodel.RXDATA.read(status, rdata);
      env.regmodel.CTRL.write(status, 'h20);
      env.regmodel.CTRL.write(status, 'h0);
    end
    env.regmodel.BAUD.write(status, 'h1);
  endtask

  virtual task main_seq();
    test_basic();
    test_one_side();
    test_rand_fmt();
  endtask
endclass