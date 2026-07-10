///|
/// Private browser assets for the E5 engineering workbench.

///|
let workbench_index_html : String =
  #|<!doctype html>
  #|<html lang="en">
  #|  <head>
  #|    <meta charset="utf-8" />
  #|    <meta name="viewport" content="width=device-width, initial-scale=1" />
  #|    <meta name="color-scheme" content="light" />
  #|    <title>IsoProject Workbench</title>
  #|    <style>
  #|      :root {
  #|        font-family: Inter, "Segoe UI", Arial, sans-serif;
  #|        color: #20252c;
  #|        background: #eef1f4;
  #|        font-synthesis: none;
  #|      }
  #|      * { box-sizing: border-box; }
  #|      html, body { margin: 0; min-height: 100%; }
  #|      body { min-width: 320px; background: #eef1f4; }
  #|      button, input { font: inherit; }
  #|      button:focus-visible { outline: 2px solid #007c83; outline-offset: 2px; }
  #|      .workbench {
  #|        min-height: 100vh;
  #|        display: grid;
  #|        grid-template-rows: 58px minmax(0, 1fr) 30px;
  #|      }
  #|      .topbar {
  #|        display: flex;
  #|        align-items: center;
  #|        justify-content: space-between;
  #|        gap: 16px;
  #|        padding: 0 16px;
  #|        border-bottom: 1px solid #cbd1d8;
  #|        background: #ffffff;
  #|      }
  #|      .brand {
  #|        min-width: 0;
  #|        display: flex;
  #|        align-items: center;
  #|        gap: 10px;
  #|      }
  #|      .brand-mark {
  #|        width: 28px;
  #|        height: 28px;
  #|        flex: 0 0 28px;
  #|        display: grid;
  #|        grid-template-columns: 1fr 1fr;
  #|        grid-template-rows: 1fr 1fr;
  #|        gap: 3px;
  #|      }
  #|      .brand-mark span { border: 1px solid #17575c; background: #d9eff0; }
  #|      .brand-mark span:nth-child(2) { background: #176b70; }
  #|      .brand-mark span:nth-child(3) { background: #efb34c; border-color: #9b6c18; }
  #|      .brand-title { min-width: 0; }
  #|      .brand-title strong {
  #|        display: block;
  #|        overflow: hidden;
  #|        text-overflow: ellipsis;
  #|        white-space: nowrap;
  #|        font-size: 15px;
  #|        line-height: 1.25;
  #|      }
  #|      .brand-title span {
  #|        display: block;
  #|        overflow: hidden;
  #|        text-overflow: ellipsis;
  #|        white-space: nowrap;
  #|        color: #69727d;
  #|        font-size: 11px;
  #|        line-height: 1.35;
  #|      }
  #|      .top-tools { display: flex; align-items: center; justify-content: flex-end; gap: 8px; flex-wrap: wrap; }
  #|      .status-chip {
  #|        display: inline-flex;
  #|        align-items: center;
  #|        gap: 6px;
  #|        min-height: 28px;
  #|        padding: 4px 8px;
  #|        border: 1px solid #c8ced5;
  #|        border-radius: 5px;
  #|        background: #f7f8fa;
  #|        color: #424b55;
  #|        font-size: 12px;
  #|        white-space: nowrap;
  #|      }
  #|      .status-dot { width: 7px; height: 7px; border-radius: 50%; background: #b37a17; }
  #|      .status-chip.connected .status-dot { background: #147a4c; }
  #|      .status-chip.blocked .status-dot { background: #b63b32; }
  #|      .icon-button {
  #|        width: 32px;
  #|        height: 32px;
  #|        display: inline-grid;
  #|        place-items: center;
  #|        border: 1px solid #aeb6c0;
  #|        border-radius: 5px;
  #|        background: #ffffff;
  #|        color: #27313a;
  #|        cursor: pointer;
  #|        font-size: 19px;
  #|        line-height: 1;
  #|      }
  #|      .icon-button:hover { border-color: #08757c; background: #edf8f8; }
  #|      .icon-button:disabled { cursor: wait; opacity: 0.5; }
  #|      .workspace {
  #|        min-height: 0;
  #|        display: grid;
  #|        grid-template-columns: minmax(230px, 290px) minmax(470px, 1fr) minmax(300px, 360px);
  #|        background: #ffffff;
  #|      }
  #|      .pane { min-width: 0; min-height: 0; overflow: auto; background: #ffffff; }
  #|      .explorer { border-right: 1px solid #d2d7dd; }
  #|      .inspector { border-left: 1px solid #d2d7dd; background: #f8f9fa; }
  #|      .pane-header {
  #|        min-height: 46px;
  #|        display: flex;
  #|        align-items: center;
  #|        justify-content: space-between;
  #|        gap: 10px;
  #|        padding: 10px 14px;
  #|        border-bottom: 1px solid #d9dde2;
  #|        background: #f7f8f9;
  #|      }
  #|      .pane-header h1, .pane-header h2 {
  #|        margin: 0;
  #|        font-size: 13px;
  #|        font-weight: 650;
  #|      }
  #|      .count-label { color: #6a737d; font-size: 11px; white-space: nowrap; }
  #|      .project-meta {
  #|        padding: 11px 14px;
  #|        border-bottom: 1px solid #e0e4e8;
  #|      }
  #|      .project-meta strong { display: block; font-size: 13px; line-height: 1.35; }
  #|      .project-meta span { display: block; margin-top: 2px; color: #6b747e; font-size: 11px; }
  #|      .tree { margin: 0; padding: 7px 0 18px; list-style: none; }
  #|      .tree-item { position: relative; }
  #|      .tree-row {
  #|        width: 100%;
  #|        min-height: 36px;
  #|        display: grid;
  #|        grid-template-columns: 22px minmax(0, 1fr) 8px;
  #|        align-items: center;
  #|        gap: 7px;
  #|        padding: 5px 12px 5px calc(12px + var(--depth, 0) * 18px);
  #|        border: 0;
  #|        border-left: 3px solid transparent;
  #|        background: transparent;
  #|        color: inherit;
  #|        text-align: left;
  #|        cursor: pointer;
  #|      }
  #|      .tree-row:hover { background: #f0f4f5; }
  #|      .tree-row[aria-selected="true"] { border-left-color: #08757c; background: #e3f1f1; }
  #|      .node-glyph {
  #|        width: 20px;
  #|        height: 20px;
  #|        display: grid;
  #|        place-items: center;
  #|        border: 1px solid #7e8994;
  #|        border-radius: 4px;
  #|        background: #ffffff;
  #|        color: #45505b;
  #|        font-size: 9px;
  #|        font-weight: 700;
  #|      }
  #|      .node-glyph.axis { border-color: #a46d12; background: #fff3d7; color: #754a05; }
  #|      .node-copy { min-width: 0; }
  #|      .node-copy strong, .node-copy span { display: block; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  #|      .node-copy strong { font-size: 12px; font-weight: 600; }
  #|      .node-copy span { margin-top: 1px; color: #747d87; font-size: 10px; }
  #|      .node-state { width: 7px; height: 7px; border-radius: 50%; background: #147a4c; }
  #|      .monitor { display: grid; grid-template-rows: auto auto minmax(0, 1fr); }
  #|      .metrics {
  #|        display: grid;
  #|        grid-template-columns: repeat(4, minmax(90px, 1fr));
  #|        border-bottom: 1px solid #d9dde2;
  #|      }
  #|      .metric { min-width: 0; padding: 11px 14px; border-right: 1px solid #e0e4e8; }
  #|      .metric:last-child { border-right: 0; }
  #|      .metric span { display: block; color: #6f7781; font-size: 10px; text-transform: uppercase; }
  #|      .metric strong { display: block; margin-top: 4px; font-size: 18px; line-height: 1; }
  #|      .metric strong.good { color: #136d45; }
  #|      .metric strong.pending { color: #9a6710; }
  #|      .table-wrap { min-height: 0; overflow: auto; }
  #|      .task-table { width: 100%; border-collapse: collapse; table-layout: fixed; }
  #|      .task-table th {
  #|        position: sticky;
  #|        top: 0;
  #|        z-index: 1;
  #|        padding: 9px 12px;
  #|        border-bottom: 1px solid #cfd5db;
  #|        background: #f5f7f8;
  #|        color: #616a74;
  #|        font-size: 10px;
  #|        font-weight: 650;
  #|        text-align: left;
  #|        text-transform: uppercase;
  #|      }
  #|      .task-table td {
  #|        padding: 11px 12px;
  #|        border-bottom: 1px solid #e2e6ea;
  #|        color: #313942;
  #|        font-size: 12px;
  #|        vertical-align: middle;
  #|        overflow-wrap: anywhere;
  #|      }
  #|      .task-name strong { display: block; font-size: 12px; }
  #|      .task-name span { display: block; margin-top: 2px; color: #727b84; font-size: 10px; }
  #|      .badge {
  #|        display: inline-flex;
  #|        align-items: center;
  #|        min-height: 22px;
  #|        max-width: 100%;
  #|        padding: 2px 7px;
  #|        border: 1px solid #bdc5cd;
  #|        border-radius: 4px;
  #|        background: #f4f6f7;
  #|        color: #46515b;
  #|        font-size: 10px;
  #|        white-space: normal;
  #|      }
  #|      .badge.configured { border-color: #78a990; background: #eaf5ef; color: #17633f; }
  #|      .badge.not-observed { border-color: #d1ab66; background: #fff5df; color: #77500b; }
  #|      .inspector-body { padding: 14px; }
  #|      .selection-title { margin: 0; font-size: 15px; line-height: 1.35; overflow-wrap: anywhere; }
  #|      .selection-subtitle { margin: 3px 0 14px; color: #6d7680; font-size: 11px; overflow-wrap: anywhere; }
  #|      .details { margin: 0; display: grid; grid-template-columns: minmax(92px, auto) minmax(0, 1fr); gap: 8px 10px; }
  #|      .details dt { color: #707984; font-size: 10px; text-transform: uppercase; }
  #|      .details dd { margin: 0; font-size: 11px; overflow-wrap: anywhere; }
  #|      .section-label {
  #|        margin: 20px 0 8px;
  #|        padding-top: 12px;
  #|        border-top: 1px solid #d9dde2;
  #|        color: #5d6670;
  #|        font-size: 10px;
  #|        font-weight: 700;
  #|        text-transform: uppercase;
  #|      }
  #|      .boundary-list { display: grid; gap: 7px; }
  #|      .boundary-row { display: flex; align-items: center; justify-content: space-between; gap: 10px; font-size: 11px; }
  #|      .boundary-value { color: #77500b; font-weight: 600; text-align: right; }
  #|      .live-controls { min-width: 0; }
  #|      .live-form { display: grid; gap: 10px; }
  #|      .control-field { min-width: 0; display: grid; gap: 4px; color: #606a74; font-size: 10px; font-weight: 650; text-transform: uppercase; }
  #|      .control-field input {
  #|        width: 100%;
  #|        min-width: 0;
  #|        min-height: 32px;
  #|        padding: 6px 8px;
  #|        border: 1px solid #aeb6c0;
  #|        border-radius: 4px;
  #|        background: #ffffff;
  #|        color: #27313a;
  #|        font-family: Consolas, "Courier New", monospace;
  #|        font-size: 11px;
  #|        text-transform: none;
  #|      }
  #|      .control-field input[readonly] { background: #edf0f2; color: #56616c; }
  #|      .control-field input:focus { outline: 2px solid #007c83; outline-offset: 1px; }
  #|      .allow-row { display: flex; align-items: center; gap: 8px; color: #3f4953; font-size: 11px; font-weight: 650; }
  #|      .allow-row input { width: 16px; height: 16px; margin: 0; accent-color: #08757c; }
  #|      .action-grid { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 7px; }
  #|      .action-button {
  #|        min-width: 0;
  #|        min-height: 34px;
  #|        padding: 6px 8px;
  #|        border: 1px solid #75818c;
  #|        border-radius: 4px;
  #|        background: #ffffff;
  #|        color: #27313a;
  #|        cursor: pointer;
  #|        font-size: 11px;
  #|        font-weight: 650;
  #|        overflow-wrap: anywhere;
  #|      }
  #|      .action-button:hover { border-color: #08757c; background: #edf8f8; }
  #|      .action-button:disabled { cursor: wait; opacity: 0.55; }
  #|      .action-result { min-width: 0; padding: 10px 0 0 10px; border-top: 1px solid #d9dde2; border-left: 3px solid #9ba4ad; }
  #|      .action-result.ready { border-left-color: #147a4c; }
  #|      .action-result.refused, .action-result.blocked { border-left-color: #b37a17; }
  #|      .action-result.error { border-left-color: #b63b32; }
  #|      .action-result-head { display: flex; align-items: flex-start; justify-content: space-between; gap: 10px; }
  #|      .action-result-head strong { min-width: 0; font-size: 12px; overflow-wrap: anywhere; }
  #|      .action-result-head span { color: #66717b; font-size: 10px; text-align: right; overflow-wrap: anywhere; }
  #|      .action-blocker { margin: 7px 0; color: #626c76; font-size: 10px; line-height: 1.45; overflow-wrap: anywhere; }
  #|      .action-command {
  #|        max-height: 112px;
  #|        margin: 7px 0;
  #|        padding: 7px 8px;
  #|        overflow: auto;
  #|        border: 1px solid #d3d8de;
  #|        border-radius: 4px;
  #|        background: #f1f3f5;
  #|        color: #26313a;
  #|        font: 10px/1.45 Consolas, "Courier New", monospace;
  #|        white-space: pre-wrap;
  #|        overflow-wrap: anywhere;
  #|      }
  #|      .action-boundary { display: grid; gap: 4px; margin-top: 7px; }
  #|      .statusbar {
  #|        min-width: 0;
  #|        display: flex;
  #|        align-items: center;
  #|        justify-content: space-between;
  #|        gap: 12px;
  #|        padding: 0 12px;
  #|        border-top: 1px solid #cbd1d8;
  #|        background: #27313a;
  #|        color: #eaf0f3;
  #|        font-size: 10px;
  #|      }
  #|      .statusbar span { min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  #|      .statusbar .error { color: #ffd0ca; }
  #|      .empty, .loading { padding: 22px 14px; color: #6d7680; font-size: 12px; }
  #|      @media (max-width: 1050px) {
  #|        .workspace { grid-template-columns: minmax(220px, 270px) minmax(440px, 1fr); }
  #|        .inspector { grid-column: 1 / -1; border-top: 1px solid #d2d7dd; border-left: 0; }
  #|        .inspector-body { display: grid; grid-template-columns: minmax(220px, 1fr) minmax(260px, 1fr); gap: 0 24px; }
  #|        .section-label { margin-top: 0; padding-top: 0; border-top: 0; }
  #|        .live-controls { grid-column: 1 / -1; }
  #|        .live-controls .section-label { margin-top: 18px; padding-top: 12px; border-top: 1px solid #d9dde2; }
  #|        .live-form { grid-template-columns: repeat(3, minmax(0, 1fr)); }
  #|        .live-form .full { grid-column: 1 / -1; }
  #|      }
  #|      @media (max-width: 720px) {
  #|        .workbench { grid-template-rows: auto auto 34px; }
  #|        .topbar { min-height: 64px; padding: 9px 10px; align-items: flex-start; }
  #|        .topbar { flex-wrap: wrap; }
  #|        .top-tools { width: 100%; justify-content: flex-start; }
  #|        .status-chip.read-model { display: none; }
  #|        .workspace { display: block; }
  #|        .pane { max-height: none; overflow: visible; border: 0; border-bottom: 1px solid #cfd5db; }
  #|        .explorer { min-height: 250px; }
  #|        .monitor { min-height: 360px; }
  #|        .metrics { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  #|        .metric:nth-child(2) { border-right: 0; }
  #|        .metric:nth-child(-n+2) { border-bottom: 1px solid #e0e4e8; }
  #|        .task-table, .task-table tbody { display: block; }
  #|        .task-table thead { display: none; }
  #|        .task-table tr { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); border-bottom: 1px solid #d9dde2; }
  #|        .task-table td { border: 0; padding: 8px 12px; }
  #|        .task-table td:first-child { grid-column: 1 / -1; padding-top: 12px; }
  #|        .task-table td:last-child { padding-bottom: 12px; }
  #|        .inspector-body { display: block; }
  #|        .section-label { margin-top: 18px; padding-top: 12px; border-top: 1px solid #d9dde2; }
  #|        .live-form { grid-template-columns: minmax(0, 1fr); }
  #|        .live-form .full { grid-column: auto; }
  #|      }
  #|    </style>
  #|    <script defer src="/workbench.js"></script>
  #|  </head>
  #|  <body>
  #|    <main class="workbench">
  #|      <header class="topbar">
  #|        <div class="brand">
  #|          <div class="brand-mark" aria-hidden="true"><span></span><span></span><span></span><span></span></div>
  #|          <div class="brand-title"><strong>IsoProject Workbench</strong><span id="project-id">loading project</span></div>
  #|        </div>
  #|        <div class="top-tools">
  #|          <span class="status-chip read-model"><span class="status-dot"></span>Read model</span>
  #|          <span class="status-chip" id="live-gate-chip"><span class="status-dot"></span><span id="live-gate-state">Gate locked</span></span>
  #|          <span class="status-chip" id="api-chip"><span class="status-dot"></span><span id="api-state">Connecting</span></span>
  #|          <button class="icon-button" id="refresh" type="button" title="Refresh project resources" aria-label="Refresh project resources">&#8635;</button>
  #|        </div>
  #|      </header>
  #|      <section class="workspace">
  #|        <aside class="pane explorer" aria-label="Project explorer">
  #|          <div class="pane-header"><h1>Project</h1><span class="count-label" id="node-count">0 nodes</span></div>
  #|          <div class="project-meta"><strong id="project-name">Loading</strong><span id="project-source">typed model</span></div>
  #|          <ul class="tree" id="project-tree" role="tree"><li class="loading">Loading project tree...</li></ul>
  #|        </aside>
  #|        <section class="pane monitor" aria-label="Task monitor">
  #|          <div class="pane-header"><h2>Task Monitor</h2><span class="count-label" id="lint-state">lint pending</span></div>
  #|          <div class="metrics">
  #|            <div class="metric"><span>Configured</span><strong class="good" id="configured-count">0</strong></div>
  #|            <div class="metric"><span>Observed</span><strong id="observed-count">0</strong></div>
  #|            <div class="metric"><span>Not observed</span><strong class="pending" id="pending-count">0</strong></div>
  #|            <div class="metric"><span>Live I/O</span><strong id="live-state">Off</strong></div>
  #|          </div>
  #|          <div class="table-wrap">
  #|            <table class="task-table">
  #|              <thead><tr><th style="width:24%">Task</th><th style="width:20%">Profile</th><th style="width:17%">Cycle</th><th style="width:13%">Priority</th><th style="width:26%">Runtime</th></tr></thead>
  #|              <tbody id="task-body"><tr><td colspan="5" class="loading">Loading task configuration...</td></tr></tbody>
  #|            </table>
  #|          </div>
  #|        </section>
  #|        <aside class="pane inspector" aria-label="Selection inspector">
  #|          <div class="pane-header"><h2>Inspector</h2><span class="count-label">Selection</span></div>
  #|          <div class="inspector-body">
  #|            <div>
  #|              <h2 class="selection-title" id="selection-title">No selection</h2>
  #|              <p class="selection-subtitle" id="selection-id">Select a project node</p>
  #|              <dl class="details" id="selection-details"></dl>
  #|            </div>
  #|            <div>
  #|              <h3 class="section-label">Runtime boundary</h3>
  #|              <div class="boundary-list">
  #|                <div class="boundary-row"><span>Configuration</span><span class="boundary-value">configured</span></div>
  #|                <div class="boundary-row"><span>Runtime</span><span class="boundary-value">not observed</span></div>
  #|                <div class="boundary-row"><span>Npcap</span><span class="boundary-value">not opened</span></div>
  #|                <div class="boundary-row"><span>Evidence</span><span class="boundary-value">not claimed</span></div>
  #|              </div>
  #|            </div>
  #|            <div class="live-controls">
  #|              <h3 class="section-label">Live actions</h3>
  #|              <div class="live-form">
  #|                <label class="control-field"><span>Adapter</span><input id="live-adapter" data-live-control type="text" value="windows-npcap" readonly /></label>
  #|                <label class="control-field"><span>Interface</span><input id="live-interface" data-live-control type="text" list="npcap-interface-options" placeholder="\Device\NPF_{...}" autocomplete="off" /></label>
  #|                <label class="control-field"><span>Exact confirmation</span><input id="live-confirm" data-live-control type="text" placeholder="repeat interface exactly" autocomplete="off" /></label>
  #|                <datalist id="npcap-interface-options"></datalist>
  #|                <label class="control-field full"><span>Artifact directory</span><input id="live-artifact-dir" data-live-control type="text" value="_build/isoproject-workbench" /></label>
  #|                <label class="allow-row full"><input id="allow-live" data-live-control type="checkbox" /><span>Allow live handoff</span></label>
  #|                <div class="boundary-row full"><span>Interfaces observed</span><span class="boundary-value" id="interfaces-observed">false</span></div>
  #|                <div class="action-grid full">
  #|                  <button class="action-button" type="button" data-action-path="/api/provider/profinet/scan">PROFINET scan</button>
  #|                  <button class="action-button" type="button" data-action-path="/api/provider/moonecat/scan">MoonECAT scan</button>
  #|                  <button class="action-button" type="button" data-action-path="/api/commissioning/live">Commission</button>
  #|                  <button class="action-button" type="button" data-action-path="/api/diagnostics/capture">Capture</button>
  #|                </div>
  #|                <div class="action-result idle full" id="action-result" role="status" aria-live="polite">
  #|                  <div class="action-result-head"><strong id="action-status">Not submitted</strong><span id="action-gate">gate locked</span></div>
  #|                  <p class="action-blocker" id="action-blocker">allow_live=false</p>
  #|                  <pre class="action-command" id="action-command">command preview unavailable</pre>
  #|                  <div class="action-boundary">
  #|                    <div class="boundary-row"><span>Server opens NIC now</span><span class="boundary-value" id="server-opens-nic">false</span></div>
  #|                    <div class="boundary-row"><span>Server executes live I/O now</span><span class="boundary-value" id="server-executes-live">false</span></div>
  #|                    <div class="boundary-row"><span>Live evidence claim</span><span class="boundary-value" id="live-evidence-claim">false</span></div>
  #|                  </div>
  #|                </div>
  #|              </div>
  #|            </div>
  #|          </div>
  #|        </aside>
  #|      </section>
  #|      <footer class="statusbar"><span id="status-message">Loading workbench resources</span><span>server_executes_live_io_now=false</span></footer>
  #|    </main>
  #|  </body>
  #|</html>
  #|

