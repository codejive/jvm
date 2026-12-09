# JDK matching from PATH and JAVA_HOME

Implementation handoff, 2026-12-09. This is a proposed change to the Bash and
Windows PowerShell entry points. Read [AGENTS.md](AGENTS.md) and
[SPEC.md](SPEC.md) before implementing it.

## What users should see

`jvm home 21+`, `jvm env 21+`, and `jvm exec 21+ -- java -version` should
prefer a matching JDK already in the caller's environment. Apply the same rule
to a selector from project or user configuration, including `exec _`. Use the
existing global default when there is no explicit or configured selector. If
the global default is absent, apply the new matching rules to the fallback major.

| Selector | PATH | JAVA_HOME | Managed | Expected selection |
| --- | --- | --- | --- | --- |
| `21+` | 25 | 21 | 26 | `path` (25) |
| `21+` | 21 | 25 | 26 | `home` (25) |
| `21+` | 25 | another 25 | 26 | `path` (25) |
| `21..24` | 25 | 21 | 23 | `home` (21) |
| `21` | 25 | absent | 21 | Managed 21 |
| `temurin-21+` | 25, no manifest | absent | Temurin 21 | Managed Temurin 21 |

Within the environment, choose the highest matching Java major. PATH breaks
a same-major tie. A qualifying environment JDK wins even when a managed JDK
has a higher matching major. Preserve exact managed directory-name precedence
except for the two reserved aliases below. For an exact major, retain the
existing error for a broken per-major reference. For other managed matches
and genuine misses, use the existing selection, ambiguity and auto-install rules.

### Direct selectors and listing

- Reserve `path` and `home` in `list`, `home`, `env`, and `exec`. For example,
  `jvm home path` prints the physical JDK home behind the active PATH launcher,
  and `jvm exec home -- javac -version` uses the JDK at JAVA_HOME. A direct
  alias needs usable launchers only. If its source is absent or unusable, exit
  1 with a source-specific diagnostic and empty stdout. This is a terminal
  miss, including for `list path` when the entire inventory is empty.
- In `jvm list [selector]`, show the eligible `path` row first, then `home`,
  then managed JDKs in descending numeric Java major order. Within a major,
  prefer newer versions using a simple comparison suitable for each script.
  Minor differences in patch, build, and early-access ordering are acceptable.
  Put managed entries with unknown versions last. Preserve diagnostic rows and
  the existing empty-list behavior when all three sources are empty.
- List each alias even if both resolve to one physical home or to a managed
  installation. Evaluate that home once for selection where practical. Show
  the physical path in a trailing `JDK HOME` column so users can identify each
  row, including a managed directory literally named `path` or `home`. For
  such collisions, direct alias lookup selects the environment source and the
  unfiltered list shows both rows. Keep default markers on the managed rows.
- Version and distro filters apply to environment rows too. A usable source
  with unknown version appears in unfiltered and direct-alias listings.
  Leave unknown metadata cells empty. Use the existing managed-only semantics
  for `install`, `uninstall`, and `default`, and the index for `available`.

## Implementation sequence

1. Discover the inherited JAVA_HOME and the first external `java` executable
   on the inherited PATH. Resolve launcher links and directory links or
   junctions to the physical home. Reuse host-specific layout checks for
   `bin/java` and `bin/javac`. Skip JREs, stale paths and opaque shims whose
   home cannot be established. Handle paths with spaces, macOS
   `Contents/Home`, and native versus POSIX paths on Windows. Inspect files
   without executing launchers or scanning for additional JDKs later on PATH.
2. Read the existing `.jvm-manifest` format. A valid external manifest supplies
   the distro, Java version, implementation and full ID for matching, even
   when its containing directory was renamed. Preserve directory-name
   validation for managed manifests. With a missing or invalid external
   manifest, read `JAVA_VERSION` from the JDK's `release` file as literal
   data, including legacy `1.8` versions. This enables unqualified major and
   range matches. Distro and full-ID matches require a valid manifest.
3. Trace dispatch through `ensure_installed` and `resolve_home` in [jvm](jvm),
   and `Resolve-Selection` and `Resolve-Home` in [jvm.ps1](jvm.ps1). Both
   dispatchers currently reduce a selection to a managed ID. Carry the
   selected physical home and metadata to the caller so an alias cannot be
   reinterpreted as a child of `jdks/`. Keep the original selector for
   `env` usage output and the existing stable-link rules for managed
   major/default results. Recognize links back into the managed inventory.
   Keep `exec` on a physical home and use manifest metadata for GraalVM
   environment handling. A successful environment match requires no network,
   cache writes, installation, or default updates.
4. Combine environment and managed rows at the listing command. The inventory
   readers also serve removal and default replacement. Keep those callers
   scoped to managed installations. Limit display sorting to listing so it
   cannot change range selection or default replacement.
5. Update [SPEC.md](SPEC.md), [README.md](README.md), and both scripts' help
   with the implemented behavior and examples. Keep Bash 3.2 and Windows
   PowerShell 5.1 compatibility and the existing runtime dependency limits.

## Acceptance checks

- Extend the offline Bash and PowerShell harnesses using temporary HOME/XDG,
  controlled PATH and JAVA_HOME, fake transfers and fixture JDKs. Isolate
  existing selection tests from the developer's or CI runner's active Java.
- Exercise the table above through public commands. Cover a matching external
  manifest in a renamed directory, missing and malformed manifests, a legacy
  release file, unknown version, and a PATH shim or JRE masking a later JDK.
  Check direct aliases, configured selectors and the missing-alias exit path.
- Verify list order with both aliases and managed majors 8, 21 and 25. Check
  filtered order, duplicate physical homes, reserved-name collisions, unknown
  versions and both aliases absent. Assert alias placement and numeric major
  order across implementations. Allow variation within a major.
- Verify that `home`, the exports from `env`, and the child started by `exec`
  identify the same selected JDK. Cover links, spaces, and a managed default
  exposed through JAVA_HOME or PATH. Check for zero transfer calls or managed
  storage changes on an environment hit. Retain the existing managed command
  regression checks and successful auto-install on a genuine ordinary miss.
- Follow [tests/README.md](tests/README.md) and the verification rules in
  AGENTS.md. Report the checks actually run and any unverified platforms.
