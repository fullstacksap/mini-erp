// Takes docs/what-changed.png: node scripts/shot.mjs
import {dirname, join, resolve} from "node:path";
import {fileURLToPath} from "node:url";
import {openBrowser} from "./browser.mjs";
import {Server, Service} from "./server.mjs";

const server = new Server(8195);
const erp = new Service(server.base);
await server.start();
const {SalesOrder} = await erp.order("C1000", [["AC-1000", 2]]);
const {Delivery} = await erp.step("DeliverOrder", {SalesOrder});
await erp.step("PostGoodsIssue", {Delivery});
await erp.step("BillDelivery", {Delivery});
const browser = await openBrowser();
const page = await browser.newPage({viewport: {width: 1280, height: 1230}});
await page.goto(`${server.base}/app/mini-erp/index.html`);
await page.getByRole("button", {name: "Watch it again"}).click();
await page.waitForTimeout(2500);
await page.screenshot({path: join(resolve(dirname(fileURLToPath(import.meta.url)), ".."), "docs", "what-changed.png")});
await browser.close();
await server.remove();
