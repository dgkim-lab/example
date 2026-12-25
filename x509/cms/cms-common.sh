usage() {
    echo "Usage: ${0##*/} CN" >&2
    echo "       ${0##*/} --pass {CN|EMAIL|cn=CN|email=EMAIL}" >&2
    echo "       ${0##*/} --pass-entry PASS_DIRECTORY" >&2
    exit 1
}
use_pass=false
pass_option=
case "${1-}" in
    --pass|--pass-entry)
        pass_option=$1
        use_pass=true
        shift
        ;;
esac
[[ $# == 1 ]] || usage
identifier=$1

if [[ $pass_option == --pass-entry ]]; then
    entry=${identifier%/}
    case "$entry" in ''|/*|-*|*$'\n'*|*$'\r'*) usage;; esac
    case "/$entry/" in *//*|*/./*|*/../*) usage;; esac
elif [[ $use_pass == true ]]; then
    case "$identifier" in
        cn=*) attribute=cn; identifier=${identifier#cn=} ;;
        email=*) attribute=email; identifier=${identifier#email=} ;;
        *@*) attribute=email ;;
        *) attribute=cn ;;
    esac
    if [[ $attribute == email ]]; then
        [[ $identifier =~ ^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+$ ]] || usage
    else
        case "$identifier" in ''|.|..|*[!a-zA-Z0-9._-]*) usage;; esac
    fi
    entry="x509/$attribute=$identifier"
else
    case "$identifier" in ''|.|..|*[!a-zA-Z0-9._-]*) usage;; esac
fi

if [[ $use_pass == true ]]; then
    # pass normally runs tty on stdin, which is redirected here.
    if [[ -z ${GPG_TTY:-} ]]; then
        if [[ -t 2 ]]; then
            GPG_TTY=$(tty <&2)
            export GPG_TTY
        elif terminal=$(tty 2>/dev/null </dev/tty); then
            export GPG_TTY="$terminal"
        fi
    fi
    cert=$(pass show "$entry/cert.pem" </dev/null)
fi
