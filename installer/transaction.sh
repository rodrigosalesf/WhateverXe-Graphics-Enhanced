# Sourced by the generated Installer and recovery entry points.
APP_ID=io.github.rodrigosalesf.WhateverXeGraphicsEnhanced
APP_NAME='WhateverXe Graphics Enhanced.app'
APP_MANIFEST=Contents/Resources/installation-manifest.txt

fatal() {
    printf 'WhateverXe Graphics Enhanced: %s\n' "$*" >&2
    exit 1
}

valid_app() {
    local bundle=$1 identifier
    [[ -d "$bundle" && ! -L "$bundle" ]] || return 1
    identifier=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$bundle/Contents/Info.plist") || return 1
    [[ "$identifier" == "$APP_ID" ]] || return 1
    /usr/bin/codesign --verify --deep --strict -R="identifier \"$APP_ID\"" "$bundle"
}

require_owned_directory() {
    [[ -d "$1" && ! -L "$1" && $(/usr/bin/stat -f %u "$1") == 0 ]] || fatal "diretório não confiável: $1"
    local mode
    mode=$(/usr/bin/stat -f %Lp "$1")
    (( (8#$mode & 0022) == 0 )) || fatal "diretório com escrita por terceiros: $1"
}

set_paths() {
    applications=/Applications
    state_parent='/Library/Application Support'
    state="$state_parent/$APP_ID"
    app="$applications/$APP_NAME"
    incoming="$state/incoming.app"
    saved="$state/saved.app"
    previous="$state/previous.app"
    retired="$state/retired.app"
    restore_stage="$state/restore-stage.app"
    journal="$state/pending"
    lock="$state/lock"
}

init_state() {
    require_owned_directory "$state_parent"
    [[ -d "$applications" && ! -L "$applications" && $(/usr/bin/stat -f %u "$applications") == 0 ]] || fatal "diretório Applications inválido"
    umask 022
    if [[ ! -e "$state" && ! -L "$state" ]]; then
        /bin/mkdir -m 0700 "$state"
    fi
    require_owned_directory "$state"
}

take_lock() {
    /bin/mkdir "$lock" 2>/dev/null || fatal 'operação em andamento ou bloqueio deixado por interrupção. Consulte RECOVERY.md.'
    trap '/bin/rm -f "$lock/pid"; /bin/rmdir "$lock"' EXIT
    trap 'exit 1' HUP INT TERM
    printf '%s\n' "$$" > "$lock/pid"
}

remove_inactive() {
    local path=$1
    if [[ -e "$path" || -L "$path" ]]; then
        valid_app "$path" || fatal "cópia local com identidade inválida: $path"
        /bin/rm -rf -- "$path"
    fi
}

log_event() {
    printf '%s %s\n' "$(/bin/date -u '+%Y-%m-%dT%H:%M:%SZ')" "$1" >> "$state/installation.log"
    printf 'WhateverXe Graphics Enhanced: %s\n' "$1"
}

write_phase() {
    printf '%s\n' "$1" > "$journal.new"
    /bin/mv -f "$journal.new" "$journal"
}

finish_commit() {
    local kind=$1
    if [[ "$kind" == upgrade && -d "$saved" ]]; then
        valid_app "$saved" || fatal 'backup anterior inválido'
        if [[ -e "$previous" || -L "$previous" ]]; then
            valid_app "$previous" || fatal 'backup histórico inválido'
            [[ ! -e "$retired" && ! -L "$retired" ]] || fatal 'já existe um backup histórico em retirada'
            /bin/mv "$previous" "$retired"
        fi
        /bin/mv "$saved" "$previous"
    fi
    remove_inactive "$retired"
    /bin/rm -f "$journal"
    log_event 'instalação concluída'
}

rollback_pending() {
    [[ -f "$journal" && ! -L "$journal" ]] || fatal 'não existe transação pendente'
    local phase
    IFS= read -r phase < "$journal"
    case "$phase" in
        committed-*)
            finish_commit "${phase#committed-}"
            return
            ;;
        upgrade)
            if [[ -e "$saved" || -L "$saved" ]]; then
                valid_app "$saved" || fatal 'backup anterior inválido'
                # Stage the original before disturbing the active bundle.
                /bin/rm -rf -- "$restore_stage"
                /usr/bin/ditto "$saved" "$restore_stage"
                valid_app "$restore_stage" || fatal 'restauração não verificada'
                remove_inactive "$app"
                /bin/mv "$restore_stage" "$app"
            else
                valid_app "$app" || fatal 'aplicativo anterior indisponível'
            fi
            ;;
        first)
            remove_inactive "$app"
            ;;
        rolled-back)
            ;;
        *) fatal 'transação desconhecida' ;;
    esac
    write_phase rolled-back
    remove_inactive "$incoming"
    remove_inactive "$saved"
    /bin/rm -f "$journal"
    log_event 'transação revertida'
}

