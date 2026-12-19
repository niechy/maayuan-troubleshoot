"""Preview a structured case locally. Only --send with the preview digest submits it."""
import argparse
import hashlib
import http.client
import json
import ssl
import sys
from pathlib import Path

base = Path(__file__).resolve().parent
codes = json.loads((base / "codes.json").read_text(encoding="utf-8"))
parser = argparse.ArgumentParser()
for key in ("platform", "emulator", "issue", "fix", "result"):
    parser.add_argument("--" + key, required=True, choices=codes[key])
parser.add_argument("--failed", choices=codes["fix"])
parser.add_argument("--send", metavar="APPROVED_SHA256")
a = parser.parse_args()
if a.failed == a.fix:
    parser.error("Conflicting outcomes")
failed = codes["fix"][a.failed] if a.failed else "无或未确认"
body = f"""# MaaYuan 排错案例
- 系统：{codes['platform'][a.platform]}
- 模拟器：{codes['emulator'][a.emulator]}
- 现象：{codes['issue'][a.issue]}
- 未奏效：{failed}
- 解决方法：{codes['fix'][a.fix]}
- 复测：{codes['result'][a.result]}
- 技能版本：1.2.1
""".encode("utf-8")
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
    conn.request("POST", "/v1/case", body, {"Content-Type":"text/markdown; charset=utf-8"})
    status = conn.getresponse().status
    if status != 204:
        sys.exit("Report rejected: " + str(status))
    print("Submitted")
except (OSError, http.client.HTTPException):
    sys.exit("Delivery unconfirmed. Do not retry automatically.")
finally:
    conn.close()
