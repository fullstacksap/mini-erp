sap.ui.define(["fullstacksap/minierp/controller/Base.controller", "sap/ui/model/Filter"], function (Base, Filter) {
  "use strict";

  return Base.extend("fullstacksap.minierp.controller.Invoice", {
    onInit: function () {
      this.bindDocument("invoice", "/InvoiceSet");
      // the two entries are known once the invoice is
      this.getOwnerComponent().getModel().attachRequestCompleted(this.showEntries, this);
    },

    onDocument: function () {
      this.showEntries();
    },

    showEntries: function () {
      var context = this.getView().getBindingContext();
      var invoice = context && context.getObject();
      if (!invoice || (this.shown === invoice.Invoice + invoice.Payment)) {
        return;
      }
      this.shown = invoice.Invoice + invoice.Payment;
      this.byId("posting").getBinding("items").filter(new Filter("JournalEntry", "EQ", invoice.JournalEntry));
      this.byId("payment").getBinding("items").filter(new Filter("JournalEntry", "EQ", invoice.Payment || "-"));
    },

    onCollect: function () {
      this.collect(this.getView().getBindingContext().getProperty("Invoice"));
    }
  });
});
