#!/usr/bin/env bash
# File-state tests for the production transaction functions. Platform signature
# and volume commands are substituted here only; native CLI smoke tests are separate.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
printf '#!/bin/bash\nprintf "1\\n"\n' > "$work/bin/stat"
cat > "$work/bin/ditto" <<'SH'
#!/bin/bash
set -e
if [[ "$1" == -x ]]; then
    printf 'extract\n' >> "$DITTO_LOG"
    cp -R "$3.fixture/." "$4"
    [[ ${FAIL_EXTRACTION:-0} == 0 ]]
else
    [[ ${FAIL_RESTORE:-0} == 0 ]]
    cp -R "$1" "$2"
fi
SH
printf '#!/bin/bash\nexit 0\n' > "$work/bin/chown"
chmod +x "$work/bin/"*
sed -e "s|/usr/bin/stat|$work/bin/stat|g" -e "s|/usr/bin/ditto|$work/bin/ditto|g" \
    -e "s|/usr/sbin/chown|$work/bin/chown|g" \
    "$root/installer/transaction.sh" > "$work/transaction.sh"
# shellcheck source=/dev/null
source "$work/transaction.sh"
valid_app() { [[ -d "$1" && ! -L "$1" && -f "$1/version" ]]; }
new_app() {
    mkdir -p "$1/Contents/Resources"
    printf '%s\n' "$2" > "$1/version"
    cp "$1/version" "$1/$APP_MANIFEST"
}
expect_failure() {
    local status
    set +e
    (set -e; "$@")
    status=$?
    set -e
    [[ $status != 0 ]]
}
state="$work/state"
applications="$work/Applications"
mkdir "$state" "$applications"
app="$applications/Companion.app"
incoming="$state/incoming.app"
previous="$state/previous.app"
saved="$state/saved.app"
retired="$state/retired.app"
journal="$state/pending"
# shellcheck disable=SC2034 # Consumed by the sourced transaction.
restore_stage="$state/restore-stage.app"

new_app "$incoming" first
replace_app first
[[ $(cat "$app/version") == first && ! -e "$journal" ]]

new_app "$incoming" second
replace_app upgrade
[[ $(cat "$app/version") == second && $(cat "$previous/version") == first && ! -e "$journal" ]]

# Simulate Installer termination after the existing bundle was moved.
new_app "$incoming" third
write_phase upgrade
mv "$app" "$saved"
rollback_pending
[[ $(cat "$app/version") == second && $(cat "$previous/version") == first ]]
[[ ! -e "$incoming" && ! -e "$saved" && ! -e "$journal" ]]

# Simulate Installer termination after the new bundle was put in place.
new_app "$incoming" third
write_phase upgrade
mv "$app" "$saved"
mv "$incoming" "$app"
FAIL_RESTORE=1 expect_failure rollback_pending
[[ $(cat "$app/version") == third && $(cat "$saved/version") == second && -f "$journal" ]]
rollback_pending
[[ $(cat "$app/version") == second && $(cat "$previous/version") == first && ! -e "$journal" ]]

# Simulate termination while publishing the new backup, after commit.
new_app "$incoming" third
write_phase upgrade
mv "$app" "$saved"
mv "$incoming" "$app"
write_phase committed-upgrade
mv "$previous" "$retired"
rollback_pending
[[ $(cat "$app/version") == third && $(cat "$previous/version") == second ]]
[[ ! -e "$journal" && ! -e "$retired" ]]

# An invalid retired copy leaves the committed journal in place. Once the copy
# is repaired, completing the journal preserves the upgraded bundle and backup.
write_phase committed-upgrade
mkdir "$retired"
expect_failure rollback_pending
[[ -f "$journal" && $(cat "$app/version") == third && $(cat "$previous/version") == second ]]
new_app "$retired" first
rollback_pending
[[ ! -e "$journal" && ! -e "$retired" ]]

printf 'preserve\n' > "$applications/unrelated"
uninstall_app
uninstall_app
[[ -f "$applications/unrelated" && ! -e "$app" && ! -e "$previous" ]]

# The archive stub keeps the fixture bundle separate from the byte stream used
# to check the archive digest, and records every actual extraction attempt.
archive="$work/archive"
fixture="$archive.fixture/$APP_NAME"
new_app "$fixture" pkg
printf 'archive bytes\n' > "$archive"
shasum -a 256 "$archive" | awk '{ print $1 }' > "$work/sha"
cp "$fixture/$APP_MANIFEST" "$work/manifest"
export DITTO_LOG="$work/extractions"
: > "$DITTO_LOG"
shopt -s nullglob

FAIL_EXTRACTION=1 expect_failure install_app "$archive" "$work/sha" "$work/manifest"
stages=("$state"/extract.*)
[[ ${#stages[@]} == 0 && ! -e "$incoming" && ! -e "$app" ]]

printf 'incorrect build\n' > "$work/wrong-manifest"
expect_failure install_app "$archive" "$work/sha" "$work/wrong-manifest"
stages=("$state"/extract.*)
[[ ${#stages[@]} == 0 && ! -e "$incoming" && ! -e "$app" ]]

mkdir "$state/extract.aborted"
ln -s "$applications" "$state/extract.link"
install_app "$archive" "$work/sha" "$work/manifest"
[[ $(cat "$app/version") == pkg && ! -e "$state/extract.aborted" && -L "$state/extract.link" ]]
[[ $(wc -l < "$DITTO_LOG") -eq 3 ]]
install_app "$archive" "$work/sha" "$work/manifest"
[[ $(wc -l < "$DITTO_LOG") -eq 3 && ! -e "$previous" && ! -e "$incoming" ]]

printf 'corrupt archive\n' > "$archive"
expect_failure install_app "$archive" "$work/sha" "$work/manifest"
[[ $(wc -l < "$DITTO_LOG") -eq 3 && $(cat "$app/version") == pkg ]]
printf '%s\n' 'Transaction state and rollback checks passed'
