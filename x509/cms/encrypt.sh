#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "$0")/cms-common.sh"

if [[ $use_pass == true ]]; then
    exec openssl cms -encrypt -aes256 -binary -outform PEM /dev/fd/4 4<<<"$cert"
fi
exec openssl cms -encrypt -aes256 -binary -outform PEM "keys/$identifier/cert.pem"
