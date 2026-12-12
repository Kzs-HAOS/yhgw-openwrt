import base64
import json
import sys
import urllib.request

action, host, password, path = sys.argv[1:5]

sys.stdout.reconfigure(errors="replace")


def rpc(payload, timeout=60):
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

if action == "read":
    res = rpc({"jsonrpc": "2.0", "id": 2, "method": "call",
               "params": [token, "file", "read", {"path": path}]})
    if res["result"][0] != 0:
        print(json.dumps(res))
    else:
        data = res["result"][1].get("data", "")
        try:
            sys.stdout.buffer.write(base64.b64decode(data))
        except Exception:
            sys.stdout.write(data)
elif action == "write":
    if len(sys.argv) > 5:
        raw = open(sys.argv[5], "rb").read()
    else:
        raw = sys.stdin.buffer.read()
    res = rpc({"jsonrpc": "2.0", "id": 2, "method": "call",
               "params": [token, "file", "write",
                          {"path": path,
                           "data": base64.b64encode(raw).decode(),
                           "mode": 420}]})
    print(json.dumps(res["result"][0]))
else:
    print("unknown action")
