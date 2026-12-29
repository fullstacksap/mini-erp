# Decisions

Each entry gives the options, the choice, what it costs, and two sentences you can say to a client.

## 1. A pack on open-steamgate, not a fork

- **Options:** write our own ABAP runtime, fork open-steamgate, or build a pack that it loads.
- **Choice:** a pack. The runtime is cloned beside this repo at the tag in `.osd-version`, and nothing of it is copied here.
- **Trade-off:** we depend on a young project and can only use what it supports. Changing the tag is a deliberate step with a test run behind it.
- **To a client:** "We build the business process and rent the platform. When the platform improves we move one version number, and the tests tell us whether anything broke."

## 2. A green run has to prove that our tests ran

- **Options:** trust the exit code, or compare what ran with what is in the source.
- **Choice:** compare. `npm test` reads every `FOR TESTING` method in `src/` and fails if the runtime's log does not name it.
- **Trade-off:** a small script to maintain, with its own tests.
- **To a client:** "A test suite that silently runs nothing also reports success. Ours names every test it expected and stops the release if one is missing."

## 3. Tests run in UTC

- **Options:** the machine's time zone, or a fixed one.
- **Choice:** `TZ=UTC` for the full run. One of the runtime's own tests counts seconds from 1970 in local time and fails in Kuala Lumpur, whose offset was +07:30 then.
- **Trade-off:** we would not notice a time zone bug of our own. Posting dates carry no time, so the risk is small.
- **To a client:** "The same test gives the same answer on every machine. That is what lets us trust a red result."

## 4. Money is rounded on whole sen

- **Options:** let packed fields round, or convert to whole sen first.
- **Choice:** `ZCL_ERP_MONEY` works on whole numbers. The runtime computes decimals in floating point, so 1.255 becomes 1.25 there and 1.26 on an SAP system.
- **Trade-off:** every percentage has to go through one class.
- **To a client:** "One rounding rule, in one place, with a test. A one-cent difference is how reconciliation problems start."

## 5. Only fixed data is seeded from files

- **Options:** seed everything from `data/`, or only what never changes.
- **Choice:** customers, materials, accounts and number ranges come from files. The runtime deletes and reloads those tables at every start, so stock seeded that way would jump back to 10 while the sales and the ledger stayed. Opening stock is posted by ABAP instead, like any other document.
- **Trade-off:** you cannot edit a customer in the app and keep the change. Master data maintenance would need its own tables first.
- **To a client:** "Settings are deployed, transactions are posted. If a restart can change a balance, it was never a balance."

## 6. Number ranges remember their level in the database

- **Options:** use `CL_NUMBERRANGE_RUNTIME` alone, or keep the last number ourselves.
- **Choice:** both. The class hands out numbers, and `ZNRLV` holds the last one used. The class counts in memory here and would hand out number 1 again after a restart.
- **Trade-off:** the first number after a restart skips the used ones by drawing them again. That is instant for thousands of documents and would not suit millions.
- **To a client:** "A gap in document numbers is harmless, and a number used twice is not. We prevent the second and accept the first."

## 7. One door to the database

- **Options:** let each class write its own tables, or send every write through one class.
- **Choice:** `ZCL_ERP_STORE`. It raises on a failed write, never commits, and is the one place that can record what a step wrote.
- **Trade-off:** table names are passed as text, so a typo is found by a test and not by the compiler.
- **To a client:** "Every change to the books passes one checkpoint. That is what makes an audit trail complete rather than hopeful."

## 8. Unit cost is calculated, not stored

- **Options:** store a unit price beside quantity and value, or derive it.
- **Choice:** derive it. Quantity and total value are stored, and the unit cost is one divided by the other: a moving average. When the last unit leaves, it takes all the value that remains.
- **Trade-off:** no standard cost and no price differences yet.
- **To a client:** "We keep two facts and calculate the third. Three stored numbers can contradict each other, two cannot."

## 9. Quantities are whole units

- **Options:** decimals with units of measure, or whole numbers.
- **Choice:** whole numbers. HomeCrew sells air-cons, and half an air-con is a mistake.
- **Trade-off:** selling copper pipe by the metre would need a new type in every item table.
- **To a client:** "The system cannot record half an air-con. A rule the data type enforces needs no training."

## 10. One journal, and everything posts through it

- **Options:** each process writes its own ledger lines, or one class does it for all.
- **Choice:** `ZCL_ERP_JOURNAL=>POST`. It checks the period, every account, every amount and the balance before it writes the first row. Purchasing will use the same method.
- **Trade-off:** a new kind of posting has to fit this shape.
- **To a client:** "There is one gate to the ledger, and it counts both sides before it opens. A sales bug can stop a sale, but it cannot unbalance your books."

## 11. Balances are added up, never stored

