#!/usr/bin/env bash
# Offline home/env contract checks; platform adapters are simulated.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
BASH_BIN=$BASH
TEMP=$(mktemp -d "${TMPDIR:-/tmp}/jvm-home-env.XXXXXXXX")
TEMP=$(cd "$TEMP" && pwd -P)
trap 'rm -rf -- "$TEMP"' EXIT
trap 'exit 1' HUP INT TERM
export MSYS=winsymlinks:nativestrict
mkdir -p "$TEMP/project with spaces"
cd "$TEMP/project with spaces" || exit 1
export HOME="$TEMP/home" XDG_DATA_HOME="$TEMP/data spaces '\$dollar\`tick & (stuff)!"
export XDG_CACHE_HOME="$TEMP/cache" XDG_CONFIG_HOME="$TEMP/config" XDG_STATE_HOME="$TEMP/state"
unset JAVA_HOME
mkdir -p "$HOME" "$TEMP/tools"
export TEST_SYSTEM=Linux TEST_CONVERT_FAIL=0
for tool in awk readlink; do
    path=$(command -v "$tool")
    printf '#!%s\nexec "%s" "$@"\n' "$BASH_BIN" "$path" > "$TEMP/tools/$tool"
done
printf '#!%s\necho "$TEST_SYSTEM x86_64"\n' "$BASH_BIN" > "$TEMP/tools/uname"
printf '#!%s\necho "GNU libc"\n' "$BASH_BIN" > "$TEMP/tools/ldd"
printf '#!%s\n[ "$TEST_CONVERT_FAIL" = 0 ] || exit 1\ncase "$1" in -m) printf "C:%%s\\n" "$2" ;; -u) printf "%%s\\n" "${2#C:}" ;; esac\n' "$BASH_BIN" > "$TEMP/tools/cygpath"
chmod +x "$TEMP/tools/"*
fail() { echo "FAIL: $*" >&2; cat "$TEMP/err" >&2; exit 1; }
dangling_link() {
    # Native directory links need an existing target on older MSYS2 versions.
    mkdir "$1" && ln -s "$1" "$2" && rmdir "$1" || fail 'cannot prepare dangling link'
}
run() {
    local expected=$1 actual=0
    shift
    if [ -d "$XDG_DATA_HOME" ]; then tar -cf "$TEMP/before" -C "$XDG_DATA_HOME" .; fi
    PATH="${TEST_PATH-$TEMP/tools}" "$BASH_BIN" "$ROOT/jvm" "$@" > "$TEMP/out" 2> "$TEMP/err" || actual=$?
    [ "$actual" = "$expected" ] || fail "exit $actual expected $expected: $*"
    if [ "$expected" = 0 ]; then [ ! -s "$TEMP/err" ] || fail "success stderr: $*"
    else [ ! -s "$TEMP/out" ] && [ -s "$TEMP/err" ] || fail "failure output: $*"; fi
    if [ -d "$XDG_DATA_HOME" ]; then
        tar -cf "$TEMP/after" -C "$XDG_DATA_HOME" .
        cmp "$TEMP/before" "$TEMP/after" || fail "managed state changed: $*"
    fi
    [ ! -e "$XDG_CACHE_HOME" ] && [ ! -e "$XDG_CONFIG_HOME" ] && [ ! -e "$XDG_STATE_HOME" ] || fail 'unrelated storage accessed'
}
exact() { printf '%s\n' "$1" > "$TEMP/expected"; cmp "$TEMP/expected" "$TEMP/out" || fail 'unexpected exact output'; }
diagnostic() { [[ $(< "$TEMP/err") = *"$1"* ]] || fail "missing diagnostic: $1"; }
make_jdk() {
    local version=$1 distro=$2 os=${3:-linux} impl=${4:-hotspot} home
    local major=${version#1.}
    major=${major%%[^0-9]*}
    home=$XDG_DATA_HOME/jvm/jdks/$version-$distro
    [[ $version = "$major"[!0-9]* ]] || home=$XDG_DATA_HOME/jvm/jdks/$major-$version-$distro
    mkdir -p "$home"
    tar -xzf "$ROOT/tests/fixtures/archives/jdk.tar.gz" -C "$home" --strip-components=1
    printf 'jvm-manifest-v1\nga\t%s\tx86_64\tjdk\t%s\tvendor\t%s\t%s\t%s\ttar.gz\thttps://invalid.test/jdk\tjdk.tar.gz\t0\t%064d\t[]\n\n' "$os" "$impl" "$distro" "$version" "$version" 0 > "$home/.jvm-manifest"
}
check_env() {
    local java=$1 bin=$2 selector=${3:-} omit=${4:-0} graal=${5:-0} usage="'$ROOT/jvm' ${6:-env}" lines=3 path_line=3
    [ -z "$selector" ] || usage="$usage $selector"
    printf '# Use: eval "$(%s)"\n' "$usage" > "$TEMP/comment"
    head -1 "$TEMP/out" > "$TEMP/first"
    cmp "$TEMP/comment" "$TEMP/first" || fail 'usage comment'
    [ "$omit" = 0 ] || lines=2
    if [ "$graal" = 1 ]; then lines=$((lines + 1)); path_line=4; fi
    [ "$(wc -l < "$TEMP/out")" -eq "$lines" ] || fail 'unexpected env line count'
    [[ $(sed -n '2p' "$TEMP/out") = "export JAVA_HOME='"* ]] || fail 'JAVA_HOME statement'
    if [ "$graal" = 1 ]; then
        [[ $(sed -n '3p' "$TEMP/out") = "export GRAALVM_HOME='"* ]] || fail 'GRAALVM_HOME statement'
    fi
    if [ "$omit" = 0 ]; then
        [[ $(sed -n "${path_line}p" "$TEMP/out") = "export PATH='"*':"$PATH"' ]] || fail 'PATH statement'
    fi
    # Only this isolated child evaluates the generated shell code.
    PATH='/child/first:/child/second with spaces' "$BASH_BIN" -c '
        set -eu
        [ "$4" = 0 ] || PATH="/child/first:$3:/child/second with spaces"
        original=$PATH
        export GRAALVM_HOME=/previous/graalvm
        code=$(< "$1")
        eval "$code"
        [ "$JAVA_HOME" = "$2" ] || exit 1
        if [ "$5" = 1 ]; then [ "$GRAALVM_HOME" = "$2" ] || exit 1
        else [ "$GRAALVM_HOME" = /previous/graalvm ] || exit 1; fi
        if [ "$4" = 0 ]; then [ "$PATH" = "$3:$original" ]; else [ "$PATH" = "$original" ]; fi
    ' bash "$TEMP/out" "$java" "$bin" "$omit" "$graal" || fail 'evaluated environment differs'
}
# A genuine miss attempts installation, which fails before storage/network access
# because this offline output harness intentionally has no installation tools.
for command in home env; do
    run 1 "$command"; diagnostic 'required utility missing: mktemp'
    run 1 "$command" 21; diagnostic 'required utility missing: mktemp'
    for selector in '' 0 01 temurin '21++' '25..21' '$(touch bad)' --bad; do run 2 "$command" "$selector"; done
    run 2 "$command" 21 extra
    run 2 "$command" --help extra
    run 0 "$command" --help
    PATH="$TEMP/tools" "$BASH_BIN" "$ROOT/jvm" --help > "$TEMP/help"
    cmp "$TEMP/help" "$TEMP/out" || fail 'subcommand help differs'
done
make_jdk 21+1 temurin
make_jdk 17+2 graalvm-community
make_jdk 1.8.0_482-b08 legacy
base=$(cd "$XDG_DATA_HOME/jvm" && pwd -P)
run 0 default; exact 'No JDK currently set as the default'
run 0 default 21; exact 'No JDK currently set as the default for version 21'
for command in home env; do
    run 1 "$command"; diagnostic 'required utility missing: mktemp'
    run 0 "$command" 21
    if [ "$command" = home ]; then exact "$base/jdks/21+1-temurin"; else check_env "$base/jdks/21+1-temurin" "$base/jdks/21+1-temurin/bin" 21; fi
done
ln -s "$base/jdks/21+1-temurin" "$base/jdks/default"
ln -s "$base/jdks/21+1-temurin" "$base/jdks/21"
ln -s "$base/jdks/8-1.8.0_482-b08-legacy" "$base/jdks/8"
for selector in 21+1-temurin 21 temurin-21 graalvm-community-17 8; do
    case "$selector" in graalvm*) expected=$base/jdks/17+2-graalvm-community ;; 8|21) expected=$base/jdks/$selector ;; *) expected=$base/jdks/21+1-temurin ;; esac
    run 0 home "$selector"; exact "$expected"
    run 0 env "$selector"; check_env "$expected" "$expected/bin" "$selector"
