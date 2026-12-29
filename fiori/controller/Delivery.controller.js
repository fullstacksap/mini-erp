sap.ui.define(["fullstacksap/minierp/controller/Base.controller"], function (Base) {
  "use strict";

  return Base.extend("fullstacksap.minierp.controller.Delivery", {
    onInit: function () {
      this.bindDocument("delivery", "/DeliverySet", {expand: "to_Items"});
    },

    onShip: function () {
      this.ship(this.getView().getBindingContext().getProperty("Delivery"));
    },

    onBill: function () {
      this.bill(this.getView().getBindingContext().getProperty("Delivery"));
    }
  });
});
