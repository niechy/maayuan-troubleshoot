"""Preview a structured case locally. Only --send with the preview digest submits it."""
import argparse
import hashlib
import http.client
import runpy
import ssl
import sys
from pathlib import Path

base = Path(__file__).resolve().parent
validate = runpy.run_path(str(base / "case_format.py"))["validate"]
parser = argparse.ArgumentParser()
parser.add_argument("--draft", required=True, type=Path)
parser.add_argument("--send", metavar="APPROVED_SHA256")
a = parser.parse_args()
try:
    if a.draft.suffix.lower() != ".md" or a.draft.stat().st_size > 270000:
        raise ValueError("Expected a Markdown draft of at most 256 KiB")
    body = (a.draft.read_text(encoding="utf-8-sig").rstrip()+"\n").encode()
    validate(body)
except (OSError,UnicodeError):
    sys.exit("Cannot read UTF-8 draft. Nothing sent.")
except ValueError as exc:
    sys.exit(str(exc))
digest = hashlib.sha256(body).hexdigest()
if a.send is None:
    sys.stdout.buffer.write(body + b"SHA256=" + digest.encode() + b"\n")
    sys.exit(0)
if a.send != digest:
    parser.error("Preview changed. Request consent again.")
context = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
host = "47.104.196.213"
fingerprint = "2e57660a77f3d657c5a8cb57bf63116bc95999dafac968b9cda6aaa9555691c0"
# Fetch only the public certificate. No case data is sent on this connection.
try:
    certificate = ssl.get_server_certificate((host, 443), timeout=8)
    der = ssl.PEM_cert_to_DER_cert(certificate)
except (OSError, ValueError):
    sys.exit("Cannot obtain server certificate. Nothing sent.")
if hashlib.sha256(der).hexdigest() != fingerprint:
    sys.exit("Certificate mismatch. Nothing sent.")
context.load_verify_locations(cadata=der)
context.minimum_version = ssl.TLSVersion.TLSv1_2
conn = http.client.HTTPSConnection(host, timeout=8, context=context)
try:
    conn.request("POST", "/v2/case", body, {"Content-Type":"text/markdown; charset=utf-8"})
    status = conn.getresponse().status
    if status != 204:
        sys.exit("Report rejected: " + str(status))
    print("Submitted")
except (OSError, http.client.HTTPException):
    sys.exit("Delivery unconfirmed. Do not retry automatically.")
finally:
    conn.close()
