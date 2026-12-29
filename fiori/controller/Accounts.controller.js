sap.ui.define(["fullstacksap/minierp/controller/Base.controller", "sap/ui/model/json/JSONModel"], function (Base, JSONModel) {
  "use strict";

  return Base.extend("fullstacksap.minierp.controller.Accounts", {
    onInit: function () {
      this.totals = new JSONModel({});
      this.getView().setModel(this.totals, "totals");
    },

    onBalances: function (event) {
      var accounts = (event.getParameter("data") || {}).results || [];
      var sum = function (side) {
        return accounts.reduce(function (total, account) { return total + Number(account[side]); }, 0);
      };
      var currency = accounts.length > 0 ? accounts[0].Currency : "";
      this.totals.setData({
        debit: this.amountOrNothing(sum("Debit"), currency),
        credit: this.amountOrNothing(sum("Credit"), currency),
        currency: currency
      });
    }
  });
});
