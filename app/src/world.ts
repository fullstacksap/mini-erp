// What the company looks like after a step. It is worked out from the rows
// the steps wrote and from nothing else, so what you see is what is stored.
import type {Change} from "./erp";

export interface Field { name: string; text: string; key: boolean; before: string; now: string }
export interface Row { table: string; text: string; sapName: string; changed: boolean; fields: Field[] }

export interface Paper {
  kind: "Sales order" | "Delivery" | "Invoice" | "Payment";
  id: string;
  order: string;
  lines: [string, string][];
  /** the last step that wrote to it */
  touched: number;
}

export interface World {
  /** debit minus credit, in sen */
  accounts: Map<string, number>;
  /** units on the shelf */
  stock: Map<string, number>;
  /** of those, units on a delivery that has not left */
  aside: Map<string, number>;
  papers: Paper[];
}

/** groups the fields of each step into rows */
export function rowsByStep(changes: Change[]): Map<string, Row[]> {
  const steps = new Map<string, Map<number, Row>>();
  for (const change of changes) {
    const rows = steps.get(change.Step) ?? new Map<number, Row>();
    steps.set(change.Step, rows);
    const row = rows.get(change.RowNumber) ?? {table: change.TableName, text: change.TableText,
      sapName: change.SapTable, changed: change.Operation === "U", fields: []};
    rows.set(change.RowNumber, row);
    row.fields.push({name: change.FieldName, text: change.FieldText, key: change.IsKey,
      before: change.OldValue, now: change.NewValue});
  }
  return new Map([...steps].map(([step, rows]) => [step, [...rows.values()]]));
}

export const valueOf = (row: Row, field: string) => row.fields.find((f) => f.name === field)?.now ?? "";

/** money as whole sen: adding decimals in JavaScript would drift */
export const sen = (amount: string) => Math.round(Number(amount) * 100);

export const money = (amount: number) =>
  (amount / 100).toLocaleString("en-MY", {minimumFractionDigits: amount % 100 === 0 ? 0 : 2, maximumFractionDigits: 2});

const add = (map: Map<string, number>, key: string, by: number) => map.set(key, (map.get(key) ?? 0) + by);

/** the company after the first `count` steps */
export function worldAfter(steps: Row[][], count: number): World {
  const accounts = new Map<string, number>();
  const stock = new Map<string, number>();
  const papers = new Map<string, Paper>();
  const planned = new Map<string, {left: boolean; items: [string, number][]}>();
  const orderOfInvoice = new Map<string, string>();

  steps.slice(0, count).forEach((rows, index) => {
    const paper = (kind: Paper["kind"], id: string, order: string, lines: Paper["lines"]) => {
      papers.set(kind + id, {kind, id, order, lines, touched: index});
    };
    for (const row of rows) {
      const is = (field: string) => valueOf(row, field);
      switch (row.table) {
        case "ZBSEG":
          // clearing changes a row without moving money
          if (!row.changed) add(accounts, is("SAKNR"), (is("SHKZG") === "S" ? 1 : -1) * sen(is("DMBTR")));
          break;
        case "ZMARD":
          stock.set(is("MATNR"), Number(is("LABST")));
          break;
        case "ZVBAK":
          paper("Sales order", is("VBELN"), is("VBELN"), [["Net", money(sen(is("NETWR")))], ["Tax", money(sen(is("MWSBP")))]]);
          break;
        case "ZLIKP": {
          const left = is("WBSTK") === "C";
          planned.set(is("VBELN"), {left, items: planned.get(is("VBELN"))?.items ?? []});
          paper("Delivery", is("VBELN"), is("VGBEL"), [["Status", left ? "goods have left" : "planned"]]);
          break;
        }
        case "ZLIPS":
          planned.get(is("VBELN"))?.items.push([is("MATNR"), Number(is("LFIMG"))]);
          break;
        case "ZVBRK":
          orderOfInvoice.set(is("VBELN"), is("AUBEL"));
          paper("Invoice", is("VBELN"), is("AUBEL"), [["To pay", money(sen(is("NETWR")) + sen(is("MWSBK")))]]);
          break;
        case "ZBKPF":
          if (is("AWTYP") === "PAYMENT") {
            paper("Payment", is("BELNR"), orderOfInvoice.get(is("AWKEY")) ?? "", [["Settles", is("AWKEY")]]);
          }
          break;
      }
    }
  });

  const aside = new Map<string, number>();
  for (const {left, items} of planned.values()) {
    if (!left) items.forEach(([material, units]) => add(aside, material, units));
  }
  return {accounts, stock, aside, papers: [...papers.values()]};
}

/** both columns of the ledger, and their heights */
export function sidesOf(world: World) {
  const all = [...world.accounts].filter(([, balance]) => balance !== 0).sort(([a], [b]) => a.localeCompare(b));
  const debit = all.filter(([, balance]) => balance > 0).map(([account, amount]) => ({account, amount}));
  const credit = all.filter(([, balance]) => balance < 0).map(([account, amount]) => ({account, amount: -amount}));
  const total = (side: {amount: number}[]) => side.reduce((sum, block) => sum + block.amount, 0);
  return {debit, credit, debitTotal: total(debit), creditTotal: total(credit)};
}

/** moves labels apart that would overlap, keeping their order and staying above `limit` */
export function spread(centres: number[], gap: number, limit: number): number[] {
  const placed: number[] = [];
  centres.forEach((centre, i) => placed.push(i === 0 ? Math.max(centre, gap / 2) : Math.max(centre, placed[i - 1] + gap)));
  let bottom = limit - gap / 2;
  for (let i = placed.length - 1; i >= 0; i--) {
    placed[i] = Math.min(placed[i], bottom);
    bottom = placed[i] - gap;
  }
  return placed;
}
