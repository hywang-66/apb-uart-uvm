class uart_seq extends uvm_sequence #(uart_txn);
  `uvm_object_utils(uart_seq)
  int unsigned n = 4;

  function new(string name = "uart_seq");
    super.new(name);
  endfunction

  virtual task body();
    uart_txn t;
    repeat (n) begin
      t = uart_txn::type_id::create("t");
      start_item(t);
      if (!t.randomize())
        `uvm_error("RAND", "randomize failed")
      finish_item(t);
    end
  endtask

endclass