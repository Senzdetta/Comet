#!/usr/bin/env bash
# https://github.com/SenzdettaCore/blsys

if [[
    ! -d '/data/data/com.termux' &&
    ! -d '/storage/emulated/0/Android/data'
]]; then
    if [[ ${EUID} -ne 0 ]]; then
        echo -e "\x1b[1;31m[!] \x1b[0mEUID: \x1b[0;32m${EUID} \x1b[0mroot required!" >&2
        exit 1
    fi
fi

function validate_binary() {
    local -a binary=(
        'bash'
        'uname'
        'curl'
        'chmod'
        'rm'
        'mkdir'
        'getconf'
        'sha256sum'
        'openssl'
    )

    local bin
    local missing=()

    for bin in "${binary[@]}"; do
        if ! command -v "${bin}" > /dev/null 2>&1; then
            missing+=("${bin}")
        fi
    done

    if [[ "${#missing[@]}" -gt 0 ]]; then
        {
            echo -e "\x1b[1;31m[!] \x1b[0mCommand: \x1b[0;32m${missing[*]} \x1b[0mnot found!"
            echo -e "\x1b[1;31m[!] \x1b[0mMake sure you have installed it!"
        } >&2
        exit 1
    fi
}; validate_binary

function check_connection() {
    local lrc
    local url="raw.githubusercontent.com/SenzdettaCore/blsys/main/README.md"

    echo -ne "\x1b[1;34m[*] \x1b[0mChecking connection..."

    command curl \
        -fsSL \
        --connect-timeout 5 \
        --max-time 10 \
        --range 0-0 \
        "https://${url}" \
        > /dev/null 2>&1
    lrc=${?}

    if [[ ${lrc} -eq 0 ]]; then
        echo -e " \x1b[1;90m- \x1b[0mexit: \x1b[0;32m${lrc}\x1b[0m"
    else
        echo -e " \x1b[1;90m- \x1b[0merror: \x1b[1;31m${lrc}\x1b[0m"
        exit 1
    fi
}; check_connection

if [[ ! -d "${PREFIX:-/usr}/bin" ]]; then
    command mkdir -p "${PREFIX:-/usr}/bin" || {
        echo -e "\x1b[1;31m[!] \x1b[0mFailed to create directory: \x1b[0;32m${PREFIX:-/usr}/bin\x1b[0m" >&2
        exit 1
    }
fi

function check_bver_local() {
    local lcontent
    local blrc

    if ! command -v blsys > /dev/null 2>&1; then
        echo 'v?'
        return
    fi

    lcontent="$(command blsys --version 2>/dev/null)"
    blrc=${?}

    if [[ ${blrc} -ne 0 || -z "${lcontent}" ]]; then
        echo 'v?'
        return
    fi

    echo -e "${lcontent}"
}

function check_bver_remote() {
    local curlrc
    local vcontent
    local vurl="raw.githubusercontent.com/SenzdettaCore/blsys/main/version.txt"

    vcontent="$(command curl -fsSL "https://${vurl}" 2>/dev/null)"
    curlrc=${?}

    vcontent="${vcontent#*: }"

    if [[ -z "${vcontent}" || ${curlrc} -ne 0 ]]; then
        vcontent='v0.1'
    fi

    echo -e "${vcontent}"
}

msgblsys='Updating'
if ! command -v blsys > /dev/null 2>&1; then
    msgblsys='Installing'
    echo -e "\x1b[0;33m[!] \x1b[0mBlsys is not installed!" >&2
fi

function detect_libc() {
    if [[ "$(command uname -o 2>/dev/null)" = "Android" ]]; then
        echo "bionic"
        return
    fi

    if command getconf 'GNU_LIBC_VERSION' > /dev/null 2>&1; then
        echo "gnu"
        return
    fi

    local f
    for f in '/lib/ld-musl-'*; do
        if [[ -e "${f}" ]]; then
            echo "musl"
            return
        fi
    done

    echo "unknown"
}

