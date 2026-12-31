class apb_agent extends uvm_agent;
  `uvm_component_utils(apb_agent)
  apb_driver                 drv;
  apb_monitor                mon;
  uvm_sequencer #(apb_txn)   sqr;

  // new
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  // build_phase：mon 总是创建；
  //              get_is_active() == UVM_ACTIVE 时才创建 drv 和 sqr
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    mon = apb_monitor::type_id::create("mon", this);
    if(get_is_active() == UVM_ACTIVE) begin
      drv = apb_driver::type_id::create("drv", this);
      sqr = uvm_sequencer#(apb_txn)::type_id::create("sqr", this);
    end
  endfunction


  // connect_phase：ACTIVE 时，把 drv 和 sqr 连起来
  virtual function void connect_phase(uvm_phase phase);
    if(get_is_active() == UVM_ACTIVE) begin
      drv.seq_item_port.connect(sqr.seq_item_export);
    end
  endfunction
endclass