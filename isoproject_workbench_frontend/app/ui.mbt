///|
/// Frontend-owned browser document and behavior for the E5 engineering workbench.

///|
let workbench_document_html : String =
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
  #|      button, input, select, textarea { font: inherit; }
  #|      button:focus-visible { outline: 2px solid #007c83; outline-offset: 2px; }
  #|      .workbench {
  #|        height: 100vh;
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
  #|      .project-document { padding: 10px 12px; border-bottom: 1px solid #e0e4e8; background: #fbfcfc; }
  #|      .project-document-head { display: flex; align-items: center; justify-content: space-between; gap: 8px; margin-bottom: 7px; }
  #|      .project-document-head strong { font-size: 11px; }
  #|      .project-document-actions { display: flex; gap: 5px; }
  #|      .project-document-actions .action-button { min-height: 28px; padding: 4px 7px; font-size: 10px; }
  #|      .project-editor {
  #|        width: 100%;
  #|        height: 132px;
  #|        min-height: 90px;
  #|        max-height: 260px;
  #|        resize: vertical;
  #|        padding: 7px 8px;
  #|        border: 1px solid #aeb6c0;
  #|        border-radius: 4px;
  #|        background: #ffffff;
  #|        color: #27313a;
  #|        font: 10px/1.4 Consolas, "Courier New", monospace;
  #|        overflow-wrap: normal;
  #|        white-space: pre;
  #|      }
  #|      .project-editor:focus { outline: 2px solid #007c83; outline-offset: 1px; }
  #|      .project-document-meta { display: grid; grid-template-columns: auto minmax(0, 1fr); gap: 3px 7px; margin-top: 7px; font-size: 9px; }
  #|      .project-document-meta span:nth-child(odd) { color: #707984; text-transform: uppercase; }
  #|      .project-document-meta span:nth-child(even) { min-width: 0; overflow-wrap: anywhere; text-align: right; }
  #|      .project-lint { max-height: 76px; margin: 7px 0 0; padding: 0; overflow: auto; list-style: none; color: #7b302a; font-size: 9px; line-height: 1.4; }
  #|      .project-lint li + li { margin-top: 3px; }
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
  #|      .monitor { display: grid; grid-template-rows: auto auto auto minmax(0, 1fr); }
  #|      .pane-title { min-width: 0; display: grid; gap: 2px; }
  #|      .pane-title .count-label { overflow: hidden; text-overflow: ellipsis; }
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
  #|      .metric strong.failed { color: #a3312c; }
  #|      .monitor-tabs {
  #|        display: grid;
  #|        grid-template-columns: repeat(11, minmax(86px, 1fr));
  #|        overflow-x: auto;
  #|        padding: 6px 10px;
  #|        border-bottom: 1px solid #d9dde2;
  #|        background: #f7f8f9;
  #|      }
  #|      .monitor-tab {
  #|        min-width: 0;
  #|        min-height: 30px;
  #|        padding: 5px 8px;
  #|        border: 1px solid #aeb6c0;
  #|        border-right: 0;
  #|        background: #ffffff;
  #|        color: #4b5660;
  #|        cursor: pointer;
  #|        font-size: 11px;
  #|        font-weight: 650;
  #|      }
  #|      .monitor-tab:first-child { border-radius: 4px 0 0 4px; }
  #|      .monitor-tab:last-child { border-right: 1px solid #aeb6c0; border-radius: 0 4px 4px 0; }
  #|      .monitor-tab[aria-selected="true"] { border-color: #08757c; background: #e3f1f1; color: #155b60; }
  #|      .monitor-tab[aria-selected="true"] + .monitor-tab { border-left-color: #08757c; }
  #|      .monitor-view[hidden] { display: none; }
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
  #|      .cell-primary { display: block; font-size: 11px; font-weight: 600; overflow-wrap: anywhere; }
  #|      .cell-secondary { display: block; margin-top: 2px; color: #727b84; font-size: 10px; overflow-wrap: anywhere; }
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
  #|      .badge.running, .badge.reported { border-color: #78a990; background: #eaf5ef; color: #17633f; }
  #|      .badge.stopped, .badge.missing, .badge.info { border-color: #aeb6c0; background: #f1f3f5; color: #4d5862; }
  #|      .badge.failed, .badge.error, .badge.incompatible { border-color: #c77d77; background: #faeae8; color: #8a2823; }
  #|      .badge.warning, .badge.blocked, .badge.unverified, .badge.unresolved { border-color: #d1ab66; background: #fff5df; color: #77500b; }
  #|      .badge.pass, .badge.matched, .badge.compatible { border-color: #78a990; background: #eaf5ef; color: #17633f; }
  #|      .badge.valid { border-color: #78a990; background: #eaf5ef; color: #17633f; }
  #|      .badge.partial, .badge.missing, .badge.orphan { border-color: #d1ab66; background: #fff5df; color: #77500b; }
  #|      .badge.fail, .badge.violated, .badge.mismatch, .badge.duplicate { border-color: #c77d77; background: #faeae8; color: #8a2823; }
  #|      .badge.invalid { border-color: #c77d77; background: #faeae8; color: #8a2823; }
  #|      .contract-view { min-height: 0; overflow: auto; }
  #|      .library-view { min-height: 0; overflow: auto; }
  #|      .runner-view { min-height: 0; overflow: auto; }
  #|      .runner-toolbar {
  #|        display: grid;
  #|        grid-template-columns: minmax(100px, 1fr) minmax(150px, 1.4fr) minmax(100px, 1fr) auto;
  #|        align-items: end;
  #|        gap: 8px;
  #|        padding: 10px 12px;
  #|        border-bottom: 1px solid #d9dde2;
  #|        background: #fbfcfc;
  #|      }
  #|      .runner-toolbar .control-field input, .runner-toolbar .control-field select {
  #|        width: 100%;
  #|        min-width: 0;
  #|        min-height: 32px;
  #|        padding: 5px 7px;
  #|        border: 1px solid #aeb6c0;
  #|        border-radius: 4px;
  #|        background: #ffffff;
  #|        color: #27313a;
  #|        font-family: Consolas, "Courier New", monospace;
  #|        font-size: 11px;
  #|        text-transform: none;
  #|      }
  #|      .runner-actions { display: flex; gap: 6px; }
  #|      .runner-actions .action-button { min-width: 72px; }
  #|      .runner-metrics {
  #|        display: grid;
  #|        grid-template-columns: repeat(4, minmax(0, 1fr));
  #|        border-bottom: 1px solid #d9dde2;
  #|      }
  #|      .runner-metric { min-width: 0; padding: 9px 12px; border-right: 1px solid #e0e4e8; }
  #|      .runner-metric:last-child { border-right: 0; }
  #|      .runner-metric span { display: block; color: #6f7781; font-size: 9px; text-transform: uppercase; }
  #|      .runner-metric strong { display: block; margin-top: 3px; font-size: 13px; overflow-wrap: anywhere; }
  #|      .runner-metric .metric-detail { margin-top: 3px; color: #727b84; font-size: 9px; text-transform: none; overflow-wrap: anywhere; }
  #|      .contract-metrics {
  #|        display: grid;
  #|        grid-template-columns: repeat(4, minmax(0, 1fr));
  #|        border-bottom: 1px solid #d9dde2;
  #|        background: #fbfcfc;
  #|      }
  #|      .contract-metric { min-width: 0; padding: 9px 12px; border-right: 1px solid #e0e4e8; }
  #|      .contract-metric:last-child { border-right: 0; }
  #|      .contract-metric span { display: block; color: #6f7781; font-size: 9px; text-transform: uppercase; }
  #|      .contract-metric strong { display: block; margin-top: 3px; font-size: 15px; overflow-wrap: anywhere; }
  #|      .contract-metric .metric-detail { margin-top: 3px; color: #727b84; font-size: 9px; text-transform: none; overflow-wrap: anywhere; }
  #|      .table-section-title {
  #|        margin: 0;
  #|        padding: 9px 12px;
  #|        border-top: 1px solid #d9dde2;
  #|        border-bottom: 1px solid #d9dde2;
  #|        background: #f7f8f9;
  #|        color: #59636d;
  #|        font-size: 10px;
  #|        font-weight: 700;
  #|        text-transform: uppercase;
  #|      }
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
  #|      .interface-field { min-width: 0; display: grid; grid-template-columns: minmax(0, 1fr) 32px; align-items: end; gap: 6px; }
  #|      .interface-refresh { width: 32px; height: 32px; font-size: 16px; }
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
  #|        .runner-toolbar { grid-template-columns: repeat(3, minmax(0, 1fr)); }
  #|        .runner-actions { grid-column: 1 / -1; }
  #|      }
  #|      @media (max-width: 720px) {
  #|        .workbench { height: auto; grid-template-rows: auto auto 34px; }
  #|        .topbar { min-height: 64px; padding: 9px 10px; align-items: flex-start; }
  #|        .topbar { flex-wrap: wrap; }
  #|        .top-tools { width: 100%; justify-content: flex-start; }
  #|        .status-chip.read-model { display: none; }
  #|        .workspace { display: block; }
  #|        .pane { max-height: none; overflow: visible; border: 0; border-bottom: 1px solid #cfd5db; }
  #|        .explorer { min-height: 250px; }
  #|        .monitor { min-height: 360px; }
  #|        .monitor-tabs { grid-template-columns: repeat(11, minmax(86px, 1fr)); overflow-x: auto; }
  #|        .metrics { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  #|        .contract-metrics { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  #|        .runner-metrics { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  #|        .runner-toolbar { grid-template-columns: minmax(0, 1fr); }
  #|        .runner-actions { grid-column: auto; }
  #|        .metric:nth-child(2) { border-right: 0; }
  #|        .metric:nth-child(-n+2) { border-bottom: 1px solid #e0e4e8; }
  #|        .contract-metric:nth-child(2) { border-right: 0; }
  #|        .contract-metric:nth-child(-n+2) { border-bottom: 1px solid #e0e4e8; }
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
  #|        .monitor .pane-header { align-items: flex-start; }
  #|        #runtime-source-label { max-width: 58%; white-space: normal; overflow-wrap: anywhere; text-align: right; }
  #|        .boundary-row > span:first-child { flex: 0 0 auto; }
  #|        .boundary-value { min-width: 0; overflow-wrap: anywhere; }
  #|      }
  #|    </style>
  #|  </head>
  #|  <body>
  #|    <main class="workbench">
  #|      <header class="topbar">
  #|        <div class="brand">
  #|          <div class="brand-mark" aria-hidden="true"><span></span><span></span><span></span><span></span></div>
  #|          <div class="brand-title"><strong>IsoProject Workbench</strong><span id="project-id">loading project</span></div>
  #|        </div>
  #|        <div class="top-tools">
  #|          <span class="status-chip read-model" id="runtime-chip"><span class="status-dot"></span><span id="runtime-chip-state">Not observed</span></span>
  #|          <span class="status-chip" id="live-gate-chip"><span class="status-dot"></span><span id="live-gate-state">Gate locked</span></span>
  #|          <span class="status-chip" id="api-chip"><span class="status-dot"></span><span id="api-state">Connecting</span></span>
  #|          <button class="icon-button" id="refresh" type="button" title="Refresh project resources" aria-label="Refresh project resources">&#8635;</button>
  #|        </div>
  #|      </header>
  #|      <section class="workspace">
  #|        <aside class="pane explorer" aria-label="Project explorer">
  #|          <div class="pane-header"><h1>Project</h1><span class="count-label" id="node-count">0 nodes</span></div>
  #|          <div class="project-meta"><strong id="project-name">Loading</strong><span id="project-source">typed model</span></div>
  #|          <section class="project-document" aria-label="Project document">
  #|            <div class="project-document-head"><strong>Project document</strong><div class="project-document-actions"><input id="project-file" type="file" accept=".json,.yaml,.yml,application/json,text/yaml,text/plain" hidden /><input id="project-artifact-file" type="file" accept=".json,application/json" hidden /><button class="action-button" id="project-open" type="button">Open</button><button class="action-button" id="project-import" type="button">Import</button><button class="action-button" id="project-preview" type="button">Preview</button><button class="action-button" id="project-activate" type="button" disabled>Activate</button></div></div>
  #|            <textarea class="project-editor" id="project-editor" spellcheck="false" aria-label="IsoProject JSON or YAML-like document"></textarea>
  #|            <div class="project-document-meta"><span>Revision</span><span id="project-revision">0</span><span>Status</span><span id="project-preview-status">not previewed</span><span>Digest</span><span id="project-document-digest">none</span><span>Bytes</span><span id="project-document-bytes">0</span><span>Import source</span><span id="project-import-source">none</span><span>Source context</span><span id="project-import-context">not imported</span></div>
  #|            <ul class="project-lint" id="project-lint" aria-live="polite"></ul>
  #|          </section>
  #|          <ul class="tree" id="project-tree" role="tree"><li class="loading">Loading project tree...</li></ul>
  #|        </aside>
  #|        <section class="pane monitor" aria-label="Runtime monitor">
  #|          <div class="pane-header"><div class="pane-title"><h2>Runtime Monitor</h2><span class="count-label" id="lint-state">lint pending</span></div><span class="count-label" id="runtime-source-label">source disconnected</span></div>
  #|          <div class="metrics">
  #|            <div class="metric"><span>Configured</span><strong class="good" id="configured-count">0</strong></div>
  #|            <div class="metric"><span>Running</span><strong class="good" id="running-count">0</strong></div>
  #|            <div class="metric"><span>Failed</span><strong class="failed" id="failed-count">0</strong></div>
  #|            <div class="metric"><span>Not observed</span><strong class="pending" id="pending-count">0</strong></div>
  #|          </div>
  #|          <nav class="monitor-tabs" aria-label="Runtime monitor views">
  #|            <button class="monitor-tab" type="button" data-monitor-view="tasks" aria-selected="true">Tasks</button>
  #|            <button class="monitor-tab" type="button" data-monitor-view="validation" aria-selected="false">Validation</button>
  #|            <button class="monitor-tab" type="button" data-monitor-view="capabilities" aria-selected="false">Capabilities</button>
  #|            <button class="monitor-tab" type="button" data-monitor-view="libraries" aria-selected="false">Libraries</button>
  #|            <button class="monitor-tab" type="button" data-monitor-view="profiles" aria-selected="false">Profiles</button>
  #|            <button class="monitor-tab" type="button" data-monitor-view="objects" aria-selected="false">Objects</button>
  #|            <button class="monitor-tab" type="button" data-monitor-view="protocols" aria-selected="false">Protocols</button>
  #|            <button class="monitor-tab" type="button" data-monitor-view="runner" aria-selected="false">Runner</button>
  #|            <button class="monitor-tab" type="button" data-monitor-view="diagnostics" aria-selected="false">Diagnostics</button>
  #|            <button class="monitor-tab" type="button" data-monitor-view="evidence" aria-selected="false">Evidence</button>
  #|            <button class="monitor-tab" type="button" data-monitor-view="reports" aria-selected="false">Reports</button>
  #|          </nav>
  #|          <div class="table-wrap monitor-view" id="monitor-tasks">
  #|            <table class="task-table">
  #|              <thead><tr><th style="width:22%">Task</th><th style="width:16%">Profile</th><th style="width:20%">Configured</th><th style="width:21%">Observed</th><th style="width:21%">Runtime</th></tr></thead>
  #|              <tbody id="task-body"><tr><td colspan="5" class="loading">Loading task configuration...</td></tr></tbody>
  #|            </table>
  #|          </div>
  #|          <div class="monitor-view library-view" id="monitor-validation" hidden>
  #|            <div class="contract-metrics">
  #|              <div class="contract-metric"><span>Validation</span><strong id="validation-status">pending</strong><span class="metric-detail" id="validation-lint-status">lint pending</span></div>
  #|              <div class="contract-metric"><span>Declarations</span><strong id="validation-declaration-count">0</strong><span class="metric-detail" id="validation-declaration-detail">0 devices / 0 apps / 0 tasks</span></div>
  #|              <div class="contract-metric"><span>Bindings</span><strong id="validation-binding-count">0</strong><span class="metric-detail" id="validation-binding-detail">0 resolved / 0 unresolved</span></div>
  #|              <div class="contract-metric"><span>Issues</span><strong id="validation-issue-count">0</strong><span class="metric-detail" id="validation-boundary-status">source / provider / runtime unverified</span></div>
  #|            </div>
  #|            <h3 class="table-section-title">Declarations</h3>
  #|            <table class="task-table"><thead><tr><th style="width:22%">Kind</th><th style="width:28%">ID</th><th style="width:34%">Label</th><th style="width:16%">Status</th></tr></thead><tbody id="validation-declaration-body"></tbody></table>
  #|            <h3 class="table-section-title">Bindings</h3>
  #|            <table class="task-table"><thead><tr><th style="width:24%">Kind</th><th style="width:28%">Source</th><th style="width:30%">Target</th><th style="width:18%">Status</th></tr></thead><tbody id="validation-binding-body"></tbody></table>
  #|            <h3 class="table-section-title">Issues</h3>
  #|            <table class="task-table"><thead><tr><th style="width:12%">Origin</th><th style="width:12%">Severity</th><th style="width:20%">Code</th><th style="width:22%">Target</th><th style="width:34%">Message</th></tr></thead><tbody id="validation-issue-body"></tbody></table>
  #|          </div>
  #|          <div class="monitor-view library-view" id="monitor-capabilities" hidden>
  #|            <div class="contract-metrics">
  #|              <div class="contract-metric"><span>Declarations</span><strong id="capability-declared-count">0 / 0</strong><span class="metric-detail" id="capability-status">pending</span></div>
  #|              <div class="contract-metric"><span>E2 strength</span><strong id="capability-strong-count">0</strong><span class="metric-detail" id="capability-e2-detail">0 logical quantile</span></div>
  #|              <div class="contract-metric"><span>Timing</span><strong id="capability-bounded-count">0</strong><span class="metric-detail" id="capability-timing-detail">0 physical sync / 0 hard deadlines</span></div>
  #|              <div class="contract-metric"><span>Issues</span><strong id="capability-issue-count">0</strong><span class="metric-detail" id="capability-boundary-status">declaration only / unverified</span></div>
  #|            </div>
  #|            <h3 class="table-section-title">Device capability vectors</h3>
  #|            <table class="task-table"><thead><tr><th style="width:22%">Device</th><th style="width:18%">Initiator / partition</th><th style="width:22%">Delay / order</th><th style="width:20%">Clock / envelope</th><th style="width:18%">Status</th></tr></thead><tbody id="capability-device-body"></tbody></table>
  #|            <h3 class="table-section-title">Binding issues</h3>
  #|            <table class="task-table"><thead><tr><th style="width:14%">Severity</th><th style="width:26%">Code</th><th style="width:22%">Target</th><th style="width:38%">Message</th></tr></thead><tbody id="capability-issue-body"></tbody></table>
  #|            <div class="contract-metrics">
  #|              <div class="contract-metric"><span>Object sets</span><strong id="contract-requirement-binding-count">0 / 0</strong><span class="metric-detail" id="contract-requirement-binding-status">pending</span></div>
  #|              <div class="contract-metric"><span>Requirements</span><strong id="contract-requirement-count">0</strong><span class="metric-detail" id="contract-requirement-status">0 compatible / 0 incompatible</span></div>
  #|              <div class="contract-metric"><span>Timing</span><strong id="contract-requirement-bounded-count">0</strong><span class="metric-detail" id="contract-requirement-clock-count">0 physical clock</span></div>
  #|              <div class="contract-metric"><span>Contract issues</span><strong id="contract-requirement-issue-count">0</strong><span class="metric-detail" id="contract-requirement-boundary">catalog declaration only / unverified</span></div>
  #|            </div>
  #|            <h3 class="table-section-title">Object set bindings</h3>
  #|            <table class="task-table"><thead><tr><th style="width:24%">Application / device</th><th style="width:24%">Asset</th><th style="width:30%">Package / symbol</th><th style="width:22%">Status</th></tr></thead><tbody id="contract-requirement-binding-body"></tbody></table>
  #|            <h3 class="table-section-title">Object requirements</h3>
  #|            <table class="task-table"><thead><tr><th style="width:24%">Object</th><th style="width:20%">Application / device</th><th style="width:24%">Timing requirement</th><th style="width:18%">Path capability</th><th style="width:14%">Status</th></tr></thead><tbody id="contract-requirement-body"></tbody></table>
  #|            <h3 class="table-section-title">Object requirement issues</h3>
  #|            <table class="task-table"><thead><tr><th style="width:14%">Severity</th><th style="width:26%">Code</th><th style="width:22%">Target</th><th style="width:38%">Message</th></tr></thead><tbody id="contract-requirement-issue-body"></tbody></table>
  #|          </div>
  #|          <div class="monitor-view library-view" id="monitor-libraries" hidden>
  #|            <div class="contract-metrics">
  #|              <div class="contract-metric"><span>Packages</span><strong id="library-package-count">0</strong><span class="metric-detail" id="library-declaration-status">pending</span></div>
  #|              <div class="contract-metric"><span>Assets</span><strong id="library-asset-count">0</strong><span class="metric-detail" id="library-asset-status">0 valid / 0 invalid</span></div>
  #|              <div class="contract-metric"><span>Providers</span><strong id="library-provider-count">0</strong><span class="metric-detail" id="library-provider-status">declaration only</span></div>
  #|              <div class="contract-metric"><span>Adapter bindings</span><strong id="library-adapter-binding-count">0</strong><span class="metric-detail" id="library-adapter-binding-status">0 valid / 0 invalid</span></div>
  #|              <div class="contract-metric"><span>Manifest bundle</span><strong id="library-manifest-bundle-count">0 / 0</strong><span class="metric-detail" id="library-manifest-bundle-status">unavailable</span></div>
  #|              <div class="contract-metric"><span>Issues</span><strong id="library-issue-count">0</strong><span class="metric-detail" id="library-verification-status">unverified</span></div>
  #|            </div>
  #|            <h3 class="table-section-title">Packages</h3>
  #|            <table class="task-table"><thead><tr><th style="width:42%">Package</th><th style="width:18%">Assets</th><th style="width:20%">Usage</th><th style="width:20%">Status</th></tr></thead><tbody id="library-package-body"></tbody></table>
  #|            <h3 class="table-section-title">Assets</h3>
  #|            <table class="task-table"><thead><tr><th style="width:24%">Asset</th><th style="width:18%">Kind</th><th style="width:24%">Package / symbol</th><th style="width:18%">Usage</th><th style="width:16%">Status</th></tr></thead><tbody id="library-asset-body"></tbody></table>
  #|            <h3 class="table-section-title">Providers</h3>
  #|            <table class="task-table"><thead><tr><th style="width:26%">Slot</th><th style="width:30%">Provider</th><th style="width:26%">Usage</th><th style="width:18%">Status</th></tr></thead><tbody id="library-provider-body"></tbody></table>
  #|            <h3 class="table-section-title">Protocol adapter bindings</h3>
  #|            <table class="task-table"><thead><tr><th style="width:22%">Binding / session</th><th style="width:24%">Manifest / provider</th><th style="width:22%">Source adapter</th><th style="width:20%">Digest</th><th style="width:12%">Status</th></tr></thead><tbody id="library-adapter-binding-body"></tbody></table>
  #|            <h3 class="table-section-title">Embedded manifest bundle</h3>
  #|            <table class="task-table"><thead><tr><th style="width:20%">Asset / provider</th><th style="width:24%">Manifest / source</th><th style="width:24%">Content digests</th><th style="width:18%">Selected bindings</th><th style="width:14%">Status</th></tr></thead><tbody id="library-manifest-bundle-body"></tbody></table>
  #|            <h3 class="table-section-title">Manifest bundle issues</h3>
  #|            <table class="task-table"><thead><tr><th style="width:20%">Code</th><th style="width:24%">Asset / binding</th><th style="width:22%">Target</th><th style="width:34%">Message</th></tr></thead><tbody id="library-manifest-bundle-issue-body"></tbody></table>
  #|            <h3 class="table-section-title">Application usage</h3>
  #|            <table class="task-table"><thead><tr><th style="width:24%">Application</th><th style="width:22%">Binding</th><th style="width:30%">Asset</th><th style="width:12%">Matches</th><th style="width:12%">Status</th></tr></thead><tbody id="library-usage-body"></tbody></table>
  #|            <h3 class="table-section-title">Issues</h3>
  #|            <table class="task-table"><thead><tr><th style="width:14%">Severity</th><th style="width:24%">Code</th><th style="width:24%">Target</th><th style="width:38%">Message</th></tr></thead><tbody id="library-issue-body"></tbody></table>
  #|          </div>
  #|          <div class="monitor-view library-view" id="monitor-profiles" hidden>
  #|            <div class="contract-metrics">
  #|              <div class="contract-metric"><span>Profiles</span><strong id="run-plan-profile-count">0</strong><span class="metric-detail" id="run-plan-status">pending</span></div>
  #|              <div class="contract-metric"><span>Bindings</span><strong id="run-plan-binding-count">0</strong><span class="metric-detail" id="run-plan-binding-detail">0 tasks / 0 apps / 0 providers</span></div>
  #|              <div class="contract-metric"><span>Artifacts</span><strong id="run-plan-artifact-count">0</strong><span class="metric-detail" id="run-plan-artifact-status">offline only</span></div>
  #|              <div class="contract-metric"><span>Plan digest</span><strong id="run-plan-digest">pending</strong><span class="metric-detail" id="run-plan-seed">seed 0 / not executed</span></div>
  #|            </div>
  #|            <h3 class="table-section-title">Runtime profiles</h3>
  #|            <table class="task-table"><thead><tr><th style="width:22%">Profile</th><th style="width:18%">Kind / backend</th><th style="width:22%">Bindings</th><th style="width:24%">Routes / policy</th><th style="width:14%">Status</th></tr></thead><tbody id="run-plan-profile-body"></tbody></table>
  #|            <h3 class="table-section-title">Planned artifacts</h3>
  #|            <table class="task-table"><thead><tr><th style="width:20%">Profile</th><th style="width:18%">Kind</th><th style="width:24%">Route</th><th style="width:24%">Schema / consumer</th><th style="width:14%">Boundary</th></tr></thead><tbody id="run-plan-artifact-body"></tbody></table>
  #|            <h3 class="table-section-title">Issues</h3>
  #|            <table class="task-table"><thead><tr><th style="width:14%">Severity</th><th style="width:24%">Code</th><th style="width:24%">Target</th><th style="width:38%">Message</th></tr></thead><tbody id="run-plan-issue-body"></tbody></table>
  #|          </div>
  #|          <div class="monitor-view contract-view" id="monitor-objects" hidden>
  #|            <div class="contract-metrics">
  #|              <div class="contract-metric"><span>Objects</span><strong id="contract-object-count">0</strong><span class="metric-detail" id="contract-binding-count">0 bindings</span></div>
  #|              <div class="contract-metric"><span>Covered</span><strong id="contract-covered-count">0 / 0</strong><span class="metric-detail" id="contract-trace-count">0 matched / 0 unmatched</span></div>
  #|              <div class="contract-metric"><span>Violations</span><strong id="contract-violation-count">0</strong><span class="metric-detail" id="contract-checked-count">0 events checked</span></div>
  #|              <div class="contract-metric"><span>Actions</span><strong id="contract-action-count">0 / 0</strong><span class="metric-detail" id="contract-action-detail">0 observed / 0 evaluated</span></div>
  #|            </div>
  #|            <h3 class="table-section-title">Object contracts</h3>
  #|            <table class="task-table">
  #|              <thead><tr><th style="width:20%">Object</th><th style="width:22%">Contract</th><th style="width:20%">Timing</th><th style="width:20%">Safety</th><th style="width:18%">Observation</th></tr></thead>
  #|              <tbody id="contract-object-body"><tr><td colspan="5" class="loading">Loading object contracts...</td></tr></tbody>
  #|            </table>
  #|            <h3 class="table-section-title">Violations</h3>
  #|            <table class="task-table">
  #|              <thead><tr><th style="width:18%">Kind</th><th style="width:22%">Object</th><th style="width:16%">Event</th><th style="width:44%">Reason</th></tr></thead>
  #|              <tbody id="contract-violation-body"><tr><td colspan="4" class="loading">Loading contract violations...</td></tr></tbody>
  #|            </table>
  #|            <h3 class="table-section-title">Timeout actions</h3>
  #|            <table class="task-table">
  #|              <thead><tr><th style="width:20%">Status</th><th style="width:22%">Object</th><th style="width:16%">Trigger</th><th style="width:42%">Expected / observed</th></tr></thead>
  #|              <tbody id="contract-action-body"><tr><td colspan="4" class="loading">Loading timeout actions...</td></tr></tbody>
  #|            </table>
  #|          </div>
  #|          <div class="monitor-view library-view" id="monitor-protocols" hidden>
  #|            <div class="contract-metrics">
  #|              <div class="contract-metric"><span>Sessions</span><strong id="protocol-session-count">0</strong><span class="metric-detail" id="protocol-session-status">pending</span></div>
  #|              <div class="contract-metric"><span>Roles</span><strong id="protocol-role-count">0 / 0</strong><span class="metric-detail" id="protocol-role-status">0 unresolved</span></div>
  #|              <div class="contract-metric"><span>Edges</span><strong id="protocol-edge-count">0</strong><span class="metric-detail" id="protocol-edge-status">0 compatible / 0 incompatible</span></div>
  #|              <div class="contract-metric"><span>Issues</span><strong id="protocol-issue-count">0</strong><span class="metric-detail" id="protocol-boundary-status">catalog declaration only / unverified</span></div>
  #|            </div>
  #|            <div class="contract-metrics">
  #|              <div class="contract-metric"><span>Runtime monitor</span><strong id="protocol-runtime-status">not observed</strong><span class="metric-detail" id="protocol-runtime-source">no runner session</span></div>
  #|              <div class="contract-metric"><span>Manifest bundle</span><strong id="protocol-runtime-bundle">unavailable</strong><span class="metric-detail" id="protocol-runtime-bundle-detail">no composition provenance</span></div>
  #|              <div class="contract-metric"><span>Adapter manifests</span><strong id="protocol-runtime-manifests">0 / 0</strong><span class="metric-detail" id="protocol-runtime-manifest-detail">not ingested</span></div>
  #|              <div class="contract-metric"><span>Project bindings</span><strong id="protocol-runtime-bindings">0 / 0</strong><span class="metric-detail" id="protocol-runtime-binding-detail">not resolved</span></div>
  #|              <div class="contract-metric"><span>Catalog</span><strong id="protocol-runtime-catalog">0 / 0</strong><span class="metric-detail" id="protocol-runtime-catalog-detail">not compiled</span></div>
  #|              <div class="contract-metric"><span>Mapping</span><strong id="protocol-runtime-mapping">0 / 0</strong><span class="metric-detail" id="protocol-runtime-mapping-detail">0 gaps / 0 duplicates</span></div>
  #|              <div class="contract-metric"><span>Role monitors</span><strong id="protocol-runtime-roles">0 / 0</strong><span class="metric-detail" id="protocol-runtime-role-detail">0 violations</span></div>
  #|              <div class="contract-metric"><span>Epoch</span><strong id="protocol-runtime-epoch">sequence 0</strong><span class="metric-detail" id="protocol-runtime-policy">terminal closes current session</span></div>
  #|            </div>
  #|            <h3 class="table-section-title">Protocol sessions</h3>
  #|            <table class="task-table"><thead><tr><th style="width:22%">Application</th><th style="width:24%">Asset / protocol</th><th style="width:32%">Package / symbol</th><th style="width:22%">Status</th></tr></thead><tbody id="protocol-session-body"></tbody></table>
  #|            <h3 class="table-section-title">Role capability bindings</h3>
  #|            <table class="task-table"><thead><tr><th style="width:24%">Protocol / role</th><th style="width:22%">Device</th><th style="width:32%">Capability</th><th style="width:22%">Status</th></tr></thead><tbody id="protocol-role-body"></tbody></table>
  #|            <h3 class="table-section-title">Role monitor plans</h3>
  #|            <table class="task-table"><thead><tr><th style="width:24%">Protocol / role</th><th style="width:22%">Device / trace node</th><th style="width:32%">Local steps / terminal labels</th><th style="width:22%">Status</th></tr></thead><tbody id="protocol-projection-body"></tbody></table>
  #|            <h3 class="table-section-title">Local protocol steps</h3>
  #|            <table class="task-table"><thead><tr><th style="width:22%">Role / local step</th><th style="width:24%">Direction / peer</th><th style="width:34%">Global message / object</th><th style="width:20%">Monitor binding</th></tr></thead><tbody id="protocol-local-step-body"></tbody></table>
  #|            <h3 class="table-section-title">Runtime mapping rules</h3>
  #|            <table class="task-table"><thead><tr><th style="width:23%">Source selector</th><th style="width:18%">Classification</th><th style="width:27%">Protocol target</th><th style="width:32%">Reason</th></tr></thead><tbody id="protocol-runtime-rule-body"></tbody></table>
  #|            <h3 class="table-section-title">Provider adapter manifests</h3>
  #|            <table class="task-table"><thead><tr><th style="width:28%">Manifest / provider</th><th style="width:22%">Schema / version</th><th style="width:28%">Canonical digest</th><th style="width:22%">Status</th></tr></thead><tbody id="protocol-runtime-manifest-body"></tbody></table>
  #|            <h3 class="table-section-title">Adapter manifest issues</h3>
  #|            <table class="task-table"><thead><tr><th style="width:20%">Code</th><th style="width:24%">Manifest / provider</th><th style="width:22%">Target</th><th style="width:34%">Message</th></tr></thead><tbody id="protocol-runtime-manifest-issue-body"></tbody></table>
  #|            <h3 class="table-section-title">Resolved project adapter bindings</h3>
  #|            <table class="task-table"><thead><tr><th style="width:24%">Binding / session</th><th style="width:24%">Manifest / provider</th><th style="width:26%">Adapter / mapping</th><th style="width:26%">Digest / status</th></tr></thead><tbody id="protocol-runtime-binding-body"></tbody></table>
  #|            <h3 class="table-section-title">Project adapter binding issues</h3>
  #|            <table class="task-table"><thead><tr><th style="width:20%">Code</th><th style="width:24%">Binding</th><th style="width:22%">Target</th><th style="width:34%">Message</th></tr></thead><tbody id="protocol-runtime-binding-issue-body"></tbody></table>
  #|            <h3 class="table-section-title">Runtime mapping catalog</h3>
  #|            <table class="task-table"><thead><tr><th style="width:24%">Mapping / session</th><th style="width:24%">Source adapter</th><th style="width:30%">Coverage</th><th style="width:22%">Status</th></tr></thead><tbody id="protocol-runtime-plan-body"></tbody></table>
  #|            <h3 class="table-section-title">Protocol monitor epochs</h3>
  #|            <table class="task-table"><thead><tr><th style="width:24%">Mapping / session</th><th style="width:24%">Source session</th><th style="width:28%">Runtime / monitor</th><th style="width:24%">Verdict</th></tr></thead><tbody id="protocol-runtime-epoch-body"></tbody></table>
  #|            <h3 class="table-section-title">Mapping catalog issues</h3>
  #|            <table class="task-table"><thead><tr><th style="width:18%">Code</th><th style="width:22%">Mapping</th><th style="width:24%">Target</th><th style="width:36%">Message</th></tr></thead><tbody id="protocol-runtime-catalog-issue-body"></tbody></table>
  #|            <h3 class="table-section-title">Classified source events</h3>
  #|            <table class="task-table"><thead><tr><th style="width:12%">Source</th><th style="width:24%">Profile event</th><th style="width:18%">Class</th><th style="width:24%">Protocol projection</th><th style="width:22%">Reason</th></tr></thead><tbody id="protocol-runtime-event-body"></tbody></table>
  #|            <h3 class="table-section-title">Runtime role monitors</h3>
  #|            <table class="task-table"><thead><tr><th style="width:22%">Protocol / role</th><th style="width:22%">Device / trace</th><th style="width:22%">Steps</th><th style="width:20%">Observations</th><th style="width:14%">Status</th></tr></thead><tbody id="protocol-runtime-role-body"></tbody></table>
  #|            <h3 class="table-section-title">Runtime protocol violations</h3>
  #|            <table class="task-table"><thead><tr><th style="width:20%">Role / device</th><th style="width:12%">Event</th><th style="width:22%">Expected</th><th style="width:22%">Observed</th><th style="width:24%">Reason</th></tr></thead><tbody id="protocol-runtime-violation-body"></tbody></table>
  #|            <h3 class="table-section-title">Message edges</h3>
  #|            <table class="task-table"><thead><tr><th style="width:22%">Message / object</th><th style="width:26%">Route</th><th style="width:32%">Requirement / capability</th><th style="width:20%">Status</th></tr></thead><tbody id="protocol-edge-body"></tbody></table>
  #|            <h3 class="table-section-title">Issues</h3>
  #|            <table class="task-table"><thead><tr><th style="width:14%">Severity</th><th style="width:26%">Code</th><th style="width:22%">Target</th><th style="width:38%">Message</th></tr></thead><tbody id="protocol-issue-body"></tbody></table>
  #|          </div>
  #|          <div class="monitor-view runner-view" id="monitor-runner" hidden>
  #|            <div class="runner-toolbar">
  #|              <label class="control-field"><span>Seed</span><input id="runner-seed" data-runner-control type="number" min="0" step="1" value="42" /></label>
  #|              <label class="control-field"><span>Variant</span><select id="runner-variant" data-runner-control><option value="nominal">nominal</option><option value="stale-command">stale-command</option><option value="out-of-order-status">out-of-order-status</option><option value="injected-fault">injected-fault</option></select></label>
  #|              <label class="control-field"><span>Pace ms</span><input id="runner-pace" data-runner-control type="number" min="1" max="1000" step="1" value="40" /></label>
  #|              <div class="runner-actions"><button class="action-button" id="runner-start" type="button">Start</button><button class="action-button" id="runner-stop" type="button">Stop</button></div>
  #|            </div>
  #|            <div class="runner-metrics">
  #|              <div class="runner-metric"><span>Session</span><strong id="runner-session">none</strong><span class="metric-detail" id="runner-adapter">cia402-scenario-loop</span></div>
  #|              <div class="runner-metric"><span>Scenario</span><strong id="runner-scenario">not-evaluated</strong><span class="metric-detail" id="runner-execution">actual runner false</span></div>
  #|              <div class="runner-metric"><span>Project contract</span><strong id="runner-contract">not-observed</strong><span class="metric-detail" id="runner-sequences">runtime 0 / monitor 0</span></div>
  #|              <div class="runner-metric"><span>Stream</span><strong id="runner-stream">0 retained</strong><span class="metric-detail" id="runner-provenance">gap 0 / dropped 0 / unverified</span></div>
  #|            </div>
  #|            <table class="task-table">
  #|              <thead><tr><th style="width:12%">Sequence</th><th style="width:14%">Kind</th><th style="width:14%">Status</th><th style="width:22%">Trace</th><th style="width:38%">Message</th></tr></thead>
  #|              <tbody id="runner-event-body"><tr><td colspan="5" class="empty">No runner session</td></tr></tbody>
  #|            </table>
  #|          </div>
  #|          <div class="table-wrap monitor-view" id="monitor-diagnostics" hidden>
  #|            <table class="task-table">
  #|              <thead><tr><th style="width:13%">Severity</th><th style="width:20%">Code</th><th style="width:16%">Task</th><th style="width:35%">Message</th><th style="width:16%">Observed</th></tr></thead>
  #|              <tbody id="diagnostic-body"><tr><td colspan="5" class="loading">Loading diagnostics...</td></tr></tbody>
  #|            </table>
  #|          </div>
  #|          <div class="table-wrap monitor-view" id="monitor-evidence" hidden>
  #|            <table class="task-table">
  #|              <thead><tr><th style="width:23%">Artifact</th><th style="width:13%">Kind</th><th style="width:16%">Status</th><th style="width:32%">Route / blocker</th><th style="width:16%">Trust</th></tr></thead>
  #|              <tbody id="evidence-body"><tr><td colspan="5" class="loading">Loading evidence...</td></tr></tbody>
  #|            </table>
  #|          </div>
  #|          <div class="monitor-view runner-view" id="monitor-reports" hidden>
  #|            <div class="runner-toolbar">
  #|              <div class="runner-actions"><button class="action-button" id="report-generate" type="button">Generate report</button><button class="action-button" id="report-download" type="button">Download report</button><button class="action-button" id="artifact-generate" type="button">Generate bundle</button><button class="action-button" id="artifact-download" type="button">Download bundle</button><button class="action-button" id="artifact-verify" type="button">Verify bundle</button><input id="artifact-file" type="file" accept="application/json,.json" hidden /></div>
  #|            </div>
  #|            <div class="runner-metrics">
  #|              <div class="runner-metric"><span>Bundle</span><strong id="artifact-status">empty</strong><span class="metric-detail" id="artifact-sequence">sequence 0</span></div>
  #|              <div class="runner-metric"><span>Integrity</span><strong id="artifact-integrity">not verified</strong><span class="metric-detail" id="artifact-digest">no digest</span></div>
  #|              <div class="runner-metric"><span>Members</span><strong id="artifact-members">0</strong><span class="metric-detail" id="artifact-bytes">0 payload bytes</span></div>
  #|              <div class="runner-metric"><span>Import</span><strong id="artifact-verify-status">not checked</strong><span class="metric-detail">offline integrity only</span></div>
  #|            </div>
  #|            <div class="runner-metrics">
  #|              <div class="runner-metric"><span>Current</span><strong id="report-status">empty</strong><span class="metric-detail" id="report-sequence">sequence 0</span></div>
  #|              <div class="runner-metric"><span>Session</span><strong id="report-session">none</strong><span class="metric-detail" id="report-revision">revision 0</span></div>
  #|              <div class="runner-metric"><span>Plan evidence</span><strong id="report-evidence">0 / 0 / 0</strong><span class="metric-detail">present / missing / blocked</span></div>
  #|              <div class="runner-metric"><span>History</span><strong id="report-history">0 / 16</strong><span class="metric-detail" id="report-boundary">offline / unverified</span></div>
  #|            </div>
  #|            <table class="task-table">
  #|              <thead><tr><th style="width:10%">Sequence</th><th style="width:18%">Status</th><th style="width:24%">Session</th><th style="width:16%">Verdicts</th><th style="width:16%">Runtime / monitor</th><th style="width:16%">Evidence</th></tr></thead>
  #|              <tbody id="report-body"><tr><td colspan="6" class="empty">No commissioning reports generated</td></tr></tbody>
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
  #|                <div class="boundary-row"><span>Source</span><span class="boundary-value" id="runtime-source">none</span></div>
  #|                <div class="boundary-row"><span>Source status</span><span class="boundary-value" id="runtime-source-status">disconnected</span></div>
  #|                <div class="boundary-row"><span>Sequence</span><span class="boundary-value" id="runtime-sequence">0</span></div>
  #|                <div class="boundary-row"><span>Observed at</span><span class="boundary-value" id="runtime-observed-at">not observed</span></div>
  #|                <div class="boundary-row"><span>Observation</span><span class="boundary-value" id="runtime-trust">unverified</span></div>
  #|                <div class="boundary-row"><span>Evidence</span><span class="boundary-value" id="runtime-evidence-boundary">not claimed</span></div>
  #|              </div>
  #|            </div>
  #|            <div>
  #|              <h3 class="section-label">Contract monitor</h3>
  #|              <div class="boundary-list">
  #|                <div class="boundary-row"><span>Asset</span><span class="boundary-value" id="contract-asset">not loaded</span></div>
  #|                <div class="boundary-row"><span>Source</span><span class="boundary-value" id="contract-source">none</span></div>
  #|                <div class="boundary-row"><span>Runtime sequence</span><span class="boundary-value" id="contract-runtime-sequence">0</span></div>
  #|                <div class="boundary-row"><span>Monitor sequence</span><span class="boundary-value" id="contract-monitor-sequence">0</span></div>
  #|                <div class="boundary-row"><span>Observed at</span><span class="boundary-value" id="contract-observed-at">not observed</span></div>
  #|                <div class="boundary-row"><span>Verdict</span><span class="boundary-value" id="contract-verdict">not-observed</span></div>
  #|                <div class="boundary-row"><span>Trace source</span><span class="boundary-value" id="contract-trust">unverified</span></div>
  #|              </div>
  #|            </div>
  #|            <div class="live-controls">
  #|              <h3 class="section-label">Live actions</h3>
  #|              <div class="live-form">
  #|                <label class="control-field"><span>Adapter</span><input id="live-adapter" data-live-control type="text" value="windows-npcap" readonly /></label>
  #|                <div class="interface-field"><label class="control-field"><span>Interface</span><input id="live-interface" data-live-control type="text" list="npcap-interface-options" placeholder="\Device\NPF_{...}" autocomplete="off" /></label><button class="icon-button interface-refresh" id="refresh-interfaces" type="button" title="Refresh Npcap interfaces" aria-label="Refresh Npcap interfaces">&#8635;</button></div>
  #|                <label class="control-field"><span>Exact confirmation</span><input id="live-confirm" data-live-control type="text" placeholder="repeat interface exactly" autocomplete="off" /></label>
  #|                <datalist id="npcap-interface-options"></datalist>
  #|                <label class="control-field full"><span>Artifact directory</span><input id="live-artifact-dir" data-live-control type="text" value="_build/isoproject-workbench" /></label>
  #|                <label class="allow-row full"><input id="allow-live" data-live-control type="checkbox" /><span>Allow live handoff</span></label>
  #|                <div class="boundary-row full"><span>Discovery status</span><span class="boundary-value" id="interface-discovery-status">not loaded</span></div>
  #|                <div class="boundary-row full"><span>Discovery source</span><span class="boundary-value" id="interface-discovery-source">none</span></div>
  #|                <div class="boundary-row full"><span>Interface count</span><span class="boundary-value" id="interface-discovery-count">0 / 0</span></div>
  #|                <div class="boundary-row full"><span>Discovery sequence</span><span class="boundary-value" id="interface-discovery-sequence">0</span></div>
  #|                <div class="boundary-row full"><span>Interfaces observed</span><span class="boundary-value" id="interfaces-observed">false</span></div>
  #|                <div class="action-grid full">
  #|                  <button class="action-button" type="button" data-action-endpoint="profinet-scan">PROFINET scan</button>
  #|                  <button class="action-button" type="button" data-action-endpoint="moonecat-scan">MoonECAT scan</button>
  #|                  <button class="action-button" type="button" data-action-endpoint="live-commissioning">Commission</button>
  #|                  <button class="action-button" type="button" data-action-endpoint="diagnostics-capture">Capture</button>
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
extern "js" fn workbench_document_available() -> Bool =
  #|function() {
  #|  return typeof document === "object" && document !== null && typeof DOMParser === "function";
  #|}

