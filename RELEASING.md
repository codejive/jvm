# Releasing jvm

## Requirements

- Git and GitHub CLI (`gh`), authenticated with permission to push tags and run
  workflows in `codejive/jvm`.
- A new `major.minor.patch` version, with no leading zeros. Never reuse a
  published version or replace its assets.
- GitHub Actions enabled, including permission for the release workflow to
  create releases.
- For Pages: select **GitHub Actions** in Settings → Pages and allow deployment
  from the default branch in the `github-pages` environment.

## Release process

The [release workflow](.github/workflows/release.yml) runs the offline test
matrix against the tagged revision, creates a draft with all three assets,
then publishes it. The [packager](tools/package-release.py) preserves the
script bytes and normalizes archive metadata so identical inputs produce the
same archive and digest.

The [Pages workflow](.github/workflows/pages.yml) publishes the default
branch's `web/` directory directly at the site root. Changes to `web/` or
the Pages workflow trigger deployment, as does a manual dispatch. The workflow
rejects stale queued revisions. Pages publishes `web/latest.txt` as supplied,
independently of the release workflow, so publish the named release before
deploying its pointer.

### Before tagging, update and verify the release version

Prepare the release on a branch so the default branch continues to serve the
published version through Pages. From the repository root, run the
[version updater](tools/update-release-version.sh) with the new bare
`major.minor.patch` in place of `VERSION`:

```sh
bash tools/update-release-version.sh VERSION
git diff
```

Review the runtime versions, PowerShell HTTP User-Agent and version test,
both pinned README installation examples, and `web/latest.txt`. The updater
also sets the [release notes](RELEASE_NOTES.md) heading and uses the prior
heading for “Changes since”. Verify that baseline against the previous tag
and edit the notes to describe the new release.

From the repository root, replace `PREVIOUS_VERSION` with the old bare version
and review every match in tracked files for a missed release reference:

```sh
git grep -n -F -e 'PREVIOUS_VERSION' -- .
```

JDK versions, installer test fixtures and historical verification records can
legitimately contain the old number. Review matches in context. Commit and
review the complete version update before tagging.

### Tag and publish

Replace `VERSION`, `REVIEWED_COMMIT` and `DEFAULT_BRANCH` in the commands below.

1. Tag the reviewed version-update commit and push the tag:

   ```sh
   git tag vVERSION REVIEWED_COMMIT
   git push origin refs/tags/vVERSION
   ```

2. Start the release workflow:

   ```sh
   gh workflow run release.yml --repo codejive/jvm --ref DEFAULT_BRANCH -f tag=vVERSION
   ```

3. Wait for the workflow to pass and the release to be published. Confirm that
   it contains `jvm.tar.gz`, `jvm.tar.gz.sha256` and `latest.txt`. If publication
   fails, inspect and remove any incomplete draft before retrying.
4. Merge the reviewed changes into the default branch. Changes to `web/`
   automatically publish Pages. To publish manually:

   ```sh
   gh workflow run pages.yml --repo codejive/jvm --ref DEFAULT_BRANCH
   ```

5. Confirm `https://getjvm.dev/latest.txt` shows the released version and that
   `/install.sh` and `/install.ps1` are available. Test the README installation
   commands in a disposable home before announcing the release.
