# Discovery, installation and uninstallation verification

## Optional JDK home paths (2026-12-09)

The listing checks cover the five-column default and the `JDK HOME` column
with `-h`. They exercise flag placement, the `l` alias, direct environment
selectors, and diagnostic rows. Git Bash passed the help, home/env,
`--inventory`, `--types`, and native Windows junction checks. Windows
PowerShell 5.1 passed all 35 offline smoke checks. Syntax checks and
`git diff --check` passed. Native Linux, macOS, Cygwin, standalone MSYS2,
and Bash 3.2 remain unverified for this change.

## Environment JDK matching (2026-12-09)

`bash tests/home-env.sh` and `tests/powershell.ps1` check environment selection
through `home`, `env` and `exec`, with isolated HOME, XDG storage, PATH and
JAVA_HOME. Fixtures cover major precedence, direct aliases, renamed manifests,
legacy and missing metadata, PATH masking, configured selectors and list
order. The Bash harness checks that an environment hit makes no transfers and
preserves the managed inventory. `tests/default-native-windows.sh` checks
physical resolution of native junctions from both aliases. A genuine
selection miss uses a tar fixture in Bash `--ranges` and a ZIP fixture in
PowerShell with an isolated transfer substitute.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests/powershell.ps1 -AutoInstallOnly
```

Git Bash 5.3.20 passed all 56 offline discovery checks, the home/env/exec
harness, the native Windows junction smoke, and the `--inventory`, `--ranges`
and `--types` suites in `tests/install.sh`. The broader `--selection` suite
stopped at a ZIP case because `unzip` was unavailable.

Windows PowerShell 5.1 passed all 35 offline smoke checks, including the
fixture auto-install. The focused `-AutoInstallOnly` check also passed.

Bash syntax, PowerShell parsing and `git diff --check` passed. The Bash
entry point measures 78,664 bytes and the PowerShell entry point 87,412 bytes.
Both use LF line endings. ShellCheck was unavailable. Native Linux, macOS,
Cygwin, standalone MSYS2 and Bash 3.2 were unverified for this change. The
fixtures do not run a real JDK.

## Executable test wrapper repair (2026-11-06)

The first hosted run of the performance changes passed PowerShell, Git Bash
and MSYS2 but failed both Bash versions on Linux/macOS and current Cygwin
when creating the first installation's default link. Removing `ln` from the
ordinary utility wrapper loop also removed its initial `chmod +x`; rewriting
the failure-injection wrapper later did not set that permission. The harness
now explicitly makes the completed `ln` wrapper executable before isolating
PATH. Runtime code and test coverage are unchanged.

The [hosted run](https://github.com/codejive/jvm/actions/runs/42131463064)
completed its passing Windows jobs in 3:27 (PowerShell), 3:22 (Git Bash) and
4:48 (MSYS2), including setup/checkout. Those results precede this permission
repair; Linux, macOS and Cygwin still require a hosted rerun.

Local Git Bash passed `bash tests/install.sh --defaults` (47 seconds), covering
default creation, replacement, interrupted updates and removal rollback with
simulated host layouts. Bash syntax checks and `git diff --check` passed.
ShellCheck is unavailable. No local Unix/Cygwin runs, commit, push or hosted
rerun were performed for the repair.

## CI harness performance (2026-11-06)

The PowerShell smoke harness now launches its ordinary script and CMD checks
with `Diagnostics.Process`, drains stdout and stderr concurrently, and waits
on the process directly. It preserves the PowerShell working directory,
argument quoting, fresh-process isolation, stream assertions and exit-code
checks. The three CMD paste checks retain file-backed `Start-Process` input.
The suite reports elapsed time and the number of processes launched by the
new helper. On the same local Windows machine, all 30 smoke groups passed in
297.37 seconds before the change and 145.52 seconds afterwards (about 51%
less elapsed time). These are local measurements, not hosted CI results.

Discovery and installation link ordinary utilities into their isolated PATH
instead of launching an extra Bash wrapper for every utility call. On MSYS,
shortcut links avoid elevation and preserve the executable's DLL location.
Installation retains scripts for failure injection and for utilities moved
or replaced during capability tests; renaming MSYS shortcut links can lose
their link identity. All 56 discovery groups passed locally in 52.97 seconds
with the original wrappers and about 35 seconds with links. Runs overlapped
other verification work, so these timings are indicative rather than a
controlled benchmark.

`tests/ci.sh` reports per-suite and total timings. Windows runs three installation
partitions concurrently, each with independent temporary HOME/XDG roots,
fixtures, logs and cleanup. A fourth worker runs discovery, home/env and the
Bash installer suite in sequence while those partitions run. The harness waits
for every partition and propagates any failure. Unix retains the full serial
installation suite. The partition commands are also usable individually with
the interpreter being tested:

```sh
bash tests/install.sh --contracts
bash tests/install.sh --selection
bash tests/install.sh --archives
```

Contracts cover metadata, ranges, manifests, inventory and uninstall selectors;
selection covers defaults, flags, execution and configuration; archives cover
the remaining installation, extraction and concurrent-publication checks.
`bash tests/install.sh` and `bash tests/run.sh` retain their full serial behavior.
Runtime scripts and product requirements are unchanged.

The complete local Git Bash CI harness passed in 192.56 seconds (about 3:13),
including all 56 discovery groups, the original 35 installation groups split
12/9/14 across the partitions, home/env checks, all 19 Bash installer groups,
native junction smoke and all 14 PowerShell installer groups. Comparing the
installation group descriptions with the preceding hosted run found no missing
or additional groups. Overlapping the other suites reduced the local harness
from the first optimized schedule's 331.10 seconds (5:31). The PowerShell
process helper also captured simultaneous 128 KiB stdout/stderr output and exit
37 without blocking. Bash syntax, PowerShell parsing, LF endings and
`git diff --check` passed. ShellCheck is unavailable. Linux, macOS, Bash 3.2,
MSYS2 and Cygwin validation and same-runner hosted performance measurements
remain pending; no commit, push or workflow dispatch was performed.

## Patch release preparation: 0.2.1 (2026-11-05)

The runtime version constants, PowerShell HTTP User-Agent, version-output
assertion, pinned README examples and `web/latest.txt` now agree on 0.2.1.
Release notes are prepared in [RELEASE_NOTES.md](../RELEASE_NOTES.md).

Local verification passed reproducible exact-byte packaging and checksum checks
(`python tests/release-tooling.py`), all 30 Windows PowerShell 5.1 smoke groups,
all 14 PowerShell installer groups and all 19 Git Bash installer groups. The
installer tests use isolated offline fixtures; Git Bash host cases are simulated.
All three entry points reported `jvm 0.2.1`. Bash syntax checks for `jvm` and
`web/install.sh`, LF-ending checks and `git diff --check` passed. The 0.2.1
archive and its checksum were also built locally.

ShellCheck is unavailable. No additional Linux, macOS, Cygwin, MSYS2 or Bash 3.2
runs were performed, and no hosted workflows were dispatched for this change.
No commit, tag, push, release publication or deployment was performed.

## CMD environment output (2026-11-05)

`jvm.cmd` supplies the leading `--cmd` signal. CMD `env`/`e` now prints a
copy-and-paste comment and `set "PATH=...;%PATH%"` rather than embedding the
inherited PATH or suggesting FOR /F evaluation. The comment escapes its
ampersand so it can also be pasted safely.

Focused offline regressions passed under Windows PowerShell 5.1. They feed
separate output lines, including the comment, into native CMD and verify PATH
expansion, JAVA_HOME, GraalVM, PATH deduplication and `-f`. They also check the
signal's leading-only position and unchanged PowerShell usage comments from
spaced and apostrophe-containing invocation paths. All fixtures use temporary
HOME/XDG roots and child processes; no real JDK is executed.

Bash syntax, PowerShell parsing and `git diff --check` passed. The full 30-group
PowerShell suite passed for the preceding CMD implementation; this output-only
revision reran the focused environment cases. ShellCheck is unavailable. No
additional Unix/Cygwin/MSYS2 or Bash 3.2 validation was performed. Distributed
sizes: `jvm` 70,088 bytes, `jvm.ps1` 80,521 bytes and `jvm.cmd` 1,271 bytes,
all retaining LF endings.

## Installed-JDK reminder (2026-11-05)

Both installers now suggest listing the installed JDKs when the managed
inventory contains a usable installation. Regression assertions cover
`jvm list` for user installation, `./jvm list` for local Bash installation
and `.\jvm list` for local PowerShell installation, while retaining install
advice for empty inventories. The checks use the existing isolated offline
fixtures and never execute JDK launchers.

Verification passed all 19 offline Git Bash installer groups (simulated hosts),
all 14 native Windows PowerShell 5.1 installer groups, Bash syntax checks and
`git diff --check`. No native Unix/Cygwin/MSYS2 or Bash 3.2 runs were performed;
ShellCheck remains unavailable. The installers retain LF endings and measure
19,133 bytes (`web/install.sh`) and 16,660 bytes (`web/install.ps1`).

## Local tool installation (2026-11-05)

Both installers first offer local project copying or the existing user install.
Local mode copies all three exact-byte scripts, skips environment setup even
when requested by flags, and gives shell-appropriate relative JDK installation
advice. Offline regressions exercise the question with fixture input, explicit
local installation/reinstallation, conflicting mode options, spaced working
directories, preservation after download failure, and absence of user/profile,
registry and JDK-storage changes.

Installed Git Bash passed all 19 offline installer groups with simulated host
detection. Windows PowerShell 5.1 passed all 14 installer groups using temporary HOME/XDG
roots and a disposable registry key. Bash and installer syntax checks,
PowerShell parsing and `git diff --check` passed. ShellCheck is unavailable.
The prompt tests simulate input; no live interactive terminal session, native
Unix/Cygwin/MSYS2 or Bash 3.2 validation was performed for this change.
Installer sizes: 19,044 bytes (`web/install.sh`) and 16,559 bytes
(`web/install.ps1`), both LF.

## Installer setup wording (2026-11-05)

Both installers list environment targets once, explain each optional setup in
terms of future-terminal behavior, and accept Enter at `[Y/n]`. After setup,
they check managed JDK launcher layouts without executing downloaded scripts
or Java, and suggest `jvm install` only when no usable installation is found.
The new-terminal reminder appears only after environment changes.

Verification: `bash tests/tool-installer.sh` passed 18 offline groups using
installed Git Bash with simulated host detection; `powershell.exe -NoProfile
-ExecutionPolicy Bypass -File tests/tool-installer.ps1` passed 12 groups with
isolated HOME/XDG roots and a disposable registry key. Input parsing covers
Enter, yes, no and invalid answers, plus explicit/unattended consent. Inventory
checks cover absent storage, reserved references, incomplete launchers and
manifest-free installations. Real symlink exclusion remains for hosted Unix
because local Git Bash copied the symlink fixture. No live interactive prompt
session or native Linux/macOS/Cygwin/MSYS2/Bash 3.2 run was performed.
Bash syntax checks and `git diff --check` passed. ShellCheck is unavailable.
Installer sizes: 16,551 bytes (`web/install.sh`), 13,873 bytes (`web/install.ps1`),
both with LF endings.

## Direct web publication (2026-11-05)

Pages now uploads web directly. The release-download/extraction staging step
was removed; no overlay checks were added. Installer scripts are unversioned
site files, while jvm tool payloads retain versioned releases. The site publishes
web/latest.txt as-is. The release archive still includes its own latest.txt
metadata alongside the tool scripts.

Local review parsed the Pages and release workflow YAML, confirmed the artifact
upload points to the existing web directory, and passed `git diff --check`.
No hosted workflow or deployment was triggered. The earlier overlay results
below describe the former implementation.

## Pages release overlay (2026-11-05)

Pages no longer invokes the test matrix or a public-release preflight. It copies
all current web files, downloads the latest release tarball and extracts it over
the staged site. The preflight helper, packaging `--site` mode and their tests
were removed. Release packaging checks remain in the normal test/release jobs.

Local verification passed YAML parsing, staging-step Bash syntax, release
packaging checks and `git diff --check`. A temporary offline smoke check ran the
workflow's staging commands under installed Git Bash with a fake gh downloader:
release latest.txt replaced a deliberately different web pointer, all three
scripts matched the release bytes, and web installers, index.html, .nojekyll and
a nested extra web file survived. No workflow, deployment or live release
download was triggered. Actionlint was unavailable locally; hosted execution
remains unverified for this change. Historical preflight results below describe
the former workflow.

## Malformed tar fixtures removed (2026-11-05)

Removed the 21 malformed `.tar.gz` fixtures, their generator definitions and
the tests consuming them, including malformed-archive extraction tests in both
tool-installer suites. Valid tar fixtures and their tests remain, as do ZIP
rejection tests and checksum/transfer checks. This changes test coverage only;
runtime archive handling is unchanged. Earlier coverage reports below are
historical and include checks that have now been removed.

Local verification passed 17 Bash tool-installer groups, 10 native Windows
PowerShell groups, release packaging/preflight and Bash syntax checks. A
temporary generator run reproduced exactly the six remaining valid tar
fixture names. All 35 JDK installation groups also passed under Git Bash
with simulated host layouts. `git diff --check` passed.

## Release archive pointer (2026-11-05)

The release archive now contains `latest.txt` alongside the three scripts,
with exact bytes from `web/latest.txt`, matching the standalone release asset.
Packaging checks verify all four entries, byte preservation, SHA-256 and
reproducibility. Pages preflight also checks the archived pointer. Installer
fixtures use this four-file layout; installers still copy only the required
scripts. Packaging/preflight, all 18 Bash installer groups (under Git Bash
with simulated host detection), and all 11 native PowerShell installer groups
passed locally. No runtime installer changes or README changes were needed.

## Direct-copy installers (2026-11-05)

The user replaced tool ownership, locks and transaction recovery with direct
copying. Installers use a temporary download/extraction directory and overwrite
the required scripts in HOME/.local/bin. No installer state, per-file hash
inventory, history, permanent environment backups or logs are written. Shell
profile rollback uses temporary work files; registry rollback uses in-memory
snapshots. Download handling now uses standard curl/wget/.NET facilities rather
than custom redirect parsing. Tests for removed features were deleted.

Verification passed 18 offline Bash installer groups under installed Git Bash
(with simulated Unix/Windows host detection), 11 native Windows PowerShell 5.1
groups using a disposable registry key, packaging/preflight tests, Bash syntax
and `git diff --check`. A temporary native Git Bash smoke check passed exact
three-file copying, profile sourcing and native HOME/XDG inputs. No real JDKs,
normal user profiles or normal environment registry values were changed.
ShellCheck is unavailable locally. Native Linux/macOS, Cygwin/MSYS2, Bash 3.2
and optional alternative-shell checks remain for hosted CI. Distributed sizes:
14,713 bytes for `web/install.sh`, 11,764 bytes for `web/install.ps1`, both LF.
Earlier entries below describe historical implementations and test results.

## Trusted tool archives and Windows payloads (2026-11-05)

Both installers verify SHA-256 and then extract the project-produced archive
with tar. Installer entry-name/type/count and empty-payload checks, and their
rejection tests, were removed. Packaging and Pages preflight still check the
project-produced release layout upstream.

Linux/macOS publish only `jvm`; Windows publishes all three scripts from either
installer. Bash retains shell-profile setup on Windows. Its publication and
recovery loops now cover each installed file. The offline Bash suite exercises
three-file install/reinstall/update and rollback under simulated Git Bash,
MSYS2 and Cygwin host detection. A temporary native Git Bash smoke check passed
all three exact-byte payloads, profile sourcing and native HOME/XDG inputs.
All 25 Bash installer groups and 15 PowerShell installer groups passed, as did
packaging/preflight, Bash syntax and `git diff --check`. ShellCheck is unavailable; native Linux/macOS,
Cygwin/MSYS2 and Bash 3.2 checks remain for hosted CI. Installer sizes are
22,536 bytes (`web/install.sh`) and 21,463 bytes (`web/install.ps1`), with LF
line endings. Earlier entries below describe previous implementations.

## Bash installer independence (2026-11-05)

The Bash installer now uses shell-profile setup on Windows and installs only
`jvm`. The embedded PowerShell source, generator and delegation checks were
removed. The existing checksum-capability tests now strip only the Bash entry
point when loading helpers. Historical delegation results below describe the
previous implementation.

A temporary offline native Git Bash smoke check passed installation, profile
sourcing, native JAVA_HOME/POSIX PATH values and native HOME/XDG input paths.
The existing Bash installer suite passed all 24 groups under Git Bash with a
simulated Unix host. The PowerShell installer suite passed all 15 remaining
groups against its disposable registry key. Packaging/preflight checks, Bash syntax and
`git diff --check` passed. No checks for the removed delegation feature were
added. ShellCheck is unavailable locally; Linux/macOS, Cygwin/MSYS2 and Bash 3.2
validation remain for hosted CI. `web/install.sh` is now 22,378 bytes, down from
46,301 bytes; `web/install.ps1` remains 22,335 bytes.

## Single-archive tool releases (2026-11-05)

Both installers now fetch one `jvm.tar.gz` and one digest-only checksum file.
The existing offline installer commands below cover the new download contract,
exact payload bytes, corrupt checksums/archives, and verified archives with
missing/duplicate/extra entries, traversal, absolute names, symbolic/hard links,
directories and empty payloads. Rejection preserves installed files and the
ownership record. `tests/generate-archives.py` regenerates the tiny checked-in
inert fixtures; it is not needed to run the offline installer suites.
`bash tests/update-release-version.sh` exercises the pre-tag updater in a
temporary checkout copy, including invalid input, a missing release field,
preservation of unrelated version text and repeated updates.
`python tests/release-tooling.py` checks reproducible packaging, the release
pointer, exact archive contents and the archive checksum.

Local verification passed 24 Bash installer groups under Git Bash (simulated
Unix host) and 16 native Windows PowerShell 5.1 groups, including real Windows
tar extraction, CMD bootstrap and Git Bash delegation. Packaging/preflight tests,
Bash syntax and `git diff --check` passed. No real JDK, user profile, or normal
user environment registry values were changed. Native Linux/macOS, Bash 3.2,
Cygwin/MSYS2 and the optional native-shell checks await hosted CI for this change;
ShellCheck was unavailable locally. Distributed installers measure 46,301 bytes
(`web/install.sh`, including embedded PowerShell) and 22,335 bytes
(`web/install.ps1`), with LF line endings. Runtime scripts are unchanged.

## Native C-shell repair (2026-11-04)

The [follow-up run](https://github.com/codejive/jvm/actions/runs/41812403128)
passed every platform job, including Cygwin, and passed ShellCheck. The native
shell test then attempted to execute backticked fixture path text (`data`)
before BSD csh crashed. Native C-shell paths now use single-quoted literals;
list comparisons and the test's `source` arguments use `:q` protection. The
harness includes a command-execution sentinel and reports sourcing/startup
results for Zsh, Fish, BSD csh and tcsh before failing the hosted job, so one
failure cannot hide later shells.

Hosted checks can select one shell with
`bash tests/tool-installer.sh --native-shells csh` (or `zsh`, `fish`, `tcsh`);
omitting the last argument still checks all four. Actual native validation for
this correction belongs to hosted CI; no local shells/platforms were added.
The [C-shell manual](https://man.openbsd.org/csh.1) documents single-quote
literals and `:q` preventing subsequent substitutions.

Hosted follow-up isolated an upstream BSD csh initialization issue: `csh.c`
sets `home` from unquoted HOME before option processing, and `set.c` applies
glob/command substitution. BSD csh tests therefore use a separate safe
bootstrap HOME, while sourcing and starting up with the exact generated
profiles containing the original metacharacter-rich tool/data paths. The
execution sentinel, exact JAVA_HOME checks and repeated sourcing remain.
Zsh/Fish/tcsh retain the original hostile HOME. This compatibility boundary is
documented in SPEC/README; native-shell reruns verify the remaining behavior.

The next hosted result exposed a separate BSD csh `foreach` behavior: its
internal loop-variable assignment applies `set()` expansion after stripping
quote protection. Setup now checks PATH entries by indexed `:q` expansion
inside a `while` loop, avoiding that implicit reassignment. Multiline `if`
blocks keep literal path assignments separate from expression reexecution.

## Installer CI repair (2026-11-04)

The [installer branch run](https://github.com/codejive/jvm/actions/runs/41808043776)
passed packaging, native PowerShell, Git Bash, MSYS2, and Linux/macOS with both
Bash 3.2 and current Bash. Cygwin passed the existing manager suites, all 23
installer groups and native junction smoke, then failed to locate PowerShell
for delegation. The shell job stopped at ShellCheck SC1007 warnings before
running its native startup tests.

The bootstrap now uses explicit empty-string assignments and locates native
PowerShell under the system directory when it is absent from PATH. The CI
wrapper includes the PowerShell directory for the suite's nested native calls.
The delegation regression also removes PowerShell from its Bash PATH and
requires successful fallback. Local Windows PowerShell/Git Bash checks passed
(15 groups), as did the 23 Bash installer groups, packaging, syntax and
`git diff --check`. Native Cygwin rerun and the previously blocked ShellCheck/
Zsh/Fish/csh/tcsh job still require hosted CI; no local alternative platforms
or shells were installed or run for this repair.

## Tool installer verification (2026-11-04)

The new tests are distinct from `tests/install.sh`, which installs synthetic
JDKs. Installer tests download only local fixtures through fake transfers and
use temporary HOME/XDG roots, destinations and profiles. Native registry tests
replace `Open-EnvironmentKey` with a disposable key beneath
`HKCU\Software\Codejive\InstallerTests\<GUID>` and delete only that key.
They never change the contributor's real user environment, profile or JDKs.
Mocks are supplied by the harness in memory or in private script copies;
shipped installers have no alternate URL/registry backend or evaluation hook.

```sh
bash -n ./jvm
bash -n web/install.sh
bash tests/tool-installer.sh
python tests/release-tooling.py
```

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests/tool-installer.ps1
```

