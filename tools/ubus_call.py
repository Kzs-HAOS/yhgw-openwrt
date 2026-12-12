import json
import sys
import urllib.request

host, password, obj, method = sys.argv[1:5]
params = json.loads(sys.argv[5]) if len(sys.argv) > 5 else {}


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
res = rpc({"jsonrpc": "2.0", "id": 2, "method": "call",
           "params": [token, obj, method, params]})
print(json.dumps(res, ensure_ascii=False, indent=1))
