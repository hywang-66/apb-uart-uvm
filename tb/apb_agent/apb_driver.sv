class apb_driver extends uvm_driver #(apb_txn);
  `uvm_component_utils(apb_driver)
  virtual apb_if vif;
  bit hold = 0;                      // 上一笔要求马上接上

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual apb_if)::get(this, "", "apb_if", vif))
      `uvm_fatal("NOVIF", "apb_if not found")
  endfunction

  virtual task run_phase(uvm_phase phase);
    wait (vif.PRESETn === 1);        // 复位结束再开始
    forever begin
      seq_item_port.get_next_item(req);
      drive(req);
      seq_item_port.item_done();
    end
  endtask

  task drive(apb_txn t);
    if (!hold) @(vif.drv_cb);         // 空 1：什么时候才需要再等一个沿？
    // PSEL=1，PENABLE=0，PWRITE、PADDR、PWDATA 来自 t
    vif.drv_cb.PSEL <= 1'b1;
    vif.drv_cb.PENABLE <= 1'b0;
    vif.drv_cb.PWRITE <= t.write;
    vif.drv_cb.PADDR <= t.addr;
    vif.drv_cb.PWDATA <= t.wdata;

    @(vif.drv_cb);                   // 沿 2：access
    // PENABLE=1
    vif.drv_cb.PENABLE <= 1'b1;

    do @(vif.drv_cb); while (!vif.drv_cb.PREADY);   // 沿 3：完成
    // 把 PRDATA、PSLVERR 存回 t
    // PSEL=0，PENABLE=0
    t.rdata = vif.drv_cb.PRDATA;
    t.slverr = vif.drv_cb.PSLVERR;
    hold = t.b2b;
    if (!t.b2b) begin
      vif.drv_cb.PSEL    <= 1'b0;
      vif.drv_cb.PENABLE <= 1'b0;
    end
  endtask
endclass