`tests/ci.sh` includes installer syntax and offline tests. Hosted Windows jobs
run the Bash installer suite through the actual current Git Bash/MSYS2/Cygwin
interpreter. The hosted Linux shell job installs Zsh/Fish/csh/tcsh and runs:

```sh
shellcheck -S warning web/install.sh
bash tests/tool-installer.sh --native-shells
```

Do not run this shell/platform tooling locally without the express confirmation
required by AGENTS.md. The native-shell option starts actual fresh shells and
checks both explicit sourcing (twice) and normal startup files. Ordinary tests
simulate Unix host detection on Windows; that is not native Unix verification.
Git Bash's `ln -s` can make a copy, so its symlink-profile assertion is explicitly
skipped when no real link exists. Hosted Unix exercises the actual link case.

Checks cover latest/pinned releases, exact-byte payloads, curl/wget paths,
available checksum alternatives, HTTPS redirect/downgrade policy for wget,
malformed/missing/checksum-failing downloads, usage without side effects,
matching reinstall, updates, modified/unowned conflicts, lock contention,
publication error/interruption rollback, interrupted-run recovery and retention
of unknown journal material. Setup checks cover separate consent, literal
metacharacter/spaced paths, native non-ASCII Windows homes, XDG fallback,
relative HOME rejection, Bash login precedence, ZDOTDIR/Fish roots, profile
backups/rollback, all shell formats, registry raw values/types, missing PATH,
failed setup rollback, CMD bootstrap quoting and Windows Bash delegation.