function verify_sha256() {
    local url="github.com/SenzdettaCore/blsys/releases/download/latest/sha256sums.txt"
    local file="${1}"
    local name="${2}"
    local sums

    local hash
    local fname
    local expected
    local actual

    sums="$(
        command curl \
            -fsSL "https://${url}" \
            2>/dev/null
    )" || return 1

    while read -r hash fname; do
        if [[ "${fname}" == "${name}" ]]; then
            expected="${hash}"
            break
        fi
    done <<< "${sums}"

    [[ -n "${expected}" ]] || return 1

    if command -v sha256sum > /dev/null 2>&1; then
        read -r actual _ < <(command sha256sum "${file}")
    elif command -v openssl > /dev/null 2>&1; then
        actual="$(command openssl dgst -sha256 "${file}")"
        actual="${actual##*= }"
    else
        return 1
    fi

    [[ "${actual}" == "${expected}" ]]
}

function compile_from_source() {
    local url="github.com/SenzdettaCore/blsys"

    local -a binary=(
        'git'
    )

    local bin
    local missing=()

    for bin in "${binary[@]}"; do
        if ! command -v "${bin}" > /dev/null 2>&1; then
            missing+=("${bin}")
        fi
    done

    if [[ "${#missing[@]}" -gt 0 ]]; then
        {
            echo -e "\x1b[1;31m[!] \x1b[0mCommand: \x1b[0;32m${missing[*]} \x1b[0mnot found!"
            echo -e "\x1b[1;31m[!] \x1b[0mMake sure you have installed it!"
        } >&2
        exit 1
    fi

    echo -ne "\x1b[1;34m[*] \x1b[0m${msgblsys}: \x1b[0;32m${url}\x1b[0m"

    command mkdir -p "${TMPDIR:-${PREFIX:-}}/tmp/blsys-install-state"

    command git clone --depth 1 "https://${url}.git" "${TMPDIR:-${PREFIX:-}}/tmp/blsys-install-state/blsys" > /dev/null 2>&1
    __blsys_install_sh_no_output__=true command bash "${TMPDIR:-${PREFIX:-}}/tmp/blsys-install-state/blsys/install.sh"
    local lrc=${?}

    command rm -rf "${TMPDIR:-${PREFIX:-}}/tmp/blsys-install-state"

    if [[ ${lrc} -eq 0 ]]; then
        echo -e " \x1b[1;90m- \x1b[0mexit: \x1b[0;32m${lrc}\x1b[0m"
    else
        echo -e " \x1b[1;90m- \x1b[0merror: \x1b[1;31m${lrc}\x1b[0m"
        exit 1
    fi
}

