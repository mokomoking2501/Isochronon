import { pathToFileURL } from "node:url";

const [bundlePath, baseUrl] = process.argv.slice(2);
if (!bundlePath || !baseUrl) {
  throw new Error("usage: node check-workbench-typed-client.mjs <frontend.js> <base-url>");
}
await import(pathToFileURL(bundlePath).href);
const typed = globalThis.IsochrononWorkbenchTyped;
if (!typed) throw new Error("typed Workbench bridge was not installed");

const routes = [
  ["project", "/api/project"],
  ["run", "/api/run?cursor=1"],
  ["artifact", "/api/artifact"],
  ["host", "/api/host"],
  ["verification", "/api/verification"],
  ["productionAdmission", "/api/production-admission"],
];
for (const [kind, path] of routes) {
  const response = await fetch(baseUrl + path);
  const text = await response.text();
  if (!response.ok) throw new Error(`${path}: ${response.status} ${text}`);
  const decoded = typed[kind](text);
  if (!decoded || typeof decoded.schema !== "string") {
    throw new Error(`${kind} decoder did not return a typed read model`);
  }
}
console.log(`schema=isochronon.workbench-typed-client-check.v1 status=PASS routes=${routes.length} generic_decode=false`);