Local results: 23 Bash installer groups passed under installed Git Bash 5.3.15
(Unix host simulated); 15 installer groups passed under Windows PowerShell 5.1
including native Git Bash delegation and CMD. Exact-byte packaging, checksum
generation, embedded-source equality and public-file staging checks passed.
All workflow YAML parsed, Bash/PowerShell syntax checks and `git diff --check`
passed. Existing regressions passed: 56 Bash discovery groups, 35 installation
groups, home/env suite and 29 PowerShell smoke groups. The runtime manager
scripts are unchanged. ShellCheck is unavailable locally.
Measured sizes after the C-shell repair: `web/install.sh` 44,068 bytes (including the
generated Windows source), `web/install.ps1` 21,023 bytes; unchanged `jvm` 68,978 bytes,
`jvm.ps1` 78,630 bytes and `jvm.cmd` 116 bytes. New installer sources use LF.

At initial delivery, hosted Linux/macOS Bash 3.2/current, real Zsh/Fish/csh/tcsh
startup and MSYS2/Cygwin delegation were unverified; see the CI repair results
above for subsequent hosted evidence. No alternative shells, WSL or
containers were installed/run, and no hosted jobs, releases, deployment or
GitHub/Cloudflare settings were changed. An early CMD fixture mistakenly let
the built-in `irm` alias make a failed public installer request; the corrected
fixture removes that alias with `-Force` and fails closed before execution if
mock setup fails. Final installer tests are offline; no live JDK installation
or bootstrap installation against a published release was performed.

Release/Pages files are locally reviewed and YAML-parsed, not verified hosted
runs. `tools/pages-preflight.py` intentionally needs the public release and is
not part of offline tests. Follow [RELEASING.md](../RELEASING.md) for the first
release sequence and public download/metadata-route smoke checks afterwards.

## Earlier manager verification

CI wrapper lookup repair (2026-11-03): capture real `tar` and `sha256sum`
paths before isolating PATH, avoiding cached wrapper targets in Bash 3.2.
Syntax checks for `jvm` and `tests/install.sh`, all 35 offline installation
checks under installed Git Bash, and `git diff --check` passed. ShellCheck
was unavailable. Linux/macOS Bash 3.2 verification remains pending; no CI
runs, alternative shells or additional platform tests were started.

Install major-default verification (2026-11-03): `install -v` selects the
resolved JDK's major default in both entry points; `-d -v` selects the major
then global default, retaining a successful major update if the global update
fails. The Bash flags group covers new installs, offline exact IDs and ranges,
configured selectors, legacy Java versions, duplicate/unsupported flags before
side effects, unknown majors, failed/interrupted major replacement and partial
success. The PowerShell suite covers per-major replacement, both flag orders,
plain stderr, usage errors and failures at either reference update.

Bash syntax validation, focused `--flags`, `--defaults`, `--ranges` and
`--help-only` checks passed under installed Git Bash 5.3.15. All 29 isolated
Windows PowerShell 5.1.26100.9711 smoke checks passed. An initial run exposed
a CRLF-versus-LF assertion mismatch in the new multiline confirmation check;
normalizing the assertion's line endings fixed it. PowerShell syntax parsing
and `git diff --check` passed. Distributed sizes: `jvm` 69,032 bytes,
`jvm.ps1` 78,684 bytes, `jvm.cmd` 116 bytes; both entry points retain LF endings.
ShellCheck was unavailable. No live downloads, real-JDK execution, additional
platforms, alternative shells or Bash 3.2 checks were run. PowerShell
network/archive paths retain their existing verification gaps.

Default grammar verification (2026-11-03): `default [<major>]` queries a
reference offline; `default set [<major>] <selector>` selects a JDK, with the
same forms for `d`. One argument after `set` is a selector; two are a scope
major and selector. The default and configuration groups cover numeric
selectors, explicit scopes, full IDs, distro-major selectors, ranges,
automatic installation, ambiguity, major mismatch and configuration independence.
Usage checks cover missing/empty/excess arguments and invalid scopes before
storage creation and with existing defaults, checking preservation of inventory
and references. Existing replacement, interruption and concurrency checks remain.

Bash syntax checks for both the entry point and all Bash tests, PowerShell
syntax checks, `bash tests/run.sh --help-only`, the discovery phase of
`bash tests/run.sh` (56 checks), standalone `bash tests/install.sh` (34 groups),
`bash tests/install.sh --defaults`, `bash tests/home-env.sh`, and
`powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests/powershell.ps1`
(28 checks) passed using installed Windows Bash 5.3.15 and Windows PowerShell
5.1.26100.9711. The combined Bash run was interrupted by an edit to its running
test file; the stable standalone installation retry passed. A shared home/env
flag assertion was corrected for the command-specific default parser before
that suite passed. Additional isolated PowerShell checks verified that scopes
ending in a newline exit 2 without creating storage. `git diff --check` passed;
no stale default grammar references remain. Distributed sizes: `jvm` 68,477
bytes, `jvm.ps1` 78,178 bytes, `jvm.cmd` 116 bytes; both entry points retain LF
endings. ShellCheck was unavailable. No live downloads, real-JDK or native
Windows Bash junction smoke, alternative shells, Bash 3.2, PowerShell 7, or
additional native platforms were run. This run did not exercise the PowerShell
network or archive paths.

