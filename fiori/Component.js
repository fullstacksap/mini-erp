sap.ui.define(["sap/ui/core/UIComponent"], function (UIComponent) {
  "use strict";

  // One component behind five tiles. The tile's semantic object says which
  // list to open; the rest of the address says which document.
  var LISTS = {
    ErpSalesOrder: "orders",
    ErpDelivery: "deliveries",
    ErpInvoice: "invoices",
    ErpPayment: "payments",
    ErpTrialBalance: "accounts"
  };

  return UIComponent.extend("fullstacksap.minierp.Component", {
    metadata: {manifest: "json", interfaces: ["sap.ui.core.IAsyncContentCreation"]},

    init: function () {
      UIComponent.prototype.init.apply(this, arguments);
      var semanticObject = /^#?(\w+)-/.exec(window.location.hash);
      this.list = LISTS[semanticObject && semanticObject[1]] || "orders";
      this.getRouter().getRoute("start").attachPatternMatched(function () {
        this.getRouter().getTargets().display(this.list);
      }, this);
      this.getRouter().initialize();
    }
  });
});
