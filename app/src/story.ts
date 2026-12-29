// What a step means, in words. The numbers come from the rows it wrote.
import type {Step} from "./erp";
import {money, sen, valueOf, type Row} from "./world";

export const STATION: Record<Step["StepType"], string> = {
  OPENING: "Day one", ORDER: "Order", DELIVER: "Plan", SHIP: "Ship", BILL: "Bill", COLLECT: "Collect"
};

export interface Story { title: string; text: string; ledger: string }

export function storyOf(step: Step, rows: Row[]): Story {
  const row = (table: string) => rows.find((r) => r.table === table);
  const amount = (table: string, ...fields: string[]) => {
    const found = row(table);
    return money(found ? fields.reduce((sum, field) => sum + sen(valueOf(found, field)), 0) : 0);
  };
  const units = (table: string, field: string) =>
    rows.filter((r) => r.table === table).reduce((sum, r) => sum + Number(valueOf(r, field)), 0);
  const some = (count: number) => `${count} air-con${count === 1 ? "" : "s"}`;

  switch (step.StepType) {
    case "OPENING":
      return {
        title: "The shelf is full",
        text: `The owners put in ${some(units("ZMSEG", "MENGE"))}. The left column shows what the company has. The right column shows where it came from.`,
        ledger: `Both sides start at ${amount("ZBSEG", "DMBTR")}.`
      };
    case "ORDER":
      return {
        title: `${step.Text.replace(/ orders$/, "")} wants ${some(units("ZVBAP", "KWMENG"))}`,
        text: `The order is worth ${amount("ZVBAK", "NETWR", "MWSBP")} with tax, but so far it is only a promise. Nothing has left the shelf.`,
        ledger: "The ledger did not move. It records what happened, not what was promised."
      };
    case "DELIVER":
      return {
        title: `${some(units("ZLIPS", "LFIMG"))} set aside`,
        text: "They are still on the shelf and still yours. But nobody else can be promised them now.",
        ledger: "The ledger did not move. A plan costs nothing."
      };
    case "SHIP":
      return {
        title: "The goods left",
        text: `${some(units("ZMSEG", "MENGE"))} went out of the door. What they cost, ${amount("ZBSEG", "DMBTR")}, moved from Inventory to Cost of goods sold.`,
        ledger: "Money changed places inside the left column. The height stayed the same."
      };
    case "BILL":
      return {
        title: "Now it is a sale",
        text: `The customer owes ${amount("ZVBRK", "NETWR", "MWSBK")}. Of that, ${amount("ZVBRK", "NETWR")} is revenue. The other ${amount("ZVBRK", "MWSBK")} is tax you only hold for the state.`,
        ledger: `Both sides grew by ${amount("ZVBRK", "NETWR", "MWSBK")}, so they are still level.`
      };
    case "COLLECT":
      return {
        title: "The debt became money",
        text: `${amount("ZBSEG", "DMBTR")} moved from Receivables to Bank. You are not richer than a moment ago: you already owned the debt.`,
        ledger: "Money changed places inside the left column. The height stayed the same."
      };
  }
}
