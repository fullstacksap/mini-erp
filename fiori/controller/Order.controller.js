sap.ui.define(["fullstacksap/minierp/controller/Base.controller", "sap/ui/model/Filter"], function (Base, Filter) {
  "use strict";

  return Base.extend("fullstacksap.minierp.controller.Order", {
    onInit: function () {
      this.bindDocument("order", "/SalesOrderSet", {expand: "to_Items"});
    },

    onDocument: function (id) {
      ["deliveries", "invoices"].forEach(function (table) {
        this.byId(table).getBinding("items").filter(new Filter("SalesOrder", "EQ", id));
      }, this);
    },

    onDeliver: function () {
      this.deliver(this.getView().getBindingContext().getProperty("SalesOrder"));
    }
  });
});