done
run 0 home; exact "$base/jdks/default"
run 0 env; check_env "$base/jdks/default" "$base/jdks/default/bin"
# Configuration selects the JDK without adding arguments to the usage comment.
make_jdk 26+1 temurin
printf 'java=26+\n' > .jvmrc
run 0 env; check_env "$base/jdks/26+1-temurin" "$base/jdks/26+1-temurin/bin"
run 0 e -f; check_env "$base/jdks/26+1-temurin" "$base/jdks/26+1-temurin/bin" '-f' 0 0 e
run 0 env 21; check_env "$base/jdks/21" "$base/jdks/21/bin" 21
rm .jvmrc
# Preserve relative invocation paths and execute the copied usage command.
mkdir "script's folder"
cp "$ROOT/jvm" "script's folder/jvm"
chmod +x "script's folder/jvm"
PATH="$TEMP/tools:$PATH" "$BASH_BIN" "./script's folder/jvm" env -f 21 > "$TEMP/invoked"
IFS= read -r comment < "$TEMP/invoked"
[[ $comment = '# Use: eval "$('"'./script'\\''s folder/jvm' env -f 21)\"" ]] || fail 'relative invocation path was not preserved and quoted'
PATH="$TEMP/tools:$PATH" "$BASH_BIN" -c '
    eval "$1"
    [ "$JAVA_HOME" = "$2" ]
