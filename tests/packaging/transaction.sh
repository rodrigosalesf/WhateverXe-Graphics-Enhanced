#!/usr/bin/env bash
# File-state tests for the production transaction functions. Platform signature
# and volume commands are substituted here only; native CLI smoke tests are separate.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
printf '#!/bin/bash\nprintf "1\\n"\n' > "$work/bin/stat"
# shellcheck disable=SC2016
printf '#!/bin/bash\ncp -R "$1" "$2"\n' > "$work/bin/ditto"
chmod +x "$work/bin/"*
sed -e "s|/usr/bin/stat|$work/bin/stat|g" -e "s|/usr/bin/ditto|$work/bin/ditto|g" \
    "$root/installer/transaction.sh" > "$work/transaction.sh"
# shellcheck source=/dev/null
source "$work/transaction.sh"
valid_app() { [[ -d "$1" && ! -L "$1" && -f "$1/version" ]]; }
new_app() { mkdir "$1"; printf '%s\n' "$2" > "$1/version"; }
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

printf 'preserve\n' > "$applications/unrelated"
uninstall_app
uninstall_app
[[ -f "$applications/unrelated" && ! -e "$app" && ! -e "$previous" ]]
printf '%s\n' 'Transaction state and rollback checks passed'
