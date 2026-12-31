class uart_driver extends uvm_driver #(uart_txn);
  // 宏、new、build_phase：和 uart_monitor 一样 get vif 和 cfg，不需要 ap
  `uvm_component_utils(uart_driver)
  virtual uart_if vif;
  uart_cfg        cfg;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  // build_phase：get vif（"uart_if"）、get cfg（"uart_cfg"），创建 ap
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(virtual uart_if)::get(this, "", "uart_if", vif))
      `uvm_fatal("NOVIF", "uart_if not found")
    if(!uvm_config_db #(uart_cfg)::get(this, "", "uart_cfg", cfg))
      `uvm_fatal("NOVIF", "uart_cfg not found")
  endfunction

  virtual task run_phase(uvm_phase phase);
    vif.drv_cb.rxd <= 'b1;           // 空闲时线上是几？
    wait (vif.PRESETn === 1);
    forever begin
      // get_next_item、drive、item_done，和 apb_driver 一样
      seq_item_port.get_next_item(req);
      drive(req);
      seq_item_port.item_done();
    end
  endtask

  task send_bit(logic v, int unsigned n);
    vif.drv_cb.rxd <= v;                // 放一个值
    repeat (n) @(vif.drv_cb);      // 保持一位的时间
  endtask

  task drive(uart_txn t);
    int unsigned n     = cfg.bit_clks();
    bit          pen   = cfg.parity_en;
    bit          stop2 = cfg.stop2;
    logic        par   = (^t.data) ^ cfg.parity_odd;  // 正确的校验位

    if (t.parity_err) par = ~par;       // 要发错的，就反过来

    @(vif.drv_cb);                      // 对齐到时钟沿
    send_bit('b0, n);                          // 起始位
    for (int i = 0; i < 8; i++)
      send_bit(t.data[i], n);                        // 数据，低位先发
    if (pen) send_bit(par, n);                    // 校验位
    send_bit(t.frame_err ? 'b0 : 'b1, n);   // 停止位，出错时是几？
    if (stop2 || t.frame_err) send_bit(1'b1, n);  // 第 2 个停止位，或让线回到 1
  endtask
endclass