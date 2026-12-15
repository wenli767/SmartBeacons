# SmartBeacons — Bug audit and implementation plan
**Audit date:** 2026-12-15 (America/Chicago)  
**Baseline branch / commit:** `main` / `54fbc3fd6f83540ddbb7932863b1a2f4d2a6e48f` (2026-11-27)  
**Repository:** https://github.com/wenli767/SmartBeacons  
**Live installation revision:** **Unknown.** GitHub draft `v0.5.0-alpha.5` exists and has an archive; this is *not* evidence of a deployed or healthy installation.  
**Latest baseline release CI:** https://github.com/wenli767/SmartBeacons/actions/runs/46084866717 (passed historically; not a test of this audit branch).  
**Scope:** Correct demonstrated bugs only; no feature changes, UI redesign, game data modification, or release publication.

## 1. Evidence, inventory and exclusions

The recursive Git tree returned `truncated=false`; all **38 tracked blobs** were enumerated. **37 are eligible non-license files**, including **13 production C# files**, **3 C# test files**, build and packaging scripts, CI and documents. The GPL license is excluded from behavioral review; two lockfiles were inspected for declared dependencies rather than audited line by line for third-party vulnerabilities. Source files and existing tests were read at the baseline ref via the GitHub connector. This is *static file review*, not exhaustive execution-path testing or a claim of runtime correctness. The container cannot resolve github.com, lacks `dotnet`, `pwsh` and the Windows game: **0 local .NET builds/tests and 0 in-game test workflows executed**.

| Path | Responsibility | Inspection | Dynamic evidence |
|---|---|---|---|
| `.github/workflows/build.yml` | Build or release automation and permissions | Static inspected | Historical CI only |
| `.github/workflows/release.yml` | Build or release automation and permissions | Static inspected | Historical CI only |
| `.gitignore` | Project instructions or metadata | Static inspected | No new live execution |
| `CHANGELOG.md` | Project instructions or metadata | Static inspected | No new live execution |
| `Directory.Build.props` | Build definition, toolchain and dependency selection | Static inspected | No new live execution |
| `LICENSE` | Third-party licensing terms; excluded from behavioral source review | Excluded (legal text) | No new live execution |
| `NuGet.Config` | Build definition, toolchain and dependency selection | Static inspected | No new live execution |
| `README.md` | Project instructions or metadata | Static inspected | No new live execution |
| `SmartBeacons.sln` | Build definition, toolchain and dependency selection | Static inspected | No new live execution |
| `docs/COMPATIBILITY.md` | Requirements, evidence, compatibility or historical plan | Static inspected | No new live execution |
| `docs/DESIGN_SPEC.md` | Requirements, evidence, compatibility or historical plan | Static inspected | No new live execution |
| `docs/IMPLEMENTATION_PLAN.md` | Requirements, evidence, compatibility or historical plan | Static inspected | No new live execution |
| `docs/TECHNICAL_RESEARCH.md` | Requirements, evidence, compatibility or historical plan | Static inspected | No new live execution |
| `docs/TEST_PLAN.md` | Requirements, evidence, compatibility or historical plan | Static inspected | No new live execution |
| `global.json` | Build definition, toolchain and dependency selection | Static inspected | No new live execution |
| `scripts/Build.ps1` | Local build, install, or packaging workflow | Static inspected | No new live execution |
| `scripts/Install.ps1` | Local build, install, or packaging workflow | Static inspected | No new live execution |
| `scripts/Package.ps1` | Local build, install, or packaging workflow | Static inspected | No new live execution |
| `src/SmartBeacons/Config/OptionsMenu.cs` | Nautilus UI and configuration persistence | Static inspected | No new live execution |
| `src/SmartBeacons/Core/Focus.cs` | Pure gameplay policy: focus, fade, settings, layout or frame clock | Static inspected | No new live execution |
| `src/SmartBeacons/Core/HudFrameTime.cs` | Pure gameplay policy: focus, fade, settings, layout or frame clock | Static inspected | No new live execution |
| `src/SmartBeacons/Core/ScreenLayout.cs` | Pure gameplay policy: focus, fade, settings, layout or frame clock | Static inspected | No new live execution |
| `src/SmartBeacons/Core/Settings.cs` | Pure gameplay policy: focus, fade, settings, layout or frame clock | Static inspected | No new live execution |
| `src/SmartBeacons/Core/Visibility.cs` | Pure gameplay policy: focus, fade, settings, layout or frame clock | Static inspected | No new live execution |
| `src/SmartBeacons/Integration/GameInputAdapter.cs` | Unity / Subnautica runtime presentation and lifecycle integration | Static inspected | No new live execution |
| `src/SmartBeacons/Integration/HudBindings.cs` | Unity / Subnautica runtime presentation and lifecycle integration | Static inspected | No new live execution |
| `src/SmartBeacons/Integration/HudController.cs` | Unity / Subnautica runtime presentation and lifecycle integration | Static inspected | No new live execution |
| `src/SmartBeacons/Integration/HudMarker.cs` | Unity / Subnautica runtime presentation and lifecycle integration | Static inspected | No new live execution |
| `src/SmartBeacons/Integration/MarkerBadges.cs` | Unity / Subnautica runtime presentation and lifecycle integration | Static inspected | No new live execution |
| `src/SmartBeacons/Persistence/PriorityStore.cs` | Per-save priority persistence | Static inspected | No new live execution |
| `src/SmartBeacons/Plugin.cs` | Plugin lifecycle, save callbacks and exception fallback | Static inspected | No new live execution |
| `src/SmartBeacons/SmartBeacons.csproj` | Build definition, toolchain and dependency selection | Static inspected | No new live execution |
| `src/SmartBeacons/packages.lock.json` | Locked dependency manifest; versions inspected, vulnerability feed not run | Metadata inspected | No new live execution |
| `tests/SmartBeacons.Tests/FocusAndInputTests.cs` | Core automated regression tests | Static inspected | Existing test source read; rerun required |
| `tests/SmartBeacons.Tests/LayoutAndPersistenceTests.cs` | Core automated regression tests | Static inspected | Existing test source read; rerun required |
| `tests/SmartBeacons.Tests/SmartBeacons.Tests.csproj` | Build definition, toolchain and dependency selection | Static inspected | No new live execution |
| `tests/SmartBeacons.Tests/VisibilityTests.cs` | Core automated regression tests | Static inspected | Existing test source read; rerun required |
| `tests/SmartBeacons.Tests/packages.lock.json` | Locked dependency manifest; versions inspected, vulnerability feed not run | Metadata inspected | No new live execution |

