# mini-erp

A small ERP you can take apart. Run a business step and watch what it does to documents, stock and money, down to the table rows it wrote.

![The screen "What changed?" after billing an order: both sides of the ledger grew by 3,240](docs/what-changed.png)

It sells air-con units for HomeCrew, a company that does not exist. The business logic is ABAP. It runs on [open-steamgate](https://github.com/oisee/open-steamgate), an open-source ABAP application server, so you need no SAP system.

## Run it

You need Git and Node 22.18 or newer (or 24).

```
git clone https://github.com/fullstacksap/mini-erp
cd mini-erp
npm run setup     # once: puts the runtime in ../open-steamgate, about 2 minutes
npm start         # builds and serves, about 1 minute
```

Then open **http://localhost:8099/app/mini-erp/index.html**. The Fiori apps are at http://localhost:8099/app/flp.html, under Content packs. They load UI5 from ui5.sap.com.

Your data stays in a database file of the runtime. "Start over" deletes every document and goes back to day one.

## One sale in five minutes

Open "What changed?". HomeCrew has 10 air-cons that cost 1,000 each.

1. **Take the order.** Two units at 1,500, plus 8% tax: 3,240. The ledger does not move, because a promise is not an event.
2. **Plan the delivery.** Two units get a tag. They are still on the shelf, but nobody else can be promised them.
3. **Try to cheat: ship them last year.** The books for 2025 are closed. The ERP refuses, and not one row is written, although the stock is moved before the ledger is asked.
4. **Ship the goods.** The shelf shows 8. Their cost, 2,000, moves from Inventory to Cost of goods sold, and both columns keep their height.
5. **Send the invoice.** Now it is a sale. The customer owes 3,240, of which 3,000 is revenue and 240 is tax. Both columns grow.
6. **Collect the payment.** Receivables turns into Bank. The totals stay at 13,240.

Below the picture are the rows each step wrote, with the names their tables and fields have on an SAP system. Click an earlier step to see the company as it was then.

Do the same sale in the Fiori apps and look again: it is the same ERP, so the steps show up here too.

## Look inside

| Where | What |
|---|---|
| `src/zcl_erp_journal.clas.abap` | The one way into the ledger. It refuses anything that does not balance |
| `src/zcl_erp_process.clas.abap` | The steps of the sales cycle, start reading here |
| `src/zcl_erp_step.clas.abap` | How a step remembers what it wrote |
| `src/zerp.stg.yaml` | The OData V2 service, `ZERP_SRV` |
| `fiori/` | Five Fiori apps |
| `app/` | "What changed?" in React. `npm run build` there writes `webapp/` |
| `docs/DECISIONS.md` | Why it is built this way, and how to explain it to a client |
| `docs/ROADMAP.md` | What comes next |

`npm run unit` runs this project's ABAP Unit tests. `npm test` runs everything, including the runtime's own tests and three browser tests that need Chrome.

## Not affiliated with SAP

This is an independent learning project. It is not made, endorsed or supported by SAP SE, and it contains no SAP code, texts or data. SAP, ABAP and Fiori are trademarks of SAP SE. Table and field names are mentioned so that you can find your way on a real system.

MIT licensed. The fonts and React keep their own licences, see `webapp/licenses/`.
