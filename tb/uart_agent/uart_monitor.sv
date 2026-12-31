class uart_monitor extends uvm_monitor;
  // 宏、new
  `uvm_component_utils(uart_monitor)
  virtual uart_if vif;
  uart_cfg        cfg;
  uvm_analysis_port #(uart_txn) ap;

  bit is_rx = 0;            // 0 看 txd，1 看 rxd
  bit busy  = 0;            // 1 表示正在发（收）一帧

  function new(string name, uvm_component parent);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  // build_phase：get vif（"uart_if"）、get cfg（"uart_cfg"），创建 ap
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(virtual uart_if)::get(this, "", "uart_if", vif))
      `uvm_fatal("NOVIF", "uart_if not found")
    if(!uvm_config_db #(uart_cfg)::get(this, "", "uart_cfg", cfg))
      `uvm_fatal("NOVIF", "uart_cfg not found")
  endfunction

  virtual task run_phase(uvm_phase phase);     // 补这一行
    forever begin
      wait (vif.PRESETn === 1);
      busy = 0;
      fork
        forever collect();
        @(negedge vif.PRESETn);
      join_any
      disable fork;
    end
  endtask                                       // 补这一行

  task collect();
    uart_txn     t;
    int unsigned n;
    bit          pen, podd, stop2;

    // 1. 等起始位
    do @(vif.mon_cb); while (line() !== 1'b0);
    busy = 1;

    // 2. 把配置抄一份，这一帧一直用它
    n = cfg.bit_clks();  pen = cfg.parity_en;
    podd = cfg.parity_odd;  stop2 = cfg.stop2;
    t = uart_txn::type_id::create("t");

    // 3. 走到起始位中间
    repeat (n / 2) @(vif.mon_cb);
    if (line() !== 0) begin busy = 0; return; end

    // 4. 8 个数据位，低位先来
    for (int i = 0; i < 8; i++) begin
      repeat (n) @(vif.mon_cb);
      t.data[i] = line();
    end

    // 5. 校验位，没有就是 0
    t.parity_err = 0;
    if (pen) begin
      repeat (n) @(vif.mon_cb);
      t.parity_err = ((^t.data) ^ line()) !== podd;
    end

    // 6. 停止位，应该是 1
    repeat (n) @(vif.mon_cb);
    t.frame_err = (line() !== 1'b1);
    if (stop2 && !is_rx) begin               // 改：第 2 个停止位只有 txd 才查
      repeat (n) @(vif.mon_cb);
      if (line() !== 1'b1) t.frame_err = 1;
    end

    `uvm_info("UART_MON", t.convert2string(), UVM_MEDIUM)
    busy = 0;
    ap.write(t);
    while (line() !== 1'b1) @(vif.mon_cb);   // 新加：等线回到 1，再找下一帧

  endtask

  function logic line();    // 返回现在要看的那根线的值
    return is_rx ? vif.mon_cb.rxd : vif.mon_cb.txd;
  endfunction


endclass