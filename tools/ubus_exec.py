import base64
import json
import sys
import urllib.request

host = sys.argv[1]
password = sys.argv[2]
cmd = sys.argv[3]
args = sys.argv[4:]

opener = urllib.request.build_opener()


def rpc(payload, timeout=300):
    req = urllib.request.Request(
        "http://%s/ubus" % host,
        data=json.dumps(payload).encode(),
        headers={"Content-Type": "application/json"},
    )
    with opener.open(req, timeout=timeout) as r:
        return json.loads(r.read().decode())


login = rpc({
    "jsonrpc": "2.0", "id": 1, "method": "call",
    "params": ["00000000000000000000000000000000", "session", "login",
               {"username": "root", "password": password}],
})
token = login["result"][1]["ubus_rpc_session"]
res = rpc({
    "jsonrpc": "2.0", "id": 2, "method": "call",
    "params": [token, "file", "exec", {"command": cmd, "params": args}],
}, timeout=600)


def dec(v):
    if not isinstance(v, str):
        return ""
    try:
        return base64.b64decode(v).decode("utf-8", "replace")
    except Exception:
        return v


body = res.get("result", [None, {}])[1] if isinstance(res.get("result"), list) else {}
print("code=%s" % body.get("code"))
out = dec(body.get("stdout"))
err = dec(body.get("stderr"))
if out:
    print(out, end="" if out.endswith("\n") else "\n")
if err:
    print("[stderr]", err, end="" if err.endswith("\n") else "\n")
