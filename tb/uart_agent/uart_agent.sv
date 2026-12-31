class uart_agent extends uvm_agent;
  `uvm_component_utils(uart_agent)
  uart_driver                 drv;
  uart_monitor                mon;
  uvm_sequencer #(uart_txn)   sqr;
  uart_monitor                rx_mon;                                   // 声明

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    mon = uart_monitor::type_id::create("mon", this);
    drv = uart_driver::type_id::create("drv", this);
    sqr = uvm_sequencer#(uart_txn)::type_id::create("sqr", this);
    rx_mon = uart_monitor::type_id::create("rx_mon", this);  // build_phase 里
    rx_mon.is_rx = 1;                                        // 让它看 rxd
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    drv.seq_item_port.connect(sqr.seq_item_export);
  endfunction
endclass