Underscore placeholder verification (2026-11-03): exec/x now use `_` for
configuration/default/fallback selection in both entry points. Help, examples,
optional real-JDK smoke calls and native Windows smoke calls agree. The thin
`jvm.cmd` uses `-File`; no argument encoding is needed. Bash syntax checks for
`jvm` and all Bash tests, PowerShell syntax checks, focused Bash `--execution`,
`--config` (five groups), and `--help-only` checks, and all 27 Windows PowerShell
5.1 smoke checks passed. New launcher tests verify `_` with both aliases and
optional separator forms, spaced launcher paths, empty/spaced arguments, literal
expressions and child separators, and child/usage exit codes. `git diff --check`
passed. Distributed sizes: `jvm` 67,937 bytes; `jvm.ps1` 77,120 bytes; `jvm.cmd`
116 bytes. ShellCheck was unavailable. No live downloads, additional platforms,
alternative shells, or full Bash suite rerun were performed for this follow-up.

Initial exec syntax verification (2026-11-03): both entry points require
`exec <selector> [--] <command> [args...]` (also `x`), with an explicit placeholder for
configuration/default/fallback selection. Obsolete exec separator branches and
dedicated tests were removed. Bash syntax checks for `jvm` and all Bash test
scripts, PowerShell syntax checks, the discovery phase of `tests/run.sh`
(56 checks), `tests/install.sh` (34 groups), focused `--execution` and `--config`
checks, `tests/home-env.sh`, and the Windows PowerShell 5.1 smoke suite (26 checks)
passed using installed Windows Bash 5.3.15 and PowerShell 5.1.26100.9711.
An initial broad installation run encountered a permission-denied rename in
private temporary storage; a complete standalone retry passed. `git diff --check`
passed. Distributed sizes: `jvm` 67,937 bytes, `jvm.ps1` 77,156 bytes, `jvm.cmd`
116 bytes; both entry points retain LF endings. ShellCheck was unavailable.
No live downloads, real-JDK smoke, native junction smoke, alternative shells,
Bash 3.2, PowerShell 7, or additional native platforms were run for this change.

Windows Bash baseline (2026-11-03): Windows uses current Git Bash, MSYS2 and
Cygwin only. The Cygwin Bash 3.2 job, source patch, build dependencies and
temporary interpreter staging have been removed. The local build helper and
CI entry point reject Windows Bash 3.2 requests before building or running tests.
Linux and macOS retain Bash 3.2 coverage. Older verification notes below describe
historical runs, including the Windows Bash 3.2 coverage that has been retired.

CI fixture repairs (2026-11-03): the installation harness resolves its temporary
root to a physical path so hand-created references and exact home/exec
expectations match managed links when temporary paths have aliases (for example
macOS `/var`). The competing-installation fixture
publishes with a directory rename instead of copying relative symlinks, which
can fail on MSYS2. Cygwin CI and the native junction smoke locate System32 with
`cygpath -u -S` instead of relying on the case of a Windows environment name or
an inherited `cmd.exe` PATH entry. The offline tests still hide real utilities.
Focused inventory, flags/aliases and
execution checks passed under installed Git Bash with an aliased temporary root.
Bash syntax checks, workflow lint and `git diff --check` passed. These local
checks do not establish native macOS or Cygwin compatibility.
The newline-path home/env fixture checks the resolved physical path: it rejects
literal CR/LF, or verifies exact single-line output and evaluated environment
statements when a Windows runtime remaps those filename characters.

CI repair verification (2026-11-03): updated stale help assertions and restored
diagnostics/cleanup when the harness deliberately removes utilities from PATH.
Syntax checks for `jvm` and all Bash test scripts, the complete offline suite
(56 discovery checks, 34 installation groups and home/env), and `git diff --check`
passed under installed Git Bash. The Cygwin source patch passed a dry run against
Bash 3.2.57. The serial build and modern Cygwin compatibility adjustments still
need hosted CI verification; no alternative shell was built locally.

Environment usage comments (2026-11-02): Bash and PowerShell now preserve the
invoked command alias and argument order without adding configured or fallback
selectors. The isolated home/env suite and native Windows PowerShell 5.1 and
PowerShell 7 smoke suites passed, including configured ranges, explicit selectors,
aliases, flag ordering and copied usage commands. The focused installation
flags/aliases suite, Bash syntax checks and `git diff --check` also passed.
Other native platforms and Bash 3.2 were not rerun.

Range install reuse (2026-11-02): `bash tests/install.sh --ranges` covers
offline reuse for explicit and configured ranges, aliases, per-major preferences,
C-order fallback, distro filtering, `-d`, local resolution failures and remote
installation only on a genuine miss. The focused range and configuration checks and the native
Windows PowerShell 5.1 isolated smoke suite passed. The PowerShell harness now
runs from its temporary project directory so checkout configuration is ignored.
Bash syntax checks and `git diff --check` passed. Distributed script sizes:
`jvm` 67,383 bytes; `jvm.ps1` 75,231 bytes. Other platforms and Bash 3.2 were
not rerun for this change.

Run from the repository root in Bash (3.2 or later on Unix; current Bash on Windows):

```bash
bash -n ./jvm
bash -n tests/run.sh
bash -n tests/live-smoke.sh
bash -n tests/jdk-smoke.sh
bash -n tests/install.sh
bash -n tests/home-env.sh
bash -n tests/default-native-windows.sh
bash tests/run.sh
# Discovery/listing/cache checks without installation suites:
bash tests/run.sh --discovery
# Focused EA installation, offline selection and default lifecycle:
bash tests/install.sh --ea
# Focused available -t EA/TYPE and unchanged-listing checks:
bash tests/install.sh --types
# Installation-only checks:
bash tests/install.sh
# Focused directory visibility and exact-ID selection/removal checks:
bash tests/install.sh --inventory
# Focused manifest preservation/forward-compatibility checks:
bash tests/install.sh --manifest
# Focused list/install/uninstall selector checks:
bash tests/install.sh --selectors
# Focused range filtering, disambiguation and install-on-demand checks:
bash tests/install.sh --ranges
# Focused interruption/publication-race checks:
bash tests/install.sh --publication
# Focused flags and aliases checks:
bash tests/install.sh --flags
# Focused configuration parsing, defaults and precedence:
bash tests/install.sh --config
# Focused command execution checks:
bash tests/install.sh --execution
# Focused offline home/env checks:
bash tests/home-env.sh
# Focused offline list/uninstall checks:
bash tests/install.sh --uninstall
```

## Native Windows PowerShell implementation

