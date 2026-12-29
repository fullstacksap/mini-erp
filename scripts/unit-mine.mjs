// This pack's ABAP Unit tests on the generation that is live. Runs with the
// runtime folder as its working directory; scripts/osd.mjs starts it.
import {readFileSync} from "node:fs";
import {join, resolve} from "node:path";
import {pathToFileURL} from "node:url";
import {testMethodsIn} from "./checks.mjs";

const {harnessEntries, runAll} = await import(pathToFileURL(resolve("tools/osd-unit-all.mjs")).href);
const output = resolve("output");
const expected = testMethodsIn(process.argv[2]);
const ours = new Set(expected.map((name) => name.split(":")[0].toUpperCase()));
const entries = harnessEntries(readFileSync(join(output, "index.mjs"), "utf8"))
  .filter((entry) => ours.has(entry.objectName.toUpperCase()));
const lines = [];
const {ran, failed} = await runAll(entries,
  (file) => import(pathToFileURL(join(output, file)).href), {log: (line) => lines.push(line)});
if (failed.length > 0) {
  console.log(lines.filter((line) => /FAILED|msg:|actual:|expected:|at: |Error/.test(line)).join("\n"));
}
console.log(`mini-erp: ${ran} of ${expected.length} test methods ran, ${failed.length} failed`);
process.exit(failed.length === 0 && ran === expected.length ? 0 : 1);
