//0x04
class baud_reg extends uvm_reg;
  `uvm_object_utils(baud_reg)
  rand uvm_reg_field div;

  function new(string name = "baud_reg");
    super.new(name, 32, UVM_NO_COVERAGE);     // 寄存器一共几位
  endfunction

  virtual function void build();
    div = uvm_reg_field::type_id::create("div");
    //            父亲  位宽  起始位 访问  volatile 复位值 有复位 可随机 单独访问
    div.configure(this, 16, 0,  "RW", 0,       16'h1,  1,     1,     0);
  endfunction
endclass

//0x00
class ctrl_reg extends uvm_reg;
  `uvm_object_utils(ctrl_reg)
  rand uvm_reg_field tx_en;
  // 再声明 7 个：rx_en parity_en parity_odd stop2 loopback tx_clr rx_clr
  rand uvm_reg_field rx_en;
  rand uvm_reg_field parity_en;
  rand uvm_reg_field parity_odd;
  rand uvm_reg_field stop2;
  rand uvm_reg_field loopback;
  rand uvm_reg_field tx_clr;
  rand uvm_reg_field rx_clr;

  // new：和 baud_reg 一样，改名字
  function new(string name = "ctrl_reg");
    super.new(name, 32, UVM_NO_COVERAGE);     // 寄存器一共几位
  endfunction

  virtual function void build();
    tx_en = uvm_reg_field::type_id::create("tx_en");
    rx_en = uvm_reg_field::type_id::create("rx_en");
    parity_en = uvm_reg_field::type_id::create("parity_en");
    parity_odd = uvm_reg_field::type_id::create("parity_odd");
    stop2 = uvm_reg_field::type_id::create("stop2");
    loopback = uvm_reg_field::type_id::create("loopback");
    tx_clr = uvm_reg_field::type_id::create("tx_clr");
    rx_clr = uvm_reg_field::type_id::create("rx_clr");
    //              父亲  位宽 起始位 访问  volatile 复位值 有复位 可随机 单独访问
    tx_en.configure(this, 1,   0,    "RW", 0,       1'b0,  1,     1,     0);
    // 其余 7 个，每个都是 create + configure
    rx_en.configure(this, 1,   1,    "RW", 0,       1'b0,  1,     1,     0);
    parity_en.configure(this, 1,   2,    "RW", 0,       1'b0,  1,     1,     0);
    parity_odd.configure(this, 1,   3,    "RW", 0,       1'b0,  1,     1,     0);
    stop2.configure(this, 1,   4,    "RW", 0,       1'b0,  1,     1,     0);
    loopback.configure(this, 1,   5,    "RW", 0,       1'b0,  1,     1,     0);
    tx_clr.configure(this, 1,   8,    "WO", 0,       1'b0,  1,     1,     0);
    rx_clr.configure(this, 1,   9,    "WO", 0,       1'b0,  1,     1,     0);
  endfunction
endclass

//0x08
class status_reg extends uvm_reg;
  `uvm_object_utils(status_reg)
  rand uvm_reg_field tx_empty;
  rand uvm_reg_field tx_full;
  rand uvm_reg_field rx_empty;
  rand uvm_reg_field rx_full;
  rand uvm_reg_field tx_busy;
  rand uvm_reg_field tx_level;
  rand uvm_reg_field rx_level;

  function new(string name = "status_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction

  virtual function void build();
    tx_empty = uvm_reg_field::type_id::create("tx_empty");
    tx_full = uvm_reg_field::type_id::create("tx_full");
    rx_empty = uvm_reg_field::type_id::create("rx_empty");
    rx_full = uvm_reg_field::type_id::create("rx_full");
    tx_busy = uvm_reg_field::type_id::create("tx_busy");
    tx_level = uvm_reg_field::type_id::create("tx_level");
    rx_level = uvm_reg_field::type_id::create("rx_level");
    //              父亲  位宽 起始位 访问  volatile 复位值 有复位 可随机 单独访问
    tx_empty.configure(this, 1,   0,    "RO", 1,       1'b1,  1,     1,     0);
    tx_full.configure(this, 1,   1,    "RO", 1,       1'b0,  1,     1,     0);
    rx_empty.configure(this, 1,   2,    "RO", 1,       1'b1,  1,     1,     0);
    rx_full.configure(this, 1,   3,    "RO", 1,       1'b0,  1,     1,     0);
    tx_busy.configure(this, 1,   4,    "RO", 1,       1'b0,  1,     1,     0);
    tx_level.configure(this, 5,   8,    "RO", 1,       1'b0,  1,     1,     0);
    rx_level.configure(this, 5,   16,    "RO", 1,       1'b0,  1,     1,     0);
  endfunction
endclass

//0x0C
class txdata_reg extends uvm_reg;
  `uvm_object_utils(txdata_reg)
  rand uvm_reg_field data;

  function new(string name = "txdata_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction

  virtual function void build();
    data = uvm_reg_field::type_id::create("data");
    //              父亲  位宽 起始位 访问  volatile 复位值 有复位 可随机 单独访问
    data.configure(this, 8,   0,    "WO", 0,       1'b0,  1,     1,     0);
  endfunction
endclass

//0x10
class rxdata_reg extends uvm_reg;
  `uvm_object_utils(rxdata_reg)
  rand uvm_reg_field data;
  rand uvm_reg_field parity_err;
  rand uvm_reg_field frame_err;

  function new(string name = "rxdata_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction

  virtual function void build();
    data = uvm_reg_field::type_id::create("data");
    parity_err = uvm_reg_field::type_id::create("parity_err");
    frame_err = uvm_reg_field::type_id::create("frame_err");
    //              父亲  位宽 起始位 访问  volatile 复位值 有复位 可随机 单独访问
    data.configure(this, 8,   0,    "RO", 1,       1'b0,  1,     1,     0);
    parity_err.configure(this, 1,   8,    "RO", 1,       1'b0,  1,     1,     0);
    frame_err.configure(this, 1,   9,    "RO", 1,       1'b0,  1,     1,     0);
  endfunction
endclass

//0x14
class int_stat_reg extends uvm_reg;
  `uvm_object_utils(int_stat_reg)
  rand uvm_reg_field tx_empty;
  rand uvm_reg_field rx_avail;
  rand uvm_reg_field tx_ovf;
  rand uvm_reg_field rx_ovf;
  rand uvm_reg_field parity_err;
  rand uvm_reg_field frame_err;

  function new(string name = "int_stat_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction

  virtual function void build();
    tx_empty = uvm_reg_field::type_id::create("tx_empty");
    rx_avail = uvm_reg_field::type_id::create("rx_avail");
    tx_ovf = uvm_reg_field::type_id::create("tx_ovf");
    rx_ovf = uvm_reg_field::type_id::create("rx_ovf");
    parity_err = uvm_reg_field::type_id::create("parity_err");
    frame_err = uvm_reg_field::type_id::create("frame_err");
    //              父亲  位宽 起始位 访问  volatile 复位值 有复位 可随机 单独访问
    tx_empty.configure(this, 1,   0,    "W1C", 1,       1'b0,  1,     1,     0);
    rx_avail.configure(this, 1,   1,    "W1C", 1,       1'b0,  1,     1,     0);
    tx_ovf.configure(this, 1,   2,    "W1C", 1,       1'b0,  1,     1,     0);
    rx_ovf.configure(this, 1,   3,    "W1C", 1,       1'b0,  1,     1,     0);
    parity_err.configure(this, 1,   4,    "W1C", 1,       1'b0,  1,     1,     0);
    frame_err.configure(this, 1,   5,    "W1C", 1,       1'b0,  1,     1,     0);
  endfunction
endclass

//0x18
class int_en_reg extends uvm_reg;
  `uvm_object_utils(int_en_reg)
  rand uvm_reg_field tx_empty;
  rand uvm_reg_field rx_avail;
  rand uvm_reg_field tx_ovf;
  rand uvm_reg_field rx_ovf;
  rand uvm_reg_field parity_err;
  rand uvm_reg_field frame_err;

  function new(string name = "int_en_reg");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction

  virtual function void build();
    tx_empty = uvm_reg_field::type_id::create("tx_empty");
    rx_avail = uvm_reg_field::type_id::create("rx_avail");
    tx_ovf = uvm_reg_field::type_id::create("tx_ovf");
    rx_ovf = uvm_reg_field::type_id::create("rx_ovf");
    parity_err = uvm_reg_field::type_id::create("parity_err");
    frame_err = uvm_reg_field::type_id::create("frame_err");
    //              父亲  位宽 起始位 访问  volatile 复位值 有复位 可随机 单独访问
    tx_empty.configure(this, 1,   0,    "RW", 0,       1'b0,  1,     1,     0);
    rx_avail.configure(this, 1,   1,    "RW", 0,       1'b0,  1,     1,     0);
    tx_ovf.configure(this, 1,   2,    "RW", 0,       1'b0,  1,     1,     0);
    rx_ovf.configure(this, 1,   3,    "RW", 0,       1'b0,  1,     1,     0);
    parity_err.configure(this, 1,   4,    "RW", 0,       1'b0,  1,     1,     0);
    frame_err.configure(this, 1,   5,    "RW", 0,       1'b0,  1,     1,     0);
  endfunction
endclass


