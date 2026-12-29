// What you can do now. The ERP says what every document is waiting for.
import {useState} from "react";
import {erp, type Everything} from "./erp";

export interface Action { label: string; run: () => Promise<unknown> }

/** the one next step of an order, and one that the ERP has to refuse */
export function actionsOf(data: Everything, order: string): {next?: Action; cheat?: Action} {
  const wanted = data.orders.find((o) => o.SalesOrder === order);
  if (!wanted) return {};
  const planned = data.deliveries.find((d) => d.SalesOrder === order && d.NextStep === "SHIP");
  const shipped = data.deliveries.find((d) => d.SalesOrder === order && d.NextStep === "BILL");
  const billed = data.deliveries.find((d) => d.SalesOrder === order && d.NextStep === "DONE");
  const owed = data.invoices.find((i) => i.SalesOrder === order && i.NextStep === "COLLECT");
  const paid = data.invoices.find((i) => i.SalesOrder === order && i.NextStep === "DONE");
  switch (wanted.NextStep) {
    case "DELIVER":
      return {next: {label: "Plan the delivery", run: () => erp.deliver(order)}};
    case "SHIP":
      return planned && {
        next: {label: "Ship the goods", run: () => erp.ship(planned.Delivery)},
        cheat: {label: "Ship them last year", run: () => erp.ship(planned.Delivery, "20251231")}
      } || {};
    case "BILL":
      return shipped && {
        next: {label: "Send the invoice", run: () => erp.bill(shipped.Delivery)},
        cheat: {label: "Ship them again", run: () => erp.ship(shipped.Delivery)}
      } || {};
    case "COLLECT":
      return owed && {
        next: {label: "Collect the payment", run: () => erp.collect(owed.Invoice)},
        cheat: billed && {label: "Bill it twice", run: () => erp.bill(billed.Delivery)}
      } || {};
    default:
      return {cheat: paid && {label: "Collect it again", run: () => erp.collect(paid.Invoice)}};
  }
}

export function Sell({data, busy, run}: {data: Everything; busy: boolean; run: (action: () => Promise<unknown>) => void}) {
  const [customer, setCustomer] = useState(data.customers[0]?.Customer ?? "");
  const [material, setMaterial] = useState(data.materials[0]?.Material ?? "");
  const [quantity, setQuantity] = useState("2");
  return (
    <form className="sell" onSubmit={(event) => {
      event.preventDefault();
      run(() => erp.order(customer, material, Number(quantity)));
    }}>
      <label>Sell<input type="number" inputMode="numeric" min="1" max="999" required value={quantity}
        onChange={(event) => setQuantity(event.target.value)}/></label>
      <label><span className="hidden">Material</span><select value={material} onChange={(event) => setMaterial(event.target.value)}>
        {data.materials.map((m) => <option key={m.Material} value={m.Material}>{m.Description}, {m.Available} free</option>)}
      </select></label>
      <label>to<select value={customer} onChange={(event) => setCustomer(event.target.value)}>
        {data.customers.map((c) => <option key={c.Customer} value={c.Customer}>{c.Name}</option>)}
      </select></label>
      <button disabled={busy}>Take the order</button>
    </form>
  );
}
