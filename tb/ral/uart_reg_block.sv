class uart_reg_block extends uvm_reg_block;
  `uvm_object_utils(uart_reg_block)
  rand baud_reg BAUD;
  rand ctrl_reg CTRL;
  rand status_reg STATUS;
  rand txdata_reg TXDATA;
  rand rxdata_reg RXDATA;
  rand int_stat_reg INT_STAT;
  rand int_en_reg INT_EN;

  function new(string name = "uart_reg_block");
    super.new(name, UVM_NO_COVERAGE);
  endfunction

  virtual function void build();
    BAUD = baud_reg::type_id::create("BAUD");
    CTRL = ctrl_reg::type_id::create("CTRL");
    STATUS = status_reg::type_id::create("STATUS");
    TXDATA = txdata_reg::type_id::create("TXDATA");
    RXDATA = rxdata_reg::type_id::create("RXDATA");
    INT_STAT = int_stat_reg::type_id::create("INT_STAT");
    INT_EN = int_en_reg::type_id::create("INT_EN");
    BAUD.configure(this); BAUD.build();
    CTRL.configure(this); CTRL.build();
    STATUS.configure(this); STATUS.build();
    TXDATA.configure(this); TXDATA.build();
    RXDATA.configure(this); RXDATA.build();
    INT_STAT.configure(this); INT_STAT.build();
    INT_EN.configure(this); INT_EN.build();
    
    //                       名字  基地址 总线几个字节宽 字节序
    default_map = create_map("map", 0,   4,          UVM_LITTLE_ENDIAN);
    default_map.add_reg(CTRL, 'h00, "RW");  
    default_map.add_reg(BAUD, 'h04, "RW");  
    default_map.add_reg(STATUS, 'h08, "RO");  
    default_map.add_reg(TXDATA, 'h0C, "WO");  
    default_map.add_reg(RXDATA, 'h10, "RO");  
    default_map.add_reg(INT_STAT, 'h14, "RW");  
    default_map.add_reg(INT_EN, 'h18, "RW");  
    lock_model();
  endfunction
endclass