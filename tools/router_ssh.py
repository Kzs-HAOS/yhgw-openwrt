import sys

import paramiko

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

host = sys.argv[1]
user = sys.argv[2]
password = sys.argv[3]
cmd = sys.argv[4]

c = paramiko.SSHClient()
c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
c.connect(host, username=user, password=password, timeout=10, allow_agent=False, look_for_keys=False)
stdin, stdout, stderr = c.exec_command(cmd, timeout=30)
out = stdout.read().decode("utf-8", "replace")
err = stderr.read().decode("utf-8", "replace")
print(out, end="")
if err.strip():
    print("[stderr]", err, end="")
c.close()