### Architecture / workflow map
- Startup: `Plugin.Awake` → options binding → Nautilus input hooks → `HudBindings.Subscribe` to ManagedUpdate queues.
- HUD pass: restore painted native views before vanilla ping update → discover active HUD → collect valid visible pings → focus / reveal / priority policy → group/label layout → apply fading/transforms/badges → restore on next pass or cleanup.
- User settings: Options → validated `Settings` → on-change clears/re-evaluates HUD; custom binding management originates with Nautilus.
- Save lifecycle: early load resets and reads per-slot `SmartBeacons.priorities.txt`; normal save writes via temporary file and replace; quitting clears slot-specific state.
- Release: PowerShell restore/build/test/package in Windows GitHub Actions; tag workflow uploads ZIP to a **draft** GitHub Release; user installation requires Vortex or in-game install, which GitHub does not perform.

### Traced workflows (static only: 12/12; live-tested: 0/12)
1. Plugin startup and fallback; 2. Mod options/presets; 3. Quick reveal;
4. Look-to-focus and label visibility; 5. Toggle priority; 6. Per-save persistence;
7. Switch/quit/re-enter save; 8. Stock PDA manual visibility;
9. Overlapping icon grouping and expansion; 10. Vehicle/base and camera contexts;
11. HUD disable, invalidation, pooled marker restoration; 12. Build, package, and rerun draft release.
These are source traces, not independent Unity UI observations. Keyboard, controller, Vortex and 1080p/4K behaviors remain unverified.

## 2. Four audit passes

**A — Static:** Traced 13/13 application source files, settings, persistence, model types, interop, error handling, build and release definitions; examined 3/3 test sources. No automated static analyzer was available. Existing tests provide strong coverage of pure core rules, but not Unity callbacks.

**B — Workflows:** Followed each of the twelve flows above through relevant source calls. The game-only branches (menus, camera, live mod conflicts) remain static-only.

**C — Failure/security/edge:** Inspected out-of-order callbacks, replayed hotkey state, marker destruction, invalid point data, interrupted saves, oversized sidecar data, duplicate group members, CI retries and external release side effects. No destructive production test was attempted.

**D — Independent adversarial:** Checked prior alpha changes against current implementation, found a repeatable *release* retry condition missed by ordinary compile/test CI; separately flagged runtime-dependent HUD/input behavior for future falsification instead of claiming defects. Reconciled the inspected files against the original Git tree.

## 3. Confirmed bugs

### SB-REL-001 — Existing draft-release asset blocks an authorized package rerun
- **Severity:** P2. **Classification:** Confirmed — deterministic. **Confidence:** High.
- **Source:** `.github/workflows/release.yml`, existing draft-release branch of `Prepare draft release`.
- **Trigger:** Re-run the `workflow_dispatch` package flow for `v0.5.0-alpha.5`; that draft already contains `SmartBeacons-v0.5.0-alpha.5.zip`.
- **Expected:** Packaging an unchanged tag should be idempotent or safely reject a different artifact without altering it.
- **Actual:** The workflow unconditionally runs `gh release upload "$RELEASE_TAG" "$package"` against an existing same-name asset. GitHub CLI explicitly uses `--clobber` to replace such assets, so the default upload collides.
- **Root cause:** Existing draft branch handles a release object but not pre-existing *assets*.
- **Minimal safe fix:** Read existing draft asset names; if the expected asset exists, download it and require a byte-for-byte match with the newly packaged artifact. If identical, exit successfully without upload. If different or the download fails, fail safely and keep the existing artifact. If absent, upload normally. **Do not use `--clobber`**: official CLI documentation warns that it deletes the old asset before upload and can lose it if the upload fails.
- **Regression cases:** (1) new draft with no asset uploads, (2) existing identical asset is a successful no-op, (3) existing differing asset blocks without deletion, (4) download failure blocks without deletion, (5) published release remains disallowed.
- **Side effects:** Adds one read/list and, only on an existing asset, a read/download; no change to production plugin bits.
- **Verification:** Source branch review, shell syntax validation where supported, GitHub CI, isolated workflow run on a disposable draft release if available; no changes to an actual game install. Documentation: https://cli.github.com/manual/gh_release_upload

