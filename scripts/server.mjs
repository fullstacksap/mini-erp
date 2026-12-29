// A runtime of its own for a test: its own port, its own database file.
import {spawn} from "node:child_process";
import {mkdtempSync, rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {dirname, join, resolve} from "node:path";
import {fileURLToPath} from "node:url";

const repo = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const home = resolve(process.env.OSD_HOME ?? join(repo, "..", "open-steamgate"));

export class Server {
  constructor(port) {
    this.base = `http://localhost:${port}`;
    this.port = port;
    this.folder = mkdtempSync(join(tmpdir(), "mini-erp-"));
  }

  /** serves the live generation; run the transpile before */
  async start() {
    let log = "";
    this.child = spawn(process.execPath, ["test/run.mjs"], {cwd: home, stdio: ["ignore", "pipe", "pipe"],
      env: {...process.env, OSD_PACKS: repo, STG_PORT: String(this.port),
        STG_DB_PATH: join(this.folder, "erp.sqlite")}});
    this.child.stdout.on("data", (text) => { log += text; });
    this.child.stderr.on("data", (text) => { log += text; });
    for (let i = 0; i < 240; i++) {
      if (this.child.exitCode !== null) break;
      const ready = await fetch(`${this.base}/sap/opu/odata/sap/ZERP_SRV/$metadata`).then((r) => r.ok, () => false);
      if (ready) return;
      await new Promise((done) => setTimeout(done, 500));
    }
    throw new Error(`the server did not start:\n${log.slice(-3000)}`);
  }

  async stop() {
    if (this.child && this.child.exitCode === null) {
      const gone = new Promise((done) => this.child.once("exit", done));
      this.child.kill("SIGTERM");
      await gone;
    }
  }

  async remove() {
    await this.stop();
    rmSync(this.folder, {recursive: true, force: true});
  }
}

/** ZERP_SRV over HTTP, the way any client would use it */
export class Service {
  constructor(base) {
    this.root = `${base}/sap/opu/odata/sap/ZERP_SRV`;
  }

  async send(method, path, body) {
    const response = await fetch(`${this.root}/${path}`, {method,
      headers: {accept: "application/json", "content-type": "application/json", "x-csrf-token": "any"},
      body: body === undefined ? undefined : JSON.stringify(body)});
    const text = await response.text();
    const json = text === "" ? undefined : JSON.parse(text);
    if (!response.ok) {
      const error = new Error(json?.error?.message?.value ?? text);
      error.status = response.status;
      throw error;
    }
    return json?.d?.results ?? json?.d;
  }

  read(path) {
    return this.send("GET", path);
  }

  step(name, parameters = {}) {
    const query = Object.entries(parameters).map(([key, value]) => `${key}='${value}'`).join("&");
    return this.send("POST", `${name}${query ? "?" + query : ""}`);
  }

  order(customer, items) {
    return this.send("POST", "SalesOrderSet", {Customer: customer,
      to_Items: items.map(([material, quantity]) => ({Material: material, Quantity: quantity}))});
  }

  /** {Bank: 3240, "Tax payable": -240, ...}: debit minus credit */
  async balances() {
    const accounts = await this.read("AccountSet");
    return Object.fromEntries(accounts.map((a) => [a.Name, Number(a.Debit) - Number(a.Credit)]));
  }
}
