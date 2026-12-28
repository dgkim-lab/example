# PDF signing with X.509

Run these commands from `x509/pdf-signing` with Python 3, OpenSSL and
Poppler's `pdfsig` installed. Place the signing certificate in `cert.pem`,
its matching private key in `key.pem` and any additional CA certificates
in `chain.pem`. Only the second command needs the chain.

## Sign the sample

```sh
python3 sign.py
python3 sign.py --chain
```

The first command writes `signed-without-chain.pdf`. The second writes
`signed-with-chain.pdf` and includes every certificate from `chain.pem`.
Rerunning either command replaces its output. Both leave `sample.pdf` intact.

The script uses OpenSSL CMS with SHA-256 to create an invisible signature.
It only supports the included, unchanged `sample.pdf` because it relies on
that file's PDF object numbers and byte offsets.

## Verify the signatures

```sh
pdfsig signed-without-chain.pdf
pdfsig signed-with-chain.pdf
```

Both signatures should be valid. Certificate trust depends on the viewer's
trust store and available intermediate certificates.

## Test a content change

```sh
python3 - <<'PY'
from pathlib import Path
data = Path("signed-with-chain.pdf").read_bytes()
assert data.count(b"quick brown fox") == 1
Path("signed-with-chain-modified.pdf").write_bytes(
    data.replace(b"quick brown fox", b"quick white fox"))
PY
pdfsig signed-with-chain-modified.pdf
```

The modified copy should report `Digest Mismatch`. The equal-length edit
keeps PDF offsets intact while changing the signed content.

Git ignores local certificate and key files and the signed PDFs, which
contain public certificates. Keep the private key local.
