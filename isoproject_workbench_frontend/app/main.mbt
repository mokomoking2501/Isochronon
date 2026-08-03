///|
fn decode_project(text : String) -> String {
  @api.encode_project_response(try! @api.decode_project_response(text))
}

///|
fn decode_run(text : String) -> String {
  @api.encode_run_response(try! @api.decode_run_response(text))
}

///|
fn decode_artifact(text : String) -> String {
  @api.encode_artifact_response(try! @api.decode_artifact_response(text))
}

///|
fn decode_host(text : String) -> String {
  @api.encode_host_response(try! @api.decode_host_response(text))
}

///|
fn decode_verification(text : String) -> String {
  @api.encode_verification_response(
    try! @api.decode_verification_response(text),
  )
}

///|
fn decode_production_admission(text : String) -> String {
  @api.encode_production_admission_response(
    try! @api.decode_production_admission_response(text),
  )
}

///|
fn start_request(session_id : String, activated_digest : String) -> String {
  @api.encode_start_request({
    schema: "isochronon.workbench.start-run.v1",
    session_id,
    expected_activated_digest: activated_digest,
  })
}

///|
fn poll_request(session_id : String) -> String {
  @api.encode_poll_request({
    schema: "isochronon.workbench.poll-run.v1",
    session_id,
  })
}

///|
fn cancel_request(session_id : String, reason : String) -> String {
  @api.encode_cancel_request({
    schema: "isochronon.workbench.cancel-run.v1",
    session_id,
    reason,
  })
}

