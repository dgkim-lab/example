#!/bin/sh
set -eu
cn=${1:?Usage: decrypt.sh CN}
openssl cms -decrypt -inform PEM -recip "keys/$cn/cert.pem" -inkey "keys/$cn/key.pem"