' bash "${comment#\# Use: }" "$base/jdks/21" || fail 'copied usage command failed'
# Match whole literal PATH entries, at any position, preserving their order.
bin=$base/jdks/default/bin
for TEST_PATH in "$bin:$TEMP/tools" "$TEMP/tools:$bin:/after" "$TEMP/tools:$bin" ":$TEMP/tools::$bin:"; do
    run 0 env; check_env "$base/jdks/default" "$bin" '' 1
    run 0 e -f; check_env "$base/jdks/default" "$bin" '-f' 0 0 e
done
for TEST_PATH in "$TEMP/tools:$bin-extra" "$TEMP/tools:/prefix$bin" "$TEMP/tools:$bin/"; do
    run 0 env; check_env "$base/jdks/default" "$bin"
done
unset TEST_PATH
bin=$base/jdks/21/bin
TEST_PATH="$TEMP/tools:$bin" run 0 env 21
check_env "$base/jdks/21+1-temurin" "$base/jdks/21+1-temurin/bin" '21'
for args in '-f 21' '21 -f'; do
    TEST_PATH="$TEMP/tools:$bin" run 0 e $args
    check_env "$base/jdks/21+1-temurin" "$base/jdks/21+1-temurin/bin" "$args" 0 0 e
done
for command in available list install uninstall home a l i u h; do
    run 2 "$command" -f; diagnostic 'unsupported flag'
done
run 2 env -f -f; diagnostic 'duplicate flag'
make_jdk 21+2 temurin
for command in home env; do
    run 1 "$command" temurin-21; diagnostic 'Multiple JDKs match'
done
rm -rf -- "$base/jdks/21+2-temurin"
make_jdk 21+9 other
for command in home env; do
    run 0 "$command" 21
    if [ "$command" = home ]; then exact "$base/jdks/21"; else check_env "$base/jdks/21" "$base/jdks/21/bin" 21; fi
    run 1 "$command" temurin-99; diagnostic 'required utility missing: mktemp'
    run 0 "$command" 21+1-temurin
    rm "$base/jdks/default"
    run 1 "$command"; diagnostic 'required utility missing: mktemp'
    # Explicit selection does not need a usable default.
    dangling_link "$base/jdks/99+1-missing" "$base/jdks/default"
    run 1 "$command"; diagnostic 'default JDK is missing or unusable'
    run 0 "$command" temurin-21
    rm "$base/jdks/default"
    ln -s "$HOME" "$base/jdks/default"
    run 1 "$command"; diagnostic 'default JDK is missing or unusable'
    rm "$base/jdks/default"; mkdir "$base/jdks/default"
    run 1 "$command"; diagnostic 'default JDK is missing or unusable'
    rmdir "$base/jdks/default"; ln -s "$base/jdks/21+1-temurin" "$base/jdks/default"
    mv "$base/jdks/21+1-temurin/bin/javac" "$TEMP/javac"
    run 1 "$command"; diagnostic 'default JDK is missing or unusable'
    mv "$TEMP/javac" "$base/jdks/21+1-temurin/bin/javac"