///|
let workbench_frontend_js : String =
  #|"use strict";
  #|
  #|const state = {
  #|  project: null,
  #|  tasks: null,
  #|  selectedId: null,
  #|  loading: false,
  #|  actionBusy: false,
  #|};
  #|
  #|const HTTP_TIMEOUT_MS = 5000;
  #|
  #|const byId = (id) => document.getElementById(id);
  #|
  #|function setText(id, value) {
  #|  const node = byId(id);
  #|  if (node) node.textContent = String(value);
  #|}
  #|
  #|function make(tag, className, text) {
  #|  const node = document.createElement(tag);
  #|  if (className) node.className = className;
  #|  if (text !== undefined) node.textContent = String(text);
  #|  return node;
  #|}
  #|
  #|function setConnection(connected, message) {
  #|  const chip = byId("api-chip");
  #|  chip.classList.toggle("connected", connected);
  #|  setText("api-state", connected ? "API ready" : "API error");
  #|  const status = byId("status-message");
  #|  status.textContent = message;
  #|  status.classList.toggle("error", !connected);
  #|}
  #|
  #|function setStatus(message, isError = false) {
  #|  const status = byId("status-message");
  #|  status.textContent = message;
  #|  status.classList.toggle("error", isError);
  #|}
  #|
  #|function setGateChip(message, tone = "draft") {
  #|  const chip = byId("live-gate-chip");
  #|  chip.classList.toggle("connected", tone === "ready");
  #|  chip.classList.toggle("blocked", tone === "blocked" || tone === "error");
  #|  setText("live-gate-state", message);
  #|}
  #|
  #|async function fetchWithTimeout(path, options = {}) {
  #|  const controller = new AbortController();
  #|  const timeout = window.setTimeout(() => controller.abort(), HTTP_TIMEOUT_MS);
  #|  try {
  #|    return await fetch(path, { ...options, signal: controller.signal });
  #|  } catch (error) {
  #|    if (error instanceof Error && error.name === "AbortError") {
  #|      throw new Error(`${path} timed out after ${HTTP_TIMEOUT_MS} ms`);
  #|    }
  #|    throw error;
  #|  } finally {
  #|    window.clearTimeout(timeout);
  #|  }
  #|}
  #|
  #|function liveRequest() {
  #|  return {
  #|    adapter: byId("live-adapter").value,
  #|    interface_name: byId("live-interface").value,
  #|    confirm_interface_name: byId("live-confirm").value,
  #|    allow_live: byId("allow-live").checked,
  #|    artifact_dir: byId("live-artifact-dir").value,
  #|  };
  #|}
  #|
  #|function renderDraftGate() {
  #|  const request = liveRequest();
  #|  if (!request.allow_live) {
  #|    setGateChip("Gate locked");
  #|  } else if (!request.interface_name) {
  #|    setGateChip("Interface required", "blocked");
  #|  } else if (request.interface_name !== request.confirm_interface_name) {
  #|    setGateChip("Confirm mismatch", "blocked");
  #|  } else {
  #|    setGateChip("Gate input set");
  #|  }
  #|}
  #|
  #|function resetActionResult() {
  #|  const result = byId("action-result");
  #|  result.className = "action-result idle full";
  #|  setText("action-status", "Not submitted");
  #|  setText("action-gate", "draft");
  #|  setText("action-blocker", byId("allow-live").checked ? "awaiting server gate" : "allow_live=false");
  #|  setText("action-command", "command preview unavailable");
  #|  setText("interfaces-observed", "false");
  #|  setText("server-opens-nic", "false");
  #|  setText("server-executes-live", "false");
  #|  setText("live-evidence-claim", "false");
  #|}
  #|
  #|function setActionBusy(busy) {
  #|  state.actionBusy = busy;
  #|  for (const control of document.querySelectorAll("[data-live-control], [data-action-path]")) {
  #|    control.disabled = busy;
  #|  }
  #|  if (busy) {
  #|    setText("action-status", "Submitting");
  #|    setText("action-gate", "HTTP busy");
  #|    setGateChip("Handoff pending");
  #|  }
  #|}
  #|
  #|function renderActionResponse(value) {
  #|  const tone = value.status === "handoff-ready" ? "ready" : value.status === "invalid-json" ? "error" : value.status;
  #|  const result = byId("action-result");
  #|  result.className = `action-result ${tone} full`;
  #|  setText("action-status", `${value.action}: ${value.status}`);
  #|  setText("action-gate", value.gate_status);
  #|  setText("action-blocker", value.blocker || "none");
  #|  setText("action-command", value.command_preview || "command preview unavailable");
  #|  setText("interfaces-observed", value.interfaces_observed);
  #|  setText("server-opens-nic", value.server_opens_nic_now);
  #|  setText("server-executes-live", value.server_executes_live_io_now);
  #|  setText("live-evidence-claim", value.live_evidence_claim);
  #|  if (value.live_gate_satisfied && value.command_handoff_ready) {
  #|    setGateChip("Gate handoff ready", "ready");
  #|  } else {
  #|    setGateChip(value.gate_status, tone === "error" ? "error" : "blocked");
  #|  }
  #|}
  #|
  #|async function submitLiveAction(path) {
  #|  if (state.actionBusy) return;
  #|  setActionBusy(true);
  #|  try {
  #|    const response = await fetchWithTimeout(path, {
  #|      method: "POST",
  #|      headers: { "Content-Type": "application/json" },
  #|      body: JSON.stringify(liveRequest()),
  #|    });
  #|    const value = await response.json();
  #|    if (value.schema !== "isoproject.workbench.live-action.v1") throw new Error(`${path} schema mismatch`);
  #|    if (value.http_status !== response.status) throw new Error(`${path} status mismatch`);
  #|    renderActionResponse(value);
  #|    setStatus(`${value.action}: ${value.status} (${response.status})`);
  #|  } catch (error) {
  #|    const message = error instanceof Error ? error.message : String(error);
  #|    const result = byId("action-result");
  #|    result.className = "action-result error full";
  #|    setText("action-status", "Request error");
  #|    setText("action-gate", "transport error");
  #|    setText("action-blocker", message);
  #|    setText("action-command", "command preview unavailable");
  #|    setGateChip("Action error", "error");
  #|    setStatus(message, true);
  #|  } finally {
  #|    setActionBusy(false);
  #|  }
  #|}
  #|
  #|function formatNanoseconds(value) {
  #|  if (value === null || value === undefined) return "not set";
  #|  const text = String(value);
  #|  if (!/^\d+$/.test(text)) return text;
  #|  const ns = BigInt(text);
  #|  if (ns >= 1000000n && ns % 1000000n === 0n) return `${ns / 1000000n} ms`;
  #|  if (ns >= 1000n && ns % 1000n === 0n) return `${ns / 1000n} us`;
  #|  return `${ns} ns`;
  #|}
  #|
  #|function nodeDepth(node, index) {
  #|  let depth = 0;
  #|  let parentId = node.parent_id;
  #|  const seen = new Set([node.id]);
  #|  while (parentId && index.has(parentId) && !seen.has(parentId) && depth < 8) {
  #|    seen.add(parentId);
  #|    depth += 1;
  #|    parentId = index.get(parentId).parent_id;
  #|  }
  #|  return depth;
  #|}
  #|
  #|function orderedNodes(nodes, rootId) {
  #|  const index = new Map(nodes.map((node) => [node.id, node]));
  #|  const children = new Map();
  #|  for (const node of nodes) {
  #|    if (!children.has(node.parent_id)) children.set(node.parent_id, []);
  #|    children.get(node.parent_id).push(node);
  #|  }
  #|  for (const group of children.values()) {
  #|    group.sort((a, b) => a.label.localeCompare(b.label));
  #|  }
  #|  const ordered = [];
  #|  const seen = new Set();
  #|  const visit = (node) => {
  #|    if (!node || seen.has(node.id)) return;
  #|    seen.add(node.id);
  #|    ordered.push(node);
  #|    for (const child of children.get(node.id) || []) visit(child);
  #|  };
  #|  visit(index.get(rootId));
  #|  for (const node of [...nodes].sort((a, b) => a.label.localeCompare(b.label))) {
  #|    visit(node);
  #|  }
  #|  return ordered;
  #|}
  #|
  #|function renderProject() {
  #|  const project = state.project;
  #|  setText("project-id", project.project_id);
  #|  setText("project-name", project.project_name);
  #|  setText("project-source", `${project.source} / ${project.status}`);
  #|  setText("node-count", `${project.node_count} nodes`);
  #|  const tree = byId("project-tree");
  #|  tree.replaceChildren();
  #|  const index = new Map(project.nodes.map((node) => [node.id, node]));
  #|  for (const node of orderedNodes(project.nodes, project.root_id)) {
  #|    const item = make("li", "tree-item");
  #|    const row = make("button", "tree-row");
  #|    row.type = "button";
  #|    row.style.setProperty("--depth", String(nodeDepth(node, index)));
  #|    row.setAttribute("role", "treeitem");
  #|    row.setAttribute("aria-level", String(nodeDepth(node, index) + 1));
  #|    row.setAttribute("aria-selected", String(node.id === state.selectedId));
  #|    const isAxis = node.family.includes("axis");
  #|    row.appendChild(make("span", `node-glyph${isAxis ? " axis" : ""}`, isAxis ? "AX" : "PR"));
  #|    const copy = make("span", "node-copy");
  #|    copy.appendChild(make("strong", "", node.label));
  #|    copy.appendChild(make("span", "", `${node.family} / ${node.runtime_target}`));
  #|    row.appendChild(copy);
  #|    row.appendChild(make("span", "node-state"));
  #|    row.addEventListener("click", () => selectNode(node.id));
  #|    item.appendChild(row);
  #|    tree.appendChild(item);
  #|  }
  #|}
  #|
  #|function renderTasks() {
  #|  const resource = state.tasks;
  #|  setText("configured-count", resource.configured_count);
  #|  setText("observed-count", resource.running_count + resource.failed_count);
  #|  setText("pending-count", resource.not_observed_count);
  #|  setText("live-state", resource.live_observed ? "On" : "Off");
  #|  setText("lint-state", `lint ${resource.lint_status} / ${resource.lint_issue_count} issues`);
  #|  const body = byId("task-body");
  #|  body.replaceChildren();
  #|  if (resource.tasks.length === 0) {
  #|    const row = document.createElement("tr");
  #|    const cell = make("td", "empty", "No configured tasks");
  #|    cell.colSpan = 5;
  #|    row.appendChild(cell);
  #|    body.appendChild(row);
  #|    return;
  #|  }
  #|  for (const task of resource.tasks) {
  #|    const row = document.createElement("tr");
  #|    const name = make("td", "task-name");
  #|    name.appendChild(make("strong", "", task.id));
  #|    name.appendChild(make("span", "", task.device_ids.length ? task.device_ids.join(", ") : "unbound"));
  #|    row.appendChild(name);
  #|    const profile = document.createElement("td");
  #|    profile.appendChild(make("span", `badge ${task.configuration_status}`, task.runtime_kind));
  #|    row.appendChild(profile);
  #|    row.appendChild(make("td", "", `${formatNanoseconds(task.period_ns)} / ${formatNanoseconds(task.deadline_ns)}`));
  #|    row.appendChild(make("td", "", task.priority));
  #|    const runtime = document.createElement("td");
  #|    runtime.appendChild(make("span", `badge ${task.runtime_status}`, task.runtime_status));
  #|    row.appendChild(runtime);
  #|    body.appendChild(row);
  #|  }
  #|}
  #|
  #|function addDetail(list, name, value) {
  #|  list.appendChild(make("dt", "", name));
  #|  list.appendChild(make("dd", "", value || "none"));
  #|}
  #|
  #|function renderInspector() {
  #|  const project = state.project;
  #|  const node = project.nodes.find((item) => item.id === state.selectedId);
  #|  const details = byId("selection-details");
  #|  details.replaceChildren();
  #|  if (!node) {
  #|    setText("selection-title", project.project_name);
  #|    setText("selection-id", project.project_id);
  #|    addDetail(details, "Root", project.root_id);
  #|    addDetail(details, "Nodes", project.node_count);
  #|    addDetail(details, "Applications", project.application_count);
  #|    addDetail(details, "Source", project.source);
  #|    return;
  #|  }
  #|  setText("selection-title", node.label);
  #|  setText("selection-id", node.id);
  #|  addDetail(details, "Family", node.family);
  #|  addDetail(details, "Parent", node.parent_id || "project root");
  #|  addDetail(details, "Provider", node.provider_slot);
  #|  addDetail(details, "Target", node.runtime_target);
  #|  addDetail(details, "Applications", node.application_ids.join(", "));
  #|  addDetail(details, "Tasks", node.task_ids.join(", "));
  #|}
  #|
  #|function selectNode(id) {
  #|  state.selectedId = id;
  #|  renderProject();
  #|  renderInspector();
  #|}
  #|
  #|async function fetchResource(path, schema) {
  #|  const response = await fetchWithTimeout(path, { cache: "no-store" });
  #|  if (!response.ok) throw new Error(`${path} returned ${response.status}`);
  #|  const value = await response.json();
  #|  if (value.schema !== schema) throw new Error(`${path} schema mismatch`);
  #|  return value;
  #|}
  #|
  #|async function refresh() {
  #|  if (state.loading) return;
  #|  state.loading = true;
  #|  byId("refresh").disabled = true;
  #|  setConnection(false, "Refreshing project resources");
  #|  try {
  #|    const [project, tasks] = await Promise.all([
  #|      fetchResource("/api/project/tree", "isoproject.workbench.project-tree.v1"),
  #|      fetchResource("/api/tasks", "isoproject.workbench.tasks.v1"),
  #|    ]);
  #|    state.project = project;
  #|    state.tasks = tasks;
  #|    if (!state.selectedId || !project.nodes.some((node) => node.id === state.selectedId)) {
  #|      state.selectedId = project.root_id;
  #|    }
  #|    renderProject();
  #|    renderTasks();
  #|    renderInspector();
  #|    setConnection(true, `Loaded ${project.node_count} nodes and ${tasks.task_count} tasks`);
  #|  } catch (error) {
  #|    setConnection(false, error instanceof Error ? error.message : String(error));
  #|  } finally {
  #|    state.loading = false;
  #|    byId("refresh").disabled = false;
  #|  }
  #|}
  #|
  #|for (const control of document.querySelectorAll("[data-live-control]")) {
  #|  control.addEventListener("input", () => {
  #|    resetActionResult();
  #|    renderDraftGate();
  #|  });
  #|}
  #|for (const button of document.querySelectorAll("[data-action-path]")) {
  #|  button.addEventListener("click", () => submitLiveAction(button.dataset.actionPath));
  #|}
  #|byId("refresh").addEventListener("click", refresh);
  #|renderDraftGate();
  #|refresh();
  #|
