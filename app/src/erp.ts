// The ERP's OData service. The Fiori apps use the same one.

// relative, so the page also works where the runtime is not at the root
const SERVICE = import.meta.env.DEV ? "/sap/opu/odata/sap/ZERP_SRV" : "../../sap/opu/odata/sap/ZERP_SRV";

export type StepType = "OPENING" | "ORDER" | "DELIVER" | "SHIP" | "BILL" | "COLLECT";

export interface Step {
  Step: string;
  StepType: StepType;
  SalesOrder: string;
  Document: string;
  Text: string;
}

/** one field of one row that a step wrote */
export interface Change {
  Step: string;
  RowNumber: number;
  TableName: string;
  TableText: string;
  SapTable: string;
  Operation: "I" | "U";
  FieldName: string;
  FieldText: string;
  IsKey: boolean;
  OldValue: string;
  NewValue: string;
}

export interface Account { Account: string; Name: string; Debit: string; Credit: string }
export interface Customer { Customer: string; Name: string; City: string }
export interface Material { Material: string; Description: string; Stock: number; Available: number; Price: string }
export interface Order { SalesOrder: string; NextStep: string; NextStepText: string }
export interface OrderItem { SalesOrder: string; Material: string; Description: string; OpenQuantity: number }
export interface Delivery { Delivery: string; SalesOrder: string; NextStep: string }
export interface Invoice { Invoice: string; SalesOrder: string; NextStep: string }

/** the ERP understood the request and said no */
export class Refusal extends Error {}

async function send<T>(method: string, path: string, body?: unknown): Promise<T> {
  let response: Response;
  try {
    response = await fetch(`${SERVICE}/${path}`, {
      method,
      headers: {accept: "application/json", "content-type": "application/json", "x-csrf-token": "fetch"},
      body: body === undefined ? undefined : JSON.stringify(body)
    });
  } catch {
    throw new Error("The ERP does not answer. Is npm start still running?");
  }
  const text = await response.text();
  if (response.status === 400) {
    throw new Refusal(JSON.parse(text).error.message.value);
  }
  if (!response.ok) {
    throw new Error(`The ERP answered with an error (${response.status}).`);
  }
  const {d} = JSON.parse(text);
  return d.results ?? d;
}

const read = <T,>(set: string) => send<T[]>("GET", set);

export async function everything() {
  // the first read posts the opening balance of a new database, so it goes alone
  const accounts = await read<Account>("AccountSet");
  const [steps, changes, customers, materials, orders, items, deliveries, invoices] = await Promise.all([
    read<Step>("StepSet"), read<Change>("StepChangeSet"), read<Customer>("CustomerSet"),
    read<Material>("MaterialSet"), read<Order>("SalesOrderSet"),
    read<OrderItem>("SalesOrderItemSet"), read<Delivery>("DeliverySet"),
    read<Invoice>("InvoiceSet")]);
  return {accounts, steps, changes, customers, materials, orders, items, deliveries, invoices};
}

export type Everything = Awaited<ReturnType<typeof everything>>;

function call(name: string, parameters: Record<string, string>) {
  const query = Object.entries(parameters).map(([key, value]) => `${key}='${encodeURIComponent(value)}'`).join("&");
  return send("POST", query ? `${name}?${query}` : name);
}

export const erp = {
  order: (customer: string, material: string, quantity: number) =>
    send("POST", "SalesOrderSet", {Customer: customer, to_Items: [{Material: material, Quantity: quantity}]}),
  /** partial: what is in stock, when that is less than was ordered */
  deliver: (order: string, partial = false) =>
    call("DeliverOrder", {SalesOrder: order, ...(partial ? {Partial: "X"} : {})}),
  ship: (delivery: string, date?: string) =>
    call("PostGoodsIssue", {Delivery: delivery, ...(date ? {PostingDate: date} : {})}),
  bill: (delivery: string) => call("BillDelivery", {Delivery: delivery}),
  collect: (invoice: string) => call("ReceivePayment", {Invoice: invoice}),
  startOver: () => call("StartOver", {})
};
