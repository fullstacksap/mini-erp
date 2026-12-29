// What a green run has to prove, kept apart from the running of it.
import {readdirSync, readFileSync} from "node:fs";
import {join} from "node:path";

function filesIn(folder) {
  return readdirSync(folder, {recursive: true}).map((name) => join(folder, name));
}

/** "ZCL_X: ltcl_y->method" for every FOR TESTING method in the sources */
export function testMethodsIn(folder) {
  const found = [];
  for (const file of filesIn(folder).filter((name) => name.endsWith(".clas.testclasses.abap"))) {
    const object = file.replace(/^.*[\\/]/, "").replace(".clas.testclasses.abap", "").toUpperCase();
    let local;
    for (const line of readFileSync(file, "utf8").split("\n")) {
      local = /^\s*CLASS\s+(\w+)\s+DEFINITION/i.exec(line)?.[1] ?? local;
      const method = /^\s*METHODS\s+(\w+)\s+FOR\s+TESTING/i.exec(line)?.[1];
      if (method) found.push(`${object}: ${local}->${method}`.toLowerCase());
    }
  }
  return found;
}

/** the expected tests that the runtime's log does not report as run */
export function missingTests(expected, log) {
  const ran = new Set();
  for (const line of log.split("\n")) {
    const match = /^(\S+): running (\S+->\S+)$/.exec(line.trim());
    if (match) ran.add(`${match[1]}: ${match[2]}`.toLowerCase());
  }
  return expected.filter((name) => !ran.has(name));
}

/** ABAP that would not survive the trip to a system */
export function sourceProblems(folder) {
  const problems = [];
  for (const file of filesIn(folder).filter((name) => /\.(abap|xml|yaml)$/.test(name))) {
    readFileSync(file, "utf8").split("\n").forEach((line, index) => {
      if (/[^\t\x20-\x7e]/.test(line)) problems.push(`${file}:${index + 1}: not plain ASCII`);
    });
  }
  return problems;
}
