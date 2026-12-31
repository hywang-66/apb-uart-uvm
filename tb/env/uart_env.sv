class uart_env extends uvm_env;
  `uvm_component_utils(uart_env)
  apb_agent                       apb_agt;
  uart_agent                      uart_agt;
  uart_scoreboard                 scb;
  // 声明
  uart_reg_block                  regmodel;
  apb_adapter                     adapter;
  uvm_reg_predictor #(apb_txn)    predictor;     // monitor 发出来的是什么类型？
  uart_cfg                        cfg;

  uart_coverage                   tx_cov, rx_cov;  
  uart_vsqr                       vsqr;

  // new
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    apb_agt = apb_agent::type_id::create("apb_agt", this);
    // build_phase 里，加在 apb_agt 后面
    regmodel  = uart_reg_block::type_id::create("regmodel");
    regmodel.build();                             // object 要自己叫 build
    regmodel.reset();                             // 模型的记录设成复位值
    adapter   = apb_adapter::type_id::create("adapter");
    predictor = uvm_reg_predictor#(apb_txn)::type_id::create("predictor", this);

    cfg = uart_cfg::type_id::create("cfg");
    uvm_config_db #(uart_cfg)::set(this, "uart_agt*", "uart_cfg", cfg);   // 交给 monitor
    uart_agt = uart_agent::type_id::create("uart_agt", this);

    scb = uart_scoreboard::type_id::create("scb", this);

    tx_cov = uart_coverage::type_id::create("tx_cov", this);      // build_phase
    rx_cov = uart_coverage::type_id::create("rx_cov", this);

    vsqr = uart_vsqr::type_id::create("vsqr", this);
  endfunction

  // 新加 connect_phase
  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    regmodel.default_map.set_sequencer(apb_agt.sqr, adapter);  // 从哪发，用谁翻译
    regmodel.default_map.set_auto_predict(0);                  // 不自己猜，只听 predictor 的
    predictor.map     = regmodel.default_map;                  // 按哪张地址表查
    predictor.adapter = adapter;                               // 用谁翻译
    apb_agt.mon.ap.connect(predictor.bus_in);                            // predictor 的入口叫 bus_in
  
    apb_agt.mon.ap.connect(scb.apb_imp);
    uart_agt.mon.ap.connect(scb.tx_imp);
    uart_agt.rx_mon.ap.connect(scb.rx_imp);

    tx_cov.cfg = cfg;                                             // connect_phase
    rx_cov.cfg = cfg;
    uart_agt.mon.ap.connect(tx_cov.analysis_export);
    uart_agt.rx_mon.ap.connect(rx_cov.analysis_export);

    vsqr.uart_sqr = uart_agt.sqr;
    vsqr.regmodel = regmodel;
    vsqr.cfg      = cfg;

    scb.tx_mon = uart_agt.mon;
  
  endfunction

endclass