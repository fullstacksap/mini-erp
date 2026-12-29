// ZERP_SRV over HTTP: the M1 test of docs/BRIEF.md, and what a unit test
// cannot show: commit, rollback and restart.
import assert from "node:assert/strict";
import {after, before, beforeEach, test} from "node:test";
import {Server, Service} from "./server.mjs";

const server = new Server(8197);
const erp = new Service(server.base);
before(() => server.start(), {timeout: 180_000});
after(() => server.remove());
beforeEach(() => erp.step("StartOver"));

const stock = async () => (await erp.read("MaterialSet('AC-1000')")).Stock;

test("one sale, from order to payment", async () => {
  assert.equal((await erp.balances()).Inventory, 10000);
  const order = await erp.order("C1000", [["AC-1000", 2]]);
  assert.equal(Number(order.GrossAmount), 3240);
  const {Delivery} = await erp.step("DeliverOrder", {SalesOrder: order.SalesOrder});
  await erp.step("PostGoodsIssue", {Delivery});
  const {Invoice} = await erp.step("BillDelivery", {Delivery});
  const paid = await erp.step("ReceivePayment", {Invoice});
  assert.equal(Number(paid.OpenAmount), 0);

  assert.equal(await stock(), 8);
  assert.deepEqual(await erp.balances(), {"Bank": 3240, "Receivables": 0, "Inventory": 8000,
    "Tax payable": -240, "Equity": -10000, "Revenue": -3000, "Cost of goods sold": 2000});
  const accounts = await erp.read("AccountSet");
  for (const side of ["Debit", "Credit"]) {
    assert.equal(accounts.reduce((sum, account) => sum + Number(account[side]), 0), 13240);
  }
  assert.equal((await erp.read(`SalesOrderSet('${order.SalesOrder}')`)).NextStepText, "Complete");
});

test("refuses more than the stock, and says why", async () => {
  const {SalesOrder} = await erp.order("C1000", [["AC-1000", 11]]);
  await assert.rejects(erp.step("DeliverOrder", {SalesOrder}),
    {status: 400, message: "AC-1000: 11 wanted, 10 available"});
  assert.equal((await erp.read("DeliverySet")).length, 0);
});

test("refuses to bill twice", async () => {
  const {SalesOrder} = await erp.order("C1000", [["AC-1000", 1]]);
  const {Delivery} = await erp.step("DeliverOrder", {SalesOrder});
  await erp.step("PostGoodsIssue", {Delivery});
  await erp.step("BillDelivery", {Delivery});
  await assert.rejects(erp.step("BillDelivery", {Delivery}), {status: 400, message: /was billed by invoice/});
  assert.equal((await erp.read("InvoiceSet")).length, 1);
});

test("a goods issue the ledger refuses gives the stock back", async () => {
  const {SalesOrder} = await erp.order("C1000", [["AC-1000", 2]]);
  const {Delivery} = await erp.step("DeliverOrder", {SalesOrder});
  await assert.rejects(erp.step("PostGoodsIssue", {Delivery, PostingDate: "20251231"}),
    {status: 400, message: "The books are closed for 2025-12-31"});
  assert.equal(await stock(), 10);
  assert.equal((await erp.balances()).Inventory, 10000);
  assert.equal((await erp.read(`DeliverySet('${Delivery}')`)).NextStepText, "To ship");
});

test("filters, sorts, pages and expands", async () => {
  await erp.order("C1000", [["AC-1000", 1]]);
  await erp.order("C1010", [["AC-1000", 3], ["AC-2000", 1]]);
  const found = await erp.read("SalesOrderSet?$filter=NetAmount gt 2000&$expand=to_Items");
  assert.deepEqual(found.map((order) => order.Customer), ["C1010"]);
  assert.equal(found[0].to_Items.results.length, 2);
  const smallest = await erp.read("SalesOrderSet?$orderby=NetAmount&$top=1");
  assert.deepEqual(smallest.map((order) => order.Customer), ["C1000"]);
});

test("a restart keeps the books and goes on counting", async () => {
  const first = await erp.order("C1000", [["AC-1000", 2]]);
  const {Delivery} = await erp.step("DeliverOrder", {SalesOrder: first.SalesOrder});
  await erp.step("PostGoodsIssue", {Delivery});
  await server.stop();
  await server.start();
  assert.equal(await stock(), 8);
  assert.equal((await erp.balances()).Inventory, 8000);
  const second = await erp.order("C1000", [["AC-1000", 1]]);
  assert.equal(Number(second.SalesOrder), Number(first.SalesOrder) + 1);
});
