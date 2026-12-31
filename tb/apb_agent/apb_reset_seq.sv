class apb_reset_seq extends uvm_sequence #(apb_txn);
  `uvm_object_utils(apb_reset_seq)
  // new
  function new(string name = "apb_reset_seq");
    super.new(name);
  endfunction

  task read_check(logic [7:0] addr, logic [31:0] exp);
    req = apb_txn::type_id::create("req");
    start_item(req);
    // req.write、req.addr、req.wdata 直接赋值
    req.write = 1'b0;
    req.addr = addr;
    req.wdata = 32'b0;
    finish_item(req);
    // req.rdata !== exp 就报 uvm_error，否则 uvm_info
    if (req.rdata !== exp)
      `uvm_error("RST_VAL", $sformatf("addr=%0h rdata=%0h exp=%0h", addr, req.rdata, exp))
    else
      `uvm_info("RST_VAL", $sformatf("addr=%0h rdata=%0h OK", addr, req.rdata), UVM_LOW)
  endtask

  virtual task body();
    read_check(8'h00, 32'h0);    // CTRL RW
    // 其余 6 个，复位值查规格第 4 节
    read_check(8'h04, 32'h1);    // BAUD RW
    read_check(8'h08, 32'h5);    // STATUS RO
    read_check(8'h0C, 32'h0);    // TXDATA WO
    read_check(8'h10, 32'h0);    // RXDATA RO
    read_check(8'h14, 32'h0);    // INT_STAT W1C
    read_check(8'h18, 32'h0);    // INT_EN RW
  endtask
endclass