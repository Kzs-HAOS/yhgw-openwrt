import json
import sys
import urllib.parse
import urllib.request

host, password, path = sys.argv[1:4]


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

url = "http://%s/cgi-bin/cgi-download" % host
data = urllib.parse.urlencode({"sessionid": token, "path": path}).encode()
try:
    req = urllib.request.Request(
        url, data=data,
        headers={"Content-Type": "application/x-www-form-urlencoded"})
    with urllib.request.urlopen(req, timeout=60) as r:
        sys.stdout.buffer.write(r.read())
except urllib.error.HTTPError as e:
    sys.stdout.write("HTTP %s\n" % e.code)
    sys.stdout.buffer.write(e.read())
