"""Append an invisible signature to the exact sample.pdf fixture."""
import argparse
import hashlib
from pathlib import Path
import subprocess
import time

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--chain", action="store_true", help="embed chain.pem")
args = parser.parse_args()
pdf = Path("sample.pdf").read_bytes()
# Object numbers, page resources and the previous xref offset belong to this file.
if hashlib.sha256(pdf).hexdigest() != "2ee06c6c0566a0d0aeaf83c83e15f2f9a11ec2f06b7964d9d1e062090650bb2a":
    raise SystemExit("Expected the original sample.pdf")

reserved = 32768
placeholder = b" " * 50
date = time.strftime("D:%Y%m%d%H%M%SZ", time.gmtime()).encode()
page = pdf.split(b"3 0 obj\n<<")[1].split(b">>\nendobj")[0]
objects = {
    1: b"/Type /Catalog /Pages 2 0 R /AcroForm << /Fields [7 0 R] /SigFlags 3 >>",
    3: page + b" /Annots [7 0 R]",
    7: b"/Type /Annot /Subtype /Widget /FT /Sig /T (Sig1) /Rect [0 0 0 0] /P 3 0 R /F 132 /V 8 0 R",
    8: b"/Type /Sig /Filter /Adobe.PPKLite /SubFilter /adbe.pkcs7.detached "
       b"/M (%s) /ByteRange [%s] /Contents <%s>" % (date, placeholder, b"0" * reserved),
}
xref = b"xref\n"
for number, body in objects.items():
    xref += b"%d 1\n%010d 00000 n \n" % (number, len(pdf))
    pdf += b"%d 0 obj\n<< %s >>\nendobj\n" % (number, body)
pdf += xref + b"trailer\n<< /Size 9 /Root 1 0 R /Prev 1215 >>\nstartxref\n%d\n" % len(pdf)

# Sign everything except the hex string containing the CMS signature.
start = pdf.index(b"/Contents <") + len(b"/Contents ")
end = start + reserved + 2
ranges = b"0 %d %d %d" % (start, end, len(pdf) - end)
pdf = pdf.replace(placeholder, ranges.ljust(len(placeholder)), 1)
command = ["openssl", "cms", "-sign", "-binary", "-md", "sha256", "-outform", "DER",
           "-signer", "cert.pem", "-inkey", "key.pem"]
if args.chain:
    command.extend(["-certfile", "chain.pem"])
cms = subprocess.check_output(command, input=pdf[:start] + pdf[end:]).hex().encode()
if len(cms) > reserved:
    raise SystemExit("Signature exceeds the reserved space")
output = Path("signed-with-chain.pdf" if args.chain else "signed-without-chain.pdf")
output.write_bytes(pdf[:start + 1] + cms.ljust(reserved, b"0") + pdf[end - 1:])
print(output)