function download_binary() {
    local is_musl=false

    local os="${1,,}"
    os="${os#*/}"

    local machine="${2,,}"; machine="${machine#*/}"
    local kernel="${3,,}"

    local libc="$(detect_libc)"
    if [[ "${libc}" == 'musl' ]]; then
        echo -e "\x1b[0;33m[!] \x1b[0mPrebuilt binary for: \x1b[0;32m${libc} \x1b[0mis not available!" >&2
        echo -e "\x1b[1;34m[*] \x1b[0m${msgblsys} via compile from source..."
        compile_from_source
        is_musl=true
    fi

    if [[ "${is_musl}" != true ]]; then
        case "${machine}" in
            'arm64' | 'aarch64') machine='aarch64' ;;
            'armv6l' | 'armv6a') machine='armv6l' ;;
            'arm' | 'arm32' | 'armv7l' | 'armv7a' | 'armhf') machine='armv7l' ;;
            'armv8l' | 'armv8a')
                if [[ "${kernel}" == '32' ]]; then
                    machine='armv7l'
                elif [[ "${kernel}" == '64' ]]; then
                    machine='aarch64'
                else
                    machine="${machine}"
                fi
                ;;
            '386' | 'i386' | 'i686') machine='i686' ;;
            'amd64' | 'x86_64') machine='x86_64' ;;
            'riscv')
                if [[ "${kernel}" == '32' ]]; then
                    machine='riscv32'
                elif [[ "${kernel}" == '64' ]]; then
                    machine='riscv64'
                else
                    machine="${machine}"
                fi
                ;;
            'mips' | 'mips32' | 'mipseb') machine='mips' ;;
            'mipsle' | 'mips32le' | 'mips32el') machine='mipsle' ;;
            *) machine="${machine}" ;;
        esac

        local url="github.com/SenzdettaCore/blsys/releases/download/latest/blsys-${os}-${machine}"
        echo -ne "\x1b[1;34m[*] \x1b[0m${msgblsys}: \x1b[0;32m${url}\x1b[0m"

        command curl -sfL "https://${url}" -o "${PREFIX:-/usr}/bin/blsys" > /dev/null 2>&1
        local lrc=${?}

        if [[ ${lrc} -eq 0 ]]; then
            echo -e " \x1b[1;90m- \x1b[0mexit: \x1b[0;32m${lrc}\x1b[0m"

            echo -ne "\x1b[1;34m[*] \x1b[0mVerifying sha256..."
            verify_sha256 "${PREFIX:-/usr}/bin/blsys" "blsys-${os}-${machine}"
            local hashrc=${?}

            if [[ ${hashrc} -ne 0 ]]; then
                echo -e " \x1b[1;90m- \x1b[0merror: \x1b[1;31m${hashrc}\x1b[0m"

                command rm -f "${PREFIX:-/usr}/bin/blsys"

                echo -e "\x1b[0;33m[!] \x1b[0mHash unmatch!" >&2
                echo -e "\x1b[1;34m[*] \x1b[0m${msgblsys} via compile from source..."
                compile_from_source
            else
                echo -e " \x1b[1;90m- \x1b[0mexit: \x1b[0;32m${hashrc}\x1b[0m"
            fi
        else
            echo -e " \x1b[1;90m- \x1b[0merror: \x1b[1;31m${lrc}\x1b[0m"

            if [[ -f "${PREFIX:-/usr}/bin/blsys" ]]; then
                command rm -rf "${PREFIX:-/usr}/bin/blsys" || {
                    echo -e "\x1b[1;31m[!] \x1b[0mFailed to remove: \x1b[0;32m${PREFIX:-/usr}/bin/blsys\x1b[0m" >&2
                }
            fi

            echo -e "\x1b[0;33m[!] \x1b[0mPrebuilt binary for: \x1b[0;32m${os}-${machine} \x1b[0mis not available!" >&2
            echo -e "\x1b[1;34m[*] \x1b[0m${msgblsys} via compile from source..."
            compile_from_source
        fi
    fi

    if [[ -f "${PREFIX:-/usr}/bin/blsys" ]]; then
        if [[ ! -x "${PREFIX:-/usr}/bin/blsys" ]]; then
            command chmod 0755 "${PREFIX:-/usr}/bin/blsys" || {
                echo -e "\x1b[1;31m[!] \x1b[0mFailed to set permission: \x1b[0;32m0755 \x1b[1;90m-> \x1b[0;32m${PREFIX:-/usr}/bin/blsys\x1b[0m" >&2
            }
        fi
    else
        echo -e "\x1b[1;31m[!] \x1b[0mFailed to installing \x1b[0;32mblsys\x1b[0m" >&2
        exit 1
    fi
}

bver_local="$(check_bver_local)"
bver_remote="$(check_bver_remote)"

if [[ "${bver_local}" != "${bver_remote}" ]]; then
    echo -e "\x1b[1;34m[*] \x1b[0mVersion: \x1b[0;32mblsys ${bver_local} \x1b[1;90m-> \x1b[0;32mblsys ${bver_remote}\x1b[0m"
    download_binary \
        "$(command uname -o)" \
        "$(command uname -m)" \
        "$(command getconf 'LONG_BIT')"
else
    echo -e "\x1b[1;34m[*] \x1b[0mBlsys is already up to date."
fi

