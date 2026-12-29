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
