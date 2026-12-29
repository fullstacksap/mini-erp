sap.ui.define([
  "sap/ui/core/mvc/Controller",
  "sap/m/MessageBox",
  "sap/m/MessageToast",
  "sap/ui/core/format/NumberFormat"
], function (Controller, MessageBox, MessageToast, NumberFormat) {
  "use strict";

  /** the text the ERP gave with its refusal */
  function refusalOf(error) {
    try {
      return JSON.parse(error.responseText).error.message.value;
    } catch (e) {
      return error.message || "The ERP did not answer.";
    }
  }

  return Controller.extend("fullstacksap.minierp.controller.Base", {
    router: function () {
      return this.getOwnerComponent().getRouter();
    },

    /** shows the document of the address in this page */
    bindDocument: function (route, path, parameters) {
      this.router().getRoute(route).attachPatternMatched(function (event) {
        var id = event.getParameter("arguments").id;
        this.getView().bindElement({path: path + "('" + encodeURIComponent(id) + "')", parameters: parameters || {}});
        if (this.onDocument) {
          this.onDocument(id);
        }
      }, this);
    },

    onRow: function (event) {
      var source = event.getSource();
      this.open(source.data("route"), source.data("id"));
    },

    onLink: function (event) {
      this.onRow(event);
    },

    open: function (route, id) {
      this.router().navTo(route, {id: id});
    },

    onBack: function () {
      this.router().navTo("start");
    },

    /** runs one business step, then shows what the ERP now says */
    step: function (name, parameters, done) {
      var model = this.getView().getModel();
      var view = this.getView();
      view.setBusy(true);
      return new Promise(function (resolve) {
        model.callFunction("/" + name, {
          method: "POST",
          urlParameters: parameters,
          refreshAfterChange: false,
          success: function (data) {
            view.setBusy(false);
            model.refresh(true);
            MessageToast.show(done(data));
            resolve(data);
          },
          error: function (error) {
            view.setBusy(false);
            MessageBox.error(refusalOf(error), {title: "The ERP refused this step"});
            resolve();
          }
        });
      });
    },

    deliver: function (salesOrder) {
      return this.step("DeliverOrder", {SalesOrder: salesOrder}, function (data) {
        return "Delivery " + data.Delivery + " is planned. Nothing has left the store yet.";
      });
    },

    ship: function (delivery) {
      return this.step("PostGoodsIssue", {Delivery: delivery}, function (data) {
        return "The goods of delivery " + data.Delivery + " have left. Stock and ledger have changed.";
      });
    },

    bill: function (delivery) {
      return this.step("BillDelivery", {Delivery: delivery}, function (data) {
        return "Invoice " + data.Invoice + " is posted. The customer owes the money now.";
      });
    },

    collect: function (invoice) {
      return this.step("ReceivePayment", {Invoice: invoice}, function (data) {
        return "Invoice " + data.Invoice + " is paid and settled.";
      });
    },

    refusalOf: refusalOf,

    stateOf: function (next) {
      return {DELIVER: "Information", SHIP: "Information", BILL: "Warning", COLLECT: "Warning", DONE: "Success"}[next] || "None";
    },

    is: function (next, wanted) {
      return next === wanted;
    },

    /** an account has its balance on one side; the other stays empty */
    amountOrNothing: function (amount, currency) {
      return Number(amount) === 0 ? "" : NumberFormat.getCurrencyInstance({showMeasure: false}).format(amount, currency);
    },

    priceAndStock: function (price, available, currency) {
      return this.amountOrNothing(price, currency) + " " + currency + ", " + available + " available";
    }
  });
});
