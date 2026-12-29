// Chrome, driven by the Playwright that the runtime already installs.
import {createRequire} from "node:module";
import {dirname, join, resolve} from "node:path";
import {fileURLToPath} from "node:url";

const repo = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const home = resolve(process.env.OSD_HOME ?? join(repo, "..", "open-steamgate"));

export async function openBrowser() {
  const {chromium} = createRequire(join(home, "package.json"))("playwright");
  const proxy = process.env.HTTPS_PROXY ?? process.env.https_proxy;
  return chromium.launch({channel: "chrome",
    ...(proxy ? {proxy: {server: proxy, bypass: "localhost,127.0.0.1"}} : {})});
}
