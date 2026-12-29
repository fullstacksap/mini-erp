// The signature screen: one sale, one attempt to cheat, and time travel.
import assert from "node:assert/strict";
import {after, before, test} from "node:test";
import {openBrowser} from "./browser.mjs";
import {Server, Service} from "./server.mjs";

const server = new Server(8199);
const erp = new Service(server.base);
let browser, page;
const errors = [];

before(async () => {
  await server.start();
  browser = await openBrowser();
  page = await browser.newPage({viewport: {width: 1280, height: 1500}});
  page.setDefaultTimeout(20_000);
  page.on("pageerror", (error) => errors.push(error.message));
}, {timeout: 180_000});
after(async () => {
  await browser?.close();
  await server.remove();
});

const press = (name) => page.getByRole("button", {name}).click();
const total = (text) => page.getByLabel("Total of both sides").getByText(text, {exact: true}).waitFor();
const title = (text) => page.getByRole("heading", {name: text}).waitFor();
const units = async () => Number(await page.locator(".count b").first().innerText());
async function shot(name) {
  if (!process.env.SHOTS) return;
  await page.waitForTimeout(1800);
  await page.screenshot({path: `${process.env.SHOTS}/${name}.png`});
}

test("one sale, step by step", {timeout: 120_000}, async () => {
  await page.goto(`${server.base}/app/mini-erp/index.html`);
  await title("The shelf is full");
  await total("10,000");
  await shot("w0");
  await press("Take the order");
  await title("wants 2 air-cons");
  await total("10,000");
  await press("Plan the delivery");
  await title("2 air-cons set aside");
  await shot("w2");
  assert.equal(await units(), 10);

  await press("Try to cheat");
  await page.getByText("The books are closed for 2025-12-31. No row was written.").waitFor();
  await shot("w2-refused");
  assert.equal((await erp.balances()).Inventory, 10000);

  await press("Ship the goods");
  await title("The goods left");
  await page.locator(".count b").getByText("8", {exact: true}).waitFor();
  await total("10,000");
  await shot("w3");
  await press("Send the invoice");
  await title("Now it is a sale");
  await total("13,240");
  await shot("w4");
  await press("Collect the payment");
  await title("The debt became money");
  await total("13,240");
  await page.getByText("matches the ERP's own trial balance, 13,240 on both sides").waitFor();
  await shot("w5");
  assert.deepEqual(errors, []);
});

test("an earlier step shows the company as it was", async () => {
  await page.getByRole("button", {name: "1 Order"}).click();
  await title("wants 2 air-cons");
  await total("10,000");
  assert.equal(await units(), 10);
});

test("the rows on the screen are the rows in the tables", async () => {
  await page.getByRole("button", {name: "4 Bill"}).click();
  await title("Now it is a sale");
  const [invoice] = await erp.read("InvoiceSet");
  const grid = page.getByLabel("Rows of ZVBRK");
  for (const value of [invoice.Invoice, invoice.Delivery, invoice.JournalEntry, invoice.NetAmount]) {
    await grid.getByText(value).first().waitFor();
  }
});

test("an order larger than the stock is delivered in part, and orders can be switched", {timeout: 60_000}, async () => {
  await erp.step("StartOver");
  await page.reload();
  await page.getByLabel("Sell", {exact: true}).fill("12");
  await press("Take the order");
  await title("wants 12 air-cons");
  await press("Take another order");
  await page.getByLabel("Material").selectOption("AC-2000");
  await press("Take the order");
  await page.getByText("waits for 2 Cassette air-con 2.5 HP, and none is free").waitFor();
  const [, first] = await erp.read("SalesOrderSet");
  await press(`${first.SalesOrder}, to deliver`);
  await press("Try to cheat");
  await page.getByText("AC-1000: 12 wanted, 10 available. No row was written.").waitFor();
  await press("Plan the 10 that are there");
  await title("10 air-cons set aside");
  await shot("w-part");
  const [item] = await erp.read(`SalesOrderItemSet?$filter=SalesOrder eq '${first.SalesOrder}'`);
  assert.equal(item.OpenQuantity, 2);
});

test("the latest step is in sight on a phone", async () => {
  await page.setViewportSize({width: 390, height: 844});
  await page.reload();
  const latest = page.locator(".line [aria-current]");
  await latest.waitFor();
  await page.waitForTimeout(300);
  const {x, width} = await latest.boundingBox();
  assert.ok(x >= 0 && x + width <= 390, `the step is at ${x}`);
});