- **Options:** keep a running total per account, or add up the journal when asked.
- **Choice:** add it up. ERPNext takes the same view of its ledger entries, and it means the trial balance cannot disagree with the documents behind it.
- **Trade-off:** slow with millions of entries. A real system keeps totals or uses a column store.
- **To a client:** "The balance is the documents, counted. There is no second number to reconcile."

## 12. Accounts are assigned to events

- **Options:** write account numbers in the code, or look them up.
- **Choice:** the code says `COGS` and table `ZT030` says which account that is.
- **Trade-off:** one more table to understand before you can follow a posting.
- **To a client:** "Your accountant can change the chart of accounts without a developer. The process stays the same."

## 13. Receivables is an account of customers

- **Options:** treat it like any account, or require a customer on every item.
- **Choice:** require it. The account and the list of open items are then the same rows, seen two ways.
- **Trade-off:** no manual correction on receivables without naming a customer.
- **To a client:** "If the ledger says customers owe you 3,240, we can say who. The two can never differ, because they are the same data."

## 14. Day one is posted, not loaded

- **Options:** put opening balances straight into the tables, or post them.
- **Choice:** `ZCL_ERP_OPENING` receives the stock and posts inventory against equity through the normal classes. `ZOPBAL` holds the quantities.
- **Trade-off:** somebody has to call it once. The service does that when the journal is empty.
- **To a client:** "Migration uses the same rules as daily business. If the opening balance is wrong, the system refuses it on day one and not at year end."

## 15. Prices belong to a date

- **Options:** one price on the material, or a list of prices with start dates.
- **Choice:** a list. The newest price that has started counts, and the same goes for the tax rate. The order keeps the price it was given.
- **Trade-off:** no discounts or customer prices yet. They would be further rows in the same style.
- **To a client:** "You can enter next year's price today and nobody has to work on New Year's Eve. Orders already taken keep the price that was promised."

## 16. An order is not in the ledger

- **Options:** record something in the books when an order is taken, or not.
- **Choice:** nothing. An order is a promise, and the ledger records what has happened. The journal starts at goods issue.
- **Trade-off:** beginners expect an entry here, so the screens have to say that its absence is right.
- **To a client:** "Your sales figure does not grow when a customer says yes. It grows when you have delivered and billed, and the system makes that visible."

## 17. A delivery and its goods issue are two steps

- **Options:** one button that ships and posts, or a plan followed by the event.
- **Choice:** two. A planned delivery sets units aside so that nobody else can promise them. Goods issue is when they leave, and only then do stock and ledger change.
- **Trade-off:** one more click for the user.
- **To a client:** "Planning a delivery reserves the goods, and shipping it books the cost. If the truck does not leave, your accounts do not have to be corrected."

## 18. A step is saved whole or not at all, and the caller decides

- **Options:** commit inside each class, or leave it to the caller.
- **Choice:** the classes never commit. The OData handler commits a request that worked and rolls back one that failed. A test posts a goods issue into closed books: the stock has already moved when the journal refuses, and after the rollback it is back.
- **Trade-off:** anybody who calls the classes from somewhere new has to do the same.
- **To a client:** "There is no moment where the goods have left and the books do not know. Either both are true or neither is."

## 19. No locks yet

- **Options:** lock stock while a step runs, or rely on the runtime.
- **Choice:** rely on it. open-steamgate handles one request at a time, so two people cannot take the last unit at once.
- **Trade-off:** this is not enough on an SAP system, where requests run side by side. It would need lock objects or `SELECT ... FOR UPDATE` on stock, orders and deliveries before it could go there.
- **To a client:** "This version is safe because it serves one request at a time. Before it serves a hundred users, locking is the first thing to add."

## 20. The invoice keeps the promised price

- **Options:** price the invoice from today's list, or from the order.
- **Choice:** from the order, including its tax rate.
- **Trade-off:** if the tax rate changes between order and invoice, somebody has to decide which one applies. Real tax rules can ask for the rate on the delivery date.
- **To a client:** "What the customer agreed to is what the customer pays. A price change never reaches an order that is already in the house."

## 21. A payment settles one invoice in full

- **Options:** allow part payments and payments for several invoices, or keep it to one invoice, whole.
- **Choice:** one, whole. The payment is a journal entry, and it marks the invoice item as settled instead of deleting it.
- **Trade-off:** no part payments, discounts or overpayments. A different amount is refused rather than guessed at.
- **To a client:** "Every payment points at the invoice it settled. You can always ask why a customer owes nothing."

## 22. The service translates and decides nothing

- **Options:** put checks and calculations where the request arrives, or keep them in the ERP's classes.
- **Choice:** `ZCL_ZERP_DPC_EXT` maps names and hands over. What an order waits for is worked out in `ZCL_ERP_VIEW`, so transactions in a later milestone will show the same answer.
- **Trade-off:** one more layer to read through.
- **To a client:** "The rules live in one place, and every channel asks there. A phone app cannot do something the back office would refuse."

## 23. Steps are functions, not field changes

