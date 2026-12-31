class apb_monitor extends uvm_monitor;
  `uvm_component_utils(apb_monitor)
  virtual apb_if vif;
  uvm_analysis_port #(apb_txn) ap;

  // new：和 driver 一样
  // build_phase：拿 vif，再创建 ap
  function new(string name, uvm_component parent);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual apb_if)::get(this, "", "apb_if", vif))
      `uvm_fatal("NOVIF", "apb_if not found")
  endfunction

  virtual task run_phase(uvm_phase phase);
    apb_txn t;
    wait(vif.PRESETn == 1'b1);
    forever begin
      @(vif.mon_cb);
      if (vif.PRESETn && vif.mon_cb.PSEL && vif.mon_cb.PENABLE && vif.mon_cb.PREADY) begin              // 这一拍完成了一次访问
        t = apb_txn::type_id::create("t");                  // 每次都新建一个
        // 5 个字段都从 vif.mon_cb 采
        t.write = vif.mon_cb.PWRITE;
        t.addr = vif.mon_cb.PADDR;
        t.wdata = vif.mon_cb.PWDATA;
        t.rdata = vif.mon_cb.PRDATA;
        t.slverr = vif.mon_cb.PSLVERR;
        `uvm_info("APB_MON", t.convert2string(), UVM_MEDIUM)
        ap.write(t);
      end
    end
  endtask
endclass