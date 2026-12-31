class uart_frame_seq extends uvm_sequence #(uart_txn);
  `uvm_object_utils(uart_frame_seq)

  bit [7:0] data;              // 启动前由外面填
  bit       parity_err;
  bit       frame_err;

  function new(string name = "uart_frame_seq");
    super.new(name);
  endfunction

  virtual task body();
    req = uart_txn::type_id::create("req");
    start_item(req);                      // 空 1：先排队
    req.data       = data;
    req.parity_err = parity_err;
    req.frame_err  = frame_err;
    finish_item(req);                      // 空 2：交出去，等发完
  endtask
endclass