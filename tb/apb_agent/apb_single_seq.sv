class apb_single_seq extends uvm_sequence #(apb_txn);
  `uvm_object_utils(apb_single_seq)

  bit          write;      // 启动前由外面填
  logic [7:0]  addr;
  logic [31:0] wdata;
  logic [31:0] rdata;      // 做完后给外面看
  logic        slverr;

  function new(string name = "apb_single_seq");
    super.new(name);
  endfunction

  virtual task body();
    req = apb_txn::type_id::create("req");
    start_item(req);
    req.write = write;
    req.addr  = addr;
    req.wdata = wdata;
    finish_item(req);                       // 空 1：交给 driver，等它做完
    rdata  = req.rdata;
    slverr = req.slverr;
  endtask
endclass