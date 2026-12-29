// The one way in: setup, start and test this pack on open-steamgate.
//
//   node scripts/osd.mjs setup   clone the pinned runtime beside this repo
//   node scripts/osd.mjs start   build and serve on http://localhost:8099
//   node scripts/osd.mjs unit    this pack's ABAP Unit tests only (fast)
//   node scripts/osd.mjs test    the runtime's whole unit run, then prove ours ran
//
// OSD_HOME names another runtime folder, STG_PORT another port.
import {spawnSync} from "node:child_process";
import {existsSync, readFileSync} from "node:fs";
import {dirname, join, resolve} from "node:path";
import {fileURLToPath} from "node:url";
import {missingTests, sourceProblems, testMethodsIn} from "./checks.mjs";

const TAG = readFileSync(new URL("../.osd-version", import.meta.url), "utf8").trim();
const repo = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const home = resolve(process.env.OSD_HOME ?? join(repo, "..", "open-steamgate"));
const env = {...process.env, OSD_PACKS: repo, STG_PORT: process.env.STG_PORT ?? "8099"};

function run(command, args, options = {}) {
  const result = spawnSync(command, args, {
    cwd: home, env, stdio: "inherit", shell: process.platform === "win32" && command === "npm", ...options});
  if (result.error) throw result.error;
  return result;
}

function must(command, args, options) {
  const {status} = run(command, args, options);
  if (status !== 0) process.exit(status ?? 1);
}

function setup() {
  if (!existsSync(join(home, "package.json"))) {
    must("git", ["clone", "--depth", "1", "--branch", TAG,
      "https://github.com/oisee/open-steamgate", home], {cwd: repo});
  }
  must("npm", ["ci", "--no-audit", "--no-fund"]);
  // the runtime alone, so that a cache of it does not depend on our sources
  must("npm", ["run", "bootstrap"], {env: {...env, OSD_PACKS: ""}});
}

function checkSources() {
  const problems = sourceProblems(join(repo, "src"));
  for (const problem of problems) console.error(problem);
  if (problems.length > 0) process.exit(1);
}

function unit() {
  checkSources();
  must("npm", ["run", "transpile"]);
  must(process.execPath, ["--expose-gc", "--import", "./tools/osd-unit-bootstrap.mjs",
    join(repo, "scripts", "unit-mine.mjs"), join(repo, "src")]);
}

function test() {
  checkSources();
  // One of the runtime's own tests counts from 1970 in local time, and fails
  // in zones whose offset has changed since (Kuala Lumpur was +07:30).
  const result = run("npm", ["run", "unit"], {
    env: {...env, TZ: "UTC"}, stdio: ["inherit", "pipe", "inherit"], encoding: "utf8", maxBuffer: 64 * 1024 * 1024});
  const log = result.stdout;
  const expected = testMethodsIn(join(repo, "src"));
  const missing = missingTests(expected, log);
  if (result.status !== 0) {
    console.log(log.split("\n").filter((line) => !/: running /.test(line)).slice(-60).join("\n"));
    process.exit(result.status ?? 1);
  }
  if (expected.length === 0 || missing.length > 0) {
    console.error(`These tests of ours never ran:\n  ${missing.join("\n  ") || "(there are none)"}`);
    process.exit(1);
  }
  const classes = new Set(expected.map((name) => name.split(":")[0]));
  console.log(log.match(/unit: \d+ test methods executed.*/)[0]);
  console.log(`mini-erp: ${expected.length} test methods in ${classes.size} classes, all of them ran`);
}

const commands = {setup, unit, test, start: () => must("npm", ["start"])};
const command = commands[process.argv[2]];
if (!command) {
  console.error(readFileSync(fileURLToPath(import.meta.url), "utf8").split("\n").slice(0, 8).join("\n"));
  process.exit(2);
}
if (process.argv[2] !== "setup" && !existsSync(join(home, "node_modules"))) {
  console.error(`No runtime in ${home}. Run "npm run setup" first.`);
  process.exit(1);
}
command();