- **Options:** let a client set `Status = shipped`, or call `PostGoodsIssue`.
- **Choice:** functions. Each one is a business step with its own checks, and it is one unit of work.
- **Trade-off:** less like plain REST, and generic tools need to know the function names.
- **To a client:** "Nobody can mark an order as paid. They can record a payment, and paid is what follows."

## 24. Filtering happens in memory

- **Options:** turn every filter into SQL, or build the rows and filter them in ABAP.
- **Choice:** in memory, in `ZCL_ERP_QUERY`. Many columns are calculated and have no field in a table.
- **Trade-off:** every read builds the whole list. That is fine for hundreds of documents and wrong for hundreds of thousands, where CDS views would do it in the database.
- **To a client:** "It is fast at the size it is built for. We know which part to change first if you grow, and it is one class."

## 25. Fiori apps are written by hand, one component behind five tiles

- **Options:** Fiori Elements, which builds pages from annotations, or freestyle UI5.
- **Choice:** freestyle. Creating an order with its items in one dialog, and one clear button for the next step, are the two things these apps are about. Fiori Elements for OData V2 makes both hard without drafts.
- **Trade-off:** we maintain about 10 small views. Fiori Elements would give variants, export and column settings for free.
- **To a client:** "Standard pages for standard lists, own pages where the work happens. Here the work is the screen."

## 26. Screens show the refusal, they do not repeat the rule

- **Options:** check input in the browser as well, or let the ERP answer.
- **Choice:** the ERP answers, and the screen shows its sentence. "Save order" without a customer brings back "Choose a customer" from ABAP.
- **Trade-off:** one round trip for each mistake.
- **To a client:** "A rule that exists twice will one day exist in two versions. Ours exist once."

## 27. The date comes from the server, in UTC

- **Options:** the browser's date, the server's, or the company's time zone.
- **Choice:** the server's. The runtime keeps its clock in UTC, so in Kuala Lumpur a posting before 8 in the morning carries yesterday's date.
- **Trade-off:** that is wrong for a real company in Malaysia. It needs a company time zone, which M1 does not have.
- **To a client:** "The posting date decides which month a sale belongs to. Before go-live we set your time zone, not the server's."

## 28. "What changed?": two columns that stay level

This is the screen people should remember. Three concepts were sketched:

- **The receipt.** Every step prints a strip of paper with its rows, and the strips form a roll. Honest and cheap, but you read it. You do not see that anything balances.
- **The cut-open shop.** A section through a building: desk, store room, truck, bank. Goods and coins travel between rooms. Lively, but money that travels suggests cash, and most of accounting is not cash.
- **The level.** The ledger as two columns of blocks, debit and credit, with one line across the top.

**Choice:** the level, with the store room and the desk of the second concept beside it. It shows the one idea that beginners miss: some steps make both columns grow, some only swap blocks inside one column, and none can tilt the line. The step log is below it as real rows.

- **Trade-off:** small amounts are hard to see. 240 of tax is a thin stripe next to 10,000 of equity, so every block has a label outside the column.
- **To a client:** "You can watch a posting instead of reading about it. If the line ever tilted, you would see it before your auditor does."

What was taken from others, as ideas:

- **SQL Murder Mystery:** a beginner and an expert use the same data, and nobody needs to register. Here the story and the rows are on one page.
- **Oh My Git!:** its levels act on a real repository. Here every picture is a real posting, and nothing is simulated.
- **SQLBolt:** one small idea per step, with the result right beside it. Its site could not be opened during this work, so this is from general knowledge of it.
- **ERPNext:** each stock movement has ledger entries that point to the same voucher. `ZBKPF-AWKEY` does that here.

## 29. The picture is drawn from the rows

- **Options:** ask the ERP for balances after each step, or rebuild them from the rows it wrote.
- **Choice:** rebuild. `ZCL_ERP_STEP` keeps every field of every written row, in the same unit of work as the step. The page adds them up, and compares the result with the ERP's trial balance in its footer.
- **Trade-off:** the log is larger than the data, and the page loads all of it. After some hundred steps it will be slow and should load in parts.
- **To a client:** "The audit trail is written in the same moment as the posting. It can neither be forgotten nor say something else."

## 30. Built files are in Git

- **Options:** build the React app when the server starts, or commit the result.
- **Choice:** commit `webapp/`. Whoever clones this needs no second toolchain. CI builds it again and fails if it differs.
- **Trade-off:** changes to the app show up twice in a pull request.
- **To a client:** "What was tested is what is delivered, byte for byte."

## 31. Part deliveries are asked for, never assumed

- **Options:** cut a delivery to the stock without a word, refuse it, or let the person choose.
- **Choice:** refuse by default and say what is missing. `Partial` delivers what is there, and the order stays open for the rest.
- **Trade-off:** one more parameter, and one more button when stock is short.
- **To a client:** "The system never quietly sends less than was ordered. Somebody decides, and the rest stays on the list."