Run the isolated PowerShell 5.1 smoke suite from the repository root:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\powershell.ps1
# Run the same checks against an installed PowerShell 7 executable:
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\powershell.ps1 -PowerShellExecutable 'C:\Program Files\PowerShell\7\pwsh.exe'
```

The suite creates synthetic launchers, manifests, XDG roots, and Windows
junctions only under a uniquely named temporary directory. It does not access
the contributor's JDK inventory, default links, configuration, or profile.
The hosted CI workflow runs it in the `Windows / PowerShell 5.1` job.
Like the Bash harness, it prints `ok <number> - <description>` after each
successful group of checks, followed by a `PASS:` summary with the total count
and target executable. A failed assertion stops the suite with its diagnostic;
the final summary is printed only when all groups pass.
The suite requires Windows PowerShell 5.1 and Windows junction support.
On 2026-11-02, it passed under Windows PowerShell 5.1.26100.9711, covering
offline list/home/env, automatic and per-major defaults, junction
creation/replacement/removal, selected-JDK execution, argument preservation,
and uninstall.
Outstanding offline coverage includes index fetching, conditional requests
and 304 responses, HTTP failures, ZIP and `tar.gz` installation, checksum
mismatches, and archive traversal and link rejection. A loopback HTTP fixture
could exercise these paths. Native verification gaps include interrupted
junction replacement on Cygwin and MSYS2, default replacement on macOS, and
real-JDK execution beyond the recorded Git Bash run.

The home/env and PowerShell suites also check the `Use:` comment's invocation
path and run its suggested command from a relative path containing spaces and an
apostrophe. These checks use only isolated synthetic JDKs.

The stream regression checks invoke the script from a PowerShell prompt using
`>`, `2>` and assignment capture. They cover primary results, empty default
queries, install/default/uninstall confirmations, usage errors, ambiguity
tables, and child stdout/stderr with a nonzero exit code. Assertions also reject
output that bypasses PowerShell redirection through the process console.

Verification on 2026-11-02: the expanded isolated suite passed under Windows
PowerShell 5.1.26100.9711. `bash -n ./jvm` and `git diff --check` passed.
`jvm.ps1` measures 73,362 bytes with LF line endings. Network/archive paths
and other platforms were not validated by this change. Child output is forwarded
as text lines. The later plain-stderr change below supersedes normal error-record
formatting for informational and child stderr output.

Plain stderr (2026-11-02): informational messages now use native-style stderr
records, preserving stream 2 redirection while displaying only message text.
Expected usage and operational failures also display plain messages; only
unexpected program errors retain detailed PowerShell error formatting. The install tests
assert exact confirmation text for exact IDs and range reuse, so source
locations and error headers fail the checks.
The isolated suite passed against both Windows PowerShell 5.1 and PowerShell 7,
including plain usage and I/O failures and retained diagnostics for an injected
program error. Syntax parsing and `git diff --check` passed. The distributed
`jvm.ps1` is 76,384 bytes. Network/archive paths were not exercised.

The offline suite creates temporary working directories, HOME and XDG roots,
including paths with spaces. It never reads the contributor's `.jvmrc` or user
configuration. Its isolated PATH supplies ordinary utility wrappers and fake host,
curl and wget commands. It makes no network calls, downloads no JDKs, and never
reads or writes normal JDK inventories, defaults, or shell profiles. It requires
the ordinary tools used by `jvm`, plus `chmod` to prepare executable fakes.
`tests/run.sh` runs discovery checks, the installation suite, then home/env
checks, stopping if a suite fails.
Temporary files are cleaned on completion or interruption. Runtime code is only
`jvm`; no fixtures or tests need distribution.

## GitHub Actions portability checks

[`.github/workflows/test.yml`](../.github/workflows/test.yml) runs on pushes,
pull requests and manual dispatch. Each matrix entry checks the actual Bash
version, syntax-checks `jvm` and every test script, and runs the full offline
suite. Windows entries also run the native junction smoke.

| Runner | Environment | Interpreters |
| --- | --- | --- |
| `ubuntu-24.04` | Linux/glibc | Private GNU Bash 3.2.57 build; system Bash |
| `macos-15` | Native macOS | `/bin/bash` 3.2; Homebrew Bash |
| `windows-2025` | Git Bash | Bundled current Bash |
| `windows-2025` | MSYS2 | Current MSYS Bash |
| `windows-2025` | Cygwin | Current Cygwin Bash |

The Bash 3.2 entries fail if the interpreter is not actually version 3.2.
`tests/ci.sh` also puts that interpreter first on PATH for bare `bash` calls
and env-based shebangs. The harness and junction smoke pass the same interpreter
to child invocations. A newer Bash in compatibility mode is not a substitute.
Windows entries use their current native binaries. Bash 3.2 coverage is Unix-only;
both `tests/build-bash32.sh` and `tests/ci.sh 3.2` reject Windows hosts.

The build helper downloads the
[GNU Bash 3.2.57 release](https://ftp.gnu.org/gnu/bash/bash-3.2.57.tar.gz),
verifies its pinned SHA-256, builds in a new private directory and copies
the interpreter into that directory's `bin`. GCC with C development headers,
Make, Bison (and its M4 dependency), curl, tar/gzip and sha256sum are
development/CI tools only. Bison regenerates Bash's parser; it is not needed
by `jvm` or by the offline tests.
The build runs serially because the old readline/history makefiles share object
files unsafely under parallel make, and uses `-fcommon` for tentative definitions
predating GCC 10. The helper is for Unix builds only.
Nothing replaces the system shell or adds a runtime installation step.
The macOS harness needs `sha256sum` for constructing fixture metadata; CI exposes
only Homebrew's checksum binary under that name, retaining native BSD tar, mv
and other system utilities for portability checks.

Equivalent local commands, with the interpreter to test:

```bash
bash tests/ci.sh current
/path/to/bash-3.2 tests/ci.sh 3.2
# Optional private build on Linux with the build tools already available:
bash tests/build-bash32.sh /path/to/new-build-directory
/path/to/new-build-directory/bin/bash tests/ci.sh 3.2
```

All ordinary jobs use fixture downloads. The manual workflow's `real_jdk`
boolean additionally enables `tests/jdk-smoke.sh` for each matrix entry.
No secrets are needed; repository permissions are read-only and checkout
credentials are not persisted. Failed matrix entries do not cancel the others.

CI configuration sources checked on 2026-11-02: the
[runner documentation](https://docs.github.com/en/actions/how-tos/write-workflows/choose-where-workflows-run/choose-the-runner-for-a-job),
[macOS image inventory](https://github.com/actions/runner-images/blob/main/images/macos/macos-15-arm64-Readme.md),
[MSYS2 setup action](https://github.com/msys2/setup-msys2) and
[Cygwin install action](https://github.com/cygwin/cygwin-install-action).
The workflow pins actions to immutable Git object IDs. The
[hosted run for `53b9eaf`](https://github.com/codejive/jvm/actions/runs/41547286511)
passed both Ubuntu jobs and PowerShell 5.1, but failed both macOS jobs and all
four Windows Bash jobs. The fixture and CI repairs above were prepared from
those logs; that historical run does not validate the repairs. Historical
verification notes below describe the checks performed at those dates.

The dangling-reference fixtures create a native directory symlink while its
temporary target exists, then remove that target. This preserves the same
broken-link cases on older MSYS2 runtimes that cannot create a link directly
to a missing target. Fixture setup failures now stop those checks explicitly.

Local verification on 2026-11-02: `tests/ci.sh` passed all 56 discovery checks,
34 installation groups and home/env checks under actual Bash 3.2.57 and
current Bash 5.3.9 on Ubuntu 26.04/WSL2 with glibc. The private build helper
also completed from scratch with GCC 15. `bash tests/ci.sh current` passed the full offline suite
and native junction smoke under Git Bash 5.3.15 and standalone MSYS2 Bash 5.3.9.
`actionlint` 1.7.11 and `git diff --check` passed. These runs use inert fixtures;
the optional real-JDK smoke was not rerun for the CI changes. Native macOS and
Cygwin, including Cygwin's Bash 3.2 build, remain unverified locally.

Configuration defaults (2026-11-02): `bash tests/install.sh --config` covers
independent project/global Java and distro inheritance, explicit selectors,
full IDs and ranges, selectorless install/`-d`, selectorless home/env and exec with `_`,
aliases, installed defaults versus major 25, broken references,
configured misses, local ambiguity and operational failures without installation.
It also checks literal parsing, duplicate/unknown/empty/invalid settings,
nonregular/unreadable configuration paths, missing files, lower-priority lazy
reads, XDG fallback and native drive-path conversion when available, paths with
spaces, and current-directory-only lookup. Unaffected queries/help and both
conflicting and malformed configuration around `default` are covered.
The existing `--defaults` lifecycle group now runs with malformed project and
global configuration throughout. The native Windows smoke additionally checks
configured bare-major junction output, selectorless selection using the global
default, and configured exec using the physical home.

Verification on 2026-11-02: Bash syntax validation passed for `jvm` and every
`tests/*.sh` script. The focused `--config` (five groups), `--flags`,
`--defaults`, and home/env suites passed under native Git Bash 5.3.15 on Windows.
The final `bash tests/run.sh` passed all 56 discovery checks, 34 installation
checks (including the five configuration groups), and the home/env suite.
`git diff --check` passed after the final documentation update.
The native Windows junction smoke passed with real `mklink /J`, native executable
traversal and path conversion in isolated storage. ShellCheck was unavailable.
The distributed script measures 66,698 bytes and has LF line endings. Bash 3.2
and native Linux, macOS, Cygwin and standalone MSYS2 remain unverified. Fixture
launchers and copied Windows executables do not establish real-JDK execution.

Index base migration (2026-11-02): `BASE` now uses `https://getjvm.dev/index`.
Bash syntax validation and `bash tests/run.sh --discovery` passed all 56 checks,
including both simulated transfer adapters and a full-origin endpoint assertion.
`bash tests/live-smoke.sh temurin-21` passed under native Windows Git Bash with
curl, returning `21.0.13+9-temurin` twice (initial fetch and fresh cache reuse).
Direct HTTPS checks retrieved the new OpenAPI URL and Windows/Linux x86_64
all-release latest TSVs through HTTP 302 redirects to the original index host,
followed by HTTP 200, preserving the 15-column contract. No JDK artifact was
downloaded or executed. Native wget was unavailable. Historical research links
in SPEC.md retain their original locations. The current script is 66,884 bytes;
`git diff --check` passed. The full installation suite was not rerun for this
base-URL change; the native platform gaps above remain unchanged.

Per-major default coverage (2026-11-01) uses `tests/install.sh --defaults` and
`tests/home-env.sh`. It checks the `jdks/default` and `jdks/<major>` references,
independent selection, major mismatch rejection, initialization and replacement,
stable global home/env output, major-reference precedence with inventory fallback,
ambiguity tables, and read-only query behavior. The general suite also
exercises concurrent initialization and failed moves. Windows path conversion
in the home/env suite is simulated; `tests/default-native-windows.sh` is the
optional native junction check on a Windows Bash host.
On 2026-11-01, `bash tests/run.sh` passed all 56 discovery checks, 18
installation checks and the home/env suite under native Git Bash on Windows.
`bash tests/default-native-windows.sh` also passed junction creation, traversal,
replacement and removal in isolated storage. Bash 3.2, Linux, macOS, Cygwin and
standalone MSYS2 native runs remain unverified; ShellCheck was unavailable.

Home/env selector correction (2026-11-01): explicit major, distro-major and ID
selectors return a selected installation's physical home. Positive majors first
use an existing valid per-major reference without scanning other installations
and retain its stable link path in output; absent references fall back to
inventory selection and physical homes. The home/env suite covers
missing, unrelated, dangling and wrong-major references, legacy majors and
ambiguity without a major default. The `--flags` checks cover offline
selection with and without a major link, ambiguity without networking, and
returning the exact installed ID after installation races.

Smart env coverage (2026-11-01): `tests/home-env.sh` checks omission of the
PATH export for exact entries at the beginning, middle and end of PATH,
including empty surrounding entries and paths with spaces and shell
metacharacters. It verifies evaluated JAVA_HOME and unchanged PATH order,
rejects substring/trailing-slash matches, and covers alias `e`, selectors and
`-f` in different argument orders, repeated/unsupported flags and simulated
Windows POSIX PATH comparison. The focused suite, Bash syntax checks and full
`bash tests/run.sh` passed under native Git Bash (56 discovery checks, 18
installation checks and the home/env suite). Script size: 51,953 bytes. Native platform and Bash 3.2
verification gaps above are unchanged; ShellCheck was unavailable.

GraalVM env coverage (2026-11-01): `tests/home-env.sh` checks GRAALVM_HOME
for `jvm_impl=graalvm`, independently of distro naming, through exact IDs,
distro-major selectors and global/per-major references. It evaluates exports
with shell metacharacters in paths, omitted PATH output, alias `e`,
`-f`, and simulated Windows native-path conversion. Other JVM types and
missing/invalid manifests preserve an inherited GRAALVM_HOME value. Syntax
checks, the focused suite and `bash tests/run.sh` passed under native Git Bash
5.3.15 (56 discovery checks, 22 installation checks and the home/env suite).
Windows path conversion is simulated, and the platform gaps above remain.
ShellCheck was unavailable. Distributed script size: 58,036 bytes.

Command execution (2026-11-01):
`bash tests/install.sh --execution` checks aliases, usage validation without
utilities, installed selection and ambiguity without networking, automatic
installation, installation failure, staging cleanup before execution, inherited
umask, physical homes after default-link changes, literal arguments (including
empty strings and newlines), child streams/status, missing/unexecutable commands,
process replacement, rejection of the removed `shell`/`s` commands, and simulated
Windows path conversion. Payloads are inert Bash scripts; these checks do not
execute a real JDK. The original implementation passed syntax validation, the
focused checks and `bash tests/run.sh` under native Git Bash (56 discovery
checks, 19 installation checks and the home/env suite) before shell removal.
After removal, Bash syntax checks, `bash tests/run.sh --help-only` and
`bash tests/install.sh --execution` passed under native Git Bash; the full suite
was not rerun. Script size: 53,499 bytes.
Exec selection coverage uses the required selector, with `_` for implicit
resolution through configuration, the global default or fallback major. Both
separator-free invocation and one optional `--` are exercised. Argument fidelity
includes empty strings, child flags and later literal `--` arguments. Malformed
usage checks run without manager state changes. The PowerShell suite covers
project/user/default/fallback resolution and configuration/selection failures
through `_`, plus its lack of placeholder meaning in other commands and its
rejection as a configuration value.
Placeholder tests cover both prompt syntax and the `-File` launcher. The
`jvm.cmd` tests also check spaces, empty arguments, literal expressions and child
separators, launcher paths containing spaces, and exit status preservation.

Version ranges (2026-11-02): `bash tests/install.sh --ranges` covers open and
inclusive major bounds, equal bounds, malformed/reversed bounds, hyphenated
distros, legacy versions and differing vendor/Java versions. It checks listing
order, highest-major selection, remote ties independent of row order, installation
distro filtering, archive preference and duplicate-artifact rejection. Local
checks cover eligible per-major defaults, C-order fallback for absent/dangling/
wrong-major/unrelated defaults, distro-incompatible defaults, physical home/env
and exec output, default major mismatch, exact range-shaped directory names,
uninstall exclusion, operational link-read failures without installation, and
offline-first selection followed by installation on a genuine local miss. The full
suite includes these checks. The optional native Windows smoke also checks
`home`/`env` for `21+` and `21..25` through actual junctions. Payloads remain
inert fixtures, not real JDKs.

Verification on 2026-11-02: Bash syntax validation, focused range checks,
`bash tests/run.sh` (56 discovery checks, 26 installation groups and home/env),
and `bash tests/default-native-windows.sh` passed under native Git Bash 5.3.15.
`git diff --check` passed. Distributed script size: 61,730 bytes. ShellCheck
was unavailable. Bash 3.2, native Linux/macOS/Cygwin/standalone MSYS2 and real-JDK
execution remain unverified; simulated host cases do not establish native support.

All-release discovery and opt-in TYPE (2026-11-02): `bash tests/install.sh --types` checks `available -t`
with GA/EA and empty/nonempty features, comma order, blank GA TYPE cells, header
and tab alignment, first-row deduplication, selectors and alias `a`. It verifies
one shared all-release cache with and without `-t`, selector cache reuse, flag validation,
GA/EA installation eligibility, and unchanged installed/ambiguity columns. The discovery
suite additionally checks that ordinary output includes EA without TYPE and that feature
order survives ID deduplication under `-t`.

Verification on 2026-11-02: Bash syntax checks, `bash tests/run.sh --discovery`
(all 56 checks), `bash tests/install.sh --types` and `git diff --check` passed
under native Git Bash 5.3.15. Script size: 62,215 bytes. The full installation,
home/env and native junction suites were not rerun for this discovery/cache change. Platform/Bash 3.2 gaps above remain; ShellCheck was unavailable.

EA installation and selection (2026-11-02): `bash tests/install.sh --ea` checks
EA manifest preservation/validation, ordinary multi-ID ambiguity, exact and
major/distro/range selection offline, per-major/global defaults, replacement
and removal, physical exec homes, and installation on demand through
home/env/default/exec. A mixed GA/EA range selects the highest eligible major.
Bash syntax checks, the two focused EA groups, `--types`, `--manifest` and
`git diff --check` passed under native Git Bash 5.3.15. Script size: 62,243 bytes.
These checks use inert archives, not real Java runtimes. The full offline suite
was not rerun for this change; Bash 3.2 and other native-platform gaps remain.

Full verification after EA support (2026-11-02): Bash syntax validation,
`bash tests/run.sh` (56 discovery checks, 29 installation groups and home/env),
and `bash tests/default-native-windows.sh` all passed under native Git Bash
5.3.15. This supersedes the partial verification notes above. These runs use
isolated fixture inventories, not real JDK downloads. Other native platforms,
Bash 3.2 and real-JDK execution remain unverified.

Optional development checks, only when installed:

```bash
shellcheck -s bash jvm tests/run.sh tests/install.sh tests/live-smoke.sh
/path/to/bash-3.2 -n ./jvm
/path/to/bash-3.2 tests/run.sh
/path/to/bash-3.2 tests/install.sh
wc -c < jvm
```

The test harness invokes the same Bash interpreter used to launch it. A newer
Bash's compatibility mode does not substitute for running Bash 3.2.

Separate optional network smoke check (still isolated HOME/XDG):

```bash
bash tests/live-smoke.sh
# Or supply a selector with a supported archive on this host:
bash tests/live-smoke.sh temurin-21
bash tests/live-smoke.sh temurin
```

Without a selector this checks the full inventory, silently collapsing repeated IDs. Live inventory changes can make a selector
unavailable;
a no-match error is not an empty successful listing. This check uses the real
host and installed downloader, then lists again from its temporary cache. It
does not install or execute Java. It is excluded from the ordinary suite.

### Optional real JDK smoke test

```bash
bash tests/jdk-smoke.sh
# Or choose a supported installation selector on this host:
bash tests/jdk-smoke.sh temurin-25
```

This separately invoked test downloads and executes a real JDK; it is never
called by `tests/run.sh`. The default selector is `temurin-21`. It needs network
access for metadata/artifact downloads, enough temporary disk space for the
archive and extracted JDK, and the ordinary host utilities required by `jvm`.
An unavailable or ambiguous selector fails rather than choosing another JDK.
No preinstalled Java or compiler is needed.

The test creates private HOME/XDG roots and a project directory with spaces,
ignores the contributor's configuration, clears inherited Java-specific settings,
and cleans its temporary storage on completion or interruption. It checks the
installed manifest and first-install default, then removes the metadata cache
and blocks curl/wget for all remaining operations, failing if either is called.
It verifies listing and exact-ID reinstall, runs `java -version` and
`javac -version` through `jvm exec`, compiles and executes a tiny Java program,
and checks that the runtime belongs to the selected JAVA_HOME and receives an
argument containing spaces. Finally it uninstalls the JDK and checks empty
inventory, removed defaults/staging, and absence of metadata cache recreation.
It never changes the contributor's JDK inventory, defaults or shell profiles.

Verification on 2026-11-02: `bash tests/jdk-smoke.sh` passed on native Windows
Git Bash 5.3.15 with downloaded Temurin `21.0.13+9-temurin`, including real
compilation/runtime execution through the selected environment and uninstall.
Bash syntax validation passed for `jvm` and the new script. This establishes
real-JDK execution for that host/JDK combination; Bash 3.2, native Linux, macOS,
Cygwin and standalone MSYS2 remain unverified. Earlier fixture-only verification
notes above are historical. ShellCheck was unavailable. The distributed `jvm`
script is unchanged.

On Windows PowerShell, use a real Bash executable, for example:

```powershell
& 'C:\Program Files\Git\bin\bash.exe' -n ./jvm
& 'C:\Program Files\Git\bin\bash.exe' tests/run.sh
& 'C:\Program Files\Git\bin\bash.exe' tests/install.sh
& 'C:\Program Files\Git\bin\bash.exe' tests/live-smoke.sh
& 'C:\Program Files\Git\bin\bash.exe' tests/jdk-smoke.sh
```

Syntax checks and the offline suite run under Git Bash 5.3.15. Native Git Bash/
curl discovery and cached reuse were verified on 2026-10-29. The offline suite
also checks
purpose, command descriptions and examples in main/subcommand help,
distro/major/distro-major selectors on the same
latest cache, all JVM implementations with short version-distro IDs, rejection of exact-ID
selectors, trusted metadata without validation and silent ID deduplication.
Listing checks expand 8-column tab stops to verify alignment, including IDs
around tab boundaries, long IDs, filtered results and the header-only case.
Padding targets stop at four tab stops; longer values overflow with one tab.
The four displayed columns are ID, distribution, version and JVM; platform
selection is checked through endpoint requests rather than a displayed column.
It covers simulated Linux glibc/musl, macOS ARM64,
Cygwin, MSYS2 and Git Bash host identities. Simulations verify normalization and
filtering, not native utility behavior or binary compatibility. Bash 3.2 and
ShellCheck were unavailable. Native Linux, macOS, Cygwin and standalone MSYS2
checks remain outstanding. There is no CI configuration or claimed CI result.

The fixtures deliberately keep `version` different from `java_version`.
`version-source.tsv` exercises version-based IDs and deduplication with the
conditional Java-major prefix, including modern and legacy notation. Major
filters and the unchanged `VERSION` column use `java_version`. Installation checks also verify this display
in remote/local ambiguity tables and offline lists after cache deletion.

Java-major correction coverage (2026-11-01): the installation suite exercises
`22.3.1+java19` with Java 19, a vendor version beginning with `190` for Java 19,
and a version already prefixed with `19-`. It checks discovery, bare-major
installation, durable manifest identity, offline list/home/env/exec/default
selection, major mismatch rejection, and global/per-major replacement on
uninstall. Legacy vendor versions beginning with `1.8` receive an `8-` prefix;
modern vendor versions already beginning with their Java major keep their IDs.
Fixtures retain distinct Java and vendor versions without assigning every JDK
the same artificial Java major.

Verification for this correction: all 56 discovery checks passed through
`bash tests/run.sh`; after updating old installation-fixture expectations,
`bash tests/install.sh` passed all 22 checks and `bash tests/home-env.sh` passed
under native Git Bash 5.3.15. `bash tests/default-native-windows.sh` passed the
isolated junction smoke check. Bash syntax checks for the script and test
harnesses, LF/shebang review and `git diff --check` passed. Script size: 57,838
bytes. Bash 3.2 and native Linux/macOS/Cygwin/standalone MSYS2 checks remain
unverified; ShellCheck was unavailable. No real JDK download/execution was tested.

VERSION display verification (2026-11-01): Bash syntax checks and the full
`bash tests/run.sh` passed under native Git Bash (56 discovery checks, 19
installation checks and the home/env suite). `git diff --check` passed.
The distributed script was 53,707 bytes at that verification. The then-current
manifest v3 added `java_version` for offline display; it was superseded by the
three-line format below. Older manifest formats are not read or migrated. Native
platform and Bash 3.2 verification gaps above remain; ShellCheck was unavailable.

Manifest format checks (2026-11-01): `bash tests/install.sh --manifest` verifies
`jvm-manifest-v1` with exactly three lines, byte-for-byte preservation of the
selected artifact's original TSV row (including CRLF, empty cells, escaped text,
uppercase checksum and appended unknown columns), and offline reading with
additional local columns. The selected row is checked against the preferred
archive variant. The third line starts empty and accepts future local columns.
Invalid markers, truncated/extra lines and incomplete source rows are shown
as `(manifest invalid)` when the launchers remain usable. The ordinary suite runs
these checks too. The fixture manifests in home/env and native Windows checks
use the same format. The append-only product contracts and field definitions
are recorded in [SPEC.md](../SPEC.md#manifest).

Verification on 2026-11-01: Bash syntax checks, 56 offline discovery checks,
the focused manifest and publication suites, home/env checks and the native
Windows junction smoke check passed under Git Bash. The publication suite also
checks flags, aliases and command execution. The script was 54,153 bytes
at that verification.
Bash 3.2, Linux, macOS, Cygwin and standalone MSYS2 native verification remain
outstanding; ShellCheck was unavailable.

Local directory inventory checks (2026-11-01): `bash tests/install.sh --inventory`
covers missing/invalid manifests, diagnostic rows without guessed metadata,
`invalid JDK` precedence for missing launchers, exact-ID home/env/exec/default
selection and offline reuse, exclusion from short selectors, names with spaces,
hidden directories, reserved aliases and non-directory entries. It checks
exact-ID removal without launchers, default replacement without target metadata,
major-reference cleanup and restoring a working manifestless default after a
failed move. The general installation suite includes these checks. The manifest
and publication checks also expect existing directories to remain visible when
metadata or launchers are missing.

Directory-inventory verification on 2026-11-01: Bash syntax checks and the full
`bash tests/run.sh` passed under Git Bash (56 discovery checks, 21 installation
groups and home/env checks). Focused inventory, manifest and default checks
also passed, as did `bash tests/default-native-windows.sh`.
`git diff --check` passed. Distributed script size: 57,140 bytes. Bash 3.2,
Linux, macOS, Cygwin and standalone MSYS2 native verification remain outstanding;
ShellCheck was unavailable. Simulated hosts do not establish native support.

`jvm-impls.tsv` includes HotSpot, OpenJ9 and GraalVM with the same version and
distribution, plus an archive duplicate. Their shared version-distro ID displays
once without a JVM suffix or diagnostic. The first matching row supplies display
fields; reversing row order verifies no HotSpot preference is applied. Major,
distro and distro-major selectors use the same cache without additional requests.

`tests/install.sh` is a separate deterministic offline suite with isolated
HOME/XDG/PATH and fake curl/wget transfers. It uses real tar/gzip, Info-ZIP unzip
and sha256sum/openssl against tiny checked-in inert JDK archives. It does not
execute Java. Valid tar fixtures include safe internal links; ZIP fixtures also
cover traversal, link ancestors, escaping links, duplicate entries and cycles. The suite also covers
selectors without version ordering, multi-ID ambiguity, format preference/fallback, manifest persistence,
checksum/size/transfer/layout failures, idempotence, interrupted/concurrent
installation, losing-publisher success, and preservation of prior installs
and unrelated default data. Windows and macOS host/layout cases are simulated;
extractors run natively in the Bash environment running the tests.

`tests/generate-archives.py` is an optional contributor-only Python fixture
generator. The runtime and offline suites never invoke Python. To regenerate:

```text
python tests/generate-archives.py
```

The checked-in fixtures are tiny and deterministic. A duplicate-name warning is
expected when generating the deliberately hostile duplicate ZIP. No optional
live installation check is bundled; the existing live smoke only discovers.

The installation suite requires tar/gzip, Info-ZIP unzip, sha256sum and openssl
as development tools. Its shasum CLI fallback is simulated with a wrapper around
sha256sum; the native shasum executable was unavailable in the verification
environment. This does not add runtime dependencies to the distributed script.

Verification on 2026-10-30: syntax checks for `jvm` and all three Bash test
scripts passed under Git Bash 5.3.15. The combined offline suite passed 56
discovery checks and 11 installation groups before removing the comparator.
Those hand-picked fixtures missed other vendor version forms, including
`22.3.3+java17`. The subsequent user clarification removed ordering entirely;
see the captured upstream coverage below. `git diff --check` passed. No live JDK was
downloaded or executed. Native Linux, macOS, Cygwin, standalone MSYS2 and Bash
3.2 verification remain outstanding; ShellCheck was unavailable. Simulated
Windows .exe files validate layout, not native executable behavior.

`fixtures/upstream-versions.tsv` captures 235 distinct upstream versions from
seven GA latest indexes inspected on 2026-10-30: Linux x86_64/aarch64, Linux-musl
x86_64, macOS x86_64/aarch64 and Windows x86_64/aarch64. Each keeps a representative
distro and java_version alongside the actual version string. The installation
suite supplies inert archive metadata, checks explicit distro-major selectors
6 through 27 using a synthetic `observed` distro containing every captured
version, requires explicit choices when several IDs match, and verifies that ambiguity
downloads no artifact. Both reported GraalVM IDs are checked explicitly. The
fixture has no live-network dependency and does not claim archive availability.

Separate tests verify that `install 22` and `install temurin-22` resolve to the
same ID even with GraalVM alternatives present, that an explicit distro overrides
the default, and that missing Temurin matches never fall back to another vendor.
`available 22` remains a broad discovery listing.

After comparator removal, the combined suite passed 56 discovery checks and
12 installation groups. After adding the Temurin default, `bash -n ./jvm`,
`bash -n tests/install.sh` and `bash tests/install.sh --selectors` passed (five
focused groups, including all 235 captured versions). `git diff --check` passed.

Home-layout checks cover publication directly into `<ID>/bin`, preservation of
hidden files and internal links, rootless and deeply wrapped archives, macOS
`Contents/Home`, and simulated Windows extensionless/.exe/.bat/.cmd launchers.
They reject multiple homes, links that would escape after flattening, and
archive-provided manifests. Current `jvm-manifest-v1` manifests have an empty
third line, reserved for future local columns; the home is the ID directory.
Installation messages are checked on stderr/stdout, including
the successful and already-installed sentences. These fixtures remain inert;
the tests never execute Java or Windows batch files.

Flat-home verification on 2026-10-30: Bash syntax checks passed for `jvm`,
`tests/run.sh` and `tests/install.sh`; the combined offline suite passed all
56 discovery checks and 15 installation groups under Git Bash 5.3.15.
`git diff --check` passed. The distributed script measures 30,490 bytes.
Native Linux/macOS/Cygwin/standalone MSYS2 and Bash 3.2 remain unverified;
Windows/macOS layout cases are simulations, not native Java execution checks.

After removing backward compatibility, Bash syntax checks and
`bash tests/install.sh --selectors` passed (five focused groups, including
installation, offline listing, idempotent reinstall and captured upstream
versions). `git diff --check` passed. Script size: 30,181 bytes.

Publication uses independent `tmp/jdk-<ID>.XXXXXXXX` staging directories next to `jdks/`
and ordinary `mv`, without storage locking. The focused `--publication` test
pauses two fully prepared installers after their last destination check. It
publishes one, lets the other's `mv` create a uniquely named nested copy, then
checks that the copy is first renamed back into private staging and deleted
there, identical success messages, preservation of a winner
marker, distinct staging names and removal of temporary publication markers.
The fake cleanup utility rejects any recursive removal inside `jdks/`, and the
test asserts that `jdks/tmp` was never created.
It also checks interruption cleanup and a genuine move failure without a winner.
This exercises the folder-nesting behavior using the installed native `mv`;
it does not claim a native macOS/BSD verification run.

Uninstall checks run as part of the full suite or with `--uninstall`. They use
real directory moves and isolated storage with spaces, disable downloaders and
remove the metadata cache, and cover exact IDs, majors across all installed distributions,
distro-major selectors, legacy versions, ambiguity and no matches.
The fake `rm` rejects recursive deletion beneath `jdks/`. Move failures preserve
the installed JDK; a simulated deletion failure leaves the detached JDK in its
private removal directory. A simulated Windows host checks the in-use hint.

Uninstall verification (2026-10-30): Bash syntax checks passed for `jvm`,
`tests/run.sh` and `tests/install.sh`. The discovery suite passed all 56 checks;
after correcting test setup order, the install/uninstall suite passed all 15
groups under Git Bash. `git diff --check` passed. Script size: 31,528 bytes.
The native platform and Bash 3.2 verification gaps above remain unchanged.

After correcting bare-major uninstall selection to cover every installed
distribution, Bash syntax checks and `bash tests/install.sh --selectors` passed
(six focused groups, including cross-distribution uninstall ambiguity and the
unchanged Temurin default for install). `git diff --check` passed. Script size:
31,602 bytes. These checks retain the platform verification gaps above.

Restored `list [selector]` verification (2026-10-30): Bash syntax checks passed
for `jvm`, `tests/run.sh` and `tests/install.sh`; the focused `--selectors` suite
passed seven groups under Git Bash. Listing checks cover full IDs, majors across
distributions, distro and hyphenated distro-major filters, legacy versions,
multiple results, no matches and invalid arguments with downloaders disabled
and the cache absent. Main and list help agree. `git diff --check` passed.
Script size: 32,013 bytes. Existing native platform and Bash 3.2 gaps remain.

Ambiguity listings (2026-10-30): `list` and install/uninstall ambiguity reports
share the same table renderer. Tests check diagnostic candidate IDs and that
remote install candidates appear
once per ID despite multiple archive rows. Bash syntax checks and all seven
focused `--selectors` groups passed under Git Bash; `git diff --check` passed.
Script size: 32,454 bytes. Existing native platform and Bash 3.2 gaps remain.

Empty inventory messaging (2026-10-30): list checks require exactly
`No JDKs are installed. Use 'install' to install one` on stdout with exit 0 and no
stderr, both without a selector and with major, distro, distro-major and full-ID
selectors. Invalid usage still fails; a nonempty inventory with no selector
match still reports the no-match error. Bash syntax checks and all seven focused
`--selectors` groups passed under Git Bash; `git diff --check` passed. Script
size: 32,624 bytes. Existing native platform and Bash 3.2 gaps remain.

No-argument install guidance (2026-10-30): syntax checks for `jvm` and
`tests/run.sh` passed. The harness's focused help/usage group passed with its
isolated HOME/XDG paths and external utilities unavailable on PATH. It checks
exit 2, empty stdout, selector examples, the Temurin default, and guidance to
find full IDs using `jvm available`. `git diff --check` passed.

Install-specific explicit help (2026-10-30): syntax checks and the focused
help/usage group passed under Git Bash. With external utilities unavailable,
`install --help` returned 0, printed exactly the same
text as no-argument install guidance on stdout, and left stderr empty. The
no-argument form retained exit 2 and stderr output. `git diff --check` passed.

Restored main install help (2026-10-30): the later user decision supersedes the
install-specific guidance above. The focused help group now checks the exact
two-line no-argument usage message and that `install --help` equals the main
help page. Syntax checks and that group passed under Git Bash with external
utilities unavailable on PATH. `git diff --check` passed.

Lock-free publication verification (2026-10-30): syntax checks passed for `jvm`,
`tests/run.sh` and `tests/install.sh`; the complete offline suite passed all
56 discovery checks and 14 installation groups under Git Bash 5.3.15. The
focused `--publication` check also passed, including actual nested-copy cleanup.
`git diff --check` passed. Distributed script size: 30,221 bytes. Native platform
and Bash 3.2 verification gaps remain as described above.

Sibling-staging cleanup verification (2026-10-30): `bash -n ./jvm`,
`bash -n tests/install.sh`, `bash tests/install.sh --publication` and
`git diff --check` passed. The race test verifies moving the nested copy back
into its own `jvm/tmp/` staging area before deletion, rejects recursive deletion
under `jvm/jdks/`, and confirms that `jdks/tmp` is absent. Script size: 30,345 bytes.

## Persistent defaults (2026-10-30)

The default lifecycle checks run in the full installation suite, or separately:

```bash
bash tests/install.sh --defaults
```

They cover first-install selection, preservation on subsequent installs, offline
exact/major/distro-major selection, ambiguity, list marking, failed/interrupted
replacement (including recovery after the old reference disappears), uninstall
move-failure rollback, concurrent first-default creators, same-major ties, nearest higher
and lower majors, legacy majors, removing the last default, unrelated-file
protection, and retaining an installed JDK when default creation fails.
The ordinary suite simulates Windows `cmd.exe`/`cygpath`; its junction adapter is
not a native Windows claim. Git Bash runs use native symlinks in isolated storage.

An optional native Windows Bash check uses real `mklink /J`, `cygpath`, `mv` and
native executable traversal, with temporary HOME/XDG directories and no network:

```bash
bash tests/default-native-windows.sh
```

It exercises creation, replacement, uninstall fallback/removal, and paths with
spaces, ampersands, exclamation marks and percent signs. Copies of `cmd.exe`
stand in for Java launchers, so this verifies native executable traversal through
a junction, not a downloaded JDK or Java runtime. It does not use the contributor's
installed JDKs or shell profiles. Windows crash atomicity during the underlying
rename remains unverified; failure/interruption injection tests cover both the
boundary before publication and a missing-old-reference window. Native Linux/macOS/Cygwin/standalone MSYS2 and
Bash 3.2 remain outstanding.

Verification on 2026-10-30: the full offline suite passed 56 discovery checks and
17 installation groups under Git Bash. After recovery-link hardening, Bash syntax
checks, the focused `--defaults` suite and the native Windows junction smoke
passed again. `git diff --check` passed. The distributed script is 39,937 bytes.
ShellCheck was unavailable; the native platform/Bash 3.2 gaps above still apply.

Default messaging update (2026-10-30): shell setup now lives only in its own
main-help section, with Unix and Windows Bash examples. Explicit selection and
automatic install/uninstall selection print `Default JDK set to: <ID>`; removing
the last JDK prints `No JDK currently set as the default`. Syntax checks,
`bash tests/run.sh --help-only`, `bash tests/install.sh --defaults` and
`git diff --check` passed. Tests also verify that unchanged defaults and losing
initializers do not announce a change. Script size: 40,087 bytes.

## Offline home/environment output (2026-10-30)

`bash tests/home-env.sh` checks exact ID, major, hyphenated distro-major and
legacy selection, stable-default versus installation paths, ambiguity, missing
matches, absent/broken/unmanaged/unusable defaults, invalid arguments and help.
It uses the existing inert JDK archive fixture, isolated HOME/XDG paths and a
PATH with no downloaders. The metadata cache is absent. Each invocation compares
storage snapshots to verify the default and installed inventory are unchanged.
It checks single-line home output and three-line env output, success stderr and
failure stdout, apostrophes/spaces/dollars/backticks/other shell metacharacters,
child-Bash evaluation preserving that child's original PATH, conversion failures
and rejection of multiline paths. Windows conversion is simulated in this suite.
The optional native junction smoke also checks real `cygpath` home/env output
and evaluation for both a stable junction and an explicit installed home.

Verification on 2026-10-30: syntax checks passed for `jvm`, `tests/run.sh`,
`tests/home-env.sh` and `tests/default-native-windows.sh`. The focused home/env
suite and the full offline suite (56 discovery checks, 17 installation groups,
then home/env checks) passed under Git Bash 5.3.15. The native Windows junction
smoke passed with real path conversion and child-shell evaluation. `git diff
--check` passed. Distributed script size: 43,117 bytes, with LF line endings.
ShellCheck was unavailable. Bash 3.2 and native Linux/macOS/Cygwin/standalone
MSYS2 remain unverified; fixture launchers do not establish real Java execution.

## Primary results and informational messages (2026-10-30)

Installation, already-installed, uninstallation and default-change confirmations
now go to stderr. Listing, current-default queries, home paths and environment
statements retain their primary results on stdout. The installation harness
asserts empty stdout for install/uninstall/default-selection operations and
checks confirmations on stderr, including concurrent publishers and default
initializers. Home/env checks retain their exact output and child-shell
evaluation assertions.

Verification on 2026-10-30: Bash syntax checks for `jvm` and `tests/install.sh`
passed. The full offline suite passed 56 discovery checks, 17 installation
groups and home/env checks under Git Bash. The native Windows junction smoke
also passed. `git diff --check` passed; script size is 43,137 bytes, with LF
line endings. Bash 3.2 and native Linux/macOS/Cygwin/standalone MSYS2 remain
unverified; no real JDK was downloaded or executed.

## Command flags and aliases (2026-10-30)

The full suite includes `tests/install.sh --flags`. It checks every explicit
alias, both flag positions for commands accepting flags,
invalid/duplicate/unsupported options, missing
selectors without utilities or state changes, local matches without transfers,
local ambiguity and storage/utility failures without installation, and ordinary
Temurin fallback after a genuine local miss. It covers new/already-installed
`install -d`, failed/interrupted default replacement, failed installation,
first-install initialization, preservation of existing defaults, offline exact
IDs, and primary stdout versus informational stderr. A competing local match
introduced during download verifies that continuation uses the exact installed
ID. Windows output cases are simulated, with spaces in isolated data paths.

The optional native Windows smoke also exercises `i -d`, `d set <ID>`, `h <ID>` and
`e <ID>`, with real junctions and native/Bash path conversion. Its copied
`cmd.exe` launchers remain inert substitutes for JDKs; it proves no real Java
runtime behavior.

The subsequent 2026-10-30 correction makes `home` return an absolute POSIX path
on Windows too. Simulated tests require successful home output with a failed or
missing `cygpath`, and the native smoke compares home output with the Bash path.
`env` retains native JAVA_HOME and POSIX PATH conversion and evaluation checks.

Final verification on 2026-10-30: `bash -n ./jvm` and syntax checks for all
modified test scripts passed. `bash tests/run.sh` passed 56 discovery checks,
18 installation groups and the home/env suite under Git Bash 5.3.15. The focused
flags suite and the native Windows junction smoke also passed; the corrected
POSIX home policy passed focused home/env and native checks. `git diff --check`
passed. The distributed script measures 45,558 bytes with LF line endings.
ShellCheck and Bash 3.2 were unavailable. Native Linux, macOS, Cygwin and
standalone MSYS2 remain unverified; no real JDK was downloaded or executed.
