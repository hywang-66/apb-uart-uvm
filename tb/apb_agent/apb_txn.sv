class apb_txn extends uvm_sequence_item;
  // 5 个字段，该 rand 的加 rand
  rand bit          write;
  rand logic [7:0]  addr;
  rand logic [31:0] wdata;
       logic [31:0] rdata;
       logic        slverr;

       bit          b2b = 0;       // 1：做完不拉低 PSEL，下一笔马上接上


  `uvm_object_utils(apb_txn)

  function new(string name = "apb_txn");
    super.new(name);
  endfunction

  virtual function string convert2string();
    return $sformatf("write = %0b, addr = %0h, wdata = %0h, rdata = %0h, slverr = %0h", 
                    write, addr, wdata, rdata, slverr);   // 打印成一行，方便看
  endfunction
endclass