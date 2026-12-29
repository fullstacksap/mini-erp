import assert from "node:assert/strict";
import {mkdtempSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {afterEach, beforeEach, test} from "node:test";
import {missingTests, sourceProblems, testMethodsIn} from "./checks.mjs";

let folder;
beforeEach(() => { folder = mkdtempSync(join(tmpdir(), "mini-erp-")); });
afterEach(() => rmSync(folder, {recursive: true}));

test("a test method that did not run is named", () => {
  writeFileSync(join(folder, "zcl_a.clas.testclasses.abap"),
    "CLASS ltcl_a DEFINITION FOR TESTING.\n  METHODS one FOR TESTING.\n  METHODS two FOR TESTING RAISING zcx.\n  METHODS helper.\nENDCLASS.");
  const expected = testMethodsIn(folder);
  assert.deepEqual(expected, ["zcl_a: ltcl_a->one", "zcl_a: ltcl_a->two"]);
  const log = "ZCL_A: running ltcl_a->one\nZCL_A: running ltcl_a->two, skipped due to configuration";
  assert.deepEqual(missingTests(expected, log), ["zcl_a: ltcl_a->two"]);
});

test("source that is not plain ASCII is refused with its line", () => {
  writeFileSync(join(folder, "zcl_a.clas.abap"), "* fine\n* caf\u00e9");
  assert.equal(sourceProblems(folder).length, 1);
  assert.match(sourceProblems(folder)[0], /zcl_a\.clas\.abap:2/);
});
