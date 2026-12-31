class apb_adapter extends uvm_reg_adapter;
  `uvm_object_utils(apb_adapter)

  function new(string name = "apb_adapter");
    super.new(name);
    supports_byte_enable = 0;
    provides_responses   = 0;     // rdata 直接填回同一个 txn，没有另外的 response
  endfunction

  // 模型 → 总线
  virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
    apb_txn t = apb_txn::type_id::create("t");
    t.write = (rw.kind == UVM_WRITE);
    t.addr  = rw.addr;
    t.wdata = rw.data;
    return t;
  endfunction

  // 总线 → 模型
  virtual function void bus2reg(uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
    apb_txn t;
    if (!$cast(t, bus_item)) `uvm_fatal("ADAPTER", "not an apb_txn")
    rw.kind   = t.write ? UVM_WRITE : UVM_READ;
    rw.addr   = t.addr;
    rw.data   = t.write ? t.wdata : t.rdata;             // 注意：写和读，数据在不同的字段里
    rw.status = t.slverr ? UVM_NOT_OK : UVM_IS_OK;             // slverr=1 是 UVM_NOT_OK，否则 UVM_IS_OK
  endfunction
endclass