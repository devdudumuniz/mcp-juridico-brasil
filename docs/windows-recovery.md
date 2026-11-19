# Windows setup and recovery

Requirements: Git, CPython 3.13 for Windows AMD64 on `PATH`, PowerShell, and an
external writable cache directory. The lock was qualified with CPython 3.13.15.
These commands work from a fresh clone and do not
depend on another checkout or a private DM Hub installation.

```powershell
git clone https://github.com/devdudumuniz/mcp-juridico-brasil.git
Set-Location mcp-juridico-brasil
pwsh -NoProfile -File scripts/windows.ps1 -Stage Setup
pwsh -NoProfile -File scripts/windows.ps1 -Stage Verify
pwsh -NoProfile -File scripts/windows.ps1 -Stage Build
pwsh -NoProfile -File scripts/windows.ps1 -Stage Smoke
```

Each stage defaults to the stable external cache root `C:\dev`. To use another
healthy local disk on another Windows machine, pass the same external
`-CacheRoot` to every stage. Keep source checkouts separate from generated
artifacts and operational data. Setup installs the pinned packages in
`requirements/windows-py313.lock`, including pip, Hatchling, and its editable backend,
then installs this project without dependency resolution or build isolation.
The other stages verify those exact installed versions. Build also disables
isolation so that it uses the locked backend. This lock is Windows-specific;
it does not claim Linux, macOS, ARM, or other Python versions were qualified.
Use `-DryRun` with any stage to inspect its paths without creating directories
or executing the stage.

Setup uses an editable project install in the stable external environment.
When an authorized temporary recovery clone uses that environment, its
`direct_url.json` and imported module path must point to that clone while it is
tested. Before retiring the clone, rerun Setup from the surviving canonical
checkout and verify both paths point there; otherwise the environment would
retain a dangling source reference.

The smoke starts both an in-process MCP client and the actual stdio server,
compares their tool catalogs, and checks the HTTP cache against a mocked
provider. It makes no judicial requests,
changes no real process data, and does not exercise DJe confirmation. To start
the stdio server after configuring private settings, run:

```powershell
pwsh -NoProfile -File scripts/windows.ps1 -Stage Start
```

Do not store private settings in the repository. A code clone and an offline
smoke do not recover operational credentials or prove live-provider acceptance.
No database is created by these instructions. Keep one canonical checkout;
record temporary artifacts and remove them only after checking ownership,
preservation, active consumers, and recovery evidence.
