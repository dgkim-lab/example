#!/bin/sh
set -eu
cn=${1:?Usage: create.sh CN}
case "$cn" in *[!a-zA-Z0-9._-]*) echo 'Use letters, digits, dot, underscore or dash' >&2; exit 1;; esac
umask 077
mkdir -p keys
mkdir "keys/$cn"
openssl req -x509 -newkey rsa:3072 -noenc -days 365 -subj "/CN=$cn" \
    -keyout "keys/$cn/key.pem" -out "keys/$cn/cert.pem"
