sap.ui.define(["fullstacksap/minierp/controller/Base.controller", "sap/ui/core/Fragment", "sap/ui/model/json/JSONModel", "sap/m/MessageToast"], function (Base, Fragment, JSONModel, MessageToast) {
  "use strict";

  return Base.extend("fullstacksap.minierp.controller.Orders", {
    onNew: async function () {
      var view = this.getView();
      this.draft = new JSONModel({customer: "", items: [{material: "", quantity: 1}], refusal: ""});
      if (!this.dialog) {
        this.dialog = await Fragment.load({id: view.getId(), name: "fullstacksap.minierp.view.NewOrder", controller: this});
        view.addDependent(this.dialog);
      }
      this.dialog.setModel(this.draft, "draft");
      this.dialog.open();
    },

    onAddItem: function () {
      this.draft.setProperty("/items", this.draft.getProperty("/items").concat({material: "", quantity: 1}));
    },

    onRemoveItem: function (event) {
      var index = Number(event.getSource().getBindingContext("draft").getPath().split("/").pop());
      this.draft.setProperty("/items", this.draft.getProperty("/items").filter(function (item, i) { return i !== index; }));
    },

    onCancel: function () {
      this.dialog.close();
    },

    onSave: function () {
      var draft = this.draft.getData();
      var model = this.getView().getModel();
      this.dialog.setBusy(true);
      model.create("/SalesOrderSet", {
        Customer: draft.customer,
        to_Items: draft.items.map(function (item) {
          return {Material: item.material, Quantity: Number(item.quantity)};
        })
      }, {
        success: function (order) {
          this.dialog.setBusy(false);
          this.dialog.close();
          MessageToast.show("Sales order " + order.SalesOrder + " is saved.");
          this.open("order", order.SalesOrder);
        }.bind(this),
        error: function (error) {
          this.dialog.setBusy(false);
          this.draft.setProperty("/refusal", this.refusalOf(error));
        }.bind(this)
      });
    }
  });
});