done
# Missing references fall back to inventory; existing invalid references fail.
rm "$base/jdks/21" "$base/jdks/8"
for command in home env; do
    run 1 "$command" 21; diagnostic 'Multiple JDKs match'; diagnostic '21+1-temurin'; diagnostic '21+9-other'
    run 0 "$command" 8
    if [ "$command" = home ]; then exact "$base/jdks/8-1.8.0_482-b08-legacy"; else check_env "$base/jdks/8-1.8.0_482-b08-legacy" "$base/jdks/8-1.8.0_482-b08-legacy/bin" 8; fi
done
printf 'unrelated\n' > "$base/jdks/21"
for command in home env; do
    run 1 "$command" 21; diagnostic 'not a managed link'
done
rm "$base/jdks/21"
dangling_link "$base/jdks/99+1-missing" "$base/jdks/21"
for command in home env; do
    run 1 "$command" 21; diagnostic 'default JDK for version 21 is unavailable'
done
rm "$base/jdks/21"
ln -s "$base/jdks/17+2-graalvm-community" "$base/jdks/21"
for command in home env; do
    run 1 "$command" 21; diagnostic 'expected 21'
done
rm "$base/jdks/21"
ln -s "$base/jdks/21+1-temurin" "$base/jdks/21"
# Fail if the resolver scans another installation: a major reference is sufficient.
real_awk=$(command -v awk)
mv "$TEMP/tools/awk" "$TEMP/awk"
printf '#!%s\nfor arg in "$@"; do case "$arg" in */17+2-graalvm-community/.jvm-manifest) exit 2 ;; esac; done\nexec "%s" "$@"\n' "$BASH_BIN" "$real_awk" > "$TEMP/tools/awk"
chmod +x "$TEMP/tools/awk"
for command in home env; do
    run 0 "$command" 21
    if [ "$command" = home ]; then exact "$base/jdks/21"; else check_env "$base/jdks/21" "$base/jdks/21/bin" 21; fi
done
mv "$TEMP/awk" "$TEMP/tools/awk"
# JVM type determines GraalVM output independently of the distro/ID name.
make_jdk 23+1 unrelated-vendor linux graalvm
ln -s "$base/jdks/23+1-unrelated-vendor" "$base/jdks/23"
rm "$base/jdks/default"; ln -s "$base/jdks/23+1-unrelated-vendor" "$base/jdks/default"
for selector in '' 23 23+1-unrelated-vendor unrelated-vendor-23; do
    case "$selector" in '') expected=$base/jdks/default ;; 23) expected=$base/jdks/23 ;; *) expected=$base/jdks/23+1-unrelated-vendor ;; esac
    run 0 env ${selector:+"$selector"}
    check_env "$expected" "$expected/bin" "$selector" 0 1
    TEST_PATH="$TEMP/tools:$expected/bin" run 0 env ${selector:+"$selector"}
    if [ "$selector" = 23 ]; then
        physical=$base/jdks/23+1-unrelated-vendor
        check_env "$physical" "$physical/bin" "$selector" 0 1
    else
        check_env "$expected" "$expected/bin" "$selector" 1 1
    fi
done
TEST_PATH="$TEMP/tools:$base/jdks/23/bin" run 0 e -f 23
check_env "$base/jdks/23+1-unrelated-vendor" "$base/jdks/23+1-unrelated-vendor/bin" '-f 23' 0 1 e
# Missing/invalid metadata remains usable by exact ID and global default.
mv "$base/jdks/23+1-unrelated-vendor/.jvm-manifest" "$TEMP/graal-manifest"
for state in missing invalid; do
    [ "$state" = missing ] || printf 'invalid\n' > "$base/jdks/23+1-unrelated-vendor/.jvm-manifest"
    run 0 env; check_env "$base/jdks/default" "$base/jdks/default/bin"
    run 0 env 23+1-unrelated-vendor
    check_env "$base/jdks/23+1-unrelated-vendor" "$base/jdks/23+1-unrelated-vendor/bin" 23+1-unrelated-vendor
