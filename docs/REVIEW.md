# Review of M1

The app was used as three people: a beginner who has never seen SAP, a senior SAP consultant, and a developer who just found the repo. The developer started from a fresh clone and followed the README. These are the ten weakest things, worst first. The top five are fixed in the pull request that added this file.

| # | Who | What was weak | State |
|---|---|---|---|
| 1 | Beginner | After a second order, the first one could not be continued. The screen only knew the latest order | Fixed: other open orders are listed, and a click picks one |
| 2 | Beginner | An order for 12 units was a dead end. The ERP refused the delivery and nothing said what to do | Fixed: "Plan the 10 that are there" delivers a part. If nothing is free, the page says what the order waits for |
| 3 | Consultant | The debit column was called "what the company has". Cost of goods sold is there too, and that is gone | Fixed: "where the money is, or went" |
| 4 | Consultant | "MSEG on an SAP system" is only half true today. S/4HANA keeps stock movements in MATDOC and the journal in ACDOCA as well | Fixed: the table names say so |
| 5 | Beginner | On a phone the latest step was out of sight, at the right end of the line | Fixed: the line scrolls to the step you look at |
| 6 | Consultant | Posting dates are UTC. In Kuala Lumpur a sale before 8:00 is posted to the day before, which can be the wrong month | Open. Needs a company time zone (decision 27) |
| 7 | Consultant | A mistake cannot be corrected. There is no reversal, only "Start over" | Open. Planned for M3 |
| 8 | Developer | A database from before the step log shows an empty page in "What changed?", without a hint | Open. Only affects commits before pull request 9; "Start over" in the service repairs it |
| 9 | Developer | Every read builds whole lists, and "What changed?" loads the complete step log. It will get slow after some hundred steps | Open (decisions 24 and 29) |
| 10 | Consultant | No locks. Two requests at the same moment could promise the same unit on a system that runs them side by side | Open. Safe here, because the runtime serves one request at a time (decision 19) |

What held up: the README's commands work from a clean clone, data survives a restart, and every refusal named its reason.
