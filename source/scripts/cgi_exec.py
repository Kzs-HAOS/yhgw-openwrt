import json
import sys
import uuid
import urllib.request

host = sys.argv[1]
password = sys.argv[2]
cmd = sys.argv[3]
args = sys.argv[4:]


def rpc(payload, timeout=30):
    req = urllib.request.Request(
        "http://%s/ubus" % host,
        data=json.dumps(payload).encode(),
        headers={"Content-Type": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read().decode())


login = rpc({
    "jsonrpc": "2.0", "id": 1, "method": "call",
    "params": ["00000000000000000000000000000000", "session", "login",
               {"username": "root", "password": password}],
})
token = login["result"][1]["ubus_rpc_session"]

boundary = "----cgiexec" + uuid.uuid4().hex
parts = []
for name, value in (
    ("sessionid", token),
    ("command", cmd),
    ("params", json.dumps(args)),
    ("env", json.dumps({})),
):
    parts.append(
        "--%s\r\nContent-Disposition: form-data; name=\"%s\"\r\n\r\n%s\r\n"
        % (boundary, name, value)
    )
parts.append("--%s--\r\n" % boundary)
body = "".join(parts).encode()

req = urllib.request.Request(
    "http://%s/cgi-bin/cgi-exec" % host,
    data=body,
    headers={"Content-Type": "multipart/form-data; boundary=%s" % boundary},
)
try:
    with urllib.request.urlopen(req, timeout=600) as r:
        sys.stdout.buffer.write(r.read())
except urllib.error.HTTPError as e:
    sys.stdout.write("HTTP %s\n" % e.code)
    sys.stdout.buffer.write(e.read())