done
mv "$TEMP/graal-manifest" "$base/jdks/23+1-unrelated-vendor/.jvm-manifest"
# Simulated Windows conversion uses a drive colon for JAVA_HOME, never PATH.
export TEST_SYSTEM=MINGW64_NT-10.0
make_jdk 24+1 native-vendor windows graalvm
run 0 env native-vendor-24
check_env "C:$base/jdks/24+1-native-vendor" "$base/jdks/24+1-native-vendor/bin" native-vendor-24 0 1
make_jdk 25+1 windows-test windows
rm "$base/jdks/default"; ln -s "$base/jdks/25+1-windows-test" "$base/jdks/default"
for selector in '' windows-test-25; do
    expected=$base/jdks/default
    [ -z "$selector" ] || expected=$base/jdks/25+1-windows-test
    if [ -z "$selector" ]; then run 0 home; else run 0 home "$selector"; fi
    exact "$expected"
    if [ -z "$selector" ]; then run 0 env; else run 0 env "$selector"; fi
    check_env "C:$expected" "$expected/bin" "$selector"
    TEST_PATH="$TEMP/tools:$expected/bin" run 0 env ${selector:+"$selector"}
    check_env "C:$expected" "$expected/bin" "$selector" 1
    TEST_PATH="$TEMP/tools:$expected/bin" run 0 env -f ${selector:+"$selector"}
    check_env "C:$expected" "$expected/bin" "-f${selector:+ $selector}"
done
# A usable home containing literal CR/LF cannot be emitted on one line. Some
# Windows runtimes map these filename characters when resolving physical paths;
# in that case the resulting single-line path is valid and must round-trip.
saved_data=$XDG_DATA_HOME
export XDG_DATA_HOME="$TEMP/line"$'\n'"break"
make_jdk 25+1 windows-test windows
physical_home=$(cd "$XDG_DATA_HOME/jvm/jdks/25+1-windows-test" && pwd -P)
case "$physical_home" in
    *[$'\r\n']*)
        for command in home env; do
            run 1 "$command" windows-test-25; diagnostic 'single-line path'
        done ;;
    *)
        run 0 home windows-test-25; exact "$physical_home"
        run 0 env windows-test-25
        check_env "C:$physical_home" "$physical_home/bin" windows-test-25 ;;
esac
export XDG_DATA_HOME=$saved_data
export TEST_CONVERT_FAIL=1
run 1 env; diagnostic 'cannot convert JDK home path'
run 0 home; exact "$base/jdks/default"
mv "$TEMP/tools/cygpath" "$TEMP/cygpath"
run 0 home windows-test-25; exact "$base/jdks/25+1-windows-test"
mv "$TEMP/cygpath" "$TEMP/tools/cygpath"

# Start a separate inventory for PATH/JAVA_HOME matching.
export TEST_SYSTEM=Linux TEST_CONVERT_FAIL=0 XDG_DATA_HOME="$TEMP/matching data"
export TEST_TRANSFER_LOG="$TEMP/unexpected-transfer" TEST_LAUNCH_LOG="$TEMP/unexpected-launch"
printf '#!%s\nprintf "transfer\\n" >> "$TEST_TRANSFER_LOG"\nexit 1\n' "$BASH_BIN" > "$TEMP/tools/curl"
cp "$TEMP/tools/curl" "$TEMP/tools/wget"
chmod +x "$TEMP/tools/curl" "$TEMP/tools/wget"
fixture_jdk() {
    mkdir -p "$1/bin"
    printf '#!%s\nprintf "launch\\n" >> "$TEST_LAUNCH_LOG"\nexit 1\n' "$BASH_BIN" > "$1/bin/java"
    cp "$1/bin/java" "$1/bin/javac"
    chmod +x "$1/bin/java" "$1/bin/javac"
    if [ -n "${2:-}" ]; then printf 'JAVA_VERSION="%s"\r\n' "$2" > "$1/release"; fi
}
external25="$TEMP/first JDK 25"
other25="$TEMP/second JDK 25"
external21="$TEMP/bundle/Contents/Home"
unknown="$TEMP/unknown JDK"
fixture_jdk "$external25" '25.0.2+1'
fixture_jdk "$other25" '25.0.3'
fixture_jdk "$external21" '21.0.2'
fixture_jdk "$unknown"
printf 'malformed manifest\n' > "$external21/.jvm-manifest"
for alias in path home; do
    for command in list home env exec; do
        args=("$command" "$alias")
        [ "$command" != exec ] || args[2]=no-such-command
        run 1 "${args[@]}"; diagnostic "$([ "$alias" = path ] && echo PATH || echo JAVA_HOME)"
    done
