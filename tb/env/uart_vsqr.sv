class uart_vsqr extends uvm_sequencer;
  `uvm_component_utils(uart_vsqr)
  uvm_sequencer #(uart_txn) uart_sqr;
  uart_reg_block            regmodel;
  uart_cfg                  cfg;
  // new
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
endclass