sap.ui.define(["fullstacksap/minierp/controller/Base.controller"], function (Base) {
  "use strict";

  return Base.extend("fullstacksap.minierp.controller.Invoices", {
    onBill: function (event) {
      this.bill(event.getSource().getBindingContext().getProperty("Delivery"));
    }
  });
});
