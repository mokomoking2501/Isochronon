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
  ["ethercat", "/api/ethercat"],
];
let ethercat = null;
for (const [kind, path] of routes) {
  const response = await fetch(baseUrl + path);
  const text = await response.text();
  if (!response.ok) throw new Error(`${path}: ${response.status} ${text}`);
  const decoded = typed[kind](text);
  if (!decoded || typeof decoded.schema !== "string") {
    throw new Error(`${kind} decoder did not return a typed read model`);
  }
  if (kind === "ethercat") ethercat = decoded;
}
if (!ethercat) throw new Error("EtherCAT read model was not decoded");
const request = typed.ethercatStartGate(
  "node-ethercat-gate",
  ethercat.project_revision_digest,
  ethercat.runnable_digest,
  ethercat.run_control.operation_digest,
  ethercat.target_identity,
);
const actionResponse = await fetch(baseUrl + "/api/ethercat/action", {
  method: "POST",
  headers: { "Content-Type": "application/json" },
  body: request,
});
const actionText = await actionResponse.text();
if (!actionResponse.ok) {
  throw new Error(`/api/ethercat/action: ${actionResponse.status} ${actionText}`);
}
const action = typed.ethercatAction(actionText);
if (action.disposition !== "EtherCatActionBlocked" || action.executed !== false) {
  throw new Error("EtherCAT typed action gate did not remain blocked before execution");
}
console.log(`schema=isochronon.workbench-typed-client-check.v1 status=PASS routes=${routes.length} actions=1 generic_decode=false`);
