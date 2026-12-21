#!/bin/sh
set -eu
cn=${1:?Usage: encrypt.sh CN}
openssl cms -encrypt -aes256 -binary -outform PEM "keys/$cn/cert.pem"
