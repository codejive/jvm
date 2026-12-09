# jvm specification

`jvm` is a small command line tool for obtaining and selecting Java Development
Kits (JDKs). Projects commit a copy of the tool and invoke it directly; no
separate JDK manager is needed. Downloads and user preferences are shared by all
project copies. This document describes the current behavior of the Bash
script `jvm`, its native Windows PowerShell 5.1 counterpart `jvm.ps1`,
the `jvm.cmd` launcher, and the standalone tool installers.

## Commands

```text
jvm --help
jvm --version
jvm available [-t] [selector]
jvm list [-h] [selector]
jvm install [-d] [-v] [selector]
jvm uninstall <selector>
jvm default
jvm default <major>
jvm default set <selector>
jvm default set <major> <selector>
jvm home [selector]
jvm env [-f] [selector]
jvm exec <selector> [--] <command> [args...]
```

Single-letter aliases behave exactly like their commands: `a` available, `l`
list, `i` install, `u` uninstall, `d` default, `h` home, `e` env, `x` exec. There
is no `help`, `shell` or `s` command; unknown commands exit 2. `--help` (also as
a command's only argument) prints the main help to stdout without host
detection, storage, networking or external utilities. Help gives a purpose
statement, command descriptions, selectors, options, shell setup and examples.
Help renders the fallback major from the script's default-version constant.

For commands other than `exec` and `default`, flags may precede or follow the
selector.
`-t` is accepted only by `available`, `-h` only by `list`,
`-d` and `-v` only by `install`, and `-f` only by `env`.
Repeated or unsupported flags, empty selectors, excess arguments and
invalid selector syntax exit 2 before any side effect.

### Exit codes and streams

- `0` success (including empty listings and a `default` query with no default),
  `2` invalid usage, `1` operational failure, no match or ambiguity. `exec`
  returns the child's status instead; a missing command exits 127 and a command
  that cannot run exits 126.
- stdout carries only a command's primary result: listings, the `default`
  query, the `home` path, `env` statements, help and version. Everything
  secondary goes to stderr: progress, confirmations (`Installing <ID>...`,
  `Successfully installed <ID>`, `Already installed <ID>`, `Successfully
  uninstalled <ID>`, `Default JDK set to: <ID>`), diagnostics and ambiguity
  tables. A failed manager operation leaves stdout empty. For `exec`, the
  child's streams pass through unchanged in Bash. PowerShell maps stdout to
  success stream 1 and stderr to error stream 2, including child output, so
  `>`, `2>`, `2>&1`, pipelines and assignment capture work at a PowerShell
  prompt. Expected usage and operational failures, progress, confirmations,
  ambiguity tables and child stderr use native-style stderr records that display
  only the message, without a source location or error header. Only unexpected
  program errors use PowerShell's detailed diagnostic formatting. Informational
  stderr records do not change the command's exit status.
- No match reports `No JDK found matching: <selector>`.
- Multiple matches for `install`, `uninstall`, `default`, `home`, `env` or
  `exec` print `Multiple JDKs match, try again using one of the following
  IDs:` plus a table with one row per ID on stderr and exit 1.

### Listings

Columns are `ID`, `DISTRIBUTION`, `VERSION` (upstream `java_version`) and `JVM`;
IDs are never truncated. Local listings and ambiguity tables add `DEFAULT`
showing `global`, a major such as `21`, or `global,21` on managed rows.
`list -h` adds a trailing `JDK HOME` column containing each row's physical path.
`available -t` appends a final `TYPE` column with `ea` for early access and the
bracket-stripped `features` values (`ea,feat,feat2`). A GA row with no features
has an empty `TYPE` cell.
Columns are tab-aligned to 8-column stops, sized to the widest value and capped
at four stops; longer values stay untruncated with one separating tab.

### Command behavior

- `available` lists compatible latest JDKs from the shared index across all JVM
  implementations (GA and EA), in upstream order, each ID once. It accepts no
  selector, a major, a distro or a distro-major. An empty result for a valid
  selector exits 1.
- `list [-h] [selector]` lists usable environment JDKs and the managed directory
  inventory offline, returning every match without ambiguity errors. Matching
  `path` and `home` rows appear first in that order, including when both
  resolve to the same physical home or to a managed installation.
  Managed rows follow in descending numeric Java-major order, with newer
  versions first within a major and unknown versions last. When all sources
  are empty, it prints `No JDKs are installed. Use 'install' to install one`
  and exits 0 for ordinary selectors. A selector that matches nothing in a
  nonempty inventory exits 1. A direct alias lists only that source and fails
  if it is absent or unusable, even with an empty inventory.
- `install [-d] [-v] [selector]` first resolves range selectors against installed
  JDKs, reporting `Already installed <ID>` when a managed match exists.
  Only a genuine local miss resolves a remote artifact for a range.
  Other selectors resolve one remote
  artifact and install it, except for exact local IDs. It is
  idempotent (an existing complete installation reports `Already installed`
  without downloading). A first install initializes a missing default and
  per-major default but never replaces existing ones; `-d` installs and selects
  the global default, even when already installed. `-v` selects the default for
  the resolved JDK's own Java major, replacing an existing selection for that
  major, including when reusing an installation. It is boolean and takes no
  version argument. `-d` and `-v` may be combined as separate flags in either
  order, before or after the selector; duplicate flags are invalid. A failed
  reference update preserves that reference's previous default, though the
  published JDK stays installed. Major selection or initialization runs first,
  then global selection or initialization. The two updates are not a transaction:
  a later failure exits 1 and retains the earlier successful update. With `-v`,
  an unknown Java major fails before either update. Without a
  selector it uses project `java`, user `java`, then major 25.
- `uninstall <selector>` is described under [Uninstallation](#uninstallation).
- `default` prints the current global default ID, or `No JDK currently
  set as the default` (exit 0); `default N` queries major N, reporting `No JDK
  currently set as the default for version N`. An unusable reference is an
  error. Queries are offline and never install. `default set <selector>` sets
  the global default; `default set <major> <selector>` sets that major's default,
  installing when absent. After `set`, one argument is always a selector; two
  are a scope major and selector. Thus `default set 21` sets the global default
  using selector `21`, while `default set 21 21` sets the Java 21 default. A
  scope major is a positive integer without leading zeros; it is not a selector.
  Selectors retain full-ID, major, distro-major, range and exact local directory
  rules. Missing required arguments, empty arguments, invalid scopes and excess
  arguments exit 2 before installation or mutation, with the command grammar
  in the diagnostic. Setters report the selected ID on stderr. Configuration
  never applies to `default`, and `d` uses identical grammar.
- `home` prints one unquoted absolute path. `env` prints shell statements.
  `exec` runs a command. See below.

## Identity and selection

### Full IDs

An ID is `<version>-<distro>` using the index's `version` unchanged. If the
whole leading decimal number of `version` is not the Java major taken from
`java_version`, `<major>-` is prepended (`19-22.3.1+java19-graalvm`,
`8-1.8.0_482-b08-temurin`). `jvm_impl`, OS, architecture and features never
enter the ID. The ID is the installation directory name under `jdks/`.

The index and managed manifests supply the Java major through `java_version`,
which accepts modern (`8.0.482+8`) and legacy (`1.8.0_482-b08`) forms.
`version` supplies the vendor-version part of the ID. Patch and build versions
in `java_version` affect display order only. JDK selection compares Java majors.

### Selector forms

| Form | Meaning |
| --- | --- |
| full ID | Exact match. An exact managed directory takes precedence in selection. |
| `21` | Positive major, no leading zeros. |
| `temurin-21` | Distro plus major; the major is split at the final hyphen, so `graalvm-community-21` works. |
| `21+`, `temurin-21+` | Major 21 or higher. |
| `21..25`, `temurin-21..25` | Inclusive major range. |
| `path`, `home` | Direct environment selectors for `list`, `home`, `env`, and `exec`. |

Distro tokens are lowercase letters, digits and hyphens starting with a letter.
Bare distro names are not accepted as selectors, except `list` and `available`
where a distro filters, or when the name exactly matches a local directory.
Range bounds are compared as decimal strings; equal bounds are allowed and
reversed or malformed bounds exit 2. Ranges are accepted everywhere except
`uninstall`.

### Local directory inventory

The managed inventory is the ordinary directories directly beneath `jdks/`, including
hidden and manually named ones. It excludes `default`, numeric names (reserved
for references), files, directory links and unsafe names. A name is a single
component of at most 180 characters, not `.`/`..`, not starting with `-`, and
free of path separators, tabs, CR and LF. Names may contain spaces.

| Directory state | `list` row | Behavior |
| --- | --- | --- |
| Missing/unusable `java` or `javac` | ID + `(invalid JDK)` | Exact-ID uninstall only. |
| Usable launchers, no manifest | ID + `(manifest missing)` | Exact-ID selection and uninstall. |
| Usable launchers, invalid or mismatched manifest | ID + `(manifest invalid)` | Exact-ID selection and uninstall. |
| Usable launchers, valid manifest | Full columns | All selectors work. |

Launchers are executable `bin/java` and `bin/javac` on Unix; on Windows they
may have no suffix or `.exe`, `.bat` or `.cmd`. Diagnostic rows appear only for
`list <ID>`/`uninstall <ID>` and for unfiltered `list`; major, distro and
distro-major filters skip them. Layout checks inspect files without executing
launchers.

### Environment JDKs

- `path` identifies the JDK behind the first external `java` found on PATH.
  The launcher and directory links are resolved to a physical JDK home. A
  JRE or shim that cannot be resolved to a usable JDK masks later PATH entries.
- `home` identifies the physical JDK home reached through `JAVA_HOME`.
  Both sources require usable `bin/java` and `bin/javac` launchers, checked
  without running them. Windows directory junctions are resolved as links.
  Bash accepts POSIX and native Windows paths for `JAVA_HOME` on Windows.
  On macOS, `JAVA_HOME` can also point to a JDK bundle containing `Contents/Home`.
  The macOS system launchers in `/usr/bin` do not identify a JDK home.
- A valid `.jvm-manifest` supplies the full ID, distribution, Java version and
  JVM implementation. An external JDK can retain its manifest after being
  renamed. Manifests in the managed inventory still require a matching
  directory name. If the manifest is missing or invalid, `JAVA_VERSION` in
  the JDK's `release` file supplies the version for unqualified major and
  range filters, including legacy versions such as `1.8.0_482-b08`. Distro
  and full-ID filters require a valid manifest.
- A direct alias needs only usable launchers. It takes precedence over a
  managed directory of the same name and reports a source-specific error if
  unavailable. Unfiltered `list` includes both rows when a name collides.
  A usable alias with unknown metadata has blank metadata cells and appears
  in unfiltered and direct-alias listings.

### Installed selection (`default set`, `home`, `env`, `exec`)

With an explicit selector:

1. Validate syntax; detect the host; resolve storage. No inventory scan yet.
2. For `home`, `env` and `exec`, a direct alias resolves its environment source
   and ends the search. For a positive major, check `jdks/<major>`. An invalid
   reference fails even if the environment contains a matching JDK. A valid
   reference is the preferred managed match.
3. An exact directory name `jdks/<ID>` with usable launchers is selected without
   needing a manifest. An invalid layout fails.
4. For `home`, `env` and `exec`, choose the qualifying environment JDK with the
   highest matching major, with PATH winning a tie. A qualifying environment
   match wins even if a managed match has a higher major. It leaves storage,
   defaults and the cache untouched, and makes no transfers.
5. Use the preferred managed reference if available. Otherwise scan the
   managed inventory. Exact IDs match first; otherwise only
   directories with a valid manifest and usable launchers participate. A major
   matches every distro; a distro-major matches that distro and major.
6. For ordinary selectors, one managed match selects it, several are ambiguous
   (exit 1), and a genuine miss triggers installation. Ranges follow the
   rules below. The global default and configured distro do not break ties.

`install`, `uninstall` and `default` operate on managed JDKs. `available`
uses the index.

Selection is offline-first: resolve locally, and only a genuine no-match installs,
using the installation rules (bare major means the configured distro, default
Temurin), then continues with the exact installed ID. Ambiguity, invalid
references and operational failures never install. No remote check is made when
a usable local match exists.

`default` and `default N` read their reference. With an omitted selector
(`_` for `exec`) and no configured selector, `home`/`env` use the stable
`jdks/default` path and `exec` uses its target's physical home. With neither
configuration nor a default, these commands resolve major 25 using the same
environment-first rules, installing it if needed.
A dangling or unusable default reports `jvm: default JDK is missing or unusable`
and is never repaired automatically. `default` queries never install.

### Ranges

Within the selected source (environment, managed inventory or index), ranges
keep only matches at the highest matching major. In the managed inventory, that
major's default is used if it selects an eligible candidate; otherwise the
smallest full ID in C-locale order. Missing, dangling or mismatched references
fall back silently without repair. Remotely, the explicit or configured
installation distro is applied, the highest major kept, then the smallest ID in
C order, independent of row order; artifact collisions still fail.
`default set N <selector>` requires the resolved JDK's major to be N. `available` and `list` return
all matches in their usual order. Range `home`/`env`/`exec` use the physical
home. A local match at a lower major wins over remote availability of a higher
one (`home 21+` or `install 21+` with only Java 21 installed uses it offline).
This local-first policy applies to explicit and configured install ranges;
the configured installation distro does not filter local matches. Local
resolution failures never trigger a remote installation. Reused range matches
follow the normal install default initialization and `-d`/`-v` rules.

### Project and user configuration

`.jvmrc` in the current directory (parents are not searched) and
`$XDG_CONFIG_HOME/jvm/config` (default `~/.config/jvm/config`) may contain:

```text
java=21+
distro=graalvm-community
```

`java` is any selector; `distro` is a distribution name. Files are literal
data, never sourced. Blank lines, full-line `#` comments and surrounding
whitespace are allowed; duplicate or unknown keys, empty or invalid values and
unreadable files are errors when a command needs that file. A missing file
leaves its settings unset. Nothing writes configuration.

Each setting resolves independently: command line, then project, then user
file. Files are read only when needed, project file first; every key in a
consulted file is validated, but a malformed lower-priority file is irrelevant
once the project file supplies the needed key.

- `distro` selects the distribution for bare-major and range *installation*
  (then `temurin`). It does not filter local selection. A distro inside a
  configured `java` is retained.
- `install` without selector: `java`, then major 25.
- `home`/`env` without selector, or `exec` with `_`: configured `java`
  (including `path` or `home`), then the global default, then major 25 when both
  are absent. A configured selector that fails does not fall through.
- `available`, `list`, `default` and `uninstall` ignore configuration.

## `home`, `env` and `exec`

`home` prints the absolute physical JDK home for environment matches. For
managed matches it prints the stable `jdks/<major>` link when a major selector
uses that reference, the stable `jdks/default` path when selection uses the
global default, and the physical JDK home otherwise. Bash prints POSIX paths
(no `cygpath` conversion).

`env` prints a usage comment, then:

```bash
# Use: eval "$('./jvm' env temurin-21)"
export JAVA_HOME='/absolute/selected/home'
export GRAALVM_HOME='/absolute/selected/home'      # GraalVM manifests only
export PATH='/absolute/selected/home/bin':"$PATH"
```

The comment preserves the script invocation path (`$0` in Bash and the invocation
name or literal command path in PowerShell), quoted for the target shell so the
command can be copied and pasted even when the path contains spaces or
apostrophes. Relative paths remain relative. It preserves the command alias and
argument order as invoked, including `-f` and any explicit selector. Selectors
supplied by configuration or fallback resolution are never added to the comment.
Shell quoting is generated for the argument values, rather than copied verbatim.
PowerShell calls through variables or other expressions
fall back to the resolved script path. Script paths containing CR/LF are rejected. The PATH
line is omitted when the selected `bin` directory is already a whole PATH entry
(literal comparison; no symlink resolution or normalization); `-f` always emits
it. `GRAALVM_HOME` appears when the manifest's `jvm_impl` is `graalvm` and is
emitted regardless of PATH. Values are single-quoted with apostrophes escaped;
paths containing CR/LF are rejected. On Windows Bash, `JAVA_HOME` is a native
forward-slash path and the PATH entry a POSIX path, both via `cygpath`. Output
is prepared fully before printing and never evaluated by `jvm`. `jvm.ps1 env`
emits equivalent PowerShell `$env:` assignments, for example
`iex (& '.\jvm.ps1' env 'temurin-21')`.

The Windows launcher passes a leading `--cmd` signal to `jvm.ps1`. Only that
position consumes the signal; it is removed before command parsing, usage-comment
generation and `exec` argument forwarding. Without it, PowerShell output remains
the default. With it, `env`/`e` prints commands for copying and pasting into a
CMD window:

```bat
rem Copy ^& paste these lines into your CMD window
set "JAVA_HOME=C:\selected\home"
set "GRAALVM_HOME=C:\selected\home"
set "PATH=C:\selected\home\bin;%PATH%"
```

The ampersand in the comment is escaped so the comment itself can also be pasted.
`GRAALVM_HOME` appears only for GraalVM. PATH deduplication and `-f` work
identically to PowerShell output. The PATH statement uses `%PATH%`, expanded by
CMD when pasted, rather than embedding the inherited PATH. No invocation path,
alias or arguments are included in the CMD comment. This mode selects syntax
explicitly, without parent-process shell detection. Running `jvm.cmd` from
PowerShell also requests CMD output; use `jvm.ps1` for PowerShell assignments.
Pasted statements follow normal CMD percent-variable and delayed-expansion rules.

`exec` runs `<command>` with `JAVA_HOME` set, the selected JDK's `bin` first
on `PATH` (always prepended), and `GRAALVM_HOME` set for a GraalVM manifest.
It uses the physical home and leaves the parent shell's environment untouched.
Automatic installation initializes missing defaults using the normal
installation rules. The selector is required. A literal
`_` in that position resolves as an omitted selector: project `java`, then user
`java`, then the global default, then major 25. Configuration errors and failed
configured selection do not fall through; an unusable default is an error.
`_` is an `exec`/`x`-only placeholder, outside the shared selector grammar and
configuration values. Other commands give it no placeholder meaning; their
existing exact-directory ID rules still apply. Exec reserves `_` even if an
installation directory has that name.

After consuming the selector, exactly one argument is skipped if it is literally
`--`. The remaining command must be nonempty. The command and every subsequent
argument (including empty strings, flags and literal `--`) are forwarded unchanged;
no later separators or manager flags are parsed. Missing or empty selectors or
commands exit 2 before host detection, storage, networking or installation, with
`jvm: usage: jvm exec <selector> [--] <command> [args...]`. Ordinary explicit
selectors retain their existing validation and bypass configured Java selection.
`exec --help` and `x --help` retain the command-only help exception.

Examples: `jvm home path`, `jvm list home`, `jvm exec home -- javac -version`,
`jvm x 21 java -version`, `jvm x 21 -- java -version`,
`jvm x temurin-21 javac Example.java`, `jvm x 21+ java Example.java`,
`jvm x _ java -version`, and `jvm x _ -- java -version`.

Bash replaces itself with the child (`exec "$@"`), restoring umask and cleaning
private staging first.

## Installation

### Remote selection

Installation filters the all-release latest index for the host, JDK image type
and supported archive format, plus the explicit or configured distro:

- An exact existing local directory with usable launchers is reused without
  metadata; otherwise an exact ID is matched in the index.
- Ranges reuse a matching installed JDK before consulting configuration for the
  installation distro or fetching metadata; only a local miss uses the remote
  rules below.
- A bare major or range uses the configured distro (default `temurin`);
  explicit distro-major and full IDs keep their meaning. If the distro has no
  match, installation fails without trying another distribution.
- Several distinct IDs fail, listing them; nothing is ranked beyond what ranges
  specify. Windows prefers `zip`, Linux/macOS `tar.gz`, falling back to the
  other format. Exactly one row must remain; duplicates (even identical) fail.
- EA and GA records are both eligible. IDs, checksums and archives are never
  guessed from vendor strings.

### Download and verification

HTTPS with certificate validation is mandatory; HTTP downgrade is never
allowed. A SHA-256 digest from the index is required (`sha256sum`, `shasum -a
256` or `openssl dgst -sha256` in Bash; .NET in PowerShell), compared in
lowercase; the advertised size is checked when present. Mismatches and
incomplete downloads are errors. Artifact timeouts are bounded.

### Extraction and publication

Archives are extracted into a private `jvm/tmp/jdk-<ID>.XXXXXXXX/` staging
directory beside `jdks/` (same filesystem). The tool locates exactly one home
containing `bin/java` and `bin/javac` (including macOS `Contents/Home` and
nested wrappers, found without following links), writes `.jvm-manifest`, and
renames that home directly to `jdks/<ID>`. Archive wrappers and siblings are
discarded. Vendor `release` files are not sourced; when they supply
`OS_ARCH`/`OS_NAME` they are checked against the host. Archive entries named
`.jvm-manifest` are rejected.

Archive validation (Bash) requires tar+gzip or Info-ZIP-compatible `unzip`.
Member names use a conservative alphabet (letters, digits, `. _ + @ % = -` and
`/`); absolute paths, traversal, duplicate normalized paths, special files,
links that leave the home, and links as path ancestors are rejected. Internal
links and hardlinks are preserved. Unrecognized listings fail before
extraction. On Windows, case aliases, reserved device names and trailing dots
are rejected.

JDK installations use no shared lock; each stages independently. A complete,
compatible `<ID>` that appears during publication wins: the loser discards only
its own copy and reports success. A uniquely marked nested copy left by a lost
`mv` race is renamed back into the private staging directory before deletion;
cleanup never recursively deletes beneath `jdks/`. Existing incomplete or
incompatible ID directories are errors, and complete installations are
immutable. HUP/INT/TERM traps clean owned staging; an uncatchable kill may leave
staging under `jvm/tmp/` outside the inventory. Failed or interrupted
installation preserves existing JDKs and defaults.

### Manifest

`.jvm-manifest` is a non-executable UTF-8 file with exactly three lines:

1. `jvm-manifest-v1`
2. An exact copy of the upstream TSV data row (all fields, escapes, unknown
   trailing columns, and a source CRLF if present; never rebuilt).
3. Local values as a TSV record, currently empty. The empty line is required.

Readers use known column positions, ignore unknown trailing columns, and treat
the local record as append-only. The ID is derived from the saved `version` and
`distro`; platform, URL, format, size, checksum and `java_version` come from the
saved row. Manifests are never sourced or evaluated. Only this format is
recognized; no migration exists.

## Uninstallation

`uninstall <selector>` uses only the offline inventory (no metadata, cache or
network). It accepts a full ID (even without launchers or manifest), a major or
a distro-major; a bare major matches all installed distributions. Ranges are not
accepted. Multiple matches fail with their full IDs; none exits 1. With no
argument it prints `jvm: usage: jvm uninstall <selector>` and `for more
information run: jvm uninstall --help` to stderr and exits 2.

Removal reserves a private directory `jvm/tmp/remove-<ID>.XXXXXXXX` (via
`mktemp -d`), moves `jdks/<ID>` into it with an ordinary `mv`, and only after a
successful move recursively deletes the reservation, reporting `Successfully
uninstalled <ID>`. Nothing beneath `jdks/` is ever deleted recursively. A failed
move reports `couldn't uninstall <ID>` (plus ` (it might be in use)` on Windows)
and exits 1; only an empty reservation is cleaned up after failure, and an
interrupted move or delete may leave data in `jvm/tmp/` for manual cleanup.

References are updated before the move so none intentionally points at a removed
JDK; a failed update aborts the removal and a failed move restores the previous
selection when still safe.

- Global default: replaced from the remaining complete compatible inventory by
  the same major, then the smallest higher major, then the largest lower major;
  ties use C-locale directory-name order. If the removed JDK's major is unknown,
  the first remaining complete compatible ID is used. If none remains the link
  is removed. Directories with unknown metadata are never chosen automatically.
  The result is announced on stderr (`Default JDK set to: <ID>` or `No JDK
  currently set as the default`).
- Major default: replaced by the first remaining usable ID of the same major, or
  removed. A reference never points at another major.
- Only references that actually point at the removed ID are touched.

## Defaults and shell integration

`jdks/default` (global) and `jdks/<major>` (one per installed major) are
directory symlinks on Unix and directory junctions (`mklink /J`) on Windows,
pointing at managed JDK homes beside the installation directories:

```text
jvm/jdks/
  default -> 25.0.1-temurin/
  21      -> 21.0.9-temurin/
  25      -> 25.0.1-temurin/
  21.0.9-temurin/
  25.0.1-temurin/
```

The stable paths let IDEs and tools be configured once (for example
`jvm/jdks/21`) while `jvm` changes the target centrally; tools that cache link
targets may need a refresh. There is no `jvm/default` compatibility link.

Lifecycle:

- A successful first install, including an idempotent one, creates a missing
  global default and a missing major default (the first creator wins under
  concurrency, announcing `Default JDK set to: <ID>` before the install
  message). Later installs preserve existing references unless explicitly
  selecting them with `-d` or `-v`; unrelated data is never replaced. If link
  creation fails, the JDK stays installed and the command exits 1 with an
  explanation.
- `default set <selector>` replaces the global reference; `default set N <selector>`
  replaces major N's reference and requires the selected JDK to be major N.
  Explicit global changes (including `install -d`) leave major references alone
  and vice versa, apart from normal missing-reference initialization during
  installation. `install -v` explicitly selects the resolved JDK's major default;
  `install -d -v` explicitly selects both, major first. Each successful explicit
  selection is announced on stderr (`Java N default JDK set to: <ID>` for a
  major). A mismatch changes nothing.
- Replacement stages a verified link in `jvm/tmp/default.XXXXXXXX`, then swaps
  it with `mv -fT` (GNU) or `mv -fh` (BSD) without following the destination.
  Unrelated files, directories or links outside the managed inventory are never
  replaced. `readlink` inspects references; Unix creation needs `ln`; Windows
  needs `cygpath` and `cmd.exe` with fixed `mklink /J` text, quoted values and
  delayed expansion off. No copy fallback exists. A recovery link preserves the
  old selection if replacement fails or a catchable signal arrives; if
  restoration fails its path is reported. Windows swap atomicity is not
  established, and an uncatchable kill during it may need manual recovery from
  `jvm/tmp/default.XXXXXXXX/previous`. Concurrent explicit changes: last
  publication wins.

Ordinary manager commands never edit profiles or the registry. The separate
[tool installer](#tool-installer) offers consented persistent setup. Manual Unix setup:

```bash
export JAVA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/jvm/jdks/default"
export PATH="$JAVA_HOME/bin:$PATH"
```

Windows Bash:

```bash
export JAVA_HOME="$(cygpath -m "${XDG_DATA_HOME:-$HOME/.local/share}/jvm/jdks/default")"
export PATH="$(cygpath -u "${JAVA_HOME}")/bin:$PATH"
```

An executable cannot export variables into its parent shell; an existing
`JAVA_HOME`, earlier PATH entries, command caching or software that resolves
`JAVA_HOME` once can prevent immediate adoption and may need a refreshed shell.

## Host compatibility

- Windows requires an up-to-date Windows 10 or later. Older Windows versions
  are outside the supported scope, including when PowerShell 5.1 is installed.
- Detect OS, architecture and Linux libc. API values: `macosx`, `linux`,
  `linux-musl`, `windows`; `x86_64`, `aarch64`. Cygwin, MSYS2 and Git Bash
  target Windows JDKs; WSL targets Linux. glibc and musl are distinguished, a
  glibc-only JDK is never installed on musl, and undeterminable compatibility
  fails clearly. Emulated architectures are not chosen silently.
- JDK images only; `.tar.gz` and `.zip` only. Other installers are omitted.
- Unsupported host combinations fail with the detected platform.

## Storage

XDG conventions apply on every platform, including Windows and macOS. Only
absolute, nonempty overrides are honored (otherwise the fallback is used); a
missing usable `HOME` is an error, and the working directory is never an
implicit home. Windows Bash accepts absolute drive paths converted to POSIX
form.

| Purpose | Location |
| --- | --- |
| Installations | `${XDG_DATA_HOME:-$HOME/.local/share}/jvm/jdks/<id>/` |
| References | `.../jvm/jdks/default`, `.../jvm/jdks/<major>` |
| Private staging | `.../jvm/tmp/` (`jdk-<id>.*`, `remove-<id>.*`, `default.*`) |
| Configuration | `${XDG_CONFIG_HOME:-$HOME/.config}/jvm/config` |
| Metadata cache | `${XDG_CACHE_HOME:-$HOME/.cache}/jvm/` |

Clearing the cache never removes installations or the default. Paths with
spaces and shell metacharacters are handled everywhere; nothing is passed to
`eval` or sourced (manifests, API data, configuration, `release` files).

## Metadata index

The runtime base is `https://getjvm.dev/index`, which redirects over HTTPS to
`jbangdev.github.io/jdkdb-index` (redirects are followed). Discovery and
installation share one file per platform:

```text
/metadata/all/{os}/{arch}/jdk-latest.tsv
```

It lists the latest release per major for each distro and JVM implementation,
including EA rows the API returns (GA is preferred within a group). The
[OpenAPI definition](https://jbangdev.github.io/jdkdb-index/openapi.yaml)
documents the static files. No history index is fetched.

The TSV is UTF-8 with a header and these 15 columns, in order: `release_type`,
`os`, `architecture`, `image_type`, `jvm_impl`, `vendor`, `distro`,
`java_version`, `version`, `file_type`, `url`, `filename`, `size`, `sha256`,
`features`. The provider only appends columns at the end and populates every
field. Usage: `os`/`architecture`/`image_type` filter for the host and JDKs,
`jvm_impl` is display and GraalVM detection only, `distro`/`version`/
`java_version` build IDs and major matching, `file_type` selects the archive
format, `url`/`filename`/`size`/`sha256` drive installation, and `features`
supplies the `TYPE` display and a `musl` host check (not identity).

Discovery trusts the index: it does not validate headers, column counts,
populated fields, checksums, URLs or feature syntax, either fetched or cached,
skips only the header row, and prints each ID once (first row wins, with its
display fields) without comparing builds. Backslash escapes (`\\`, `\t`, `\r`,
`\n`) in unused text are left alone; literal tabs are field boundaries and CRLF
endings are stripped. Installation requires a unique row after the
archive-format preference.

### Cache

Each index lives under the cache directory keyed by exact URL (one
`all-<os>-<arch>-jdk-latest-v1` entry per platform), with URL, ETag,
Last-Modified and last-check metadata.

- A valid cache (matching URL/time metadata, nonempty body) younger than one
  hour (3600 s) is used without network access.
- Otherwise a conditional GET is sent: `If-None-Match` with the ETag preserved
  verbatim (including a weak `W/` prefix), or `If-Modified-Since` when only
  Last-Modified exists; validators are opaque. `304` reuses the cache and
  updates the check time; a `304` without a usable body is retried
  unconditionally. A nonempty `200` is published atomically (temporary file,
  then rename) with its validators and is not content-validated.
- Failed transfers and empty bodies never overwrite the cache. If a refresh
  fails and a valid cache exists it is used silently, without a warning. With no
  cache, a failed fetch is an actionable error, never an empty listing.
- Downloaders are detected, not assumed: Bash supports `curl` and `wget`
  (including non-GNU wget), falling back to an unconditional GET when
  conditional requests are unsupported. Curl uses 45 s (metadata) and 30 min
  (artifact) limits; wget a 15 s connect/read timeout with one attempt.
  PowerShell uses `HttpWebRequest` with equivalent behavior.

## Runtime requirements

- **Bash `jvm`**: one file, executable and runnable as `bash ./jvm`; LF line
  endings and a Bash shebang. Supports Bash 3.2 and later on Linux and macOS
  (no associative arrays or newer features). Windows support targets current
  Cygwin, MSYS2 and Git Bash versions; Bash 3.2 on Windows is outside the
  supported scope. The script uses Bash plus ordinary utilities and no Python,
  Perl, Ruby, Node.js or `jq`;
  no general JSON parser exists. GNU-only behavior is not assumed (`readlink
  -f`, `sort -V`, `stat`, `sed -i`, `mv -T`); capabilities are detected and
  missing ones give an actionable error. Required capabilities per command:
  `curl` or `wget`; `tar` with gzip for `.tar.gz`; `unzip` for `.zip`; a SHA-256
  tool; `cygpath` on Windows. `--help` and local commands need no network or
  archive tools when a usable local match exists. Bash uses `readlink` to
  follow launcher symlinks. The manager uses user-owned locations and sends no
  telemetry. Runtime dependencies are never installed automatically. Automatic
  JDK installation uses archives and never runs vendor installers.
- **PowerShell `jvm.ps1`**: a separate Windows-only entry point for Windows
  PowerShell 5.1 using built-in .NET only (no Bash, PowerShell Core features or
  packages). It follows the same selectors, configuration, storage layout, cache
  lifetime, manifest, defaults and offline-first policy. Paths are native
  Windows paths and directory junctions provide references. Platform-specific
  behavior is described below.
- **`jvm.cmd`**: a thin launcher for `cmd.exe` and double-click use. It runs
  the `jvm.ps1` beside it with `powershell.exe -NoProfile -ExecutionPolicy
  Bypass -File`, adds the leading `--cmd` output signal, forwards all user
  arguments and returns its exit code. It contains no parsing logic.
- Both entry points can run before any JDK is installed.

### PowerShell boundaries

- PowerShell can consume an unquoted `--` at a prompt. Separator-free exec
  invocation and a literal optional separator both work with the argument vector
  received by the script. A literal `--` intended for the child must be quoted.
- The `_` placeholder works through `-File` and `jvm.cmd`. Windows PowerShell
  5.1 rejects a standalone `-` among child arguments to `-File` before script
  entry; direct script invocation at a PowerShell prompt accepts that argument.
- `exec` starts `.exe`/`.com` directly. `.bat`/`.cmd` run through `cmd.exe`,
  which re-parses their arguments as it would without `jvm`. `.ps1` scripts run
  with `powershell.exe -NoProfile -NonInteractive -File` (Windows PowerShell
  5.1 from the system directory when the host has no `powershell.exe`), subject
  to the execution policy. An extensionless command, bare or path-qualified,
  prefers `.ps1` over the `PATHEXT` extensions, as PowerShell does.
- `exec` forwards child output as text lines through PowerShell streams. Output
  without a newline is delivered when the line completes or the child exits;
  this is not a byte-preserving or terminal-attached output path.
- ZIP extraction uses .NET and rejects symbolic links. `tar.gz` needs the
  Windows `tar.exe` and rejects links and special entries. Both are stricter
  than Bash, which preserves verified internal links.

## Tool installer

The standalone installers at `https://getjvm.dev/install.sh` and
`https://getjvm.dev/install.ps1` copy the tool into a project or install it
for the current user. Downloading and selecting a JDK are separate manager
commands. The installer URLs are unversioned. The version option selects the
tool release to install.

```text
install.sh [--version major.minor.patch]
           [--local | --user]
           [--path | --no-path] [--java | --no-java]
           [--shell bash|zsh|fish|csh|tcsh] [--profile /absolute/file]
           [--non-interactive]
install.sh --help
install.ps1 [-Version major.minor.patch] [-Path | -NoPath]
            [-Local | -User] [-Java | -NoJava] [-NonInteractive]
install.ps1 -Help
```

Options are unique; conflicting/unknown options and invalid versions exit 2
before downloads or directory creation. Profile requires an explicit shell.
Shell/profile options apply to all Bash hosts; PowerShell is Windows-only.
Help is offline.

Before downloading, interactive installation first asks where to install:
`1. Install locally` copies all three scripts into the current working directory
for inclusion in a Java project, without changing the environment;
`2. Install for your user` installs into HOME/.local/bin with the existing
optional PATH and JAVA_HOME setup. Enter selects option 2; invalid answers retry.
`--local`/`-Local` and `--user`/`-User` select a mode without this question.
Without a usable terminal, in noninteractive mode or on failed input, the
unspecified mode remains user installation. Bash reads this question from
`/dev/tty`, never bootstrap stdin. Local mode ignores environment/shell/profile
setup choices after validating their syntax and asks no further questions.

Versions have exactly three numeric dotted components, each `0` or a positive
integer without leading zeros. Exit 0 means the tool and any requested setup
succeeded (optional setup may be declined); operational failure exits 1. If
setup fails after publication, the tool remains installed and the diagnostic
identifies this partial success.

### Downloads and placement

Without a version, read `https://getjvm.dev/latest.txt` once and validate its
single version (optional final LF). Pin all payload requests to
`https://github.com/codejive/jvm/releases/download/v<VERSION>/<ASSET>`.
Explicit versions bypass latest.txt. Release URLs use HTTPS.
Bash supports curl or wget and sha256sum/shasum/openssl;
PowerShell uses built-in .NET with TLS 1.2 support. Both installers download
`jvm.tar.gz.sha256` and `jvm.tar.gz`. The checksum file contains only one
64-digit hexadecimal SHA-256 digest (optional final LF), with no filename;
the publisher emits lowercase hex and one final LF. Verify the compressed
archive before extraction, then unpack it into private temporary storage with
`tar -xzf`, then copy the scripts directly to the destination. The archives are
project-produced and trusted after checksum verification; installers do not
inspect entry names, counts, types or payload sizes. The publisher produces
`jvm`, `jvm.ps1`, `jvm.cmd` and `latest.txt` at the archive root.
The archived `latest.txt` is an exact copy of `web/latest.txt`, matching the
standalone release asset. Installers copy only scripts to the destination.
The installers require the archive even for a pinned release.
There is no JSON parsing or execution of downloaded tool scripts.
Checksums detect inconsistent or corrupt release content; they share the HTTPS
publisher trust channel and are not independent signatures.

Bash needs `tar` with gzip support; PowerShell uses the built-in `tar.exe`, first
looking in the Windows system directory, then on PATH. A missing extractor
fails before downloads. The supported Windows baseline includes
[tar.exe](https://learn.microsoft.com/en-us/windows/tar).

Downloads use the standard redirect handling of curl, wget or .NET WebClient.
Curl restricts protocols to HTTPS; wget and WebClient use their built-in redirect
policies. There is no custom redirect parser. PowerShell enables TLS 1.2.

The user-install destination is resolved HOME/.local/bin, independent of
XDG_DATA_HOME.
Local installation instead uses the current working directory and copies all
three exact-byte scripts on every supported host; Bash makes `jvm` executable.
Both modes retain the same HOME/data-root validation and shared JDK inventory.
Bash requires absolute HOME; PowerShell uses HOME, falling back to USERPROFILE
only when HOME is absent, and requires a native absolute path. Relative home
values are errors. Data storage follows the existing absolute XDG override and
fallback policy. Newline, CR, tab and PATH-separator paths are rejected before
mutation (Bash also rejects semicolons for Windows interoperability). Bash
user installation ships only `jvm` with executable permissions on Linux and
macOS. On Windows, both installers ship all three exact-byte scripts. On Git Bash, MSYS2 and
Cygwin, `install.sh` uses
the same direct file copying and shell-profile setup as on Unix. It requires
`cygpath` for native HOME/data-root inputs and emits native forward-slash
JAVA_HOME with a POSIX PATH entry. It never invokes PowerShell or changes the
Windows registry. This installation configures the selected shell environment;
users wanting native Windows installation and registry setup run `install.ps1`
from PowerShell separately. No PowerShell source is embedded in `install.sh`.

### Direct installation and failures

Download and extract in a unique temporary directory under `${TMPDIR:-/tmp}`
for Bash or the Windows temporary directory (`%TEMP%`) for PowerShell. Create
the destination and copy the required scripts directly there, overwriting
existing copies. Bash makes `jvm` executable. Each invocation downloads and
copies again; there is no installed-version check, ownership record, per-file
hash inventory, lock, destination-side staging, history or recovery journal.
Temporary downloads and extracted files are cleaned up on ordinary exit.

A download, checksum or extraction failure occurs before copying. A copy failure
can leave a partial installation; fix the cause and rerun. There is no atomic
replacement or rollback of installed scripts. Installers do not create or consult
`jvm/tool-install/` and do not migrate or remove old installer state.

Consented environment edits retain rollback only for the current invocation:
Bash keeps temporary profile copies in its work directory and PowerShell keeps
raw registry values/types in memory. A failing environment-edit step attempts
to restore that step; completed earlier steps and copied tool scripts remain.
No permanent profile backups, registry snapshots or installation logs are kept.
Abrupt termination does not trigger recovery on a subsequent invocation.

### Persistent environment setup

User installation's tool PATH and default-Java setup have independent consent.
Positive options consent to the corresponding changes; negative options suppress them. Otherwise
show a shared introduction listing the shell startup files or user environment
variables (HKCU\Environment), then explain each choice in terms of its effect
in future terminals. Show the added paths and current/new JAVA_HOME. Both
questions use `Enable this? [Y/n]`; an empty answer accepts setup, while a
failed read never consents. Both no descriptions say `leave your environment
settings unchanged`. Bash reads `/dev/tty`, never the piped bootstrap stdin.
Without a
usable terminal, or in noninteractive mode, unspecified setup is skipped with
manual instructions. An unknown shell skips optional setup but fails explicitly
requested setup. After setup, inspect only the managed JDK inventory without
executing Java or
downloaded scripts. Count safe ordinary installation directories with usable
java/javac launchers, including installations without manifests; exclude links,
reserved reference names and invalid layouts. If none exist, print `No JDK is
installed yet. Install one with:` followed by `jvm install`. This check never
creates JDK storage or selects/installs a JDK. Local mode performs the same
inventory check, but suggests `./jvm install` in Bash and `.\jvm install` in
PowerShell. If a usable JDK is found, print `See your currently installed JDKs
with:` followed by `jvm list` for user installation, `./jvm list` for local
Bash installation, or `.\jvm list` for local PowerShell installation.
End with `Setup complete.` and
show the new-terminal reminder only when environment settings changed.
An already-correct managed setup avoids repeated prompts and
edits. The Bash installer compares managed setup text using Bash itself; it
does not require `cmp` or `diff`. Current process PATH membership alone is not
persistent Unix setup.

Bash uses separate `# >>> jvm path >>>`/`# <<< jvm path <<<` and
`# >>> jvm java >>>`/`# <<< jvm java <<<` blocks containing literal resolved
paths and native shell syntax, with whole-entry PATH deduplication. JAVA_HOME
names the stable data-root `jvm/jdks/default`, even before a default exists;
its bin directory and the tool bin are separate entries. No GRAALVM_HOME edits,
network requests, JDK execution or inventory scans occur at startup.

- Bash: `.bashrc` and the first existing readable `.bash_profile`, `.bash_login`,
  `.profile`; absent all three, create `.profile`. Generated content is POSIX
  compatible, so no higher-priority login file hides an existing profile.
- Zsh: `.zshrc` beneath exported ZDOTDIR or HOME; show the assumed path. Use
  `--profile` if startup code sets an unexported/custom ZDOTDIR.
- Fish: XDG_CONFIG_HOME (fallback HOME/.config) `fish/conf.d/jvm.fish`;
  unowned existing files conflict. Explicit profile overrides are supported.
- Csh/tcsh: `.cshrc`, or existing `.tcshrc` for tcsh; native `path` list and
  `setenv` syntax handle initially unset variables. Literal paths use single
  quotes with explicit apostrophe/history escaping; PATH-list comparisons use
  quote-protected (`:q`) shell-variable expansions to preserve metacharacters.
  Iterate PATH entries by index: legacy BSD csh's `foreach` re-expands its
  loop-variable values, so it cannot safely carry literal backticked entries.
  Legacy BSD csh expands inherited HOME before processing options or profiles;
  HOME values containing backticks/glob syntax can execute text or crash that
  shell before setup is read. Use tcsh for such homes. Generated setup still
  treats metacharacters in tool/data paths literally. This upstream boundary
  was inspected on 2026-11-04 in
  [`csh.c`](https://github.com/openbsd/src/blob/master/bin/csh/csh.c) and
  [`set.c`](https://github.com/openbsd/src/blob/master/bin/csh/set.c).

Profile contents outside managed blocks and permissions are preserved where
practical (a missing trailing newline is normalized); original bytes are kept
temporarily for rollback during setup. Duplicate/corrupt markers stop setup. Symlink profiles are refused;
select the resolved target explicitly with `--shell` and `--profile`.

PowerShell modifies only HKCU\Environment. Read raw values without expansion and
preserve REG_SZ/REG_EXPAND_SZ kinds and untouched PATH tokens, including empty
entries; never persist the merged process PATH or use setx. Tool setup adds the
concrete native tool directory; Java setup sets JAVA_HOME and adds the native
stable-default bin entry. Whole-entry comparison is case-insensitive and
recognizes expandable references; new entries contain no quotes. Broadcast an
environment-change notification after writes. Report observed machine Java
shadowing without changing machine PATH. No PowerShell profile edits occur.

Open a fresh terminal application/IDE afterwards; a new tab in an old host may
still inherit stale values. Later startup statements may override setup, and
not every GUI/noninteractive process reads these profiles. Manual removal is
documented in README: remove the installed scripts and selected managed
profile blocks or registry entries, preserving JDKs/config/cache and unrelated
environment settings.

## Open items

Today `25` selects exactly major 25 and `25+` accepts later majors. One open
question is whether `25` should express the minimum and `25!` the exact
major. Shell quoting of `!`, distro-qualified selectors and per-major defaults
would affect that choice.
