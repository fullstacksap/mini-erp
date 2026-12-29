sap.ui.define(["fullstacksap/minierp/controller/Base.controller"], function (Base) {
  "use strict";

  return Base.extend("fullstacksap.minierp.controller.Payments", {
    onCollect: function (event) {
      this.collect(event.getSource().getBindingContext().getProperty("Invoice"));
    }
  });
});