///|
/// The native backend serves only a mount shell. The frontend bundle owns the
/// full document body and styles, and installs them before behavior starts.
extern "js" fn install_workbench_document(document_html : String) -> Unit =
  #|function(documentHtml) {
  #|  const parsed = new DOMParser().parseFromString(documentHtml, "text/html");
  #|  if (!parsed.body.querySelector(".workbench")) {
  #|    throw new Error("workbench frontend document template is incomplete");
  #|  }
  #|  document.title = parsed.title || "IsoProject Workbench";
  #|  for (const existing of document.head.querySelectorAll("style[data-workbench-owned]")) {
  #|    existing.remove();
  #|  }
  #|  for (const sourceStyle of parsed.head.querySelectorAll("style")) {
  #|    const style = document.createElement("style");
  #|    style.dataset.workbenchOwned = "true";
  #|    style.textContent = sourceStyle.textContent;
  #|    document.head.append(style);
  #|  }
  #|  const nodes = Array.from(parsed.body.childNodes, (node) => document.importNode(node, true));
  #|  document.body.replaceChildren(...nodes);
  #|}

///|
extern "js" fn install_workbench_behavior() -> Unit =
  #|function() {
  #|"use strict";
  #|
  #|const API_CONTRACT = globalThis.IsoProjectWorkbenchApiContract;
  #|if (!API_CONTRACT || !Array.isArray(API_CONTRACT.endpoints) || API_CONTRACT.endpoint_count !== API_CONTRACT.endpoints.length) {
  #|  throw new Error("workbench API contract manifest missing or invalid");
  #|}
  #|if (API_CONTRACT.server_executes_live_io_now || API_CONTRACT.server_opens_nic_now || API_CONTRACT.live_evidence_claim) {
  #|  throw new Error("workbench API contract live boundary mismatch");
  #|}
  #|const API_REQUESTS = globalThis.IsoProjectWorkbenchApiRequests;
  #|const API_RESPONSES = globalThis.IsoProjectWorkbenchApiResponses;
  #|const OPERATION_GUARDS = globalThis.IsoProjectWorkbenchOperationGuards;
  #|if (!API_REQUESTS || typeof API_REQUESTS.projectActivate !== "function" || typeof API_REQUESTS.runnerStart !== "function" || typeof API_REQUESTS.liveAction !== "function" || typeof API_REQUESTS.commissioningReportGenerate !== "function" || typeof API_REQUESTS.offlineArtifactBundleGenerate !== "function" || !API_RESPONSES || typeof API_RESPONSES.decode !== "function" || !OPERATION_GUARDS || typeof OPERATION_GUARDS.epochCurrent !== "function" || typeof OPERATION_GUARDS.reportCurrent !== "function" || typeof OPERATION_GUARDS.artifactCurrent !== "function") {
  #|  throw new Error("workbench shared DTO boundary is missing");
  #|}
  #|const API_ENDPOINTS = new Map(API_CONTRACT.endpoints.map((endpoint) => [endpoint.id, endpoint]));
  #|
  #|function apiEndpoint(id) {
  #|  const endpoint = API_ENDPOINTS.get(id);
  #|  if (!endpoint) throw new Error(`workbench API endpoint ${id} is missing`);
  #|  return endpoint;
  #|}
  #|
  #|function apiPath(id) {
  #|  return apiEndpoint(id).path;
  #|}
  #|
  #|function apiSchema(id, index = 0) {
  #|  const schema = apiEndpoint(id).response_schemas[index];
  #|  if (!schema) throw new Error(`workbench API endpoint ${id} schema ${index} is missing`);
  #|  return schema;
  #|}
  #|
  #|async function apiFetch(id, options = {}) {
  #|  const endpoint = apiEndpoint(id);
  #|  const { query, ...fetchOptions } = options;
  #|  const headers = { ...(fetchOptions.headers || {}) };
  #|  if (endpoint.request_media_type) headers["Content-Type"] = endpoint.request_media_type;
  #|  const queryText = query ? new URLSearchParams(query).toString() : "";
  #|  const path = queryText ? `${endpoint.path}?${queryText}` : endpoint.path;
  #|  const response = await fetchWithTimeout(path, {
  #|    ...fetchOptions,
  #|    method: endpoint.http_method,
  #|    headers,
  #|  });
  #|  if (!endpoint.status_codes.includes(response.status)) {
  #|    throw new Error(`${endpoint.path} returned undeclared status ${response.status}`);
  #|  }
  #|  return response;
  #|}
  #|
  #|async function apiJson(endpointId, response, stateWrite = true) {
  #|  const decoded = API_RESPONSES.decode(endpointId, response.status, await response.text());
  #|  if (!decoded.accepted || decoded.state_write_allowed !== stateWrite) {
  #|    const issue = Array.isArray(decoded.issues) ? decoded.issues.join(", ") : "unknown decode failure";
  #|    throw new Error(`${apiPath(endpointId)} typed response rejected: ${issue}`);
  #|  }
  #|  return JSON.parse(decoded.canonical_json);
  #|}
  #|
  #|function decodeRunnerFrame(text) {
  #|  const decoded = API_RESPONSES.decode("runtime-runner-stream", 101, text);
  #|  if (!decoded.accepted || !decoded.state_write_allowed) return null;
  #|  return JSON.parse(decoded.canonical_json);
  #|}
  #|
  #|const state = {
  #|  projectDocument: null,
  #|  projectPreview: null,
  #|  projectAction: null,
  #|  projectImport: null,
  #|  projectDocumentBusy: false,
  #|  projectDocumentDirty: false,
  #|  project: null,
  #|  projectValidation: null,
  #|  capabilities: null,
  #|  contractRequirements: null,
  #|  protocolSessions: null,
  #|  protocolMonitor: null,
  #|  libraries: null,
  #|  runPlans: null,
  #|  tasks: null,
  #|  runtime: null,
  #|  diagnostics: null,
  #|  evidence: null,
  #|  contractMonitor: null,
  #|  runner: null,
  #|  reports: null,
  #|  reportBusy: false,
  #|  artifacts: null,
  #|  artifactBusy: false,
  #|  artifactVerification: null,
  #|  projectEpoch: 0,
  #|  interfaceDiscovery: null,
  #|  runnerEvents: [],
  #|  runnerSession: "",
  #|  runnerCursor: 0,
  #|  runnerGapCount: 0,
  #|  runnerStreamTerminal: false,
  #|  runnerSocketOpenCount: 0,
  #|  runnerSocket: null,
  #|  runnerBusy: false,
  #|  selectedId: null,
  #|  monitorView: "tasks",
  #|  loading: false,
  #|  runtimeLoading: false,
  #|  runtimeError: false,
  #|  actionBusy: false,
  #|  interfaceLoading: false,
  #|};
  #|
  #|const HTTP_TIMEOUT_MS = 5000;
  #|const RUNTIME_POLL_MS = 2000;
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
  #|function renderProjectDocument() {
  #|  const current = state.projectDocument;
  #|  const preview = state.projectPreview;
  #|  const action = state.projectAction;
  #|  const imported = state.projectImport;
  #|  const editor = byId("project-editor");
  #|  const byteCount = new TextEncoder().encode(editor.value).length;
  #|  setText("project-revision", current?.project_revision || 0);
  #|  setText("project-preview-status", imported?.status || action?.status || preview?.status || current?.status || "not loaded");
  #|  setText("project-document-digest", preview?.document_digest || current?.document_digest || "none");
  #|  setText("project-document-bytes", byteCount);
  #|  setText("project-import-source", imported?.source_bundle_integrity_digest ? `${imported.source_project_id} r${imported.source_project_revision} / report ${imported.source_report_sequence}` : "none");
  #|  setText("project-import-context", imported ? (imported.source_context_current ? "current" : "detached") : "not imported");
  #|  const issues = imported?.issues?.length ? imported.issues.map((message) => ({ code: imported.status, target: "import", message })) : preview?.issues || (action?.issues || []).map((message) => ({ code: action.status, target: "activation", message }));
  #|  const lint = byId("project-lint");
  #|  lint.replaceChildren();
  #|  for (const issue of issues) {
  #|    lint.appendChild(make("li", "", `${issue.code} / ${issue.target}: ${issue.message}`));
  #|  }
  #|  const busy = state.projectDocumentBusy;
  #|  byId("project-open").disabled = busy;
  #|  byId("project-import").disabled = busy;
  #|  byId("project-preview").disabled = busy || byteCount === 0;
  #|  byId("project-activate").disabled = busy || state.loading || !preview?.activation_ready || preview.base_project_revision !== current?.project_revision || runnerIsActive();
  #|  editor.disabled = busy;
  #|}
  #|
  #|function applyProjectDocument(resource, replaceText = false) {
  #|  if (resource.server_executes_live_io_now || resource.server_opens_nic_now || resource.runtime_observation_verified || resource.live_evidence_claim) {
  #|    throw new Error("project document boundary mismatch");
  #|  }
  #|  const revisionChanged = state.projectDocument && state.projectDocument.project_revision !== resource.project_revision;
  #|  state.projectDocument = resource;
  #|  if (revisionChanged) {
  #|    state.projectEpoch += 1;
  #|    state.projectPreview = null;
  #|    state.projectAction = null;
  #|    state.projectImport = null;
  #|    state.reports = null;
  #|    state.artifacts = null;
  #|    state.artifactVerification = null;
  #|  }
  #|  if (replaceText || revisionChanged || !state.projectDocumentDirty) {
  #|    byId("project-editor").value = resource.document_text;
  #|    state.projectDocumentDirty = false;
  #|  }
  #|  renderProjectDocument();
  #|}
  #|
  #|function setProjectDocumentBusy(busy) {
  #|  state.projectDocumentBusy = busy;
  #|  renderProjectDocument();
  #|}
  #|
  #|function readProjectFile(file) {
  #|  return new Promise((resolve, reject) => {
  #|    const reader = new FileReader();
  #|    reader.addEventListener("load", () => resolve(String(reader.result || "")));
  #|    reader.addEventListener("error", () => reject(reader.error || new Error("project file read failed")));
  #|    reader.readAsText(file);
  #|  });
  #|}
  #|
  #|async function importProjectArtifact(file) {
  #|  if (state.projectDocumentBusy || !file || !state.projectDocument) return;
  #|  if (file.size > 262144) {
  #|    setStatus("Offline artifact bundle exceeds the 262144-byte import limit", true);
  #|    return;
  #|  }
  #|  const operationEpoch = state.projectEpoch;
  #|  state.projectImport = null;
  #|  setProjectDocumentBusy(true);
  #|  try {
  #|    const text = await readProjectFile(file);
  #|    if (!OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) return;
  #|    const response = await apiFetch("project-artifact-import", { body: text });
  #|    if (!OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) return;
  #|    const value = await apiJson("project-artifact-import", response);
  #|    if (!OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) return;
  #|    if (value.schema !== apiSchema("project-artifact-import")) throw new Error("project artifact import schema mismatch");
  #|    if (value.http_status !== response.status) throw new Error("project artifact import status mismatch");
  #|    if (value.server_executes_live_io_now || value.server_opens_nic_now || value.runtime_observation_verified || value.trace_source_verified || value.live_evidence_claim) {
  #|      throw new Error("project artifact import boundary mismatch");
  #|    }
  #|    state.projectImport = value;
  #|    if (!response.ok) {
  #|      setStatus(`Project artifact import ${value.status} (${response.status}): ${value.issues.join(", ")}`, true);
  #|      renderProjectDocument();
  #|      return;
  #|    }
  #|    const preview = value.preview;
  #|    if (!value.detached_integrity_verified || !preview?.activation_ready) throw new Error("project artifact import did not produce a ready preview");
  #|    if (value.active_project_id !== state.projectDocument.summary.project_id || value.active_project_revision !== state.projectDocument.project_revision || preview.base_project_revision !== state.projectDocument.project_revision) {
  #|      throw new Error("project artifact import active context mismatch");
  #|    }
  #|    byId("project-editor").value = preview.document_text;
  #|    state.projectDocumentDirty = true;
  #|    state.projectPreview = preview;
  #|    state.projectAction = null;
  #|    renderProjectDocument();
  #|    setStatus(`Imported detached bundle ${value.source_project_id} r${value.source_project_revision} as preview ${preview.preview_sequence}; activation is still explicit`);
  #|  } catch (error) {
  #|    if (OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) {
  #|      setStatus(error instanceof Error ? error.message : String(error), true);
  #|    }
  #|  } finally {
  #|    setProjectDocumentBusy(false);
  #|  }
  #|}
  #|
  #|async function previewProjectDocument() {
  #|  if (state.projectDocumentBusy) return;
  #|  const operationEpoch = state.projectEpoch;
  #|  state.projectImport = null;
  #|  setProjectDocumentBusy(true);
  #|  try {
  #|    const response = await apiFetch("project-preview", {
  #|      body: byId("project-editor").value,
  #|    });
  #|    if (!OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) return;
  #|    const value = await apiJson("project-preview", response);
  #|    if (!OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) return;
  #|    if (value.schema !== apiSchema("project-preview")) throw new Error("project preview schema mismatch");
  #|    if (value.http_status !== response.status) throw new Error("project preview status mismatch");
  #|    state.projectPreview = value;
  #|    state.projectAction = null;
  #|    setStatus(`Project preview ${value.status} (${response.status}), ${value.lint_issue_count} lint issues`);
  #|  } catch (error) {
  #|    if (OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) {
  #|      setStatus(error instanceof Error ? error.message : String(error), true);
  #|    }
  #|  } finally {
  #|    setProjectDocumentBusy(false);
  #|  }
  #|}
  #|
  #|async function fetchProjectResources() {
  #|  const [documentResource, project, projectValidation, capabilities, contractRequirements, protocolSessions, libraries, runPlans, tasks, runtimeResources, contractMonitor, protocolMonitor, runner, reports, artifacts] = await Promise.all([
  #|    fetchResource("project-document"),
  #|    fetchResource("project-tree"),
  #|    fetchResource("project-validation"),
  #|    fetchResource("project-capabilities"),
  #|    fetchResource("project-contract-requirements"),
  #|    fetchResource("project-protocol-sessions"),
  #|    fetchResource("project-libraries"),
  #|    fetchResource("project-run-plans"),
  #|    fetchResource("tasks"),
  #|    fetchRuntimeResources(),
  #|    fetchContractMonitor(),
  #|    fetchProtocolMonitor(),
  #|    fetchRunner(),
  #|    fetchReports(),
  #|    fetchArtifacts(),
  #|  ]);
  #|  if (documentResource.summary.project_id !== project.project_id || projectValidation.project_id !== project.project_id || capabilities.project_id !== project.project_id || contractRequirements.project_id !== project.project_id || protocolSessions.project_id !== project.project_id || libraries.project_id !== project.project_id || runPlans.project_id !== project.project_id || tasks.project_id !== project.project_id || runtimeResources.runtime.project_id !== project.project_id || contractMonitor.project_id !== project.project_id || protocolMonitor.project_id !== project.project_id || runner.project_id !== project.project_id || reports.project_id !== project.project_id || artifacts.project_id !== project.project_id) {
  #|    throw new Error("project-dependent resource identity mismatch");
  #|  }
  #|  if (projectValidation.project_revision !== documentResource.project_revision) {
  #|    throw new Error("project validation revision mismatch");
  #|  }
  #|  if (capabilities.project_revision !== documentResource.project_revision) {
  #|    throw new Error("capability matrix project revision mismatch");
  #|  }
  #|  if (contractRequirements.project_revision !== documentResource.project_revision) {
  #|    throw new Error("contract requirement project revision mismatch");
  #|  }
  #|  if (protocolSessions.project_revision !== documentResource.project_revision) {
  #|    throw new Error("protocol session project revision mismatch");
  #|  }
  #|  if (protocolMonitor.project_revision !== documentResource.project_revision) {
  #|    throw new Error("protocol monitor project revision mismatch");
  #|  }
  #|  if (libraries.project_revision !== documentResource.project_revision) {
  #|    throw new Error("library registry project revision mismatch");
  #|  }
  #|  if (runPlans.project_revision !== documentResource.project_revision) {
  #|    throw new Error("run plan project revision mismatch");
  #|  }
  #|  if (runner.project_revision !== documentResource.project_revision) {
  #|    throw new Error("runner project revision mismatch");
  #|  }
  #|  if (reports.project_revision !== documentResource.project_revision) {
  #|    throw new Error("commissioning reports project revision mismatch");
  #|  }
  #|  if (artifacts.project_revision !== documentResource.project_revision) {
  #|    throw new Error("offline artifacts project revision mismatch");
  #|  }
  #|  return { documentResource, project, projectValidation, capabilities, contractRequirements, protocolSessions, libraries, runPlans, tasks, runtimeResources, contractMonitor, protocolMonitor, runner, reports, artifacts };
  #|}
  #|
  #|function applyProjectResources(resources, replaceDocumentText = false) {
  #|  applyProjectDocument(resources.documentResource, replaceDocumentText);
  #|  state.project = resources.project;
  #|  applyProjectValidation(resources.projectValidation);
  #|  applyCapabilities(resources.capabilities);
  #|  applyContractRequirements(resources.contractRequirements);
  #|  applyProtocolSessions(resources.protocolSessions);
  #|  applyLibraries(resources.libraries);
  #|  applyRunPlans(resources.runPlans);
  #|  state.tasks = resources.tasks;
  #|  if (!state.selectedId || !resources.project.nodes.some((node) => node.id === state.selectedId)) {
  #|    state.selectedId = resources.project.root_id;
  #|  }
  #|  renderProject();
  #|  applyRuntimeResources(resources.runtimeResources);
  #|  applyContractMonitor(resources.contractMonitor);
  #|  applyProtocolMonitor(resources.protocolMonitor);
  #|  applyRunner(resources.runner);
  #|  applyReports(resources.reports);
  #|  applyArtifacts(resources.artifacts);
  #|  renderInspector();
  #|}
  #|
  #|async function activateProjectDocument() {
  #|  const preview = state.projectPreview;
  #|  if (state.projectDocumentBusy || state.loading || !preview?.activation_ready) return;
  #|  setProjectDocumentBusy(true);
  #|  try {
  #|    const response = await apiFetch("project-activate", {
  #|      body: JSON.stringify(API_REQUESTS.projectActivate(preview.preview_sequence, preview.document_digest)),
  #|    });
  #|    const value = await apiJson("project-activate", response);
  #|    if (value.schema !== apiSchema("project-activate")) throw new Error("project activation schema mismatch");
  #|    if (value.http_status !== response.status) throw new Error("project activation status mismatch");
  #|    state.projectAction = value;
  #|    if (!value.activated) {
  #|      setStatus(`Project activation ${value.status} (${response.status}): ${value.issues.join(", ")}`, true);
  #|      return;
  #|    }
  #|    const resources = await fetchProjectResources();
  #|    state.projectPreview = null;
  #|    state.projectAction = null;
  #|    state.projectDocumentDirty = false;
  #|    applyProjectResources(resources, true);
  #|    setConnection(true, `Activated project revision ${resources.documentResource.project_revision}; runtime, contracts, runner, and report history reset`);
  #|  } catch (error) {
  #|    setStatus(error instanceof Error ? error.message : String(error), true);
  #|  } finally {
  #|    setProjectDocumentBusy(false);
  #|  }
  #|}
  #|
  #|function liveRequest() {
  #|  return API_REQUESTS.liveAction(
  #|    byId("live-adapter").value,
  #|    byId("live-interface").value,
  #|    byId("live-confirm").value,
  #|    byId("allow-live").checked,
  #|    byId("live-artifact-dir").value,
  #|  );
  #|}
  #|
  #|function selectedInterfaceObserved() {
  #|  const name = byId("live-interface").value;
  #|  return Boolean(state.interfaceDiscovery?.interfaces?.some((item) => item.observed && item.name === name));
  #|}
  #|
  #|function renderInterfaceDiscovery() {
  #|  const resource = state.interfaceDiscovery;
  #|  const options = byId("npcap-interface-options");
  #|  options.replaceChildren();
  #|  if (!resource) {
  #|    setText("interface-discovery-status", "not loaded");
  #|    setText("interface-discovery-source", "none");
  #|    setText("interface-discovery-count", "0 / 0");
  #|    setText("interface-discovery-sequence", "0");
  #|    setText("interfaces-observed", "false");
  #|    return;
  #|  }
  #|  for (const item of resource.interfaces) {
  #|    const option = make("option");
  #|    option.value = item.name;
  #|    option.label = item.display_label;
  #|    options.appendChild(option);
  #|  }
  #|  setText("interface-discovery-status", resource.status);
  #|  setText("interface-discovery-source", resource.source);
  #|  setText("interface-discovery-count", `${resource.retained_interface_count} / ${resource.raw_interface_count}`);
  #|  setText("interface-discovery-sequence", resource.sequence);
  #|  setText("interfaces-observed", selectedInterfaceObserved());
  #|}
  #|
  #|function applyInterfaceDiscovery(resource) {
  #|  if (!Array.isArray(resource.interfaces)) throw new Error("interface discovery inventory is not an array");
  #|  if (!Number.isInteger(resource.sequence) || resource.sequence < 1) throw new Error("interface discovery sequence mismatch");
  #|  if (resource.retained_interface_count !== resource.interfaces.length) throw new Error("interface discovery retained count mismatch");
  #|  if (resource.raw_interface_count !== resource.retained_interface_count + resource.dropped_interface_count) throw new Error("interface discovery count mismatch");
  #|  if (!resource.enumeration_attempted || resource.server_opens_nic_now || resource.server_executes_live_io_now || resource.device_scan_performed || resource.capture_performed || resource.runtime_observation_verified || resource.live_evidence_claim) {
  #|    throw new Error("interface discovery boundary mismatch");
  #|  }
  #|  // Sequence is process-local; mutual exclusion handles in-process refresh ordering.
  #|  state.interfaceDiscovery = resource;
  #|  renderInterfaceDiscovery();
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
  #|  setText("interfaces-observed", selectedInterfaceObserved());
  #|  setText("server-opens-nic", "false");
  #|  setText("server-executes-live", "false");
  #|  setText("live-evidence-claim", "false");
  #|}
  #|
  #|function setActionBusy(busy) {
  #|  state.actionBusy = busy;
  #|  for (const control of document.querySelectorAll("[data-live-control], [data-action-endpoint]")) {
  #|    control.disabled = busy;
  #|  }
  #|  byId("refresh-interfaces").disabled = busy || state.interfaceLoading;
  #|  if (busy) {
  #|    setText("action-status", "Submitting");
  #|    setText("action-gate", "HTTP busy");
  #|    setGateChip("Handoff pending");
  #|  }
  #|}
  #|
  #|async function refreshInterfaces() {
  #|  if (state.loading || state.interfaceLoading || state.actionBusy) return;
  #|  state.interfaceLoading = true;
  #|  byId("refresh").disabled = true;
  #|  byId("refresh-interfaces").disabled = true;
  #|  setStatus("Refreshing Npcap interface inventory");
  #|  try {
  #|    const path = apiPath("interfaces-refresh");
  #|    const response = await apiFetch("interfaces-refresh");
  #|    if (!response.ok) throw new Error(`${path} returned ${response.status}`);
  #|    const value = await apiJson("interfaces-refresh", response);
  #|    if (value.schema !== apiSchema("interfaces-refresh")) throw new Error(`${path} schema mismatch`);
  #|    applyInterfaceDiscovery(value);
  #|    resetActionResult();
  #|    renderDraftGate();
  #|    setStatus(`Npcap interfaces: ${value.status}, ${value.retained_interface_count} retained, sequence ${value.sequence}`);
  #|  } catch (error) {
  #|    setStatus(error instanceof Error ? error.message : String(error), true);
  #|  } finally {
  #|    state.interfaceLoading = false;
  #|    byId("refresh").disabled = state.loading;
  #|    byId("refresh-interfaces").disabled = state.actionBusy;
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
  #|async function submitLiveAction(endpointId) {
  #|  if (state.actionBusy) return;
  #|  setActionBusy(true);
  #|  try {
  #|    const path = apiPath(endpointId);
  #|    const response = await apiFetch(endpointId, {
  #|      body: JSON.stringify(liveRequest()),
  #|    });
  #|    const value = await apiJson(endpointId, response);
  #|    if (value.schema !== apiSchema(endpointId)) throw new Error(`${path} schema mismatch`);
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
  #|function runnerIsActive(resource = state.runner) {
  #|  return resource && ["starting", "running"].includes(resource.status);
  #|}
  #|
  #|function runnerNeedsStream(resource = state.runner) {
  #|  if (!resource?.source_session_id) return false;
  #|  if (state.runnerCursor < resource.newest_stream_sequence) return true;
  #|  return runnerIsActive(resource) && !state.runnerStreamTerminal;
  #|}
  #|
  #|function disconnectRunnerStream() {
  #|  const socket = state.runnerSocket;
  #|  state.runnerSocket = null;
  #|  if (socket && socket.readyState < WebSocket.CLOSING) socket.close();
  #|}
  #|
  #|function renderRunner() {
  #|  const resource = state.runner;
  #|  const active = runnerIsActive(resource);
  #|  for (const control of document.querySelectorAll("[data-runner-control]")) {
  #|    control.disabled = state.runnerBusy || active;
  #|  }
  #|  byId("runner-start").disabled = state.runnerBusy || active || !state.project || !state.projectDocument || !resource?.compatible_project;
  #|  byId("runner-stop").disabled = state.runnerBusy || !active;
  #|  if (!resource) return;
  #|  setText("runner-session", resource.source_session_id || "none");
  #|  setText("runner-adapter", `${resource.adapter} / ${resource.status} / revision ${resource.project_revision} / ${resource.compatible_project ? `seed ${resource.seed} / ${resource.variant}` : "incompatible project"}`);
  #|  setText("runner-scenario", resource.scenario_conformance_status);
  #|  setText("runner-execution", `actual runner ${resource.actual_runner_executed} / ${resource.trace_event_count} events`);
  #|  setText("runner-contract", `object ${resource.project_contract_status} / protocol ${resource.project_protocol_status} / ${resource.protocol_adapter_binding_id || "no binding"} / ${resource.protocol_manifest_id || "no manifest"} / ${resource.protocol_mapping_id || "no mapping"}`);
  #|  setText("runner-sequences", `runtime ${resource.runtime_sequence} / object ${resource.monitor_sequence} / protocol ${resource.protocol_monitor_sequence} / protocol gaps ${resource.protocol_mapping_gap_count}`);
  #|  setText("runner-stream", `${resource.retained_event_count} retained / cursor ${state.runnerCursor}`);
  #|  setText("runner-provenance", `gap ${state.runnerGapCount} / dropped ${resource.dropped_event_count} / runtime unverified / trace unverified / live false`);
  #|  byId("monitor-runner").dataset.streamConnections = String(state.runnerSocketOpenCount);
  #|  const body = byId("runner-event-body");
  #|  body.replaceChildren();
  #|  if (state.runnerEvents.length === 0) {
  #|    const row = document.createElement("tr");
  #|    const cell = make("td", "empty", resource.source_session_id ? "Waiting for stream events" : "No runner session");
  #|    cell.colSpan = 5;
  #|    row.appendChild(cell);
  #|    body.appendChild(row);
  #|    return;
  #|  }
  #|  for (const event of state.runnerEvents) {
  #|    const row = document.createElement("tr");
  #|    row.appendChild(make("td", "", event.stream_sequence));
  #|    row.appendChild(make("td", "", event.kind));
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${event.status}`, event.status));
  #|    row.appendChild(status);
  #|    const trace = event.event_id == null ? "none" : `#${event.event_id} ${event.label} / ${event.direction}`;
  #|    row.appendChild(make("td", "", trace));
  #|    row.appendChild(make("td", "", event.message));
  #|    body.appendChild(row);
  #|  }
  #|}
  #|
  #|function connectRunnerStream() {
  #|  if (!state.runnerSession || !runnerNeedsStream()) return;
  #|  disconnectRunnerStream();
  #|  const protocol = window.location.protocol === "https:" ? "wss:" : "ws:";
  #|  const revision = state.projectDocument?.project_revision || 0;
  #|  const socket = new WebSocket(`${protocol}//${window.location.host}${apiPath("runtime-runner-stream")}?after=${state.runnerCursor}&revision=${revision}`);
  #|  state.runnerSocket = socket;
  #|  state.runnerSocketOpenCount += 1;
  #|  byId("monitor-runner").dataset.streamConnections = String(state.runnerSocketOpenCount);
  #|  socket.addEventListener("message", (message) => {
  #|    let value;
  #|    try {
  #|      value = decodeRunnerFrame(message.data);
  #|    } catch (_) {
  #|      return;
  #|    }
  #|    if (!value || value.session_id !== state.runnerSession || value.project_revision !== state.projectDocument?.project_revision) return;
  #|    if (value.schema === apiSchema("runtime-runner-stream", 1)) {
  #|      state.runnerGapCount += value.gap_count;
  #|      state.runnerCursor = Math.max(state.runnerCursor, value.next_available_sequence - 1);
  #|    } else if (value.schema === apiSchema("runtime-runner-stream", 0) && value.stream_sequence > state.runnerCursor) {
  #|      state.runnerEvents.push(value);
  #|      if (state.runnerEvents.length > 128) state.runnerEvents.shift();
  #|      state.runnerCursor = value.stream_sequence;
  #|      if (value.kind === "lifecycle" && ["completed", "failed", "stopped"].includes(value.status)) {
  #|        state.runnerStreamTerminal = true;
  #|      }
  #|    }
  #|    renderRunner();
  #|  });
  #|  socket.addEventListener("close", () => {
  #|    if (state.runnerSocket !== socket) return;
  #|    state.runnerSocket = null;
  #|    if (runnerNeedsStream()) window.setTimeout(connectRunnerStream, 250);
  #|  });
  #|  socket.addEventListener("error", () => socket.close());
  #|}
  #|
  #|function applyRunner(resource) {
  #|  const revisionChanged = state.runner?.project_revision !== resource.project_revision;
  #|  const sessionChanged = revisionChanged || state.runnerSession !== resource.source_session_id;
  #|  state.runner = resource;
  #|  if (sessionChanged) {
  #|    disconnectRunnerStream();
  #|    state.runnerSession = resource.source_session_id;
  #|    state.runnerCursor = resource.source_session_id ? Math.max(0, resource.session_first_sequence - 1) : 0;
  #|    state.runnerGapCount = 0;
  #|    state.runnerStreamTerminal = false;
  #|    state.runnerSocketOpenCount = 0;
  #|    state.runnerEvents = [];
  #|  }
  #|  renderRunner();
  #|  renderReports();
  #|  if (runnerNeedsStream() && (!state.runnerSocket || state.runnerSocket.readyState >= WebSocket.CLOSING)) {
  #|    connectRunnerStream();
  #|  }
  #|}
  #|
  #|async function submitRunnerAction(endpointId) {
  #|  if (state.runnerBusy || !state.project) return;
  #|  state.runnerBusy = true;
  #|  renderRunner();
  #|  try {
  #|    const options = {};
  #|    if (endpointId === "runtime-runner-start") {
  #|      options.body = JSON.stringify(API_REQUESTS.runnerStart(
  #|        state.project.project_id,
  #|        state.projectDocument.project_revision,
  #|        Number.parseInt(byId("runner-seed").value, 10),
  #|        byId("runner-variant").value,
  #|        Number.parseInt(byId("runner-pace").value, 10),
  #|      ));
  #|    }
  #|    const path = apiPath(endpointId);
  #|    const response = await apiFetch(endpointId, options);
  #|    const value = await apiJson(endpointId, response);
  #|    if (value.schema !== apiSchema(endpointId)) throw new Error(`${path} schema mismatch`);
  #|    if (value.http_status !== response.status) throw new Error(`${path} status mismatch`);
  #|    applyRunner(value.resource);
  #|    setStatus(`Runner ${value.status} (${response.status})${value.issues.length ? `: ${value.issues.join(", ")}` : ""}`);
  #|  } catch (error) {
  #|    setStatus(error instanceof Error ? error.message : String(error), true);
  #|  } finally {
  #|    state.runnerBusy = false;
  #|    renderRunner();
  #|    refreshRuntime();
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
  #|function runtimeTask(taskId) {
  #|  return state.runtime?.tasks.find((task) => task.task_id === taskId) || null;
  #|}
  #|
  #|function addCellCopy(cell, primary, secondary = "") {
  #|  cell.appendChild(make("span", "cell-primary", primary));
  #|  if (secondary) cell.appendChild(make("span", "cell-secondary", secondary));
  #|}
  #|
  #|function renderRuntimeBoundary() {
  #|  const runtime = state.runtime;
  #|  if (!runtime) return;
  #|  const chip = byId("runtime-chip");
  #|  chip.classList.toggle("connected", runtime.source_status === "connected");
  #|  chip.classList.toggle("blocked", runtime.source_status === "failed");
  #|  const sourceName = runtime.source_id || "no source";
  #|  setText("runtime-chip-state", runtime.source_status === "connected" ? `Runner seq ${runtime.sequence}` : runtime.status);
  #|  setText("runtime-source-label", `${sourceName} / seq ${runtime.sequence} / unverified`);
  #|  setText("runtime-source", sourceName);
  #|  setText("runtime-source-status", runtime.source_status);
  #|  setText("runtime-sequence", runtime.sequence);
  #|  setText("runtime-observed-at", runtime.runner_reported ? formatNanoseconds(runtime.observed_at_ns) : "not observed");
  #|  setText("runtime-trust", runtime.runtime_observation_verified ? "verified" : runtime.runner_reported ? "runner-reported" : "unverified");
  #|  setText("runtime-evidence-boundary", runtime.live_evidence_claim ? "claimed" : "not claimed");
  #|}
  #|
  #|function renderContractBoundary() {
  #|  const resource = state.contractMonitor;
  #|  if (!resource) return;
  #|  const staleRuntime = state.runtime && resource.runtime_sequence !== state.runtime.sequence;
  #|  setText("contract-asset", resource.asset_id);
  #|  setText("contract-source", resource.source_id ? `${resource.source_id} / ${resource.source_session_id}` : "no source");
  #|  setText("contract-runtime-sequence", staleRuntime ? `${resource.runtime_sequence} / stale` : resource.runtime_sequence);
  #|  setText("contract-monitor-sequence", resource.monitor_sequence);
  #|  setText("contract-observed-at", resource.runner_reported ? formatNanoseconds(resource.observed_at_ns) : "not observed");
  #|  setText("contract-verdict", staleRuntime ? `${resource.status} / stale-runtime` : resource.status);
  #|  setText("contract-trust", resource.trace_source_verified ? "verified" : resource.runner_reported ? "runner-reported / unverified" : "unverified");
  #|}
  #|
  #|function applyProjectValidation(resource) {
  #|  if (resource.source_files_verified || resource.provider_runtime_verified || resource.server_executes_live_io_now || resource.server_opens_nic_now || resource.runtime_observation_verified || resource.live_evidence_claim) {
  #|    throw new Error("project validation boundary mismatch");
  #|  }
  #|  state.projectValidation = resource;
  #|  renderProjectValidation();
  #|}
  #|
  #|function renderProjectValidation() {
  #|  const resource = state.projectValidation;
  #|  if (!resource) return;
  #|  setText("validation-status", resource.status);
  #|  setText("validation-lint-status", `lint ${resource.lint_status} / revision ${resource.project_revision} / ${resource.model_lint_issue_count} model issues`);
  #|  setText("validation-declaration-count", resource.declaration_count);
  #|  setText("validation-declaration-detail", `${resource.device_count} devices / ${resource.application_count} apps / ${resource.task_count} tasks / ${resource.asset_count} assets`);
  #|  setText("validation-binding-count", resource.binding_count);
  #|  setText("validation-binding-detail", `${resource.resolved_binding_count} resolved / ${resource.unresolved_binding_count} unresolved`);
  #|  setText("validation-issue-count", resource.issue_count);
  #|  setText("validation-boundary-status", `${resource.inspection_issue_count} inspection / source, provider, runtime unverified`);
  #|
  #|  const declarationBody = byId("validation-declaration-body");
  #|  declarationBody.replaceChildren();
  #|  if (!resource.declarations.length) appendRegistryEmpty(declarationBody, 4, "No project declarations");
  #|  for (const declaration of resource.declarations) {
  #|    const row = document.createElement("tr");
  #|    row.appendChild(make("td", "", declaration.kind));
  #|    row.appendChild(make("td", "", declaration.id || "empty id"));
  #|    row.appendChild(make("td", "", declaration.label || "no label"));
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${declaration.status}`, declaration.status));
  #|    row.appendChild(status);
  #|    declarationBody.appendChild(row);
  #|  }
  #|
  #|  const bindingBody = byId("validation-binding-body");
  #|  bindingBody.replaceChildren();
  #|  if (!resource.bindings.length) appendRegistryEmpty(bindingBody, 4, "No project bindings");
  #|  for (const binding of resource.bindings) {
  #|    const row = document.createElement("tr");
  #|    row.appendChild(make("td", "", binding.kind));
  #|    const source = document.createElement("td");
  #|    addCellCopy(source, binding.source_kind, binding.source_id || "empty id");
  #|    row.appendChild(source);
  #|    const target = document.createElement("td");
  #|    addCellCopy(target, binding.target_kind, binding.target_id || "empty id");
  #|    row.appendChild(target);
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${binding.status}`, binding.status));
  #|    row.appendChild(status);
  #|    bindingBody.appendChild(row);
  #|  }
  #|
  #|  const issueBody = byId("validation-issue-body");
  #|  issueBody.replaceChildren();
  #|  if (!resource.issues.length) appendRegistryEmpty(issueBody, 5, "No project validation issues");
  #|  for (const issue of resource.issues) {
  #|    const row = document.createElement("tr");
  #|    row.appendChild(make("td", "", issue.origin));
  #|    const severity = document.createElement("td");
  #|    severity.appendChild(make("span", `badge ${issue.severity}`, issue.severity));
  #|    row.appendChild(severity);
  #|    row.appendChild(make("td", "", issue.code));
  #|    const target = document.createElement("td");
  #|    addCellCopy(target, issue.target_kind, issue.target_id);
  #|    row.appendChild(target);
  #|    row.appendChild(make("td", "", issue.message));
  #|    issueBody.appendChild(row);
  #|  }
  #|}
  #|
  #|function applyCapabilities(resource) {
  #|  if (!resource.declaration_checked || resource.capability_observed || resource.capability_verified || resource.source_files_verified || resource.provider_runtime_verified || resource.server_executes_live_io_now || resource.server_opens_nic_now || resource.live_evidence_claim) {
  #|    throw new Error("capability declaration boundary mismatch");
  #|  }
  #|  state.capabilities = resource;
  #|  renderCapabilities();
  #|}
  #|
  #|function renderCapabilities() {
  #|  const resource = state.capabilities;
  #|  if (!resource) return;
  #|  setText("capability-declared-count", `${resource.declared_capability_count} / ${resource.device_count}`);
  #|  setText("capability-status", `${resource.status} / revision ${resource.project_revision} / ${resource.missing_capability_count} missing`);
  #|  setText("capability-strong-count", resource.strong_e2_count);
  #|  setText("capability-e2-detail", `${resource.logical_quantile_count} logical quantile / ${resource.partition_possible_count} partition paths`);
  #|  setText("capability-bounded-count", resource.bounded_delay_count);
  #|  setText("capability-timing-detail", `${resource.physical_sync_count} physical sync / ${resource.hard_deadline_binding_count} hard deadlines`);
  #|  setText("capability-issue-count", resource.issue_count);
  #|  setText("capability-boundary-status", `${resource.incompatible_binding_count} incompatible / declaration only / unverified`);
  #|
  #|  const deviceBody = byId("capability-device-body");
  #|  deviceBody.replaceChildren();
  #|  if (!resource.devices.length) appendRegistryEmpty(deviceBody, 5, "No device capability vectors");
  #|  for (const device of resource.devices) {
  #|    const row = document.createElement("tr");
  #|    const identity = document.createElement("td");
  #|    addCellCopy(identity, device.label || device.device_id, `${device.device_id} / ${device.family}`);
  #|    row.appendChild(identity);
  #|    row.appendChild(make("td", "", device.capability_declared ? `${device.single_initiator ? "single" : "multi"} / ${device.partition_possible ? "partition" : "no partition"}` : "not declared"));
  #|    row.appendChild(make("td", "", device.capability_declared ? `${device.bounded_delay ? "bounded" : "unbounded"} / ${device.total_order_delivery ? "total order" : "partial order"} / ${device.e2_strength}` : "unavailable"));
  #|    row.appendChild(make("td", "", `${device.clock_sync} / ${device.envelope_kind}`));
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${device.status}`, device.status));
  #|    status.appendChild(make("span", "cell-secondary", `${device.issue_count} issues / ${device.task_ids.length} tasks`));
  #|    row.appendChild(status);
  #|    deviceBody.appendChild(row);
  #|  }
  #|
  #|  const issueBody = byId("capability-issue-body");
  #|  issueBody.replaceChildren();
  #|  if (!resource.issues.length) appendRegistryEmpty(issueBody, 4, "No capability binding issues");
  #|  for (const issue of resource.issues) {
  #|    const row = document.createElement("tr");
  #|    const severity = document.createElement("td");
  #|    severity.appendChild(make("span", `badge ${issue.severity}`, issue.severity));
  #|    row.appendChild(severity);
  #|    row.appendChild(make("td", "", issue.code));
  #|    const target = document.createElement("td");
  #|    addCellCopy(target, issue.target_kind, issue.target_id);
  #|    row.appendChild(target);
  #|    row.appendChild(make("td", "", issue.message));
  #|    issueBody.appendChild(row);
  #|  }
  #|}
  #|
  #|function applyContractRequirements(resource) {
  #|  const assessment = resource.assessment;
  #|  if (!resource.declaration_checked || resource.source_files_verified || resource.provider_runtime_verified || resource.server_executes_live_io_now || resource.server_opens_nic_now || resource.live_evidence_claim || assessment.registry_source_verified || assessment.provider_runtime_verified || assessment.capability_observed || assessment.capability_verified || assessment.server_executes_live_io_now || assessment.server_opens_nic_now || assessment.live_evidence_claim) {
  #|    throw new Error("Object Contract requirement declaration boundary mismatch");
  #|  }
  #|  state.contractRequirements = resource;
  #|  renderContractRequirements();
  #|}
  #|
  #|function renderContractRequirements() {
  #|  const resource = state.contractRequirements;
  #|  if (!resource) return;
  #|  const assessment = resource.assessment;
  #|  setText("contract-requirement-binding-count", `${assessment.resolved_registry_count} / ${assessment.object_set_binding_count}`);
  #|  setText("contract-requirement-binding-status", `${assessment.status} / revision ${resource.project_revision} / ${assessment.unresolved_registry_count} unresolved`);
  #|  setText("contract-requirement-count", assessment.requirement_count);
  #|  setText("contract-requirement-status", `${assessment.compatible_requirement_count} compatible / ${assessment.incompatible_requirement_count} incompatible / ${assessment.unresolved_requirement_count} unresolved`);
  #|  setText("contract-requirement-bounded-count", assessment.bounded_requirement_count);
  #|  setText("contract-requirement-clock-count", `${assessment.physical_clock_requirement_count} physical clock`);
  #|  setText("contract-requirement-issue-count", assessment.issue_count);
  #|  setText("contract-requirement-boundary", "explicit catalog / source, provider, capability unverified");
  #|
  #|  const bindingBody = byId("contract-requirement-binding-body");
  #|  bindingBody.replaceChildren();
  #|  if (!assessment.bindings.length) appendRegistryEmpty(bindingBody, 4, "No Object Contract asset bindings");
  #|  for (const binding of assessment.bindings) {
  #|    const row = document.createElement("tr");
  #|    const owner = document.createElement("td");
  #|    addCellCopy(owner, binding.application_id, binding.device_id);
  #|    row.appendChild(owner);
  #|    row.appendChild(make("td", "", binding.asset_id));
  #|    const registry = document.createElement("td");
  #|    addCellCopy(registry, binding.package_id || "unresolved package", binding.symbol || "unresolved symbol");
  #|    row.appendChild(registry);
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${binding.status === "resolved" ? "valid" : "error"}`, binding.status));
  #|    status.appendChild(make("span", "cell-secondary", `${binding.object_count} objects / ${binding.issue_count} issues`));
  #|    row.appendChild(status);
  #|    bindingBody.appendChild(row);
  #|  }
  #|
  #|  const requirementBody = byId("contract-requirement-body");
  #|  requirementBody.replaceChildren();
  #|  if (!assessment.requirements.length) appendRegistryEmpty(requirementBody, 5, "No resolved Object Contract requirements");
  #|  for (const requirement of assessment.requirements) {
  #|    const row = document.createElement("tr");
  #|    const object = document.createElement("td");
  #|    addCellCopy(object, requirement.object_id, `${requirement.object_kind} / ${requirement.asset_id}`);
  #|    row.appendChild(object);
  #|    const owner = document.createElement("td");
  #|    addCellCopy(owner, requirement.application_id, requirement.device_id);
  #|    row.appendChild(owner);
  #|    const timing = [requirement.max_age_ns ? `max age ${requirement.max_age_ns} ns` : "", requirement.deadline_ns ? `deadline ${requirement.deadline_ns} ns` : "", requirement.clock_requirement === "physical" ? "physical clock" : "any clock"].filter(Boolean).join(" / ");
  #|    row.appendChild(make("td", "", timing || "no bounded timing requirement"));
  #|    row.appendChild(make("td", "", requirement.device_capability_declared ? `${requirement.device_bounded_delay ? "bounded" : "unbounded"} / ${requirement.device_clock_sync}` : "capability missing"));
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${requirement.status}`, requirement.status));
  #|    status.appendChild(make("span", "cell-secondary", `${requirement.issue_count} issues`));
  #|    row.appendChild(status);
  #|    requirementBody.appendChild(row);
  #|  }
  #|
  #|  const issueBody = byId("contract-requirement-issue-body");
  #|  issueBody.replaceChildren();
  #|  if (!assessment.issues.length) appendRegistryEmpty(issueBody, 4, "No Object Contract capability issues");
  #|  for (const issue of assessment.issues) {
  #|    const row = document.createElement("tr");
  #|    const severity = document.createElement("td");
  #|    severity.appendChild(make("span", `badge ${issue.severity}`, issue.severity));
  #|    row.appendChild(severity);
  #|    row.appendChild(make("td", "", issue.code));
  #|    const target = document.createElement("td");
  #|    addCellCopy(target, issue.target_kind, issue.target_id);
  #|    row.appendChild(target);
  #|    row.appendChild(make("td", "", issue.message));
  #|    issueBody.appendChild(row);
  #|  }
  #|}
  #|
  #|function applyProtocolSessions(resource) {
  #|  const assessment = resource.assessment;
  #|  if (!resource.declaration_checked || resource.source_files_verified || resource.provider_runtime_verified || resource.server_executes_live_io_now || resource.server_opens_nic_now || resource.live_evidence_claim || assessment.protocol_source_verified || assessment.object_source_verified || assessment.provider_runtime_verified || assessment.capability_observed || assessment.capability_verified || assessment.protocol_executed || !assessment.projection_generated || assessment.monitor_executed || assessment.trace_source_verified || assessment.server_executes_live_io_now || assessment.server_opens_nic_now || assessment.live_evidence_claim) {
  #|    throw new Error("Protocol Contract session boundary mismatch");
  #|  }
  #|  state.protocolSessions = resource;
  #|  renderProtocolSessions();
  #|}
  #|
  #|function renderProtocolSessions() {
  #|  const resource = state.protocolSessions;
  #|  if (!resource) return;
  #|  const assessment = resource.assessment;
  #|  setText("protocol-session-count", assessment.session_binding_count);
  #|  setText("protocol-session-status", `${assessment.status} / revision ${resource.project_revision} / ${assessment.unresolved_session_count} unresolved`);
  #|  setText("protocol-role-count", `${assessment.resolved_role_count} / ${assessment.declared_role_count}`);
  #|  setText("protocol-role-status", `${assessment.unresolved_role_count} unresolved / ${assessment.ready_projection_count} monitor plans ready`);
  #|  setText("protocol-edge-count", assessment.message_edge_count);
  #|  setText("protocol-edge-status", `${assessment.compatible_edge_count} compatible / ${assessment.incompatible_edge_count} incompatible / ${assessment.projected_step_count} local steps`);
  #|  setText("protocol-issue-count", assessment.issue_count);
  #|  setText("protocol-boundary-status", "projection generated / monitor not executed / trace unverified");
  #|
  #|  const sessionBody = byId("protocol-session-body");
  #|  sessionBody.replaceChildren();
  #|  if (!assessment.sessions.length) appendRegistryEmpty(sessionBody, 4, "No Protocol Contract session bindings");
  #|  for (const session of assessment.sessions) {
  #|    const row = document.createElement("tr");
  #|    const app = document.createElement("td");
  #|    addCellCopy(app, session.application_id, session.application_device_id);
  #|    row.appendChild(app);
  #|    const protocol = document.createElement("td");
  #|    addCellCopy(protocol, session.asset_id, session.protocol_id || "unresolved protocol");
  #|    row.appendChild(protocol);
  #|    const owner = document.createElement("td");
  #|    addCellCopy(owner, session.package_id || "unresolved package", session.symbol || "unresolved symbol");
  #|    row.appendChild(owner);
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${session.status === "resolved" ? "valid" : "error"}`, session.status));
  #|    status.appendChild(make("span", "cell-secondary", `${session.role_binding_count} / ${session.declared_role_count} roles / ${session.message_count} edges / ${session.issue_count} issues`));
  #|    row.appendChild(status);
  #|    sessionBody.appendChild(row);
  #|  }
  #|
  #|  const roleBody = byId("protocol-role-body");
  #|  roleBody.replaceChildren();
  #|  if (!assessment.roles.length) appendRegistryEmpty(roleBody, 4, "No resolved protocol role bindings");
  #|  for (const role of assessment.roles) {
  #|    const row = document.createElement("tr");
  #|    const identity = document.createElement("td");
  #|    addCellCopy(identity, `${role.protocol_id} / ${role.role}`, `${role.application_id} / ${role.asset_id}`);
  #|    row.appendChild(identity);
  #|    row.appendChild(make("td", "", role.device_id || "unresolved device"));
  #|    row.appendChild(make("td", "", role.capability_declared ? `${role.bounded_delay ? "bounded" : "unbounded"} / ${role.clock_sync}` : "capability missing"));
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${role.status === "resolved" ? "valid" : "error"}`, role.status));
  #|    status.appendChild(make("span", "cell-secondary", `${role.issue_count} issues`));
  #|    row.appendChild(status);
  #|    roleBody.appendChild(row);
  #|  }
  #|
  #|  const projectionBody = byId("protocol-projection-body");
  #|  projectionBody.replaceChildren();
  #|  if (!assessment.projections.length) appendRegistryEmpty(projectionBody, 4, "No role projections");
  #|  for (const projection of assessment.projections) {
  #|    const row = document.createElement("tr");
  #|    const identity = document.createElement("td");
  #|    addCellCopy(identity, `${projection.protocol_id} / ${projection.role}`, `${projection.application_id} / ${projection.asset_id}`);
  #|    row.appendChild(identity);
  #|    const traceIdentity = document.createElement("td");
  #|    addCellCopy(traceIdentity, projection.device_id || "unresolved device", projection.trace_node_id || "unresolved trace node");
  #|    row.appendChild(traceIdentity);
  #|    const shape = document.createElement("td");
  #|    addCellCopy(shape, `${projection.step_count} steps (${projection.send_step_count} send / ${projection.receive_step_count} receive)`, `terminal ${projection.terminal_labels.join(", ") || "none"}`);
  #|    row.appendChild(shape);
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${projection.monitor_binding_ready ? "valid" : "unresolved"}`, projection.status));
  #|    status.appendChild(make("span", "cell-secondary", projection.monitor_binding_ready ? "device-bound plan" : "binding incomplete"));
  #|    row.appendChild(status);
  #|    projectionBody.appendChild(row);
  #|  }
  #|
  #|  const localStepBody = byId("protocol-local-step-body");
  #|  localStepBody.replaceChildren();
  #|  if (!assessment.local_steps.length) appendRegistryEmpty(localStepBody, 4, "No projected local steps");
  #|  for (const step of assessment.local_steps) {
  #|    const row = document.createElement("tr");
  #|    const identity = document.createElement("td");
  #|    addCellCopy(identity, `${step.role} / ${step.local_step_index}`, `${step.device_id || "unresolved"} / trace ${step.trace_node_id || "unresolved"}`);
  #|    row.appendChild(identity);
  #|    const peer = document.createElement("td");
  #|    addCellCopy(peer, `${step.direction} / ${step.peer_role}`, step.peer_device_id || "unresolved peer device");
  #|    row.appendChild(peer);
  #|    const message = document.createElement("td");
  #|    addCellCopy(message, `${step.global_step_index}. ${step.label}`, step.object_id);
  #|    row.appendChild(message);
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${step.monitor_binding_ready ? "valid" : "unresolved"}`, step.status));
  #|    row.appendChild(status);
  #|    localStepBody.appendChild(row);
  #|  }
  #|
  #|  const edgeBody = byId("protocol-edge-body");
  #|  edgeBody.replaceChildren();
  #|  if (!assessment.edges.length) appendRegistryEmpty(edgeBody, 4, "No resolved protocol message edges");
  #|  for (const edge of assessment.edges) {
  #|    const row = document.createElement("tr");
  #|    const identity = document.createElement("td");
  #|    addCellCopy(identity, `${edge.step_index}. ${edge.label}`, `${edge.object_id} / ${edge.object_kind} / ${edge.object_authority}`);
  #|    row.appendChild(identity);
  #|    const route = document.createElement("td");
  #|    addCellCopy(route, `${edge.from_role} -> ${edge.to_role}`, `${edge.from_device_id || "unresolved"} -> ${edge.to_device_id || "unresolved"}`);
  #|    row.appendChild(route);
  #|    const timing = [edge.max_age_ns ? `max age ${edge.max_age_ns} ns` : "", edge.deadline_ns ? `deadline ${edge.deadline_ns} ns` : ""].filter(Boolean).join(", ");
  #|    const requirements = [edge.requires_bounded_delay ? timing : "no bounded timing", edge.requires_physical_clock ? "physical clock" : "any clock", `${edge.from_bounded_delay ? "bounded" : "unbounded"}/${edge.from_clock_sync} -> ${edge.to_bounded_delay ? "bounded" : "unbounded"}/${edge.to_clock_sync}`].join(" / ");
  #|    row.appendChild(make("td", "", requirements));
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${edge.status}`, edge.status));
  #|    status.appendChild(make("span", "cell-secondary", `${edge.issue_count} issues`));
  #|    row.appendChild(status);
  #|    edgeBody.appendChild(row);
  #|  }
  #|
  #|  const issueBody = byId("protocol-issue-body");
  #|  issueBody.replaceChildren();
  #|  if (!assessment.issues.length) appendRegistryEmpty(issueBody, 4, "No protocol session capability issues");
  #|  for (const issue of assessment.issues) {
  #|    const row = document.createElement("tr");
  #|    const severity = document.createElement("td");
  #|    severity.appendChild(make("span", `badge ${issue.severity}`, issue.severity));
  #|    row.appendChild(severity);
  #|    row.appendChild(make("td", "", issue.code));
  #|    const target = document.createElement("td");
  #|    addCellCopy(target, issue.target_kind, issue.target_id);
  #|    row.appendChild(target);
  #|    row.appendChild(make("td", "", issue.message));
  #|    issueBody.appendChild(row);
  #|  }
  #|  renderProtocolRuntime();
  #|}
  #|
  #|function applyProtocolMonitor(resource) {
  #|  const manifestCountsValid = resource.adapter_manifest_count === resource.adapter_manifests.length && resource.valid_adapter_manifest_count === resource.adapter_manifests.filter((item) => item.status === "valid").length && resource.invalid_adapter_manifest_count === resource.adapter_manifest_count - resource.valid_adapter_manifest_count && resource.adapter_manifest_issue_count === resource.adapter_manifest_issues.length;
  #|  const bindingCountsValid = resource.adapter_binding_count === resource.adapter_bindings.length && resource.valid_adapter_binding_count === resource.adapter_bindings.filter((item) => item.status === "valid").length && resource.invalid_adapter_binding_count === resource.adapter_binding_count - resource.valid_adapter_binding_count && resource.adapter_binding_issue_count === resource.adapter_binding_issues.length;
  #|  const manifestStateValid = resource.adapter_manifest_registry_status === "valid" ? resource.adapter_manifest_count > 0 && resource.valid_adapter_manifest_count === resource.adapter_manifest_count && resource.adapter_manifest_issue_count === 0 && resource.adapter_binding_count > 0 && resource.valid_adapter_binding_count === resource.adapter_binding_count && resource.adapter_binding_issue_count === 0 : resource.adapter_manifest_registry_status === "invalid" ? (resource.adapter_manifest_issue_count > 0 || resource.adapter_binding_issue_count > 0) && resource.session_epochs.length === 0 : resource.adapter_manifest_registry_status === "legacy-direct-catalog" && resource.adapter_manifest_count === 0 && resource.adapter_manifest_issue_count === 0 && resource.adapter_binding_count === 0 && resource.adapter_binding_issue_count === 0;
  #|  const bundleStateValid = resource.manifest_bundle_status === "valid" ? resource.workbench_composition_generation > 0 && !!resource.manifest_bundle_catalog_digest && !!resource.manifest_bundle_resolution_digest && resource.mapping_plans.every((plan) => plan.workbench_composition_generation === resource.workbench_composition_generation && plan.manifest_bundle_catalog_digest === resource.manifest_bundle_catalog_digest && plan.manifest_bundle_resolution_digest === resource.manifest_bundle_resolution_digest && !!plan.manifest_bundle_asset_id && !!plan.manifest_source_package_id && !!plan.manifest_source_symbol) : resource.manifest_bundle_status === "invalid" ? resource.workbench_composition_generation > 0 && !!resource.manifest_bundle_catalog_digest && !!resource.manifest_bundle_resolution_digest : resource.manifest_bundle_status === "legacy-direct-catalog" && resource.workbench_composition_generation === 0 && !resource.manifest_bundle_catalog_digest && !resource.manifest_bundle_resolution_digest && resource.mapping_plans.every((plan) => plan.workbench_composition_generation === 0 && !plan.manifest_bundle_asset_id && !plan.manifest_source_package_id && !plan.manifest_source_symbol && !plan.manifest_bundle_catalog_digest && !plan.manifest_bundle_resolution_digest);
  #|  if (!manifestCountsValid || !bindingCountsValid || !manifestStateValid || !bundleStateValid || resource.evaluation_performed !== resource.runner_reported || resource.evaluation_performed !== resource.protocol_executed || resource.catalog_mapping_count !== resource.mapping_plans.length || (resource.catalog_status === "valid" ? resource.catalog_mapping_count !== resource.session_epochs.length : resource.session_epochs.length !== 0) || resource.catalog_issue_count !== resource.catalog_issues.length || resource.trace_source_verified || resource.provider_runtime_verified || resource.server_executes_live_io_now || resource.server_opens_nic_now || resource.live_evidence_claim) {
  #|    throw new Error("protocol runtime monitor boundary mismatch");
  #|  }
  #|  state.protocolMonitor = resource;
  #|  renderProtocolRuntime();
  #|}
  #|
  #|function renderProtocolRuntime() {
  #|  const resource = state.protocolMonitor;
  #|  if (!resource) return;
  #|  setText("protocol-runtime-status", resource.status);
  #|  setText("protocol-runtime-source", resource.source_session_id ? `${resource.manifest_id} / ${resource.mapping_id} / ${resource.source_session_id}` : `revision ${resource.project_revision} / ${resource.manifest_id || "no selected manifest"} / ${resource.mapping_id || "no selected mapping"}`);
  #|  setText("protocol-runtime-bundle", `${resource.manifest_bundle_status} / generation ${resource.workbench_composition_generation}`);
  #|  setText("protocol-runtime-bundle-detail", `catalog ${resource.manifest_bundle_catalog_digest || "none"} / resolution ${resource.manifest_bundle_resolution_digest || "none"} / asset ${resource.manifest_bundle_asset_id || "none"} / source ${resource.manifest_source_package_id || "none"}#${resource.manifest_source_symbol || "none"}`);
  #|  setText("protocol-runtime-manifests", `${resource.valid_adapter_manifest_count} / ${resource.adapter_manifest_count}`);
  #|  setText("protocol-runtime-manifest-detail", `${resource.adapter_manifest_registry_status} / ${resource.adapter_manifest_provider_count} providers / ${resource.adapter_manifest_issue_count} issues`);
  #|  setText("protocol-runtime-bindings", `${resource.valid_adapter_binding_count} / ${resource.adapter_binding_count}`);
  #|  setText("protocol-runtime-binding-detail", `${resource.adapter_binding_issue_count} issues / digest ${resource.adapter_binding_digest}`);
  #|  setText("protocol-runtime-catalog", `${resource.ready_mapping_count} / ${resource.catalog_mapping_count}`);
  #|  setText("protocol-runtime-catalog-detail", `${resource.catalog_status} / ${resource.project_session_count} project sessions / ${resource.catalog_issue_count} issues`);
  #|  setText("protocol-runtime-mapping", `${resource.covered_global_edge_count} / ${resource.expected_global_edge_count}`);
  #|  setText("protocol-runtime-mapping-detail", `${resource.mapping_gap_count} unmapped / ${resource.missing_global_edge_count} missing / ${resource.duplicate_global_edge_count} duplicate / ${resource.recovery_source_event_count} recovery`);
  #|  setText("protocol-runtime-roles", `${resource.passing_monitor_count} / ${resource.monitor_count}`);
  #|  setText("protocol-runtime-role-detail", `${resource.failing_monitor_count} failing / ${resource.violation_count} violations / ${resource.exchange_projected_observation_count} exchange observations`);
  #|  setText("protocol-runtime-epoch", `runtime ${resource.runtime_sequence} / monitor ${resource.monitor_sequence}`);
  #|  setText("protocol-runtime-policy", resource.terminal_epoch_policy);
  #|  setText("protocol-boundary-status", `${resource.evaluation_performed ? "monitor executed" : "monitor not executed"} / trace unverified / live false`);
  #|
  #|  const ruleBody = byId("protocol-runtime-rule-body");
  #|  ruleBody.replaceChildren();
  #|  if (!resource.mapping_rules.length) appendRegistryEmpty(ruleBody, 4, "No runtime mapping rules");
  #|  for (const rule of resource.mapping_rules) {
  #|    const row = document.createElement("tr");
  #|    const selector = document.createElement("td");
  #|    addCellCopy(selector, `${rule.source_label} / ${rule.source_direction}`, `payload ${rule.source_payload_digest == null ? "none" : rule.source_payload_digest} / ${rule.id}`);
  #|    row.appendChild(selector);
  #|    const classification = document.createElement("td");
  #|    classification.appendChild(make("span", `badge ${rule.classification === "exchange" || rule.classification === "terminal" ? "valid" : "draft"}`, rule.classification));
  #|    row.appendChild(classification);
  #|    const target = document.createElement("td");
  #|    addCellCopy(target, rule.classification === "exchange" ? `${rule.global_step_index}. ${rule.protocol_label}` : (rule.terminal_label || "outside current protocol"), rule.classification === "exchange" ? `${rule.object_id} / ${rule.from_role}@${rule.from_device_id} -> ${rule.to_role}@${rule.to_device_id}` : (rule.object_id || "no object"));
  #|    row.appendChild(target);
  #|    row.appendChild(make("td", "", rule.reason));
  #|    ruleBody.appendChild(row);
  #|  }
  #|
  #|  const manifestBody = byId("protocol-runtime-manifest-body");
  #|  manifestBody.replaceChildren();
  #|  if (!resource.adapter_manifests.length) appendRegistryEmpty(manifestBody, 4, "No provider adapter manifests");
  #|  for (const manifest of resource.adapter_manifests) {
  #|    const row = document.createElement("tr");
  #|    const identity = document.createElement("td");
  #|    addCellCopy(identity, manifest.manifest_id, manifest.provider_id);
  #|    row.appendChild(identity);
  #|    row.appendChild(make("td", "", `${manifest.schema || "invalid schema"} / v${manifest.version}`));
  #|    const digest = document.createElement("td");
  #|    addCellCopy(digest, manifest.canonical_digest, manifest.declared_digest === manifest.canonical_digest ? "declared digest matches" : "declared digest mismatch");
  #|    row.appendChild(digest);
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${manifest.status === "valid" ? "valid" : "error"}`, manifest.status));
  #|    status.appendChild(make("span", "cell-secondary", `${manifest.mapping_count} mappings / ${manifest.mapping_rule_count} rules / ${manifest.issue_count} issues`));
  #|    row.appendChild(status);
  #|    manifestBody.appendChild(row);
  #|  }
  #|
  #|  const manifestIssueBody = byId("protocol-runtime-manifest-issue-body");
  #|  manifestIssueBody.replaceChildren();
  #|  if (!resource.adapter_manifest_issues.length) appendRegistryEmpty(manifestIssueBody, 4, "No adapter manifest issues");
  #|  for (const issue of resource.adapter_manifest_issues) {
  #|    const row = document.createElement("tr");
  #|    row.appendChild(make("td", "", issue.code));
  #|    const identity = document.createElement("td");
  #|    addCellCopy(identity, issue.manifest_id, issue.provider_id);
  #|    row.appendChild(identity);
  #|    const target = document.createElement("td");
  #|    addCellCopy(target, issue.target_kind, issue.target_id);
  #|    row.appendChild(target);
  #|    row.appendChild(make("td", "", issue.message));
  #|    manifestIssueBody.appendChild(row);
  #|  }
  #|
  #|  const bindingBody = byId("protocol-runtime-binding-body");
  #|  bindingBody.replaceChildren();
  #|  if (!resource.adapter_bindings.length) appendRegistryEmpty(bindingBody, 4, "No resolved project adapter bindings");
  #|  for (const binding of resource.adapter_bindings) {
  #|    const row = document.createElement("tr");
  #|    const identity = document.createElement("td");
  #|    addCellCopy(identity, binding.id, `${binding.application_id} / ${binding.protocol_asset_id}`);
  #|    row.appendChild(identity);
  #|    const manifest = document.createElement("td");
  #|    addCellCopy(manifest, binding.manifest_id, `${binding.manifest_provider_id} / ${binding.provider_slot_id}`);
  #|    row.appendChild(manifest);
  #|    const mapping = document.createElement("td");
  #|    addCellCopy(mapping, binding.trace_source_id, binding.mapping_id || "unresolved mapping");
  #|    row.appendChild(mapping);
  #|    const status = document.createElement("td");
  #|    addCellCopy(status, binding.manifest_digest, `${binding.status} / ${binding.issue_count} issues`);
  #|    row.appendChild(status);
  #|    bindingBody.appendChild(row);
  #|  }
  #|
  #|  const bindingIssueBody = byId("protocol-runtime-binding-issue-body");
  #|  bindingIssueBody.replaceChildren();
  #|  if (!resource.adapter_binding_issues.length) appendRegistryEmpty(bindingIssueBody, 4, "No project adapter binding issues");
  #|  for (const issue of resource.adapter_binding_issues) {
  #|    const row = document.createElement("tr");
  #|    row.appendChild(make("td", "", issue.code));
  #|    row.appendChild(make("td", "", issue.binding_id));
  #|    const target = document.createElement("td");
  #|    addCellCopy(target, issue.target_kind, issue.target_id);
  #|    row.appendChild(target);
  #|    row.appendChild(make("td", "", issue.message));
  #|    bindingIssueBody.appendChild(row);
  #|  }
  #|
  #|  const planBody = byId("protocol-runtime-plan-body");
  #|  planBody.replaceChildren();
  #|  if (!resource.mapping_plans.length) appendRegistryEmpty(planBody, 4, "No runtime mapping catalog entries");
  #|  for (const plan of resource.mapping_plans) {
  #|    const row = document.createElement("tr");
  #|    const identity = document.createElement("td");
  #|    addCellCopy(identity, plan.id, `${plan.project_binding_id || "legacy direct catalog"} / ${plan.provider_slot_id || "no provider slot"} / ${plan.manifest_id || "no manifest"} / ${plan.application_id} / ${plan.asset_id} / ${plan.protocol_id}`);
  #|    row.appendChild(identity);
  #|    const source = document.createElement("td");
  #|    addCellCopy(source, plan.trace_source_id || "unresolved", `${plan.source_session_prefix || "no session prefix"} / ${plan.manifest_bundle_asset_id || "no bundle asset"} / ${plan.manifest_source_package_id || "no source package"}#${plan.manifest_source_symbol || "no source symbol"} / generation ${plan.workbench_composition_generation}`);
  #|    row.appendChild(source);
  #|    row.appendChild(make("td", "", `${plan.covered_global_edge_count} / ${plan.expected_global_edge_count} edges / ${plan.projection_count} roles / ${plan.mapping_rule_count} rules`));
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${plan.status === "ready" ? "valid" : "error"}`, plan.status));
  #|    status.appendChild(make("span", "cell-secondary", `${plan.issue_count} issues`));
  #|    row.appendChild(status);
  #|    planBody.appendChild(row);
  #|  }
  #|
  #|  const epochBody = byId("protocol-runtime-epoch-body");
  #|  epochBody.replaceChildren();
  #|  if (!resource.session_epochs.length) appendRegistryEmpty(epochBody, 4, "No protocol monitor epochs");
  #|  for (const epoch of resource.session_epochs) {
  #|    const row = document.createElement("tr");
  #|    const identity = document.createElement("td");
  #|    addCellCopy(identity, epoch.mapping_id, `${epoch.project_binding_id || "legacy direct catalog"} / ${epoch.provider_slot_id || "no provider slot"} / ${epoch.manifest_id || "no manifest"} / ${epoch.application_id} / ${epoch.asset_id} / ${epoch.protocol_id}`);
  #|    row.appendChild(identity);
  #|    const source = document.createElement("td");
  #|    addCellCopy(source, epoch.trace_source_id || "unresolved", `${epoch.source_session_id || "not observed"} / ${epoch.manifest_bundle_asset_id || "no bundle asset"} / ${epoch.manifest_source_package_id || "no source package"}#${epoch.manifest_source_symbol || "no source symbol"} / generation ${epoch.workbench_composition_generation}`);
  #|    row.appendChild(source);
  #|    row.appendChild(make("td", "", `${epoch.runtime_sequence} / ${epoch.monitor_sequence} / ${epoch.source_event_count} events`));
  #|    const verdict = document.createElement("td");
  #|    verdict.appendChild(make("span", `badge ${epoch.status === "pass" ? "valid" : epoch.status === "fail" || epoch.status === "mapping-error" ? "error" : "draft"}`, epoch.status));
  #|    verdict.appendChild(make("span", "cell-secondary", `${epoch.passing_monitor_count}/${epoch.monitor_count} roles / ${epoch.mapping_gap_count} gaps / ${epoch.violation_count} violations`));
  #|    row.appendChild(verdict);
  #|    epochBody.appendChild(row);
  #|  }
  #|
  #|  const catalogIssueBody = byId("protocol-runtime-catalog-issue-body");
  #|  catalogIssueBody.replaceChildren();
  #|  if (!resource.catalog_issues.length) appendRegistryEmpty(catalogIssueBody, 4, "No runtime mapping catalog issues");
  #|  for (const issue of resource.catalog_issues) {
  #|    const row = document.createElement("tr");
  #|    row.appendChild(make("td", "", issue.code));
  #|    row.appendChild(make("td", "", issue.mapping_id || "catalog"));
  #|    const target = document.createElement("td");
  #|    addCellCopy(target, issue.target_kind, issue.target_id);
  #|    row.appendChild(target);
  #|    row.appendChild(make("td", "", issue.message));
  #|    catalogIssueBody.appendChild(row);
  #|  }
  #|
  #|  const eventBody = byId("protocol-runtime-event-body");
  #|  eventBody.replaceChildren();
  #|  if (!resource.source_events.length) appendRegistryEmpty(eventBody, 5, "No runner source events classified");
  #|  for (const event of resource.source_events) {
  #|    const row = document.createElement("tr");
  #|    row.appendChild(make("td", "", `${event.source_index} / #${event.event_id}`));
  #|    const source = document.createElement("td");
  #|    addCellCopy(source, `${event.source_label} / ${event.source_direction}`, `payload ${event.source_payload_digest == null ? "none" : event.source_payload_digest}`);
  #|    row.appendChild(source);
  #|    const classification = document.createElement("td");
  #|    classification.appendChild(make("span", `badge ${event.classification === "unmapped" || event.classification === "ambiguous" ? "error" : "valid"}`, event.classification));
  #|    classification.appendChild(make("span", "cell-secondary", event.mapping_rule_id || "no rule"));
  #|    row.appendChild(classification);
  #|    const projection = document.createElement("td");
  #|    addCellCopy(projection, event.protocol_label || "not projected", event.object_id ? `${event.object_id} / ${event.projected_observation_count} observations` : `${event.projected_observation_count} observations`);
  #|    row.appendChild(projection);
  #|    row.appendChild(make("td", "", event.reason));
  #|    eventBody.appendChild(row);
  #|  }
  #|
  #|  const roleBody = byId("protocol-runtime-role-body");
  #|  roleBody.replaceChildren();
  #|  if (!resource.role_monitors.length) appendRegistryEmpty(roleBody, 5, "No runtime role monitors");
  #|  for (const monitor of resource.role_monitors) {
  #|    const row = document.createElement("tr");
  #|    const identity = document.createElement("td");
  #|    addCellCopy(identity, `${monitor.protocol_id} / ${monitor.role}`, `${monitor.application_id} / ${monitor.asset_id}`);
  #|    row.appendChild(identity);
  #|    const device = document.createElement("td");
  #|    addCellCopy(device, monitor.device_id || "unresolved", `trace ${monitor.trace_node_id || "unresolved"}`);
  #|    row.appendChild(device);
  #|    row.appendChild(make("td", "", `${monitor.matched_step_count} / ${monitor.expected_step_count} matched`));
  #|    row.appendChild(make("td", "", `${monitor.observation_count} total / ${monitor.terminal_observation_count} terminal / ${monitor.violation_count} violations`));
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${monitor.status === "pass" ? "valid" : monitor.status === "fail" ? "error" : "draft"}`, monitor.status));
  #|    row.appendChild(status);
  #|    roleBody.appendChild(row);
  #|  }
  #|
  #|  const violationBody = byId("protocol-runtime-violation-body");
  #|  violationBody.replaceChildren();
  #|  if (!resource.violations.length) appendRegistryEmpty(violationBody, 5, "No runtime protocol violations");
  #|  for (const violation of resource.violations) {
  #|    const row = document.createElement("tr");
  #|    const owner = document.createElement("td");
  #|    addCellCopy(owner, `${violation.role} / ${violation.device_id}`, `${violation.protocol_id} / ${violation.asset_id}`);
  #|    row.appendChild(owner);
  #|    row.appendChild(make("td", "", violation.event_id == null ? "missing" : `#${violation.event_id}`));
  #|    row.appendChild(make("td", "", violation.expected_label || "none"));
  #|    row.appendChild(make("td", "", violation.observed_label || "none"));
  #|    row.appendChild(make("td", "", violation.reason));
  #|    violationBody.appendChild(row);
  #|  }
  #|}
  #|
  #|function applyLibraries(resource) {
  #|  const adapterBindingsValid = resource.protocol_adapter_binding_count === resource.protocol_adapter_bindings.length && resource.valid_protocol_adapter_binding_count === resource.protocol_adapter_bindings.filter((item) => item.status === "valid").length && resource.invalid_protocol_adapter_binding_count === resource.protocol_adapter_binding_count - resource.valid_protocol_adapter_binding_count;
  #|  const bundleArraysValid = resource.manifest_bundle_asset_count === resource.manifest_bundle_assets.length && resource.selected_manifest_bundle_asset_count === resource.manifest_bundle_assets.filter((asset) => asset.selected).length && resource.manifest_bundle_selection_count === resource.manifest_bundle_selections.length && resource.manifest_bundle_total_issue_count >= resource.manifest_bundle_issues.length;
  #|  const bundleStateValid = resource.manifest_bundle_status === "unavailable" ? resource.workbench_composition_generation === 0 && !resource.manifest_bundle_catalog_digest && !resource.manifest_bundle_resolution_digest && resource.manifest_bundle_asset_count === 0 && resource.manifest_bundle_selection_count === 0 && resource.manifest_bundle_total_issue_count === 0 : (resource.manifest_bundle_status === "valid" || resource.manifest_bundle_status === "invalid") && resource.workbench_composition_generation > 0 && !!resource.manifest_bundle_catalog_digest && !!resource.manifest_bundle_resolution_digest && bundleArraysValid;
  #|  if (!adapterBindingsValid || !bundleStateValid || !resource.declaration_checked || resource.workspace_package_verified || resource.symbol_link_verified || resource.provider_runtime_verified || resource.server_executes_live_io_now || resource.server_opens_nic_now || resource.live_evidence_claim) {
  #|    throw new Error("library registry declaration boundary mismatch");
  #|  }
  #|  state.libraries = resource;
  #|  renderLibraries();
  #|}
  #|
  #|function appendRegistryEmpty(body, colspan, text) {
  #|  const row = document.createElement("tr");
  #|  const cell = make("td", "empty", text);
  #|  cell.colSpan = colspan;
  #|  row.appendChild(cell);
  #|  body.appendChild(row);
  #|}
  #|
  #|function renderLibraries() {
  #|  const resource = state.libraries;
  #|  if (!resource) return;
  #|  setText("library-package-count", resource.package_count);
  #|  setText("library-declaration-status", `${resource.status} / revision ${resource.project_revision}`);
  #|  setText("library-asset-count", resource.asset_count);
  #|  setText("library-asset-status", `${resource.valid_asset_count} valid / ${resource.invalid_asset_count} invalid / ${resource.unused_asset_count} unused`);
  #|  setText("library-provider-count", resource.provider_slot_count);
  #|  setText("library-provider-status", `${resource.unused_provider_slot_count} unused / declaration only`);
  #|  setText("library-adapter-binding-count", resource.protocol_adapter_binding_count);
  #|  setText("library-adapter-binding-status", `${resource.valid_protocol_adapter_binding_count} valid / ${resource.invalid_protocol_adapter_binding_count} invalid`);
  #|  setText("library-manifest-bundle-count", `${resource.selected_manifest_bundle_asset_count} / ${resource.manifest_bundle_asset_count}`);
  #|  setText("library-manifest-bundle-status", `${resource.manifest_bundle_status} / generation ${resource.workbench_composition_generation} / ${resource.manifest_bundle_selection_count} selections / ${resource.manifest_bundle_total_issue_count} issues / catalog ${resource.manifest_bundle_catalog_digest || "none"} / resolution ${resource.manifest_bundle_resolution_digest || "none"}`);
  #|  setText("library-issue-count", resource.issue_count);
  #|  setText("library-verification-status", `${resource.error_count} errors / ${resource.warning_count} warnings / package, symbol, runtime unverified`);
  #|
  #|  const packageBody = byId("library-package-body");
  #|  packageBody.replaceChildren();
  #|  if (!resource.packages.length) appendRegistryEmpty(packageBody, 4, "No declared packages");
  #|  for (const item of resource.packages) {
  #|    const row = document.createElement("tr");
  #|    const name = document.createElement("td");
  #|    addCellCopy(name, item.package_id || "invalid package id", `${item.issue_count} issues`);
  #|    row.appendChild(name);
  #|    row.appendChild(make("td", "", item.asset_count));
  #|    row.appendChild(make("td", "", item.application_usage_count));
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${item.status}`, item.status));
  #|    row.appendChild(status);
  #|    packageBody.appendChild(row);
  #|  }
  #|
  #|  const assetBody = byId("library-asset-body");
  #|  assetBody.replaceChildren();
  #|  if (!resource.assets.length) appendRegistryEmpty(assetBody, 5, "No declared assets");
  #|  for (const asset of resource.assets) {
  #|    const row = document.createElement("tr");
  #|    const name = document.createElement("td");
  #|    addCellCopy(name, asset.id || "invalid asset id", asset.source_path);
  #|    row.appendChild(name);
  #|    row.appendChild(make("td", "", asset.kind));
  #|    const owner = document.createElement("td");
  #|    addCellCopy(owner, asset.package_id || "invalid package id", asset.symbol || "missing symbol");
  #|    row.appendChild(owner);
  #|    const usage = document.createElement("td");
  #|    addCellCopy(usage, `${asset.usage_count} uses`, `apps ${asset.application_ids.join(", ") || "none"} / devices ${asset.provider_device_ids.join(", ") || "none"}`);
  #|    row.appendChild(usage);
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${asset.status}`, asset.status));
  #|    row.appendChild(status);
  #|    assetBody.appendChild(row);
  #|  }
  #|
  #|  const providerBody = byId("library-provider-body");
  #|  providerBody.replaceChildren();
  #|  if (!resource.provider_slots.length) appendRegistryEmpty(providerBody, 4, "No declared provider slots");
  #|  for (const provider of resource.provider_slots) {
  #|    const row = document.createElement("tr");
  #|    const slot = document.createElement("td");
  #|    addCellCopy(slot, provider.id || "invalid slot id", `${provider.issue_count} issues`);
  #|    row.appendChild(slot);
  #|    row.appendChild(make("td", "", provider.provider_id || "missing provider id"));
  #|    const usage = document.createElement("td");
  #|    addCellCopy(usage, `${provider.usage_count} uses`, `devices ${provider.device_ids.join(", ") || "none"} / assets ${provider.asset_ids.join(", ") || "none"} / adapters ${provider.adapter_binding_ids.join(", ") || "none"}`);
  #|    row.appendChild(usage);
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${provider.status}`, provider.status));
  #|    row.appendChild(status);
  #|    providerBody.appendChild(row);
  #|  }
  #|
  #|  const adapterBindingBody = byId("library-adapter-binding-body");
  #|  adapterBindingBody.replaceChildren();
  #|  if (!resource.protocol_adapter_bindings.length) appendRegistryEmpty(adapterBindingBody, 5, "No protocol adapter bindings");
  #|  for (const binding of resource.protocol_adapter_bindings) {
  #|    const row = document.createElement("tr");
  #|    const identity = document.createElement("td");
  #|    addCellCopy(identity, binding.id, `${binding.application_id} / ${binding.protocol_asset_id}`);
  #|    row.appendChild(identity);
  #|    const manifest = document.createElement("td");
  #|    const selection = resource.manifest_bundle_selections.find((item) => item.binding_id === binding.id);
  #|    const provider = resource.provider_slots.find((item) => item.id === binding.provider_slot_id);
  #|    addCellCopy(manifest, binding.manifest_id, `${selection?.provider_id || provider?.provider_id || "unresolved provider"} / ${binding.provider_slot_id}`);
  #|    row.appendChild(manifest);
  #|    row.appendChild(make("td", "", binding.trace_source_id));
  #|    row.appendChild(make("td", "", binding.manifest_digest));
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${binding.status === "valid" ? "valid" : "error"}`, binding.status));
  #|    status.appendChild(make("span", "cell-secondary", `${binding.issue_count} issues`));
  #|    row.appendChild(status);
  #|    adapterBindingBody.appendChild(row);
  #|  }
  #|
  #|  const bundleBody = byId("library-manifest-bundle-body");
  #|  bundleBody.replaceChildren();
  #|  if (!resource.manifest_bundle_assets.length) appendRegistryEmpty(bundleBody, 5, "No embedded manifest bundle assets");
  #|  for (const asset of resource.manifest_bundle_assets) {
  #|    const row = document.createElement("tr");
  #|    const identity = document.createElement("td");
  #|    addCellCopy(identity, asset.asset_id, asset.provider_id);
  #|    row.appendChild(identity);
  #|    const source = document.createElement("td");
  #|    addCellCopy(source, asset.manifest_id, `${asset.source_package_id}#${asset.source_symbol}`);
  #|    row.appendChild(source);
  #|    const digest = document.createElement("td");
  #|    addCellCopy(digest, `raw ${asset.raw_content_digest}`, `declared ${asset.declared_manifest_digest} / canonical ${asset.canonical_manifest_digest || "not decoded"}`);
  #|    row.appendChild(digest);
  #|    row.appendChild(make("td", "", asset.selected_binding_ids.join(", ") || "not selected"));
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${asset.status === "valid" ? "valid" : "error"}`, asset.status));
  #|    status.appendChild(make("span", "cell-secondary", `${asset.byte_count} bytes / ${asset.text_decoded ? "decoded" : "not decoded"} / ${asset.issue_count} issues`));
  #|    row.appendChild(status);
  #|    bundleBody.appendChild(row);
  #|  }
  #|
  #|  const bundleIssueBody = byId("library-manifest-bundle-issue-body");
  #|  bundleIssueBody.replaceChildren();
  #|  if (!resource.manifest_bundle_issues.length) appendRegistryEmpty(bundleIssueBody, 4, "No manifest bundle issues");
  #|  for (const issue of resource.manifest_bundle_issues) {
  #|    const row = document.createElement("tr");
  #|    row.appendChild(make("td", "", issue.code));
  #|    const identity = document.createElement("td");
  #|    addCellCopy(identity, issue.asset_id || "bundle", issue.binding_id || "no binding");
  #|    row.appendChild(identity);
  #|    const target = document.createElement("td");
  #|    addCellCopy(target, issue.target_kind, issue.target_id);
  #|    row.appendChild(target);
  #|    row.appendChild(make("td", "", issue.message));
  #|    bundleIssueBody.appendChild(row);
  #|  }
  #|
  #|  const usageBody = byId("library-usage-body");
  #|  usageBody.replaceChildren();
  #|  if (!resource.application_usages.length) appendRegistryEmpty(usageBody, 5, "No application asset usage");
  #|  for (const usage of resource.application_usages) {
  #|    const row = document.createElement("tr");
  #|    row.appendChild(make("td", "", usage.application_id));
  #|    row.appendChild(make("td", "", usage.binding_kind));
  #|    row.appendChild(make("td", "", usage.asset_id));
  #|    row.appendChild(make("td", "", usage.matching_asset_count));
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${usage.status}`, usage.status));
  #|    row.appendChild(status);
  #|    usageBody.appendChild(row);
  #|  }
  #|
  #|  const issueBody = byId("library-issue-body");
  #|  issueBody.replaceChildren();
  #|  if (!resource.issues.length) appendRegistryEmpty(issueBody, 4, "No declaration issues");
  #|  for (const issue of resource.issues) {
  #|    const row = document.createElement("tr");
  #|    const severity = document.createElement("td");
  #|    severity.appendChild(make("span", `badge ${issue.severity}`, issue.severity));
  #|    row.appendChild(severity);
  #|    row.appendChild(make("td", "", issue.code));
  #|    const target = document.createElement("td");
  #|    addCellCopy(target, issue.target_kind, issue.target_id);
  #|    row.appendChild(target);
  #|    row.appendChild(make("td", "", issue.message));
  #|    issueBody.appendChild(row);
  #|  }
  #|}
  #|
  #|function applyRunPlans(resource) {
  #|  if (!resource.plan_generated || !resource.declaration_checked || resource.runtime_executed || resource.provider_connected || resource.artifact_files_verified || resource.server_executes_live_io_now || resource.server_opens_nic_now || resource.live_evidence_claim) {
  #|    throw new Error("run plan declaration boundary mismatch");
  #|  }
  #|  state.runPlans = resource;
  #|  renderRunPlans();
  #|}
  #|
  #|function renderRunPlans() {
  #|  const resource = state.runPlans;
  #|  if (!resource) return;
  #|  setText("run-plan-profile-count", resource.profile_count);
  #|  setText("run-plan-status", `${resource.status} / revision ${resource.project_revision} / ${resource.error_count} errors / ${resource.warning_count} warnings`);
  #|  setText("run-plan-binding-count", resource.task_binding_count + resource.application_binding_count + resource.provider_binding_count);
  #|  setText("run-plan-binding-detail", `${resource.task_binding_count} tasks / ${resource.application_binding_count} apps / ${resource.provider_binding_count} providers`);
  #|  setText("run-plan-artifact-count", resource.artifact_count);
  #|  setText("run-plan-artifact-status", `${resource.offline_artifact_count} offline / ${resource.wasm_timeline_artifact_count} timeline / files unverified`);
  #|  setText("run-plan-digest", `${resource.digest_events} mixes`);
  #|  setText("run-plan-seed", `seed ${resource.seed} / state ${resource.digest_state} / not executed`);
  #|
  #|  const profileBody = byId("run-plan-profile-body");
  #|  profileBody.replaceChildren();
  #|  if (!resource.profiles.length) appendRegistryEmpty(profileBody, 5, "No runtime profiles declared");
  #|  for (const profile of resource.profiles) {
  #|    const row = document.createElement("tr");
  #|    const name = document.createElement("td");
  #|    addCellCopy(name, profile.runtime_profile_id || "invalid profile id", profile.instance_id);
  #|    row.appendChild(name);
  #|    const backend = document.createElement("td");
  #|    addCellCopy(backend, profile.runtime_kind, profile.lockwire_backend || "missing backend");
  #|    row.appendChild(backend);
  #|    const bindings = document.createElement("td");
  #|    addCellCopy(bindings, `${profile.task_ids.length} tasks / ${profile.application_ids.length} apps`, `providers ${profile.provider_slots.join(", ") || "none"}`);
  #|    row.appendChild(bindings);
  #|    const routes = document.createElement("td");
  #|    addCellCopy(routes, profile.trace_route || "missing trace route", `${profile.observer_route} / ${profile.report_route} / ${profile.evidence_policy || "missing policy"}`);
  #|    row.appendChild(routes);
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${profile.status}`, profile.status));
  #|    status.appendChild(make("span", "cell-secondary", profile.live_io_required ? "live required / planned only" : "offline plan / not executed"));
  #|    row.appendChild(status);
  #|    profileBody.appendChild(row);
  #|  }
  #|
  #|  const artifactBody = byId("run-plan-artifact-body");
  #|  artifactBody.replaceChildren();
  #|  if (!resource.artifacts.length) appendRegistryEmpty(artifactBody, 5, "No planned artifacts");
  #|  for (const artifact of resource.artifacts) {
  #|    const row = document.createElement("tr");
  #|    const profile = document.createElement("td");
  #|    addCellCopy(profile, artifact.profile_id, artifact.profile_instance_id);
  #|    row.appendChild(profile);
  #|    row.appendChild(make("td", "", artifact.kind));
  #|    row.appendChild(make("td", "", artifact.route || "missing route"));
  #|    const owner = document.createElement("td");
  #|    addCellCopy(owner, artifact.schema, artifact.consumer);
  #|    row.appendChild(owner);
  #|    const boundary = document.createElement("td");
  #|    boundary.appendChild(make("span", "badge valid", artifact.offline_only ? "offline" : "invalid"));
  #|    boundary.appendChild(make("span", "cell-secondary", "file / consumer unverified"));
  #|    row.appendChild(boundary);
  #|    artifactBody.appendChild(row);
  #|  }
  #|
  #|  const issueBody = byId("run-plan-issue-body");
  #|  issueBody.replaceChildren();
  #|  if (!resource.issues.length) appendRegistryEmpty(issueBody, 4, "No run plan declaration issues");
  #|  for (const issue of resource.issues) {
  #|    const row = document.createElement("tr");
  #|    const severity = document.createElement("td");
  #|    severity.appendChild(make("span", `badge ${issue.severity}`, issue.severity));
  #|    row.appendChild(severity);
  #|    row.appendChild(make("td", "", issue.code));
  #|    const target = document.createElement("td");
  #|    addCellCopy(target, issue.target_kind, issue.target_id);
  #|    row.appendChild(target);
  #|    row.appendChild(make("td", "", issue.message));
  #|    issueBody.appendChild(row);
  #|  }
  #|}
  #|
  #|function renderTasks() {
  #|  const resource = state.tasks;
  #|  const runtimeResource = state.runtime;
  #|  setText("configured-count", resource.configured_count);
  #|  setText("running-count", runtimeResource?.running_count || 0);
  #|  setText("failed-count", runtimeResource?.failed_count || 0);
  #|  setText("pending-count", runtimeResource?.not_observed_count ?? resource.not_observed_count);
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
  #|    const observed = runtimeTask(task.id);
  #|    const row = document.createElement("tr");
  #|    const name = make("td", "task-name");
  #|    name.appendChild(make("strong", "", task.id));
  #|    name.appendChild(make("span", "", task.device_ids.length ? task.device_ids.join(", ") : "unbound"));
  #|    row.appendChild(name);
  #|    const profile = document.createElement("td");
  #|    profile.appendChild(make("span", `badge ${task.configuration_status}`, task.runtime_kind));
  #|    profile.appendChild(make("span", "cell-secondary", `${task.runtime_profile_id} / p${task.priority}`));
  #|    row.appendChild(profile);
  #|    const configured = document.createElement("td");
  #|    addCellCopy(configured, formatNanoseconds(task.period_ns), `deadline ${formatNanoseconds(task.deadline_ns)}`);
  #|    row.appendChild(configured);
  #|    const timing = document.createElement("td");
  #|    const timingDetails = [];
  #|    if (observed?.max_jitter_ns) timingDetails.push(`jitter ${formatNanoseconds(observed.max_jitter_ns)}`);
  #|    if (observed?.observation_age_ns) timingDetails.push(`age ${formatNanoseconds(observed.observation_age_ns)}`);
  #|    addCellCopy(
  #|      timing,
  #|      observed?.last_period_ns ? formatNanoseconds(observed.last_period_ns) : "not observed",
  #|      timingDetails.length > 0 ? timingDetails.join(" / ") : "runner timing unavailable",
  #|    );
  #|    row.appendChild(timing);
  #|    const runtime = document.createElement("td");
  #|    const runtimeStatus = observed?.status || task.runtime_status;
  #|    runtime.appendChild(make("span", `badge ${runtimeStatus}`, runtimeStatus));
  #|    const runtimeDetail = observed?.error_message || (observed?.runner_reported ? `cycles ${observed.cycle_count} / misses ${observed.deadline_miss_count}` : "configuration only");
  #|    runtime.appendChild(make("span", "cell-secondary", runtimeDetail));
  #|    row.appendChild(runtime);
  #|    body.appendChild(row);
  #|  }
  #|}
  #|
  #|function renderDiagnostics() {
  #|  const body = byId("diagnostic-body");
  #|  body.replaceChildren();
  #|  const resource = state.diagnostics;
  #|  if (!resource || resource.events.length === 0) {
  #|    const row = document.createElement("tr");
  #|    const cell = make("td", "empty", "No runner diagnostics reported");
  #|    cell.colSpan = 5;
  #|    row.appendChild(cell);
  #|    body.appendChild(row);
  #|    return;
  #|  }
  #|  for (const event of resource.events) {
  #|    const row = document.createElement("tr");
  #|    const severity = document.createElement("td");
  #|    severity.appendChild(make("span", `badge ${event.severity}`, event.severity));
  #|    row.appendChild(severity);
  #|    const code = document.createElement("td");
  #|    addCellCopy(code, event.code, event.id);
  #|    row.appendChild(code);
  #|    row.appendChild(make("td", "", event.task_id || "source"));
  #|    row.appendChild(make("td", "", event.message));
  #|    const observed = document.createElement("td");
  #|    addCellCopy(observed, formatNanoseconds(event.observed_at_ns), event.verified ? "verified" : "unverified");
  #|    row.appendChild(observed);
  #|    body.appendChild(row);
  #|  }
  #|}
  #|
  #|function renderEvidence() {
  #|  const body = byId("evidence-body");
  #|  body.replaceChildren();
  #|  const resource = state.evidence;
  #|  if (!resource || resource.artifacts.length === 0) {
  #|    const row = document.createElement("tr");
  #|    const cell = make("td", "empty", "No runner artifact facts reported");
  #|    cell.colSpan = 5;
  #|    row.appendChild(cell);
  #|    body.appendChild(row);
  #|    return;
  #|  }
  #|  for (const artifact of resource.artifacts) {
  #|    const row = document.createElement("tr");
  #|    const name = document.createElement("td");
  #|    addCellCopy(name, artifact.id, artifact.sha256 || "no hash reported");
  #|    row.appendChild(name);
  #|    row.appendChild(make("td", "", artifact.kind));
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${artifact.status}`, artifact.status));
  #|    row.appendChild(status);
  #|    const route = document.createElement("td");
  #|    addCellCopy(route, artifact.route || "no route", artifact.blocker_id || "no blocker");
  #|    row.appendChild(route);
  #|    const trust = document.createElement("td");
  #|    trust.appendChild(make("span", `badge ${artifact.verified ? "verified" : "unverified"}`, artifact.verified ? "verified" : "unverified"));
  #|    row.appendChild(trust);
  #|    body.appendChild(row);
  #|  }
  #|}
  #|
  #|function reportRunnerReady() {
  #|  return Boolean(state.runner?.actual_runner_executed && ["completed", "failed"].includes(state.runner.status) && state.runner.runtime_sequence > 0 && state.runner.monitor_sequence > 0 && state.contractMonitor?.evaluation_performed && state.runner.source_session_id);
  #|}
  #|
  #|function renderReports() {
  #|  const resource = state.reports;
  #|  const current = resource?.current || null;
  #|  setText("report-status", current?.status || resource?.status || "empty");
  #|  setText("report-sequence", `sequence ${current?.report_sequence || 0}`);
  #|  setText("report-session", current?.runner_session_id || "none");
  #|  setText("report-revision", `revision ${resource?.project_revision || state.projectDocument?.project_revision || 0}`);
  #|  setText("report-evidence", current ? `${current.base_present_count} / ${current.base_missing_count} / ${current.base_blocked_count}` : "0 / 0 / 0");
  #|  setText("report-history", `${resource?.report_count || 0} / ${resource?.history_capacity || 16}`);
  #|  setText("report-boundary", current?.commissioning_complete ? "unexpected complete" : "offline / unverified");
  #|  byId("report-generate").disabled = state.reportBusy || !reportRunnerReady();
  #|  byId("report-download").disabled = state.reportBusy || !current;
  #|  renderArtifacts();
  #|  const body = byId("report-body");
  #|  body.replaceChildren();
  #|  if (!resource || resource.reports.length === 0) {
  #|    const row = document.createElement("tr");
  #|    const cell = make("td", "empty", reportRunnerReady() ? "Runner terminal; generate an offline report" : "Complete a deterministic runner session first");
  #|    cell.colSpan = 6;
  #|    row.appendChild(cell);
  #|    body.appendChild(row);
  #|    return;
  #|  }
  #|  for (const report of resource.reports) {
  #|    const row = document.createElement("tr");
  #|    row.appendChild(make("td", "", report.report_sequence));
  #|    const status = document.createElement("td");
  #|    addCellCopy(status, report.status, report.report_digest);
  #|    row.appendChild(status);
  #|    const session = document.createElement("td");
  #|    addCellCopy(session, report.runner_session_id, `revision ${report.project_revision} / runner ${report.runner_session_sequence}`);
  #|    row.appendChild(session);
  #|    const verdict = document.createElement("td");
  #|    addCellCopy(verdict, report.scenario_conformance_status, `object ${report.project_contract_status} / protocol ${report.project_protocol_status} / ${report.protocol_adapter_binding_id} / ${report.protocol_manifest_id} / ${report.protocol_mapping_id}`);
  #|    row.appendChild(verdict);
  #|    row.appendChild(make("td", "", `${report.runtime_sequence} / ${report.contract_monitor_sequence}`));
  #|    row.appendChild(make("td", "", `${report.base_present_count} / ${report.base_missing_count} / ${report.base_blocked_count}`));
  #|    body.appendChild(row);
  #|  }
  #|}
  #|
  #|function applyReports(resource, expectedEpoch = state.projectEpoch) {
  #|  if (!OPERATION_GUARDS.epochCurrent(state.projectEpoch, expectedEpoch)) return false;
  #|  if (resource.server_executes_live_io_now || resource.server_opens_nic_now || resource.live_evidence_claim) {
  #|    throw new Error("commissioning report boundary mismatch");
  #|  }
  #|  if (state.projectDocument && (resource.project_id !== state.projectDocument.summary.project_id || resource.project_revision !== state.projectDocument.project_revision)) {
  #|    throw new Error("commissioning report collection does not match active project revision");
  #|  }
  #|  if (state.reports?.project_revision === resource.project_revision && resource.next_report_sequence < state.reports.next_report_sequence) {
  #|    return false;
  #|  }
  #|  state.reports = resource;
  #|  renderReports();
  #|  selectMonitorView(state.monitorView);
  #|  return true;
  #|}
  #|
  #|function renderArtifacts() {
  #|  const resource = state.artifacts;
  #|  setText("artifact-status", resource?.status || "empty");
  #|  setText("artifact-sequence", `sequence ${resource?.bundle_sequence || 0}`);
  #|  setText("artifact-integrity", resource?.integrity_verified ? "verified" : "not verified");
  #|  setText("artifact-digest", resource?.bundle_integrity_digest || "no digest");
  #|  setText("artifact-members", resource?.member_count || 0);
  #|  setText("artifact-bytes", `${resource?.payload_byte_count || 0} payload bytes`);
  #|  setText("artifact-verify-status", state.artifactVerification?.status || "not checked");
  #|  const report = state.reports?.current;
  #|  byId("artifact-generate").disabled = state.artifactBusy || state.reportBusy || !report;
  #|  byId("artifact-download").disabled = state.artifactBusy || resource?.status !== "available";
  #|  byId("artifact-verify").disabled = state.artifactBusy || !state.projectDocument;
  #|}
  #|
  #|function applyArtifacts(resource, expectedEpoch = state.projectEpoch) {
  #|  if (!OPERATION_GUARDS.epochCurrent(state.projectEpoch, expectedEpoch)) return false;
  #|  if (resource.server_executes_live_io_now || resource.server_opens_nic_now || resource.runtime_observation_verified || resource.trace_source_verified || resource.live_evidence_claim) {
  #|    throw new Error("offline artifact boundary mismatch");
  #|  }
  #|  if (state.projectDocument && (resource.project_id !== state.projectDocument.summary.project_id || resource.project_revision !== state.projectDocument.project_revision)) {
  #|    throw new Error("offline artifact resource does not match active project revision");
  #|  }
  #|  if (state.artifacts?.project_revision === resource.project_revision && resource.bundle_sequence < state.artifacts.bundle_sequence) {
  #|    return false;
  #|  }
  #|  state.artifacts = resource;
  #|  renderArtifacts();
  #|  return true;
  #|}
  #|
  #|function offlineArtifactIdentity(resource) {
  #|  return Object.freeze({
  #|    project_revision: resource.project_revision,
  #|    bundle_sequence: resource.bundle_sequence,
  #|    report_sequence: resource.report_sequence,
  #|    source_session_id: resource.source_session_id,
  #|    bundle_integrity_digest: resource.bundle_integrity_digest,
  #|  });
  #|}
  #|
  #|function offlineArtifactOperationCurrent(operationEpoch, expected) {
  #|  return OPERATION_GUARDS.artifactCurrent(
  #|    state.projectEpoch,
  #|    operationEpoch,
  #|    state.artifacts,
  #|    expected,
  #|  );
  #|}
  #|
  #|async function generateOfflineArtifactBundle() {
  #|  const report = state.reports?.current;
  #|  if (state.artifactBusy || !report || !state.projectDocument) return;
  #|  state.artifactBusy = true;
  #|  renderArtifacts();
  #|  const operationEpoch = state.projectEpoch;
  #|  const reportIdentity = Object.freeze({
  #|    project_revision: report.project_revision,
  #|    report_sequence: report.report_sequence,
  #|    runner_session_id: report.runner_session_id,
  #|    report_digest: report.report_digest,
  #|  });
  #|  try {
  #|    const response = await apiFetch("commissioning-artifact-generate", {
  #|      body: JSON.stringify(API_REQUESTS.offlineArtifactBundleGenerate(
  #|        report.project_id,
  #|        report.project_revision,
  #|        report.report_sequence,
  #|        report.runner_session_id,
  #|        report.report_digest,
  #|      )),
  #|    });
  #|    if (!commissioningReportOperationCurrent(operationEpoch, reportIdentity)) return;
  #|    const value = await apiJson("commissioning-artifact-generate", response);
  #|    if (!commissioningReportOperationCurrent(operationEpoch, reportIdentity)) return;
  #|    if (value.schema !== apiSchema("commissioning-artifact-generate")) throw new Error("offline artifact action schema mismatch");
  #|    if (value.http_status !== response.status) throw new Error("offline artifact action status mismatch");
  #|    if (!applyArtifacts(value.resource, operationEpoch)) return;
  #|    const message = value.issues.length ? `: ${value.issues.join(", ")}` : "";
  #|    setStatus(`Offline artifact bundle ${value.status} (${response.status})${message}`, response.status >= 400);
  #|  } catch (error) {
  #|    if (commissioningReportOperationCurrent(operationEpoch, reportIdentity)) {
  #|      setStatus(error instanceof Error ? error.message : String(error), true);
  #|    }
  #|  } finally {
  #|    state.artifactBusy = false;
  #|    renderArtifacts();
  #|  }
  #|}
  #|
  #|async function downloadOfflineArtifactBundle() {
  #|  const resource = state.artifacts;
  #|  if (state.artifactBusy || !resource || resource.status !== "available") return;
  #|  state.artifactBusy = true;
  #|  renderArtifacts();
  #|  const operationEpoch = state.projectEpoch;
  #|  const identity = offlineArtifactIdentity(resource);
  #|  try {
  #|    const response = await apiFetch("commissioning-artifact-export", {
  #|      query: {
  #|        project_revision: String(resource.project_revision),
  #|        report_sequence: String(resource.report_sequence),
  #|        source_session_id: resource.source_session_id,
  #|        bundle_integrity_digest: resource.bundle_integrity_digest,
  #|      },
  #|    });
  #|    if (!offlineArtifactOperationCurrent(operationEpoch, identity)) return;
  #|    if (!response.ok) {
  #|      const value = await apiJson("commissioning-artifact-export", response, false);
  #|      if (!offlineArtifactOperationCurrent(operationEpoch, identity)) return;
  #|      throw new Error(`Offline artifact export ${value.status}: ${value.issues.join(", ")}`);
  #|    }
  #|    const blob = await response.blob();
  #|    if (!offlineArtifactOperationCurrent(operationEpoch, identity)) return;
  #|    const href = URL.createObjectURL(blob);
  #|    const link = document.createElement("a");
  #|    link.href = href;
  #|    link.download = `isoproject-offline-artifacts-r${resource.project_revision}-report-${resource.report_sequence}.json`;
  #|    document.body.appendChild(link);
  #|    link.click();
  #|    link.remove();
  #|    URL.revokeObjectURL(href);
  #|    setStatus(`Downloaded offline artifact bundle ${resource.bundle_sequence}`);
  #|  } catch (error) {
  #|    if (offlineArtifactOperationCurrent(operationEpoch, identity)) {
  #|      setStatus(error instanceof Error ? error.message : String(error), true);
  #|    }
  #|  } finally {
  #|    state.artifactBusy = false;
  #|    renderArtifacts();
  #|  }
  #|}
  #|
  #|function readArtifactBundleFile(file) {
  #|  return new Promise((resolve, reject) => {
  #|    const reader = new FileReader();
  #|    reader.addEventListener("load", () => resolve(String(reader.result || "")));
  #|    reader.addEventListener("error", () => reject(reader.error || new Error("artifact bundle file read failed")));
  #|    reader.readAsText(file);
  #|  });
  #|}
  #|
  #|async function verifyOfflineArtifactBundleFile(file) {
  #|  if (state.artifactBusy || !file || !state.projectDocument) return;
  #|  if (file.size > 262144) {
  #|    setStatus("Offline artifact bundle exceeds the 262144-byte limit", true);
  #|    return;
  #|  }
  #|  state.artifactBusy = true;
  #|  state.artifactVerification = null;
  #|  renderArtifacts();
  #|  const operationEpoch = state.projectEpoch;
  #|  try {
  #|    const text = await readArtifactBundleFile(file);
  #|    if (!OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) return;
  #|    const response = await apiFetch("commissioning-artifact-verify", { body: text });
  #|    const value = await apiJson("commissioning-artifact-verify", response);
  #|    if (!OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) return;
  #|    if (value.schema !== apiSchema("commissioning-artifact-verify")) throw new Error("offline artifact verify schema mismatch");
  #|    if (value.http_status !== response.status) throw new Error("offline artifact verify status mismatch");
  #|    state.artifactVerification = value;
  #|    renderArtifacts();
  #|    const message = value.issues.length ? `: ${value.issues.join(", ")}` : "";
  #|    setStatus(`Offline artifact verify ${value.status} (${response.status})${message}`, response.status >= 400);
  #|  } catch (error) {
  #|    if (OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) {
  #|      setStatus(error instanceof Error ? error.message : String(error), true);
  #|    }
  #|  } finally {
  #|    state.artifactBusy = false;
  #|    renderArtifacts();
  #|  }
  #|}
  #|
  #|function commissioningReportOperationCurrent(operationEpoch, expected) {
  #|  return OPERATION_GUARDS.reportCurrent(
  #|    state.projectEpoch,
  #|    operationEpoch,
  #|    state.reports?.current,
  #|    expected,
  #|  );
  #|}
  #|
  #|async function generateCommissioningReport() {
  #|  if (state.reportBusy || !reportRunnerReady() || !state.projectDocument) return;
  #|  state.reportBusy = true;
  #|  renderReports();
  #|  const operationEpoch = state.projectEpoch;
  #|  const projectId = state.runner.project_id;
  #|  const projectRevision = state.runner.project_revision;
  #|  const sourceSessionId = state.runner.source_session_id;
  #|  try {
  #|    const response = await apiFetch("commissioning-report-generate", {
  #|      body: JSON.stringify(API_REQUESTS.commissioningReportGenerate(
  #|        projectId,
  #|        projectRevision,
  #|        sourceSessionId,
  #|      )),
  #|    });
  #|    const value = await apiJson("commissioning-report-generate", response);
  #|    if (value.schema !== apiSchema("commissioning-report-generate")) throw new Error("commissioning report action schema mismatch");
  #|    if (value.http_status !== response.status) throw new Error("commissioning report action status mismatch");
  #|    if (!applyReports(value.resource, operationEpoch)) return;
  #|    const message = value.issues.length ? `: ${value.issues.join(", ")}` : "";
  #|    setStatus(`Commissioning report ${value.status} (${response.status})${message}`, response.status >= 400);
  #|  } catch (error) {
  #|    if (OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) {
  #|      setStatus(error instanceof Error ? error.message : String(error), true);
  #|    }
  #|  } finally {
  #|    state.reportBusy = false;
  #|    renderReports();
  #|  }
  #|}
  #|
  #|async function downloadCommissioningReport() {
  #|  const current = state.reports?.current;
  #|  if (state.reportBusy || !current) return;
  #|  state.reportBusy = true;
  #|  renderReports();
  #|  const operationEpoch = state.projectEpoch;
  #|  const reportIdentity = Object.freeze({
  #|    project_revision: current.project_revision,
  #|    report_sequence: current.report_sequence,
  #|    runner_session_id: current.runner_session_id,
  #|    report_digest: current.report_digest,
  #|  });
  #|  try {
  #|    const response = await apiFetch("commissioning-report-export", {
  #|      query: {
  #|        project_revision: String(current.project_revision),
  #|        sequence: String(current.report_sequence),
  #|        source_session_id: current.runner_session_id,
  #|      },
  #|    });
  #|    if (!commissioningReportOperationCurrent(operationEpoch, reportIdentity)) return;
  #|    if (!response.ok) {
  #|      const value = await apiJson("commissioning-report-export", response, false);
  #|      if (!commissioningReportOperationCurrent(operationEpoch, reportIdentity)) return;
  #|      throw new Error(`Commissioning report export ${value.status}: ${value.issues.join(", ")}`);
  #|    }
  #|    const blob = await response.blob();
  #|    if (!commissioningReportOperationCurrent(operationEpoch, reportIdentity)) return;
  #|    const href = URL.createObjectURL(blob);
  #|    const link = document.createElement("a");
  #|    link.href = href;
  #|    link.download = `isoproject-commissioning-report-${current.report_sequence}.json`;
  #|    document.body.appendChild(link);
  #|    link.click();
  #|    link.remove();
  #|    URL.revokeObjectURL(href);
  #|    setStatus(`Downloaded commissioning report ${current.report_sequence}`);
  #|  } catch (error) {
  #|    if (commissioningReportOperationCurrent(operationEpoch, reportIdentity)) {
  #|      setStatus(error instanceof Error ? error.message : String(error), true);
  #|    }
  #|  } finally {
  #|    state.reportBusy = false;
  #|    renderReports();
  #|  }
  #|}
  #|
  #|function renderContracts() {
  #|  const resource = state.contractMonitor;
  #|  if (!resource) return;
  #|  setText("contract-object-count", resource.object_count);
  #|  setText("contract-binding-count", `${resource.binding_count} bindings`);
  #|  setText("contract-covered-count", `${resource.covered_object_count} / ${resource.monitorable_object_count}`);
  #|  setText("contract-trace-count", `${resource.matched_trace_event_count} matched / ${resource.unmatched_trace_event_count} unmatched`);
  #|  setText("contract-violation-count", resource.violation_count);
  #|  setText("contract-checked-count", `${resource.checked_event_count} events checked`);
  #|  setText("contract-action-count", `${resource.timeout_action_matched_count} / ${resource.timeout_action_evaluation_count}`);
  #|  setText("contract-action-detail", `${resource.timeout_action_observation_count} observed / ${resource.timeout_action_evaluation_count} evaluated`);
  #|
  #|  const objectBody = byId("contract-object-body");
  #|  objectBody.replaceChildren();
  #|  if (resource.objects.length === 0) {
  #|    const row = document.createElement("tr");
  #|    const cell = make("td", "empty", "No configured object contracts");
  #|    cell.colSpan = 5;
  #|    row.appendChild(cell);
  #|    objectBody.appendChild(row);
  #|  }
  #|  for (const object of resource.objects) {
  #|    const row = document.createElement("tr");
  #|    const name = document.createElement("td");
  #|    addCellCopy(name, object.id, `${object.kind} / ${object.binding_count} bindings`);
  #|    row.appendChild(name);
  #|    const contract = document.createElement("td");
  #|    addCellCopy(contract, object.schema, object.bindings.map((binding) => `${binding.kind}:${binding.medium_id}/${binding.direction}`).join(", ") || "unbound");
  #|    row.appendChild(contract);
  #|    const timing = document.createElement("td");
  #|    const timingPrimary = object.period_ns ? `period ${formatNanoseconds(object.period_ns)}` : object.max_age_ns ? `max age ${formatNanoseconds(object.max_age_ns)}` : "no period/max age";
  #|    const timingDetails = [];
  #|    if (object.deadline_ns) timingDetails.push(`deadline ${formatNanoseconds(object.deadline_ns)}`);
  #|    if (object.valid_for_ns) timingDetails.push(`valid ${formatNanoseconds(object.valid_for_ns)}`);
  #|    addCellCopy(timing, timingPrimary, timingDetails.join(" / ") || "no deadline/validity");
  #|    row.appendChild(timing);
  #|    const safety = document.createElement("td");
  #|    const range = object.min_payload_digest === null || object.min_payload_digest === undefined ? "no payload range" : `payload ${object.min_payload_digest}..${object.max_payload_digest}`;
  #|    addCellCopy(safety, object.authority, `${range} / timeout ${object.timeout_action}`);
  #|    row.appendChild(safety);
  #|    const observation = document.createElement("td");
  #|    observation.appendChild(make("span", `badge ${object.status}`, object.status));
  #|    observation.appendChild(make("span", "cell-secondary", `events ${object.matched_event_count} / violations ${object.violation_count} / actions ${object.timeout_action_issue_count}`));
  #|    row.appendChild(observation);
  #|    objectBody.appendChild(row);
  #|  }
  #|
  #|  const violationBody = byId("contract-violation-body");
  #|  violationBody.replaceChildren();
  #|  if (resource.violations.length === 0) {
  #|    const row = document.createElement("tr");
  #|    const cell = make("td", "empty", resource.evaluation_performed ? "No contract violations" : "Contract trace not observed");
  #|    cell.colSpan = 4;
  #|    row.appendChild(cell);
  #|    violationBody.appendChild(row);
  #|  }
  #|  for (const violation of resource.violations) {
  #|    const row = document.createElement("tr");
  #|    const kind = document.createElement("td");
  #|    kind.appendChild(make("span", "badge violated", violation.kind));
  #|    row.appendChild(kind);
  #|    row.appendChild(make("td", "", violation.object_id));
  #|    row.appendChild(make("td", "", violation.event_id ?? "none"));
  #|    row.appendChild(make("td", "", violation.reason));
  #|    violationBody.appendChild(row);
  #|  }
  #|
  #|  const actionBody = byId("contract-action-body");
  #|  actionBody.replaceChildren();
  #|  if (resource.timeout_actions.length === 0) {
  #|    const row = document.createElement("tr");
  #|    const cell = make("td", "empty", resource.evaluation_performed ? "No timeout actions required" : "Timeout actions not observed");
  #|    cell.colSpan = 4;
  #|    row.appendChild(cell);
  #|    actionBody.appendChild(row);
  #|  }
  #|  for (const action of resource.timeout_actions) {
  #|    const row = document.createElement("tr");
  #|    const status = document.createElement("td");
  #|    status.appendChild(make("span", `badge ${action.status}`, action.status));
  #|    row.appendChild(status);
  #|    row.appendChild(make("td", "", action.object_id));
  #|    row.appendChild(make("td", "", action.trigger_event_id));
  #|    const value = document.createElement("td");
  #|    addCellCopy(value, action.expected_action, `${action.observed_action || "not observed"} / count ${action.observation_count}`);
  #|    row.appendChild(value);
  #|    actionBody.appendChild(row);
  #|  }
  #|}
  #|
  #|function selectMonitorView(view) {
  #|  state.monitorView = ["tasks", "validation", "capabilities", "libraries", "profiles", "objects", "protocols", "runner", "diagnostics", "evidence", "reports"].includes(view) ? view : "tasks";
  #|  for (const button of document.querySelectorAll("[data-monitor-view]")) {
  #|    button.setAttribute("aria-selected", String(button.dataset.monitorView === state.monitorView));
  #|  }
  #|  for (const name of ["tasks", "validation", "capabilities", "libraries", "profiles", "objects", "protocols", "runner", "diagnostics", "evidence", "reports"]) {
  #|    byId(`monitor-${name}`).hidden = name !== state.monitorView;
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
  #|async function fetchResource(endpointId) {
  #|  const path = apiPath(endpointId);
  #|  const response = await apiFetch(endpointId, { cache: "no-store" });
  #|  if (!response.ok) throw new Error(`${path} returned ${response.status}`);
  #|  const value = await apiJson(endpointId, response);
  #|  if (value.schema !== apiSchema(endpointId)) throw new Error(`${path} schema mismatch`);
  #|  return value;
  #|}
  #|
  #|async function fetchRuntimeResources() {
  #|  const bundle = await fetchResource("runtime-resources");
  #|  const runtime = bundle.snapshot;
  #|  const diagnostics = bundle.diagnostics;
  #|  const evidence = bundle.evidence;
  #|  if (runtime.schema !== apiSchema("runtime-resources", 1) || diagnostics.schema !== apiSchema("runtime-resources", 2) || evidence.schema !== apiSchema("runtime-resources", 3)) {
  #|    throw new Error("runtime child resource schema mismatch");
  #|  }
  #|  if (bundle.sequence !== runtime.sequence || runtime.sequence !== diagnostics.sequence || runtime.sequence !== evidence.sequence) {
  #|    throw new Error("runtime resource sequence mismatch");
  #|  }
  #|  if (bundle.project_id !== runtime.project_id || runtime.project_id !== diagnostics.project_id || runtime.project_id !== evidence.project_id) {
  #|    throw new Error("runtime resource project mismatch");
  #|  }
  #|  return { runtime, diagnostics, evidence };
  #|}
  #|
  #|async function fetchContractMonitor() {
  #|  return await fetchResource("runtime-contracts");
  #|}
  #|
  #|async function fetchProtocolMonitor() {
  #|  return await fetchResource("runtime-protocols");
  #|}
  #|
  #|async function fetchRunner() {
  #|  return await fetchResource("runtime-runner");
  #|}
  #|
  #|async function fetchReports() {
  #|  return await fetchResource("commissioning-reports");
  #|}
  #|
  #|async function fetchArtifacts() {
  #|  return await fetchResource("commissioning-artifacts");
  #|}
  #|
  #|async function fetchInterfaceDiscovery() {
  #|  return await fetchResource("interfaces");
  #|}
  #|
  #|function applyRuntimeResources(resources) {
  #|  state.runtime = resources.runtime;
  #|  state.diagnostics = resources.diagnostics;
  #|  state.evidence = resources.evidence;
  #|  renderTasks();
  #|  renderDiagnostics();
  #|  renderEvidence();
  #|  renderRuntimeBoundary();
  #|  renderContractBoundary();
  #|  selectMonitorView(state.monitorView);
  #|}
  #|
  #|function applyContractMonitor(resource) {
  #|  state.contractMonitor = resource;
  #|  renderContracts();
  #|  renderContractBoundary();
  #|  selectMonitorView(state.monitorView);
  #|}
  #|
  #|async function refreshRuntime() {
  #|  if (state.loading || state.runtimeLoading || state.projectDocumentBusy || !state.tasks) return;
  #|  state.runtimeLoading = true;
  #|  const operationEpoch = state.projectEpoch;
  #|  try {
  #|    const [resources, contractMonitor, protocolMonitor, runner, reports, artifacts] = await Promise.all([
  #|      fetchRuntimeResources(),
  #|      fetchContractMonitor(),
  #|      fetchProtocolMonitor(),
  #|      fetchRunner(),
  #|      fetchReports(),
  #|      fetchArtifacts(),
  #|    ]);
  #|    if (operationEpoch !== state.projectEpoch) return;
  #|    if (state.project && resources.runtime.project_id !== state.project.project_id) {
  #|      throw new Error("runtime snapshot does not match project resource");
  #|    }
  #|    if (state.project && contractMonitor.project_id !== state.project.project_id) {
  #|      throw new Error("contract monitor does not match project resource");
  #|    }
  #|    if (state.project && protocolMonitor.project_id !== state.project.project_id) {
  #|      throw new Error("protocol monitor does not match project resource");
  #|    }
  #|    if (state.projectDocument && protocolMonitor.project_revision !== state.projectDocument.project_revision) {
  #|      throw new Error("protocol monitor does not match project revision");
  #|    }
  #|    if (state.project && runner.project_id !== state.project.project_id) {
  #|      throw new Error("runner does not match project resource");
  #|    }
  #|    if (state.projectDocument && runner.project_revision !== state.projectDocument.project_revision) {
  #|      throw new Error("runner does not match project revision");
  #|    }
  #|    if (state.projectDocument && reports.project_revision !== state.projectDocument.project_revision) {
  #|      throw new Error("commissioning reports do not match project revision");
  #|    }
  #|    if (state.projectDocument && artifacts.project_revision !== state.projectDocument.project_revision) {
  #|      throw new Error("offline artifacts do not match project revision");
  #|    }
  #|    if (protocolMonitor.evaluation_performed && (protocolMonitor.source_session_id !== runner.source_session_id || protocolMonitor.runtime_sequence !== runner.runtime_sequence || protocolMonitor.monitor_sequence !== runner.protocol_monitor_sequence || protocolMonitor.mapping_id !== runner.protocol_mapping_id || protocolMonitor.manifest_id !== runner.protocol_manifest_id || protocolMonitor.manifest_provider_id !== runner.protocol_manifest_provider_id || protocolMonitor.manifest_digest !== runner.protocol_manifest_digest || protocolMonitor.manifest_bundle_asset_id !== runner.protocol_manifest_bundle_asset_id || protocolMonitor.manifest_source_package_id !== runner.protocol_manifest_source_package_id || protocolMonitor.manifest_source_symbol !== runner.protocol_manifest_source_symbol || protocolMonitor.workbench_composition_generation !== runner.workbench_composition_generation || protocolMonitor.manifest_bundle_catalog_digest !== runner.manifest_bundle_catalog_digest || protocolMonitor.manifest_bundle_resolution_digest !== runner.manifest_bundle_resolution_digest || protocolMonitor.project_binding_id !== runner.protocol_adapter_binding_id || protocolMonitor.provider_slot_id !== runner.protocol_provider_slot_id || protocolMonitor.application_id !== runner.protocol_application_id || protocolMonitor.asset_id !== runner.protocol_asset_id || protocolMonitor.trace_source_id !== runner.protocol_trace_source_id)) {
  #|      throw new Error("protocol monitor does not match runner provenance");
  #|    }
  #|    applyRuntimeResources(resources);
  #|    applyContractMonitor(contractMonitor);
  #|    applyProtocolMonitor(protocolMonitor);
  #|    applyRunner(runner);
  #|    applyReports(reports, operationEpoch);
  #|    applyArtifacts(artifacts, operationEpoch);
  #|    setText("status-message", `Runtime sequence ${resources.runtime.sequence} / contract ${contractMonitor.monitor_sequence} / protocol ${protocolMonitor.monitor_sequence} / runner ${runner.status}`);
  #|    if (state.runtimeError) {
  #|      setConnection(true, `Runtime polling recovered at sequence ${resources.runtime.sequence} / contract ${contractMonitor.monitor_sequence} / protocol ${protocolMonitor.monitor_sequence}`);
  #|    }
  #|    state.runtimeError = false;
  #|  } catch (error) {
  #|    if (!OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) return;
  #|    state.runtimeError = true;
  #|    const chip = byId("runtime-chip");
  #|    chip.classList.remove("connected");
  #|    chip.classList.add("blocked");
  #|    setText("runtime-chip-state", "Runtime error");
  #|    setConnection(false, error instanceof Error ? error.message : String(error));
  #|  } finally {
  #|    state.runtimeLoading = false;
  #|  }
  #|}
  #|
  #|async function refresh() {
  #|  if (state.loading || state.interfaceLoading || state.projectDocumentBusy) return;
  #|  state.loading = true;
  #|  const operationEpoch = state.projectEpoch;
  #|  byId("refresh").disabled = true;
  #|  byId("refresh-interfaces").disabled = true;
  #|  renderProjectDocument();
  #|  setConnection(false, "Refreshing project resources");
  #|  try {
  #|    const [resources, interfaceDiscovery] = await Promise.all([
  #|      fetchProjectResources(),
  #|      fetchInterfaceDiscovery(),
  #|    ]);
  #|    if (!OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) return;
  #|    const revisionChanged = state.projectDocument && state.projectDocument.project_revision !== resources.documentResource.project_revision;
  #|    applyProjectResources(resources, !state.projectDocument || !state.projectDocumentDirty || revisionChanged);
  #|    applyInterfaceDiscovery(interfaceDiscovery);
  #|    state.runtimeError = false;
  #|    setConnection(true, `Loaded revision ${resources.documentResource.project_revision}, ${resources.project.node_count} nodes, ${resources.tasks.task_count} tasks, runtime sequence ${resources.runtimeResources.runtime.sequence}, interfaces ${interfaceDiscovery.status} (${interfaceDiscovery.retained_interface_count})`);
  #|  } catch (error) {
  #|    if (OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) {
  #|      setConnection(false, error instanceof Error ? error.message : String(error));
  #|    }
  #|  } finally {
  #|    state.loading = false;
  #|    byId("refresh").disabled = false;
  #|    byId("refresh-interfaces").disabled = state.actionBusy || state.interfaceLoading;
  #|    renderProjectDocument();
  #|  }
  #|}
  #|
  #|for (const control of document.querySelectorAll("[data-live-control]")) {
  #|  control.addEventListener("input", () => {
  #|    resetActionResult();
  #|    renderDraftGate();
  #|  });
  #|}
  #|for (const button of document.querySelectorAll("[data-action-endpoint]")) {
  #|  button.addEventListener("click", () => submitLiveAction(button.dataset.actionEndpoint));
  #|}
  #|for (const button of document.querySelectorAll("[data-monitor-view]")) {
  #|  button.addEventListener("click", () => selectMonitorView(button.dataset.monitorView));
  #|}
  #|byId("project-editor").addEventListener("input", () => {
  #|  state.projectDocumentDirty = true;
  #|  state.projectPreview = null;
  #|  state.projectAction = null;
  #|  state.projectImport = null;
  #|  renderProjectDocument();
  #|});
  #|byId("project-open").addEventListener("click", () => byId("project-file").click());
  #|byId("project-import").addEventListener("click", () => byId("project-artifact-file").click());
  #|byId("project-artifact-file").addEventListener("change", async (event) => {
  #|  const file = event.target.files?.[0];
  #|  event.target.value = "";
  #|  if (file) await importProjectArtifact(file);
  #|});
  #|byId("project-file").addEventListener("change", async (event) => {
  #|  const file = event.target.files?.[0];
  #|  event.target.value = "";
  #|  if (!file) return;
  #|  try {
  #|    byId("project-editor").value = await readProjectFile(file);
  #|    state.projectDocumentDirty = true;
  #|    state.projectPreview = null;
  #|    state.projectAction = null;
  #|    state.projectImport = null;
  #|    renderProjectDocument();
  #|    setStatus(`Loaded ${file.name} into project draft`);
  #|  } catch (error) {
  #|    setStatus(error instanceof Error ? error.message : String(error), true);
  #|  }
  #|});
  #|byId("project-preview").addEventListener("click", previewProjectDocument);
  #|byId("project-activate").addEventListener("click", activateProjectDocument);
  #|byId("runner-start").addEventListener("click", () => submitRunnerAction("runtime-runner-start"));
  #|byId("runner-stop").addEventListener("click", () => submitRunnerAction("runtime-runner-stop"));
  #|byId("report-generate").addEventListener("click", generateCommissioningReport);
  #|byId("report-download").addEventListener("click", downloadCommissioningReport);
  #|byId("artifact-generate").addEventListener("click", generateOfflineArtifactBundle);
  #|byId("artifact-download").addEventListener("click", downloadOfflineArtifactBundle);
  #|byId("artifact-verify").addEventListener("click", () => byId("artifact-file").click());
  #|byId("artifact-file").addEventListener("change", async (event) => {
  #|  const file = event.target.files?.[0];
  #|  event.target.value = "";
  #|  if (file) await verifyOfflineArtifactBundleFile(file);
  #|});
  #|byId("refresh-interfaces").addEventListener("click", refreshInterfaces);
  #|byId("refresh").addEventListener("click", refresh);
  #|renderDraftGate();
  #|renderInterfaceDiscovery();
  #|renderProjectDocument();
  #|renderRunner();
  #|selectMonitorView("tasks");
  #|refresh();
  #|window.setInterval(refreshRuntime, RUNTIME_POLL_MS);
  #|
  #|}