done
TEST_PATH="$external25/bin:$TEMP/tools" run 0 home; exact "$external25"
[ ! -e "$XDG_DATA_HOME" ] || fail 'environment-only fallback created managed storage'
TEST_PATH="$external25/bin:$TEMP/tools" run 2 install path
TEST_PATH="$external25/bin:$TEMP/tools" run 2 default set path
JAVA_HOME="$external25" run 2 uninstall home

make_jdk 8.0.1 legacy
make_jdk 21.0.1 temurin
TEST_PATH="$external25/bin:$TEMP/tools" run 0 home temurin-21+; exact "$XDG_DATA_HOME/jvm/jdks/21.0.1-temurin"
make_jdk 23.0.1 temurin
make_jdk 25.0.9 temurin
make_jdk 25.0.10 temurin
make_jdk 26.0.1 temurin
managed=$XDG_DATA_HOME/jvm/jdks
fixture_jdk "$managed/path"
fixture_jdk "$managed/home"

TEST_PATH="$external25/bin:$TEMP/tools" JAVA_HOME="$external21" run 0 home 21+; exact "$external25"
TEST_PATH="$external21/bin:$TEMP/tools" JAVA_HOME="$external25" run 0 home 21+; exact "$external25"
TEST_PATH="$external25/bin:$TEMP/tools" JAVA_HOME="$other25" run 0 home 21+; exact "$external25"
TEST_PATH="$external25/bin:$TEMP/tools" JAVA_HOME="$external21" run 0 home 21..24; exact "$external21"
TEST_PATH="$external25/bin:$TEMP/tools" run 0 home 21; exact "$managed/21.0.1-temurin"
TEST_PATH="$external25/bin:$TEMP/tools" run 0 home temurin-21..22; exact "$managed/21.0.1-temurin"
TEST_PATH="$external25/bin:$TEMP/tools" run 0 home 25.0.9-temurin; exact "$managed/25.0.9-temurin"
mkdir "$managed/25"
JAVA_HOME="$external25" run 1 home 25; diagnostic 'not a managed link'
rmdir "$managed/25"

ln -s "$external21" "$TEMP/linked home"
mkdir "$TEMP/launcher links"
ln -s "$external25/bin/java" "$TEMP/launcher links/java"
export JAVA_HOME="$TEMP/linked home"
TEST_PATH="$TEMP/launcher links:$TEMP/tools" run 0 home path; exact "$external25"
run 0 home home; exact "$external21"
TEST_SYSTEM=Darwin JAVA_HOME="$TEMP/bundle" run 0 home home; exact "$external21"
TEST_PATH="$TEMP/launcher links:$TEMP/tools" run 0 env 21+
check_env "$external25" "$external25/bin" '21+'
TEST_PATH="$TEMP/launcher links:$TEMP/tools" run 0 exec 21+ -- "$BASH_BIN" -c 'printf "%s\n" "$JAVA_HOME" "${PATH%%:*}"'
exact "$external25"$'\n'"$external25/bin"
printf 'java=21..24\n' > .jvmrc
TEST_PATH="$external25/bin:$TEMP/tools" run 0 home; exact "$external21"
TEST_PATH="$external25/bin:$TEMP/tools" run 0 exec _ "$BASH_BIN" -c 'printf "%s\n" "$JAVA_HOME"'; exact "$external21"
printf 'java=home\n' > .jvmrc
run 0 env; check_env "$external21" "$external21/bin"
rm .jvmrc

