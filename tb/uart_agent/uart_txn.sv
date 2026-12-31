class uart_txn extends uvm_sequence_item;
  rand logic [7:0]  data;
  rand logic  parity_err;
  rand logic  frame_err;

  constraint c_no_err { soft parity_err == 0;
                        soft frame_err == 0;}

  `uvm_object_utils(uart_txn)

  function new(string name = "uart_txn");
    super.new(name);
  endfunction

  virtual function string convert2string();
    return $sformatf("data = %0h, parity_err = %0h, frame_err = %0h", 
                    data, parity_err, frame_err);   // 打印成一行，方便看
  endfunction
endclass