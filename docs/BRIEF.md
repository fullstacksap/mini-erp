Build mini-erp, a small learning ERP, in github.com/fullstacksap/mini-erp. The core is ABAP. Goal: the best free way to see how SAP business processes really work. Long term it covers sell, buy, count and integrate (O2C, P2P, FI, APIs), so stock and FI must be shared by all of them. In this chat, finish milestone M1 only.

OWNERSHIP
- Treat this as your own product, with your name on it. You are the architect, ABAP developer, designer and first user.
- Be strict on accounting, data and tests. Be bold on the experience: how it looks, feels and teaches.
- Before designing screens, study 3 to 5 great learning tools (for example SQL Murder Mystery, Oh My Git!, SQLBolt). Also look at how ERPNext links stock moves to ledger postings. Take ideas, not code or designs. Note what you took in docs/DECISIONS.md.
- It must not look like a generic AI template. Classic screens may feel familiar, but use our own icons, texts and layout.
- Depth beats breadth. One excellent feature is worth more than five average ones.

HOW TO WORK
- I'll be away. Work without asking me. Pick the sensible option and log it in docs/DECISIONS.md.
- This overrides my saved preferences: run everything yourself, including installs, tests, pushes, PRs and merges. Do one real browser check per app and per review round. Keep command output short.
- Run installs, builds and tests in the foreground, not as detached processes.
- Stop and ask only if you can't push to the repo, or if PR 1 fails.
- Don't end your turn between PRs. If you must stop before M1 is done, first schedule a message to this chat that tells you to continue.
- In PR 1, save this whole message as docs/BRIEF.md and the ROADMAP section as docs/ROADMAP.md.
- Keep docs/progress/M1.md current (done, next, known problems) so a new chat can resume.
- Don't sit idle while CI runs. Start the next item on a branch from the current one, and merge in order as each turns green.
- Cache the runtime install and build in CI. If a CI run takes over 10 minutes, speed it up before PR 3.

PLATFORM
- Runtime: oisee/open-steamgate, tag vscode-stable-v0.7.3140, Node 22.18+ or 24. Clone it outside our repo and in CI. Never copy it into our repo.
- Our repo is a "pack": osd-pack.json, src/, src/ddic/, data/, webapp/. Read docs/using-osd.md section 4 first. Use oisee/osg-demo as the pattern, but write our own code.
- Setup: npm ci && npm run bootstrap. Run: OSD_PACKS=<our repo> STG_PORT=8099 npm start. Tests: npm run unit with OSD_PACKS set. Prove that our test classes really ran.
- Known limits: no dynpro, ABAP source must be plain ASCII, no standard tables such as VBAK. Use cl_numberrange_runtime for numbers.
- Use ABAP classes + OData V2 + Fiori, not RAP. RAP support there is still changing.
- UI5 loads from ui5.sap.com. If you can't reach it, test with the @openui5 npm packages and tell me.

RULES
- Business logic lives in ABAP classes, never in the OData, Fiori or React layer.
- Each business step saves completely or not at all, including its FI posting.
- Fictional company: HomeCrew, which sells air-con units. No client data, no copied SAP code or texts. README says it is not affiliated with SAP.

M1 PLAN: one PR each, in this order
1. Skeleton: pack, one class, one passing test, green CI. This proves the platform works.
2. Master data: customers, materials, stock, GL accounts, number ranges, seed data.
3. FI engine: journal header and items, shared by every process. Refuses any document that doesn't balance.
4. Sales order: ZVBAK, ZVBAP, pricing, tax.
5. Delivery and goods issue: reduces stock, posts COGS and inventory.
6. Billing and incoming payment: posts revenue, tax and receivable, then clears it.
7. OData V2 service for all of the above.
8. Fiori apps and launchpad tiles: order, delivery, billing, payment, trial balance.
9. The signature screen, "What changed?": run a business step and watch documents, stock and money move, with the real table rows each step wrote. This is what people should remember and share. Sketch three different concepts, pick the strongest, and say why. Build it in React + TypeScript + Vite, compiled to static files in webapp/, reading the same OData service as Fiori. Real data only.

REVIEW ROUND, after PR 9
Use the app as three people: a beginner who has never seen SAP, a senior SAP consultant, and a developer who just found the repo. Write the 10 weakest things in docs/REVIEW.md, ranked. Fix the top 5 in one PR.

M1 IS DONE WHEN THIS TEST PASSES
Opening: 10 units at cost 1,000. Inventory 10,000 Dr, Equity 10,000 Cr.
Sell 2 units at 1,500 plus 8% tax, then deliver, bill and collect payment.
Expected: stock 8, Bank 3,240, Receivables 0, Inventory 8,000, COGS 2,000, Revenue 3,000 Cr, Tax 240 Cr, Equity 10,000 Cr. Debits = credits = 13,240.
Must be refused: delivering more than the stock, billing twice, an unbalanced document.

GIT
- One branch and one PR per item, 3 to 8 commits each. Each commit is one real idea, with its tests. No filler commits.
- Author and committer: ary(i)ff <141108687+rffgrayson@users.noreply.github.com>. Add yourself only as Co-Authored-By.
- When CI is green, merge it yourself with a merge commit, not squash.
- Never skip, delete or weaken a test to get green. No stubs or fake data presented as working.

DOCS
- README: one screenshot of the signature screen, how to run it, and a 5-minute walkthrough of the sales cycle.
- docs/DECISIONS.md: options, choice, trade-off, and how to explain each one to a client in two sentences.

FINAL REPORT
A table of each item: merged, partial or not started, with PR link and test count. Then what you didn't test, the weakest part in your honest opinion, and the commands for me to run it.

ROADMAP (do not build M2 to M6 in this chat, but don't block them)
M1 CORE. The plan above.
M2 CLASSIC GUI, in src/gui/. Our own t-codes: ZVA01, ZVL01N, ZVF01, ZF28, ZFB03 and a table viewer, built on ZIF_OSD_TRANSACTION (see the runtime's docs/webgui.md). They call the same classes as Fiori, with no logic of their own. Done when the M1 test can be run using only t-codes.
M3 PURCHASING AND CORRECTIONS. PO, goods receipt, supplier invoice, payment, GR/IR clearing, reversals. Done when, after the M1 test, buying 3 units at 1,000 and paying gives stock 11, Inventory 11,000, GR/IR 0, Payables 0, Bank 240, and a reversed document nets to zero.
M4 BTP SIDE, in btp/. A CAP customer portal, an Apache Camel flow that turns XML orders into sales orders with XSLT and Groovy mappings like CPI, an MQTT broker for events, and a TypeScript API layer with keys and rate limits. Label every stand-in with the real SAP service it represents and how it differs. Done when an XML order becomes a sales order, billing sends an event the portal receives, and no message is lost or duplicated if the ERP goes down halfway.
M5 AI, in ai/. A read-only assistant that answers questions about orders and the ledger. Every number must come from an OData call. Done when 10 fixed questions with known answers all pass.
M6 LEARNING. Guided tours and 10 LeetCode-style ABAP challenges in the same React app: broken or missing code, judged by unit tests, with hints and separate solutions. Publish the runtime's browser-only build (npm run web:preview) with our pack inside, so anyone can try it from a link. First check that the licences of everything bundled allow this. Done when a beginner can finish the first tour from that link.
Each milestone keeps its own file: docs/progress/M1.md, M2.md and so on.