///|
extern "js" fn install_workbench(
  project_decoder : (String) -> String,
  run_decoder : (String) -> String,
  artifact_decoder : (String) -> String,
  host_decoder : (String) -> String,
  verification_decoder : (String) -> String,
  production_admission_decoder : (String) -> String,
  start_builder : (String, String) -> String,
  poll_builder : (String) -> String,
  cancel_builder : (String, String) -> String,
) -> Unit =
  #|function(projectDecoder, runDecoder, artifactDecoder, hostDecoder, verificationDecoder, productionAdmissionDecoder, startBuilder, pollBuilder, cancelBuilder) {
  #|  "use strict";
  #|  const typed = Object.freeze({
  #|    project: text => JSON.parse(projectDecoder(text)),
  #|    run: text => JSON.parse(runDecoder(text)),
  #|    artifact: text => JSON.parse(artifactDecoder(text)),
  #|    host: text => JSON.parse(hostDecoder(text)),
  #|    verification: text => JSON.parse(verificationDecoder(text)),
  #|    productionAdmission: text => JSON.parse(productionAdmissionDecoder(text)),
  #|    start: (sessionId, digest) => startBuilder(sessionId, digest),
  #|    poll: sessionId => pollBuilder(sessionId),
  #|    cancel: (sessionId, reason) => cancelBuilder(sessionId, reason),
  #|  });
  #|  globalThis.IsochrononWorkbenchTyped = typed;
  #|  if (typeof document !== "object" || document === null) return;
  #|  document.title = "Isochronon Workbench";
  #|  document.body.innerHTML = `
  #|    <main class="shell">
  #|      <header>
  #|        <div><h1>Isochronon Workbench</h1><p>Project truth, selected execution and one terminal artifact.</p></div>
  #|        <div class="actions">
  #|          <button id="refresh">Refresh</button>
  #|          <button id="start">Start</button>
  #|          <button id="poll">Poll</button>
  #|          <button id="cancel">Cancel</button>
  #|        </div>
  #|      </header>
  #|      <p id="status" role="status">Loading typed read models…</p>
  #|      <section class="grid">
  #|        <article><h2>Project</h2><pre id="project"></pre></article>
  #|        <article><h2>Run</h2><pre id="run"></pre></article>
  #|        <article><h2>Artifact</h2><pre id="artifact"></pre></article>
  #|        <article><h2>Host</h2><pre id="host"></pre></article>
  #|        <article><h2>Verification</h2><pre id="verification"></pre></article>
  #|        <article><h2>Production Admission</h2><pre id="production-admission"></pre></article>
  #|      </section>
  #|    </main>`;
  #|  const style = document.createElement("style");
  #|  style.textContent = `
  #|    :root{font-family:Inter,"Segoe UI",sans-serif;color:#17212b;background:#eef2f4}
  #|    *{box-sizing:border-box}body{margin:0}.shell{max-width:1500px;margin:auto;padding:24px}
  #|    header{display:flex;justify-content:space-between;gap:24px;align-items:center}
  #|    h1{margin:0;font-size:24px}header p{margin:5px 0 0;color:#5b6670}
  #|    .actions{display:flex;gap:8px;flex-wrap:wrap}button{padding:8px 14px;border:1px solid #70808c;border-radius:5px;background:#fff;cursor:pointer}
  #|    button:hover{border-color:#00747a;background:#eefafa}#status{min-height:24px;color:#28626a}
  #|    .grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px}
  #|    article{min-width:0;border:1px solid #cbd4da;border-radius:8px;background:#fff;box-shadow:0 2px 9px #1b2a3510}
  #|    h2{margin:0;padding:12px 14px;border-bottom:1px solid #d8dfe3;font-size:14px}
  #|    pre{min-height:220px;max-height:48vh;margin:0;padding:14px;overflow:auto;font:11px/1.45 Consolas,monospace;white-space:pre-wrap;overflow-wrap:anywhere}
  #|    @media(max-width:850px){header{align-items:flex-start;flex-direction:column}.grid{grid-template-columns:1fr}.shell{padding:14px}}
  #|  `;
  #|  document.head.appendChild(style);
  #|  const state = { project: null, run: null, artifact: null, host: null, verification: null, productionAdmission: null };
  #|  const byId = id => document.getElementById(id);
  #|  const show = (id, value) => { byId(id).textContent = JSON.stringify(value, null, 2); };
  #|  const setStatus = (text, error = false) => { byId("status").textContent = text; byId("status").style.color = error ? "#a22f2f" : "#28626a"; };
  #|  async function exact(path, decoder, init) {
  #|    const response = await fetch(path, init);
  #|    const text = await response.text();
  #|    if (!response.ok) throw new Error(`${response.status} ${text}`);
  #|    return decoder(text);
  #|  }
  #|  async function refresh() {
  #|    const [project, run, artifact, host, verification, productionAdmission] = await Promise.all([
  #|      exact("/api/project", typed.project),
  #|      exact("/api/run?cursor=1", typed.run),
  #|      exact("/api/artifact", typed.artifact),
  #|      exact("/api/host", typed.host),
  #|      exact("/api/verification", typed.verification),
  #|      exact("/api/production-admission", typed.productionAdmission),
  #|    ]);
  #|    Object.assign(state, { project, run, artifact, host, verification, productionAdmission });
  #|    show("project", project); show("run", run); show("artifact", artifact); show("host", host); show("verification", verification); show("production-admission", productionAdmission);
  #|    setStatus(`revision ${project.revision} · ${run.state} · composition ${project.composition_digest.slice(0,12)}`);
  #|  }
  #|  async function post(path, body, decoder) {
  #|    return exact(path, decoder, { method: "POST", headers: {"Content-Type":"application/json"}, body });
  #|  }
  #|  byId("refresh").onclick = () => refresh().catch(error => setStatus(String(error), true));
  #|  byId("start").onclick = async () => {
  #|    try {
  #|      const session = `browser-${Date.now()}`;
  #|      state.run = await post("/api/run/start", typed.start(session, state.project.activated_digest), typed.run);
  #|      show("run", state.run); setStatus(`started ${session}`);
  #|    } catch (error) { setStatus(String(error), true); }
  #|  };
  #|  byId("poll").onclick = async () => {
  #|    try {
  #|      if (!state.run?.session_id) throw new Error("no session");
  #|      state.run = await post("/api/run/poll", typed.poll(state.run.session_id), typed.run);
  #|      show("run", state.run); await refresh();
  #|    } catch (error) { setStatus(String(error), true); }
  #|  };
  #|  byId("cancel").onclick = async () => {
  #|    try {
  #|      if (!state.run?.session_id) throw new Error("no session");
  #|      state.run = await post("/api/run/cancel", typed.cancel(state.run.session_id, "browser-cancelled"), typed.run);
  #|      show("run", state.run); await refresh();
  #|    } catch (error) { setStatus(String(error), true); }
  #|  };
  #|  refresh().catch(error => setStatus(String(error), true));
  #|}

///|
fn main {
  install_workbench(
    decode_project, decode_run, decode_artifact, decode_host, decode_verification,
    decode_production_admission, start_request, poll_request, cancel_request,
  )
}
