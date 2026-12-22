usage() { echo "Usage: ${0##*/} [--pass] CN" >&2; exit 1; }
use_pass=false
if [[ ${1-} == --pass ]]; then
    use_pass=true
    shift
fi
[[ $# == 1 ]] || usage
cn=$1
case "$cn" in ''|.|..|*[!a-zA-Z0-9._-]*) usage;; esac

if [[ $use_pass == true ]]; then
    entry="x509/cn=$cn"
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
