class base_test extends uvm_test;
  `uvm_component_utils(base_test)

  uart_env env;
  apb_reset_seq seq;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = uart_env::type_id::create("env", this);
  endfunction

  virtual task main_seq();
    // 空的，由子类重写
  endtask
  
  task run_phase(uvm_phase phase);
    apb_reset_seq seq;
    phase.raise_objection(this);
    seq = apb_reset_seq::type_id::create("seq");
    seq.start(env.apb_agt.sqr);
    main_seq();
    phase.drop_objection(this);
  endtask


  // 读 STATUS，和应有的值比
  task check_status(string name, uvm_reg_data_t exp);
    uvm_status_e   status;
    uvm_reg_data_t st;
    env.regmodel.STATUS.read(status, st);
    if (st !== exp)
      `uvm_error("STATUS", $sformatf("%s: read=%0h exp=%0h", name, st, exp))
    else
      `uvm_info("STATUS", $sformatf("%s: read=%0h OK", name, st), UVM_LOW)
  endtask

  // 等发送全部完成
  task wait_tx_done();
    uvm_status_e   status;
    uvm_reg_data_t st;
    do begin
      #500ns;
      env.regmodel.STATUS.read(status, st);
    end while (st[4] || !st[0]);
  endtask

    // 按规格算 STATUS 应该是多少：rx、tx 是两个 FIFO 里的个数
  function uvm_reg_data_t st_val(int rx, int tx, bit busy = 0);
    st_val        = 0;
    st_val[20:16] = rx;
    st_val[12:8]  = tx;
    st_val[4]     = busy;
    st_val[3]     = (rx == 8);     // 接收满
    st_val[2]     = (rx == 0);     // 接收空
    st_val[1]     = (tx == 8);     // 发送满
    st_val[0]     = (tx == 0);     // 发送空
  endfunction

  // 把 rxd 拉低 n 拍，再回到 1
  task low_pulse(int n);
    virtual uart_if vif = env.uart_agt.drv.vif;
    @(vif.drv_cb);
    vif.drv_cb.rxd <= 1'b0;
    repeat (n) @(vif.drv_cb);
    vif.drv_cb.rxd <= 1'b1;
  endtask
  // 发一帧
  task send_frame(bit [7:0] data, bit pe, bit fe);
    uart_frame_seq s = uart_frame_seq::type_id::create("s");
    s.data       = data;
    s.parity_err = pe;
    s.frame_err  = fe;
    s.start(env.uart_agt.sqr);                                     // 空 3
  endtask

  // 看 irq 引脚
  task check_irq(string name, bit exp);
    #1ns;
    if (env.apb_agt.mon.vif.irq !== exp)
      `uvm_error("IRQ", $sformatf("%s: irq=%0b exp=%0b", name, env.apb_agt.mon.vif.irq, exp))
    else
      `uvm_info("IRQ", $sformatf("%s: irq=%0b OK", name, exp), UVM_LOW)
  endtask

  // 在两个时钟沿中间复位
  task reset_on();
    virtual apb_if vif = env.apb_agt.mon.vif;
    @(posedge vif.PCLK);
    #3ns;
    vif.rst_req = 1;
  endtask

  // 松开复位，环境里的记录也恢复成复位值
  task reset_off();
    virtual apb_if vif = env.apb_agt.mon.vif;
    #50ns;
    env.scb.reset();
    env.regmodel.reset();
    env.cfg.div = 1;  env.cfg.parity_en = 0;  env.cfg.parity_odd = 0;  env.cfg.stop2 = 0;
    @(negedge vif.PCLK);
    vif.rst_req = 0;
    @(posedge vif.PCLK);
  endtask

  task check_txd(string name, bit exp);
    #1ns;
    if (env.uart_agt.mon.vif.txd !== exp)
      `uvm_error("TXD", $sformatf("%s: txd=%0b exp=%0b", name, env.uart_agt.mon.vif.txd, exp))
    else
      `uvm_info("TXD", $sformatf("%s: txd=%0b OK", name, exp), UVM_LOW)
  endtask

  // 读 INT_STAT，和应有的值比
  task check_int(string name, uvm_reg_data_t exp);
    uvm_status_e   status;
    uvm_reg_data_t rdata;
    env.regmodel.INT_STAT.read(status, rdata);
    if (rdata !== exp)
      `uvm_error("INT", $sformatf("%s: INT_STAT=%0h exp=%0h", name, rdata, exp))
    else
      `uvm_info("INT", $sformatf("%s: INT_STAT=%0h OK", name, rdata), UVM_LOW)
  endtask
  
endclass