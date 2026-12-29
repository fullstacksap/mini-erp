// One sale through the Fiori apps, clicked like a person would.
import assert from "node:assert/strict";
import {after, before, test} from "node:test";
import {openBrowser} from "./browser.mjs";
import {Server, Service} from "./server.mjs";

const server = new Server(8198);
const erp = new Service(server.base);
let browser, page;
const errors = [];

before(async () => {
  await server.start();
  browser = await openBrowser();
  page = await browser.newPage({viewport: {width: 1280, height: 900}});
  page.setDefaultTimeout(60_000);
  page.on("pageerror", (error) => errors.push(error.message));
}, {timeout: 180_000});
after(async () => {
  await browser?.close();
  await server.remove();
});

const open = (intent) => page.goto(`${server.base}/app/flp.html#${intent}`);
const press = (name) => page.getByRole("button", {name, exact: true}).filter({visible: true}).click();
const see = (text) => page.getByText(text).filter({visible: true}).first().waitFor();
const shot = (name) => process.env.SHOTS ? page.screenshot({path: `${process.env.SHOTS}/${name}.png`}) : undefined;

async function choose(selector, option) {
  await page.locator(selector).filter({visible: true}).click();
  await page.getByRole("option", {name: option}).filter({visible: true}).click();
}

test("a sale from order to trial balance", {timeout: 240_000}, async () => {
  await open("ErpSalesOrder-manage");
  await see("No orders yet");
  await press("New order");
  await press("Save order");
  await see("Choose a customer");
  await choose("[id$='--customer']", /Kedai Kopi/);
  await choose("[role=dialog] table .sapMSlt", /Wall air-con/);
  await page.locator("[role=dialog] input[role=spinbutton]").fill("2");
  await page.keyboard.press("Tab");
  await shot("new-order");
  await press("Save order");
  await page.getByRole("button", {name: "Plan delivery"}).waitFor();
  await shot("order");
  await press("Plan delivery");
  await see("To ship");
  await shot("order-planned");
  await page.getByRole("row", {name: /To ship/}).filter({visible: true}).click();
  await press("Post goods issue");
  await see("To bill");
  await shot("delivery");

  await open("ErpInvoice-manage");
  await press("Create invoice");
  await see("To collect");
  await shot("invoices");

  await open("ErpPayment-manage");
  await press("Record payment");
  await see("Nobody owes anything.");
  await shot("payments");

  await open("ErpTrialBalance-display");
  await see("Cost of goods sold");
  assert.equal(await page.getByText("13,240.00").filter({visible: true}).count(), 2);
  await shot("trial-balance");
  await page.getByRole("row", {name: /Receivables/}).filter({visible: true}).click();
  await see("Every entry on this account");
  // the debit of the invoice and the credit of the payment, once the page has slid in
  await page.waitForFunction(() => [...document.querySelectorAll("td span")]
    .filter((cell) => cell.textContent === "3,240.00" && cell.checkVisibility()
      && cell.getBoundingClientRect().left >= 0 && cell.getBoundingClientRect().left < innerWidth).length === 2);

  assert.equal((await erp.balances()).Bank, 3240);
  assert.deepEqual(errors, []);
});

test("the launchpad counts what is waiting", {timeout: 120_000}, async () => {
  await erp.step("StartOver");
  await erp.order("C1010", [["AC-1000", 1]]);
  await open("Shell-home");
  await page.reload();
  const tile = page.locator(".sapUshellTile, .sapMGT").filter({hasText: "Sales orders"}).first();
  await tile.scrollIntoViewIfNeeded();
  await tile.getByText("not complete").first().waitFor();
  await tile.getByText("1", {exact: true}).waitFor();
  await shot("launchpad");
});