export __root__="$(
    command blsys \
        --lookpath "${BASH_SOURCE[0]}" \
        --rtt 0
)"; readonly __root__

export __manifest__="${__root__}/manifest.meta"; readonly __manifest__
export __bspec__="${__root__}/packages.bspec"; readonly __bspec__

function validate_machine() {
    local user_platform="$(command blsys --platform)"
    echo -ne "\x1b[1;34m[*] \x1b[0mChecking platform support: \x1b[0;32m${user_platform}\x1b[0m"

    local lrc
    command blsys --platform --support "${__manifest__}"
    lrc=${?}

    if [[ ${lrc} -eq 0 ]]; then
        echo -e " \x1b[1;90m- \x1b[0mexit: \x1b[0;32m${lrc}\x1b[0m"
    else
        echo -e " \x1b[1;90m- \x1b[0merror: \x1b[1;31m${lrc}\x1b[0m"
        echo -e "\x1b[1;31m[!] \x1b[0mUnsupported platform: \x1b[0;32m${user_platform}\x1b[0m" >&2
        exit 1
    fi

    local euid="$(command blsys --geteuid)"
    if [[ "${user_platform}" != 'android' ]]; then
        if [[ ${euid} -ne 0 ]]; then
            echo -e "\x1b[1;31m[!] \x1b[0mEUID: \x1b[0;32m${euid} \x1b[0mroot required!" >&2
            exit 1
        fi
    fi

    if ((
        BASH_VERSINFO[0] < 4 ||
        (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] < 4)
    )); then
        echo -e "\x1b[0;33m[!] \x1b[0mWarning bash version: \x1b[0;31m${BASH_VERSION} \x1b[1;90m< \x1b[0;32mv4.4\x1b[0m" >&2
    fi
}; validate_machine

unset msgblsys
unset bver_local
unset bver_remote

unset -f validate_binary
unset -f check_connection
unset -f check_bver_remote
unset -f check_bver_local
unset -f detect_libc
unset -f verify_sha256
unset -f compile_from_source
unset -f download_binary
unset -f validate_machine

: '[ Initcaller ]'; {
    export __initcaller_state__='install'; readonly __initcaller_state__

    source <(command blsys --codegen 'import')

    if [[ ! -f "${__root__}/.blsys/${__initcaller_state__}.sh" ]]; then
        echo -e "\x1b[1;31m[!] \x1b[0mFile: \x1b[0;32m${__root__}/.blsys/${__initcaller_state__}.sh \x1b[0mnot found!" >&2
        exit 1
    fi

    echo -e "\x1b[1;34m[*] \x1b[0mCall: \x1b[0;32mblsys::${__initcaller_state__}\x1b[0m"
    source "${__root__}/.blsys/${__initcaller_state__}.sh"

    if ! declare -F blsys::${__initcaller_state__} > /dev/null 2>&1; then
        echo -e "\x1b[1;31m[!] \x1b[0mSymbol: \x1b[0;32mblsys::${__initcaller_state__} \x1b[0mnot found!" >&2
        exit 1
    fi

    blsys::${__initcaller_state__} "${@}"
    rc=${?}
}

set +T 2>/dev/null || builtin true
trap - DEBUG ERR RETURN EXIT 2>/dev/null || builtin true

function postfunc_untrap_signals() {
    local -a extra=(
        'EXIT'
        'ERR'
        'DEBUG'
        'RETURN'
        'HUP'
        'INT'
        'QUIT'
        'TERM'
        'USR1'
        'USR2'
        'PIPE'
        'ALRM'
        'CHLD'
        'CONT'
        'TSTP'
        'WINCH'
    )

    local sig
    for sig in $(
        compgen -A signal 2>/dev/null || builtin true
    ) "${extra[@]}"; do
        if [[ ${sig} == 'SIGJUNK'* ]]; then
            continue
        fi
        trap - "${sig}" 2>/dev/null || builtin true
    done
}; postfunc_untrap_signals; unset -f postfunc_untrap_signals

exit ${rc}

# Copyright (c) 2026 Senzdetta