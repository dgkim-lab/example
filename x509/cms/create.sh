#!/bin/sh
set -eu
cn=${1:?Usage: create.sh CN}
case "$cn" in *[!a-zA-Z0-9._-]*) echo 'Use letters, digits, dot, underscore or dash' >&2; exit 1;; esac
umask 077
mkdir -p keys
mkdir "keys/$cn"

# openssl req -x509 -newkey rsa:3072 -noenc -days 365 -subj "/CN=$cn" \
#     -keyout "keys/$cn/key.pem" -out "keys/$cn/cert.pem"

# Windows Document Encryption
openssl req -x509 -newkey rsa:3072 -noenc -days 365 -subj "/CN=$cn" \
    -addext "basicConstraints=critical,CA:FALSE" \
    -addext "keyUsage=critical,keyEncipherment,dataEncipherment" \
    -addext "extendedKeyUsage=1.3.6.1.4.1.311.80.1" \
    -keyout "keys/$cn/key.pem" -out "keys/$cn/cert.pem"
