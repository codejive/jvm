#!/usr/bin/env bash
# Exercise release preparation in a disposable copy of the release inputs.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
temp=$(mktemp -d "${TMPDIR:-/tmp}/jvm-release-version.XXXXXXXX")
trap 'rm -rf -- "$temp"' EXIT
cd "$temp"
mkdir -p source/tools source/tests source/web
files=(jvm jvm.ps1 README.md RELEASE_NOTES.md tests/powershell.ps1 web/latest.txt)
for file in "${files[@]}" tools/update-release-version.sh; do
    cp -p "$root/$file" "source/$file"
done
old=$(cat source/web/latest.txt)
new="1$old"
printf '\nHistorical example: %s\n' "$old" >> source/README.md
run_update() { "$BASH" source/tools/update-release-version.sh "$@"; }

cp -R source original
if run_update 01.2.3; then exit 1; fi
diff -r original source
# A missing reference late in the checklist must fail before editing any file.
printf '# Draft\n' > source/RELEASE_NOTES.md
cp -R source broken
if run_update "$new"; then exit 1; fi
diff -r broken source
cp original/RELEASE_NOTES.md source/RELEASE_NOTES.md

run_update "$new"
grep -Fx "VERSION=$new" source/jvm
grep -Fx "\$script:Version = '$new'" source/jvm.ps1
grep -F "\$request.UserAgent = 'jvm/$new'" source/jvm.ps1
grep -F -- "--version $new " source/README.md
grep -F -- "-Version $new " source/README.md
grep -Fx "Historical example: $old" source/README.md
grep -F "'jvm $new' 'Version output mismatch.'" source/tests/powershell.ps1
grep -Fx "# v$new" source/RELEASE_NOTES.md
grep -Fx "Changes since v$old:" source/RELEASE_NOTES.md
printf '%s\n' "$new" | cmp - source/web/latest.txt
cp -R source updated
run_update "$new"
diff -r updated source
