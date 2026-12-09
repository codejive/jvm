#!/usr/bin/env bash
# Prepare the tracked version references for a jvm release.
set -eu
export LC_ALL=C

number='(0|[1-9][0-9]*)'
version_re="$number\.$number\.$number"
if [[ $# != 1 || ! $1 =~ ^$version_re$ ]]; then
    echo "Usage: bash tools/update-release-version.sh major.minor.patch (no leading zeros)" >&2
    exit 2
fi
version=$1
cd "$(dirname "$0")/.."
stage=$(mktemp -d .release-version.XXXXXXXX)
trap 'rm -rf -- "$stage"' EXIT
trap 'exit 1' HUP INT TERM

files=(jvm jvm.ps1 README.md tests/powershell.ps1 RELEASE_NOTES.md web/latest.txt)
mkdir -p "$stage/tests" "$stage/web"
for file in "${files[@]}"; do
    cp -p "$file" "$stage/$file"
done

# Each pattern identifies one release field. Keep its surrounding text verbatim.
update_field() {
    local file=$1 prefix=$2 suffix=$3 value=$4
    local pattern="($prefix)[0-9]+\.[0-9]+\.[0-9]+($suffix)"
    if [[ $(grep -Ec "$pattern" "$stage/$file") != 1 ]]; then
        echo "$file: expected one release reference matching $pattern" >&2
        exit 1
    fi
    sed -E "s~$pattern~\\1${value}\\2~" "$stage/$file" > "$stage/edited"
    cat "$stage/edited" > "$stage/$file"
}

update_field jvm '^VERSION=' '$' "$version"
update_field jvm.ps1 "^\\\$script:Version = '" "'$" "$version"
update_field jvm.ps1 "^[[:blank:]]*\\\$request\\.UserAgent = 'jvm/" "'$" "$version"
update_field README.md '^curl .*getjvm\.dev/install\.sh .* --version ' '([[:blank:]]|$)' "$version"
update_field README.md '^& .*jvm-install\.ps1" -Version ' '([[:blank:]]|$)' "$version"
update_field tests/powershell.ps1 "Invoke-JvmTest @\\('--version'\\)\\) 'jvm " "'" "$version"

previous=$(sed -nE "1s/^# v($version_re)$/\\1/p" RELEASE_NOTES.md)
if [[ -z $previous ]]; then
    echo 'RELEASE_NOTES.md: expected a version heading on the first line' >&2
    exit 1
fi
update_field RELEASE_NOTES.md '^# v' '$' "$version"
if [[ $previous != "$version" ]]; then
    update_field RELEASE_NOTES.md '^Changes since v' ':$' "$previous"
fi
printf '%s\n' "$version" > "$stage/web/latest.txt"

# Publish only after all references have been found and prepared.
for file in "${files[@]}"; do
    if ! cmp -s "$file" "$stage/$file"; then
        mv -f "$stage/$file" "$file"
        printf 'Updated %s\n' "$file"
    fi
done
