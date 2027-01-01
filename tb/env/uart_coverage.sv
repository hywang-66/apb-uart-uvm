class uart_coverage extends uvm_subscriber #(uart_txn);
  `uvm_component_utils(uart_coverage)

  uart_cfg  cfg;              // env 交给它
  bit [7:0] data;
  int       parity;           // 0 无校验，1 偶，2 奇
  bit       stop2;
  int       div;

  covergroup cg(string nm);                 // 多一个参数：名字
    option.per_instance = 1;                // 收、发分开统计
    option.name = nm;                     // 空 1
    cp_data: coverpoint data {
      bins zero   = {8'h00};
      bins ff     = {8'hFF};
      bins others = {[8'h01:8'hFE]};       // 空 1
    }
    cp_parity: coverpoint parity { bins none = {0}; bins even = {1}; bins odd = {2}; }
    cp_stop2:  coverpoint stop2;
    cp_div:    coverpoint div { bins d[] = {[1:4]}; }     // d[]：每个值一个格子
    x_fmt:     cross cp_parity, cp_stop2, cp_div;              // 空 2：所有帧格式的组合
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cg = new(name);                             // covergroup 必须在 new 里创建
  endfunction

  // monitor 每送来一帧，就记录一次
  virtual function void write(uart_txn t);
    data   = t.data;
    parity = !cfg.parity_en ? 0 : (cfg.parity_odd ? 2 : 1);   // 空 3
    stop2  = cfg.stop2;
    div    = cfg.div;
    cg.sample();                                 // 空 4：记录一次
  endfunction

  virtual function void report_phase(uvm_phase phase);
    `uvm_info("COV", $sformatf("total=%0.1f%%, format=%0.1f%%",
              cg.get_inst_coverage(), cg.x_fmt.get_inst_coverage()), UVM_LOW)
  endfunction
endclass