replace_app() {
    local phase=$1
    [[ $(/usr/bin/stat -f %d "$applications") == "$(/usr/bin/stat -f %d "$state")" ]] ||
        fatal 'o destino e o backup estão em volumes diferentes'
    write_phase "$phase"
    if [[ "$phase" == upgrade ]]; then
        /bin/mv "$app" "$saved"
    fi
    /bin/mv "$incoming" "$app"
    valid_app "$app" || fatal 'verificação posterior à instalação falhou'
    write_phase "committed-$phase"
    finish_commit "$phase"
}

stage_archive() (
    local archive=$1 manifest=$2 stage
    stage=$(/usr/bin/mktemp -d "$state/extract.XXXXXXXX")
    trap '/bin/rm -rf -- "$stage"' EXIT
    trap 'exit 1' HUP INT TERM
    /usr/bin/ditto -x -k "$archive" "$stage"
    local bundle="$stage/$APP_NAME"
    valid_app "$bundle" || fatal 'assinatura ou identidade do aplicativo inválida'
    /usr/bin/cmp -s "$bundle/$APP_MANIFEST" "$manifest" || fatal 'manifesto do aplicativo não corresponde ao pacote'
    /usr/sbin/chown -R root:wheel "$bundle"
    /bin/mv "$bundle" "$incoming"
)

clear_extraction_stages() {
    local directory
    for directory in "$state"/extract.*; do
        if [[ -d "$directory" && ! -L "$directory" ]]; then
            /bin/rm -rf -- "$directory"
        fi
    done
}

install_app() {
    local archive=$1 expected_file=$2 manifest=$3 current_hash expected_hash phase=first
    [[ ! -e "$journal" && ! -L "$journal" ]] || fatal 'a instalação anterior está pendente. Consulte RECOVERY.md.'
    [[ ! -e "$saved" && ! -L "$saved" ]] || fatal 'backup pendente. Consulte RECOVERY.md.'
    remove_inactive "$retired"
    remove_inactive "$incoming"
    clear_extraction_stages
    current_hash=$(/usr/bin/shasum -a 256 "$archive")
    IFS= read -r expected_hash < "$expected_file"
    [[ "${current_hash%% *}" == "$expected_hash" ]] || fatal 'integridade do arquivo do aplicativo não confirmada'
    [[ -s "$manifest" ]] || fatal 'manifesto do pacote ausente'

    if [[ -e "$app" || -L "$app" ]]; then
        valid_app "$app" || fatal 'já existe um aplicativo diferente ou inválido no destino'
        if /usr/bin/cmp -s "$app/$APP_MANIFEST" "$manifest"; then
            log_event 'versão idêntica já instalada'
            return
        fi
        phase=upgrade
    fi
    stage_archive "$archive" "$manifest"
    replace_app "$phase"
}

uninstall_app() {
    if [[ -e "$journal" || -L "$journal" ]]; then rollback_pending; fi
    for candidate in "$app" "$incoming" "$previous" "$saved" "$retired"; do
        if [[ -e "$candidate" || -L "$candidate" ]]; then
            valid_app "$candidate" || fatal 'identidade inesperada. Consulte RECOVERY.md.'
        fi
    done
    for candidate in "$app" "$incoming" "$previous" "$saved" "$retired"; do
        remove_inactive "$candidate"
    done
    /bin/rm -rf -- "$restore_stage"
    clear_extraction_stages
    log_event 'aplicativo e cópias removidos'
}
