sap.ui.define(["fullstacksap/minierp/controller/Base.controller", "sap/ui/model/Filter"], function (Base, Filter) {
  "use strict";

  return Base.extend("fullstacksap.minierp.controller.Account", {
    onInit: function () {
      this.bindDocument("account", "/AccountSet");
    },

    onDocument: function (id) {
      this.byId("entries").getBinding("items").filter(new Filter("Account", "EQ", id));
    }
  });
});