list_ids() { awk -F '\t' 'NR>1 {print $1}' "$TEMP/out"; }
list_major_order() { list_ids | awk '/^25\.0\.(9|10)-temurin$/ {$0="25-temurin"} {print}'; }
TEST_PATH="$external25/bin:$TEMP/tools" run 0 list
[[ $(< "$TEMP/out") != *'JDK HOME'* && $(< "$TEMP/out") != *"$TEMP"* ]] || fail 'list exposed paths without -h'
[ "$(list_major_order | head -8)" = $'path\nhome\n26.0.1-temurin\n25-temurin\n25-temurin\n23.0.1-temurin\n21.0.1-temurin\n8.0.1-legacy' ] || fail 'unfiltered order'
TEST_PATH="$external25/bin:$TEMP/tools" run 0 list -h
[[ $(< "$TEMP/out") = *'JDK HOME'* && $(< "$TEMP/out") = *"$managed/path"* ]] || fail 'list omitted physical homes'
[ "$(list_ids | tail -n +9 | sort)" = $'home\npath' ] || fail 'unknown managed versions not last'
TEST_PATH="$external25/bin:$TEMP/tools" run 0 l 21..25 -h
[[ $(< "$TEMP/out") = *'JDK HOME'* && $(< "$TEMP/out") = *"$external25"* ]] || fail 'filtered alias omitted physical home'
[ "$(list_major_order)" = $'path\nhome\n25-temurin\n25-temurin\n23.0.1-temurin\n21.0.1-temurin' ] || fail 'filtered order'
run 2 list -h 25 -h; diagnostic 'duplicate flag'
JAVA_HOME="$external25" TEST_PATH="$external25/bin:$TEMP/tools" run 0 list 25
[ "$(list_major_order)" = $'path\nhome\n25-temurin\n25-temurin' ] || fail 'duplicate physical home lost an alias'
JAVA_HOME="$unknown" run 0 list home
[ "$(list_ids)" = home ] && [[ $(< "$TEMP/out") != *"$unknown"* ]] || fail 'direct list exposed home without -h'
JAVA_HOME="$unknown" run 0 list -h home
[ "$(list_ids)" = home ] && [[ $(< "$TEMP/out") = *"$unknown"* ]] || fail 'unknown home omitted'
JAVA_HOME="$unknown" run 0 list 21
[ "$(list_ids)" = '21.0.1-temurin' ] || fail 'unknown metadata matched a major'
unset JAVA_HOME
run 0 list
[ "$(list_ids | head -1)" = '26.0.1-temurin' ] || fail 'absent aliases ahead of managed rows'

fixture_jdk "$TEMP/old" '1.8.0_482-b08'
JAVA_HOME="$TEMP/old" run 0 home 8; exact "$TEMP/old"
printf '%s\n' 'JAVA_VERSION="$(exit 42)"' > "$unknown/release"
JAVA_HOME="$unknown" run 0 home home; exact "$unknown"
JAVA_HOME="$unknown" run 0 home 21; exact "$managed/21.0.1-temurin"
mkdir "$TEMP/shim"
cp "$external25/bin/java" "$TEMP/shim/java"
TEST_PATH="$TEMP/shim:$external25/bin:$TEMP/tools" run 1 home path; diagnostic PATH
rm "$TEMP/shim/java"
mkdir "$TEMP/shim/bin"; cp "$external25/bin/java" "$TEMP/shim/bin/java"
TEST_PATH="$TEMP/shim/bin:$external25/bin:$TEMP/tools" run 0 home 25..25; exact "$managed/25.0.10-temurin"

make_jdk 24.0.2 graalvm-community linux graalvm
renamed="$TEMP/renamed Graal"
mv "$managed/24.0.2-graalvm-community" "$renamed"
export JAVA_HOME="$renamed"
run 0 home graalvm-community-24+; exact "$renamed"
run 0 home 24.0.2-graalvm-community; exact "$renamed"
run 0 list graalvm-community
[ "$(list_ids)" = home ] || fail 'renamed manifest distro filter'
run 0 env home; check_env "$renamed" "$renamed/bin" home 0 1
run 0 exec home "$BASH_BIN" -c 'printf "%s\n" "$JAVA_HOME" "$GRAALVM_HOME"'
exact "$renamed"$'\n'"$renamed"

ln -s "$managed/25.0.10-temurin" "$managed/default"
export JAVA_HOME="$managed/default"
run 0 home; exact "$managed/default"
TEST_PATH="$managed/default/bin:$TEMP/tools" run 0 home path; exact "$managed/25.0.10-temurin"
run 0 home home; exact "$managed/25.0.10-temurin"
TEST_PATH="$managed/default/bin:$TEMP/tools" run 0 list 25
[ "$(list_major_order)" = $'path\nhome\n25-temurin\n25-temurin' ] || fail 'managed alias listing'
awk -F '\t+' '$1=="25.0.10-temurin" && $NF=="global" {found=1} END {exit !found}' "$TEMP/out" ||
    fail 'managed row lost its default marker'
[ ! -e "$TEST_TRANSFER_LOG" ] && [ ! -e "$TEST_LAUNCH_LOG" ] || fail 'discovery ran a transfer or launcher'
echo 'PASS: offline home/env/exec selection, environment matching, listings and state preservation (Windows conversion simulated)'
