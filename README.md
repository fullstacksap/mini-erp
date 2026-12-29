# mini-erp

A small ERP you can take apart. It sells air-con units for HomeCrew, a company that does not exist, and shows what each step does to documents, stock and money.

The business logic is ABAP. It runs on [open-steamgate](https://github.com/oisee/open-steamgate), an open-source ABAP application server, so you need no SAP system.

**Status:** under construction. [docs/progress/M1.md](docs/progress/M1.md) says what works today.

## Run it

You need Git and Node 22.18 or newer (or 24).

```
git clone https://github.com/fullstacksap/mini-erp
cd mini-erp
npm run setup     # once: puts the runtime in ../open-steamgate, about 2 minutes
npm start         # http://localhost:8099/app/flp.html
```

`npm run unit` runs this project's ABAP Unit tests. `npm test` runs the runtime's too, which is what CI does.

## Not affiliated with SAP

This is an independent learning project. It is not made, endorsed or supported by SAP SE, and it contains no SAP code, texts or data. SAP and ABAP are trademarks of SAP SE.

MIT licensed.
