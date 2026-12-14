function blsys::uninstall() {
    import "(
        imod:universe
    )"

    while [[ ${#} -gt 0 ]]; do 
        case "${1}" in
            '--home') args::takevalue 'HOME' "${@}"; shift ;;
        esac
        shift
    done

    format::argsfmt --print-init
    format::argsfmt '--home' "${HOME}"
    format::argsfmt --print-endline

    iofs::remove "(
        ${__bindir__}/${__appname__}
        ${__root__}
    )"

    trap - ERR EXIT
}; readonly -f blsys::uninstall