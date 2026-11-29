import ApelinDiagnosticsWorker

// apelin-diagnostics: logs, crash reports, load confirmation, screenshots,
// the UI tree and UI actions, through icli.
//
// Runs as mobile, spawned by apelind's session host with its socketpair as
// descriptor 3; WorkerMain does the assignment and the privilege check.
// Links ApelinCore, ApelinProtocol and Packages/ApelinDiagnostics'
// ApelinDiagnosticsWorker (icli, crash symbolication, ConfirmLoaded) — see
// Documents/Guides/DECISIONS.md ▸ Process layout. The logic lives in the package so
// `make harness` tests it on the Mac.

DiagnosticsWorker.main()
