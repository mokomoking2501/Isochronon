///|
/// Native-owned thin shell. All workbench DOM, CSS, shared contract bootstrap,
/// request builders, operation guards, and behavior live in the JS frontend
/// member served from /frontend.js.

///|
let workbench_index_html : String =
  #|<!doctype html>
  #|<html lang="en">
  #|  <head>
  #|    <meta charset="utf-8" />
  #|    <meta name="viewport" content="width=device-width, initial-scale=1" />
  #|    <title>IsoProject Workbench</title>
  #|    <script defer src="/frontend.js"></script>
  #|  </head>
  #|  <body>
  #|    <main id="workbench-root" aria-busy="true">Loading IsoProject Workbench</main>
  #|  </body>
  #|</html>
  #|
