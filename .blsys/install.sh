function blsys::install() {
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

    package::finsdep
    path::ensure_path
    app::automove_app

    autosetup::golang

    system::cmdcheck "${__appname__}"
    trap - ERR EXIT
}; readonly -f blsys::install