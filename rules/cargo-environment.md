# Environment: cargo on this machine

- `D:` = HDD (WD40EFPX) formatted 2026-10-31 as a Dev Drive (ReFS, trusted, Defender in performance mode). `C:` = the only SSD (NVMe).
- `~/.cargo/config.toml`: `build.build-dir = "D:/CargoTargets/{workspace-path-hash}"`. Intermediate build artifacts (deps, incremental) live on `D:`, in the project's `target/` only the finished binaries.
- Windows Task Scheduler task `CargoTargetsWeeklyClean`: **every Sunday at 01:00** deletes all subfolders of `D:\CargoTargets` (loose files stay). Added 2026-10-31 at the owner's request (full `C:` drive).
- Effect: the first build after Sunday is a **full build from scratch** (long) - this is normal, not an error. A build running at 01:00 on Sunday may crash (files disappeared during it) - then just repeat it.
