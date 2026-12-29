import {describe, expect, test} from "vitest";
import type {Change} from "./erp";
import {rowsByStep, sidesOf, spread, worldAfter} from "./world";

let line = 0;
function row(step: string, table: string, fields: Record<string, string>, before?: Record<string, string>): Change[] {
  line++;
  return Object.entries(fields).map(([name, value]) => ({Step: step, RowNumber: line, TableName: table, TableText: "",
    SapTable: "", Operation: before ? "U" : "I", FieldName: name, FieldText: "", IsKey: false,
    OldValue: before?.[name] ?? "", NewValue: value}));
}
const entry = (step: string, account: string, side: string, amount: string) =>
  row(step, "ZBSEG", {SAKNR: account, SHKZG: side, DMBTR: amount});

const changes = [
  ...row("1", "ZMARD", {MATNR: "AC", LABST: "10"}),
  ...entry("1", "120000", "S", "10000.00"), ...entry("1", "300000", "H", "10000.00"),
  ...row("2", "ZLIKP", {VBELN: "D1", VGBEL: "O1", WBSTK: "A"}), ...row("2", "ZLIPS", {VBELN: "D1", MATNR: "AC", LFIMG: "2"}),
  ...row("3", "ZMARD", {MATNR: "AC", LABST: "8"}, {MATNR: "AC", LABST: "10"}),
  ...row("3", "ZLIKP", {VBELN: "D1", VGBEL: "O1", WBSTK: "C"}, {VBELN: "D1", VGBEL: "O1", WBSTK: "A"}),
  ...entry("3", "500000", "S", "2000.00"), ...entry("3", "120000", "H", "2000.00"),
  ...row("4", "ZBSEG", {SAKNR: "120000", SHKZG: "S", DMBTR: "10000.00", AUGBL: "X"}, {AUGBL: ""})
];
const steps = [...rowsByStep(changes).values()];

describe("the world after a step", () => {
  test("a planned delivery sets units aside and leaves them on the shelf", () => {
    const world = worldAfter(steps, 2);
    expect(world.stock.get("AC")).toBe(10);
    expect(world.aside.get("AC")).toBe(2);
  });

  test("shipping empties the shelf and moves cost inside the debit side", () => {
    const world = worldAfter(steps, 3);
    expect(world.stock.get("AC")).toBe(8);
    expect(world.aside.size).toBe(0);
    const sides = sidesOf(world);
    expect(sides.debit).toEqual([{account: "120000", amount: 800000}, {account: "500000", amount: 200000}]);
    expect(sides.debitTotal).toBe(sides.creditTotal);
  });

  test("settling an item changes a row and no balance", () => {
    expect([...worldAfter(steps, 4).accounts]).toEqual([...worldAfter(steps, 3).accounts]);
  });
});

test("labels are moved apart and stay inside", () => {
  expect(spread([10, 12, 95], 20, 100)).toEqual([10, 30, 90]);
});
