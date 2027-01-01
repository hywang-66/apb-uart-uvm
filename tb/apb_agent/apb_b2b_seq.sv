class apb_b2b_seq extends uvm_sequence #(apb_txn);
  `uvm_object_utils(apb_b2b_seq)
  bit          wr[$];
  logic [7:0]  addr[$];
  logic [31:0] wdata[$];
  logic [31:0] rdata[$];                          // 每一笔读回来的数

  function new(string name = "apb_b2b_seq");
    super.new(name);
  endfunction

  function void add(bit w, logic [7:0] a, logic [31:0] d = 0);   // 排一笔
    wr.push_back(w);  
    addr.push_back(a);  
    wdata.push_back(d);
  endfunction

  virtual task body();
    apb_txn t;
    for (int i = 0; i < addr.size(); i++) begin
      t = apb_txn::type_id::create("t");
      start_item(t);
      t.write = wr[i];  
      t.addr = addr[i];  
      t.wdata = wdata[i];
      t.b2b   = (i != (addr.size() - 1));                      // 空 2：除了最后一笔，都要马上接上
      finish_item(t);
      rdata.push_back(t.rdata);
    end
  endtask
endclass