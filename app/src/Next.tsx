// What you can do now. The ERP says what every document is waiting for.
import {useState} from "react";
import {erp, type Everything} from "./erp";

export interface Action { label: string; run: () => Promise<unknown> }

export interface Actions {
  /** the one next step of an order */
  next?: Action;
  /** one that the ERP has to refuse */
  cheat?: Action;
  /** why there is no next step, although the order is not complete */
  stuck?: string;
}

/** goods on their way come first, then what is still to be delivered */
export function actionsOf(data: Everything, order: string): Actions {
  const deliveries = data.deliveries.filter((d) => d.SalesOrder === order);
  const planned = deliveries.find((d) => d.NextStep === "SHIP");
  if (planned) {
    return {next: {label: "Ship the goods", run: () => erp.ship(planned.Delivery)},
      cheat: {label: "Ship them last year", run: () => erp.ship(planned.Delivery, "20251231")}};
  }
  const shipped = deliveries.find((d) => d.NextStep === "BILL");
  if (shipped) {
    return {next: {label: "Send the invoice", run: () => erp.bill(shipped.Delivery)},
      cheat: {label: "Ship them again", run: () => erp.ship(shipped.Delivery)}};
  }
  const invoices = data.invoices.filter((i) => i.SalesOrder === order);
  const owed = invoices.find((i) => i.NextStep === "COLLECT");
  if (owed) {
    const billed = deliveries.find((d) => d.NextStep === "DONE");
    return {next: {label: "Collect the payment", run: () => erp.collect(owed.Invoice)},
      cheat: billed && {label: "Bill it twice", run: () => erp.bill(billed.Delivery)}};
  }
  const open = data.items.filter((item) => item.SalesOrder === order && item.OpenQuantity > 0);
  if (open.length > 0) {
    const free = (item: {Material: string}) => data.materials.find((m) => m.Material === item.Material)?.Available ?? 0;
    const there = open.reduce((sum, item) => sum + Math.min(item.OpenQuantity, free(item)), 0);
    const wanted = open.reduce((sum, item) => sum + item.OpenQuantity, 0);
    const cheat = {label: "Promise what is not there", run: () => erp.deliver(order)};
    if (there === 0) {
      return {cheat, stuck: `Order ${order} waits for ${wanted} ${open[0].Description}, and none is free. Buying new ones comes with milestone M3.`};
    }
    return there < wanted
      ? {next: {label: `Plan the ${there} that are there`, run: () => erp.deliver(order, true)}, cheat}
      : {next: {label: "Plan the delivery", run: () => erp.deliver(order)}};
  }
  const paid = invoices[0];
  return {cheat: paid && {label: "Collect it again", run: () => erp.collect(paid.Invoice)}};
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
