# Repository maintenance

Use one canonical checkout for this repository and one writer at a time.
Preserve existing worktrees and contribution branches until their changes have
been reconciled and recovery verified. Creating an auxiliary branch, worktree,
or clone requires specific authorization; do not use one for routine checks.

On the managed Anton-254 host, the canonical checkout is
`D:\dm-hub\apps\dm-contribution\repos\mcp-juridico-brasil`; follow the host's
`D:\dm-hub\.dm\policies\WORKTREE-CACHE.md` and current cache-layout authority.
This host reference is not a dependency of the portable setup script.

On Windows, run `scripts/windows.ps1` for setup, verification, build, and smoke.
Its stable cache root defaults to `C:\dev`; virtual environments, checker
caches, temporary files, and distribution artifacts stay outside the checkout.
The script is self-contained and does not depend on a private control-plane
installation. Keep credentials and operational data out of Git.
Use one stable environment/artifact directory per repository. The default cache
budget is 30 GB and disposable task temporaries have a 24-hour TTL; neither rule
authorizes automatic deletion of uncertain data. Preview the paths without
creating directories or running tools with
`scripts/windows.ps1 -Stage Verify -DryRun`.

Record an owner and purpose for temporary artifacts. Before closing a task,
report the tested revision, results and skips, publication status, recovery
evidence, retained paths, and remaining work. Preserve upstream attribution,
licenses, and branches needed by existing pull requests.
