# v0.2.2

Prepared release notes; publication is pending.

Changes since v0.2.1:

- Use a matching JDK from `PATH` or `JAVA_HOME` with `home`, `env` and `exec`.
  Select either source explicitly with `path` or `home`.
- Show JDK home directories with `jvm list -h`.
- Fix PowerShell archive staging and manifest publication when a command
  needs to install a missing JDK.
- Add a Bash updater for maintainers to synchronize release versions before tagging.

The standalone installers and website are published separately from the
versioned runtime scripts. Release assets remain `jvm.tar.gz`,
`jvm.tar.gz.sha256` and `latest.txt`.
