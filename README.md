# jvm - Java Version Manager

`jvm` installs, manages and runs different JDKs on a user's system. It finds
compatible JDK builds, downloads and verifies them, keeps them in user storage
and lets you pick which one to use, either persistently or per command.

`home`, `env` and `exec` can use JDKs from PATH, `JAVA_HOME` or the managed
inventory offline. An ordinary selector automatically installs a JDK when it
finds no local match. `default set <selector>` works with managed JDKs and
installs one when needed.

**The scripts are small, have no dependencies and are meant to be copied into
your Java projects.** `jvm` (Bash), `jvm.ps1` (native Windows PowerShell 5.1)
and `jvm.cmd` (Windows launcher) need no Java, no package manager and no
runtime installation step. That gives you a sure-fire way for your users to
build and run your project, even when they don't have Java installed.

On Linux and macOS, the Bash script supports Bash 3.2 and later. Windows requires
an up-to-date Windows 10 or later; use current Git Bash, MSYS2 or Cygwin, or
Windows PowerShell 5.1.

## Using it in your projects

Copy the three scripts `jvm`, `jvm.cmd` and `jvm.ps1` to the root of your
project, keeping the embedded MIT license notices intact. You can keep your
project's own license. Tell your users they can run your application by simply
typing:

```sh
./jvm x 25+ your_app
```

This runs `your_app` with a matching JDK (Java 25 or newer), downloading
and installing Temurin if no installed JDK matches. Use `.\jvm.cmd` on Windows
outside Bash.

There are of course ways to make this easier, but they would either require the user to install `jvm`, install `java` or to at least temporarily change their environment. The beauty of the above command is that it can be copy & pasted and will always work.

## Using it in your scripts

Add one line near the start of your script to ensure Java 25 or newer is
available, installing a matching JDK if needed. It sets `JAVA_HOME` and updates
`PATH` so subsequent commands in your script can use Java.

On Linux and macOS (Bash):

```sh
eval "$(./jvm env 25+)"
```

On Windows (PowerShell):

```powershell
Invoke-Expression (& .\jvm env '25+')
```

## Neat Trick (Runnable .java files)

Take a look at the [hello.java](./hello.java) file, it has this strange line at
the top of the file which, on Linux and Mac, tells your shell how to run the code.

```java
///usr/bin/env ./jvm x 25+ java "$0" "$@" ; exit $?
void main() {
    IO.println("Hello, World!");
}
```

And then you simply run it like:

```sh
./hello.java
```

(PS: don't forget to make the file executable first with `chmod +x hello.java`)



Now, you could already do this without `jvm`, but the nice thing is that now it
will even work for people who don't have Java installed. And it will even make
sure it's the correct version!


## What versions are available

```sh
jvm available
```

Will show you a (long) list of available JDKs from just about any vendor you
can think of. The list looks a bit like this:

```tsv
26.0.2.1+1-temurin              temurin                 26.0.2.1+1                      hotspot
25.0.5+8-temurin                temurin                 25.0.5+8-LTS                    hotspot
24.0.2+12-temurin               temurin                 24.0.2+12                       hotspot
23.0.2+7-temurin                temurin                 23.0.2+7                        hotspot
```

The list will only show the latest version for each major version for that
distribution/vendor.

The first column is the ID of the JDK and can be used if you want to select a
very specific JDK. But most of the time you can simply refer to it by it's
distro name and version number, eg. `temurin-24`.

## Selecting versions

You can refer to JDKs, either installed or available for installation in
several ways:

- **Number**, eg `25`, which refers to the JDK's major version number (the
major version of 26.0.2.1+1 is 26). It will select a JDK that has that same
version.
- **Number+**, eg `24+`, will select a JDK that has _at least_ that version.
So 24 will match, but so will 25 or 27.
- **Distro-number**, eg `temurin-25`, will select a JDK with that version
from the given distrubution.
- **Distro-number+**, eg `temurin-24+`, as before but now for a JDK from the
given distribution that has _at least_ that version.

For `home`, `env` and `exec`, a matching JDK from PATH or `JAVA_HOME` wins
over managed version matches, even when the managed JDK is newer. If both
environment sources match, the higher Java major wins and PATH breaks a tie.
An exact managed ID keeps its precedence. An external JDK can match an
unqualified version using its `release` file. Distro and full-ID matches
require a valid `.jvm-manifest`.

Use the direct selectors `path` and `home` to choose a specific environment
source. They only need usable Java and Javac launchers.

