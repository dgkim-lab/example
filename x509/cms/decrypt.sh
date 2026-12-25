#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "$0")/cms-common.sh"

if [[ $use_pass == false ]]; then
    exec openssl cms -decrypt -inform PEM -recip "keys/$identifier/cert.pem" -inkey "keys/$identifier/key.pem"
fi

# Preserve the CMS input on fd 3 while the pipe carries the private key.
{
    pass show "$entry/key.pem" </dev/null |
        openssl cms -decrypt -inform PEM -in /dev/fd/3 \
            -recip /dev/fd/4 -inkey /dev/stdin 4<<<"$cert"
} 3<&0