## 4. Probable / unverified concerns (not authorized as automatic fixes)
- **SB-HUD-002, unverified:** Multiple render calls before a matching restore might compound scale or alpha changes; requires instrumentation against actual ManagedUpdate scheduling.
- **SB-HUD-003, unverified:** Restoring native Unity alpha/placement when vanilla or another mod simultaneously modifies the same components requires real game inspection.
- **SB-IN-004, unverified:** Keyboard/controller rebind transitions and action polling semantics require hardware and mod-input smoke tests.
- **SB-SAVE-005, unverified:** Save workspace availability and the file-atomicity behavior across actual game version / Vortex installation require in-game verification.
- **SB-PERF-006, unverified:** Label layout and pooled badges under 20, 50 and 100 live pings require profiling. Avoid interpreting missing game tests as evidence of correctness.

## 5. Exact implementation order and checkpoints
1. Freeze the baseline commit and commit this plan on a dedicated audit branch.
2. Change **only** the existing draft-release path in `.github/workflows/release.yml` to detect and compare existing assets.
3. Review final diff against `main`; verify no code, dependency, asset, config or game data changed.
4. Validate executable shell syntax and new/current-asset policies where tools permit. Run the repository's complete GitHub Actions `Build and test` job via branch push and PR. Do not claim local test coverage without `.NET`.
5. **Do not auto-merge or publish a game release** without required release behavior verification and a documented path for in-game validation.

## 6. Release gates and recovery
- Confirm current head and required checks; review changed YAML and shell; require clean builds/packages.
- The workflow retry can be verified against an isolated disposable draft tag, never by destructively replacing existing archive assets.
- Publishing a draft ZIP is **not** installation into Subnautica. Live verification needs original Windows Subnautica, BepInEx 5, Nautilus, and the steps in `docs/TEST_PLAN.md`.
- If a release gate fails: leave this branch/PR unmerged, preserve the existing draft artifact, and revert only the focused workflow change if subsequently merged. Never rewrite existing released tags without a separate approval.

## 7. Actual execution and gaps
- Static source, regression test, scripts, workflow and documentation inspection: **completed at baseline**.
- Local automated execution and Unity-integration testing: **blocked (no dotnet, PowerShell, Windows game, or network clone)**.
- **Implemented:** Fix `SB-REL-001` in `.github/workflows/release.yml` (commit `e5eeb595a5ee59f58c4671cec44f159dbf824cfb`); added mocked regression script and wired a dedicated Linux CI job. Draft PR: https://github.com/wenli767/SmartBeacons/pull/1.
- **Regression:** Six isolated tests of the actual inline release shell passed locally and on GitHub Actions. The mock checks create, first upload, identical no-op, different archive rejection, download failure rejection and published-release rejection.
- **Build CI:** https://github.com/wenli767/SmartBeacons/actions/runs/49476307326 at commit `1cda5c1fdbf7b24c1aa83a4cdc7bc14c4ec652f0`: both `release-policy` and `build` jobs succeeded; compilation had 0 errors / 0 warnings; **47 tests passed, 0 failed or skipped**; release ZIP packaged and CI artifact uploaded.
- **Important distinction:** The new tag/draft-release job was **not** run against the real GitHub release; policy tests use mocked CLI, not live asset mutations. CI passing does not establish actual game behavior.
- Deployment: **blocked until release gates and runtime verification are satisfied**. No production change, user data change or published release was made.
- Agent Relay: no matching registered project as of the checked `PROJECTS.md`; this repository document is the current handoff rather than inventing a new Relay registration.

## 8. Independent review questions and next actions
- Can a disposable draft release prove all five SB-REL-001 outcomes without touching an existing official tag?
- Is the run's packaged ZIP deterministic relative to the original draft, including timestamp and SDK-specific metadata?
- Can an authorized Windows game smoke test confirm focus, reveal, priority, save switching and vanilla restoration under the actual installed mod ecosystem?
- If the answer to either critical release/runtime question is no, leave the PR unmerged and report the precise blocker.

**Current verdict: IMPLEMENTED — NOT DEPLOYED.** The release retry fix and regression tests are committed on the draft PR branch; CI build/test/package is green. **Do not merge/publish** without completing the release-policy approval and real-release verification gates. This repository has no mechanism to install into the user's Windows game remotely.