```sh
jvm list -h 21+
jvm home path
jvm exec home -- javac -version
```

`list` shows `path`, then `home`, then managed JDKs by descending Java
major. Add `-h` to show the physical path for each row in the `JDK HOME`
column, including when both aliases point to the same installation.

Btw, in many cases you don't even need to specify a version; `jvm` also keeps
"defaults" for each version and globally (see the `default` command), so it
can select a proper JDK for you. Or you can use the configuration file that
is explained in the next section.

## Don't Repeat Yourself

To avoid repeating the JDK version in every command, add a `.jvmrc` file to the
project root (see [Configuration](#configuration)):

```
java=25+
```

At which point any commands that expect a version will now use the one defined
in that file, eg:

```sh
jvm home
```

Will now show the path to a JDK 25 or newer installation, installing one if
none is available.

## Using it installed

Just go to [getjvm.dev](https://getjvm.dev) and follow the instructions to
install!

For a more thorough explanation, keep reading:

The installer can be used to install either a local project copy or
installation for your user account in `~/.local/bin`:

```sh
# Linux, macOS, Git Bash, MSYS2 or Cygwin:
curl -fsSL https://getjvm.dev/install.sh | bash

# Install without prompts and add jvm to PATH:
curl -fsSL https://getjvm.dev/install.sh | bash -s -- --path --no-java --non-interactive

# Install a specific version:
curl -fsSL https://getjvm.dev/install.sh | bash -s -- --version 0.2.2 --no-path --no-java
```

Windows PowerShell:

```powershell
iex (irm 'https://getjvm.dev/install.ps1')

# Install a specific version with options:
irm 'https://getjvm.dev/install.ps1' -OutFile "$env:TEMP\jvm-install.ps1"
& "$env:TEMP\jvm-install.ps1" -Version 0.2.2 -Path -NoJava -NonInteractive
```

The first question offers two choices:

1. **Install locally:** copy all three scripts into the current directory,
   without changing your environment. Useful for including `jvm` in a Java project.
2. **Install for your user:** install in `~/.local/bin`, then optionally add
   `jvm` to PATH and make its default Java available in your terminals.

You can also choose explicitly:

| Setup | Bash | PowerShell |
| --- | --- | --- |
| Install in the current directory | `--local` | `-Local` |
| Install for your user | `--user` | `-User` |
| Add jvm to PATH | `--path` | `-Path` |
| Set up default Java | `--java` | `-Java` |
| Skip either setup | `--no-path`, `--no-java` | `-NoPath`, `-NoJava` |
| Skip prompts | `--non-interactive` | `-NonInteractive` |

Without prompts, user installation is the default and setup is skipped unless
explicitly requested. Local mode always skips environment setup. The Bash
installer configures your selected shell, including on Windows. Use the
PowerShell installer to configure your Windows user environment.

For Bash, Zsh, Fish, csh or tcsh, choose a shell with `--shell bash` (or another
supported name). Use `--profile /absolute/file` with `--shell` to choose a
custom startup file. Other shells require manual setup.

Open a **fresh terminal application or IDE** after setup. Then install Java:

```sh
jvm install
jvm x _ java -version
```

You can enable default-Java setup before installing your first JDK. Rerun the
installer to update `jvm`, or use `--version` / `-Version` to choose a release.

You can also copy the scripts manually to a directory on your PATH:

```sh
mkdir -p ~/.local/bin
cp jvm jvm.cmd jvm.ps1 ~/.local/bin/
chmod +x ~/.local/bin/jvm
```

With a manual copy, add that directory to PATH yourself.

To make the default JDK available in every shell, add this once to your shell
profile:

```sh
# Unix
export JAVA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/jvm/jdks/default"
export PATH="$JAVA_HOME/bin:$PATH"

# Git Bash / Cygwin / MSYS2
export JAVA_HOME="$(cygpath -m "${XDG_DATA_HOME:-$HOME/.local/share}/jvm/jdks/default")"
export PATH="$(cygpath -u "${JAVA_HOME}")/bin:$PATH"
```

### Removing the user-wide tool

Remove `~/.local/bin/jvm` on Linux/macOS, or `jvm`, `jvm.ps1` and `jvm.cmd`
from the corresponding `.local/bin` directory on Windows. Preserve JDKs,
configuration and cache directories if you want to keep using them.

For Bash setup, remove only the `# >>> jvm path >>>` / `# <<< jvm path <<<` and
`# >>> jvm java >>>` / `# <<< jvm java <<<` blocks from the profiles the
installer reported. Leave all surrounding user content; remove Fish's
`jvm.fish` only if those blocks are its entire content.

For PowerShell setup, open the Windows user Environment Variables editor and
remove the PATH entries added for `jvm` and its default Java. Remove JAVA_HOME
if it still points to that default and you want Java setup removed. Leave your
other settings unchanged, then restart your terminal application or IDE.
Project copies continue to work independently.

## Usage

```
jvm <command> [options] [selector]
```

| Command | Purpose |
| --- | --- |
| `available`, `a [-t] [selector]` | Show compatible JDKs available to download |
| `install`, `i [-d] [-v] [selector]` | Download, verify and install a JDK (`-d` selects the global default; `-v` selects its major default) |
| `uninstall`, `u <selector>` | Remove an installed JDK |
| `list`, `l [-h] [selector]` | Show environment and managed JDKs offline (`-h` includes their physical homes) |
| `default [<major>]`, `d [<major>]` | Query the global or per-major default offline |
| `default set [<major>] <selector>`, `d set [<major>] <selector>` | Set the global or per-major default, installing if needed |
| `home`, `h [selector]` | Print the selected JDK home, installing if needed |
| `env`, `e [-f] [selector]` | Print shell exports for the selected JDK, installing if needed |
| `exec`, `x <selector> [--] <command> [args...]` | Run a command with the selected JDK, installing if needed |

`exec` and `x` require a selector. Use `_` to resolve project `java`, then user
`java`, then the global default, then Java 25. Configuration errors, failed
configured selections and unusable defaults are errors. The `_` placeholder is
exclusive to exec; it is not a configuration value. Other commands give it no
placeholder meaning and retain their existing exact-directory ID rules.

On Windows, `jvm.ps1 env` prints PowerShell assignments for `iex`. The
`jvm.cmd` launcher requests CMD assignments using a leading `--cmd` signal.
Run `jvm.cmd env temurin-21`, then copy and paste the printed lines into your
CMD window. The PATH statement uses `%PATH%` to retain your current PATH.

`home` and `env` use the same precedence when their selector is omitted.
Configured selectors use the same environment matching as explicit selectors.
`jvm default` queries the global default; `jvm default 21` queries Java 21.
After `set`, one argument is a selector (`jvm default set 21` sets the global
default using selector `21`); two arguments are a scope major and selector
(`jvm default set 21 temurin-21` sets the Java 21 default). A scope is a positive
integer without leading zeros, and the selected JDK must match that major.
Queries never install. The `d` alias uses the same grammar.

One optional `--` immediately after the exec selector is skipped. The command
must be nonempty; it and every later argument are forwarded unchanged.

Selectors are a major (`21`), a distro (`temurin`, for `available`/`list`), a
distro-major (`temurin-21`) or a full installed ID. Ranges such as `21+`,
`21..26` and `temurin-21+` are also accepted, except for `uninstall`.

Examples:

```sh
jvm available temurin              # what can be installed
jvm install                        # install the default JDK (Temurin 25)
jvm i -d temurin-21                # install Temurin 21 and make it the default
jvm i -v temurin-25                # install Temurin 25 and select its major default
jvm i -d -v temurin-25             # select both defaults (major first, then global)
jvm list                           # what is installed
jvm default set 21 temurin-21      # set the default for Java 21
jvm home 21                        # print JDK 21's home, installing if needed
eval "$(jvm env temurin-21)"       # use Temurin 21 in the current shell
jvm x 21..26 java -version         # run with the highest matching JDK
jvm x _ java -version              # use configuration/default selection
jvm uninstall temurin-21
```

### Configuration

Optional `key=value` lines, read from `./.jvmrc` and then
`$XDG_CONFIG_HOME/jvm/config` (or `~/.config/jvm/config`):

- `java=21+` selects the Java major or range.
- `distro=graalvm-community` selects the distribution.

A command-line selector overrides the project file, which overrides the user
file. Configuration does not affect `default`, `available`, `list`, `uninstall`
or help. Run `jvm --help` for the full reference, and see [SPEC.md](SPEC.md) for
the detailed behavior.

## License

[MIT](LICENSE). The runtime scripts and standalone installers include the full
license notice so it travels with copied files. Preserve these notices when
redistributing copies or substantial portions, including modified versions.
Downloaded JDKs remain subject to their respective licenses.
