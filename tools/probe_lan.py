import serial, time

cmds = [
    "ip link 2>/dev/null || ifconfig -a",
    "brctl show 2>/dev/null",
    "cat /proc/net/vlan/config 2>/dev/null",
    "cat /proc/net/vlan/eth0.6 2>/dev/null | head -8",
]

p = serial.Serial("COM6", 115200, timeout=0.2)
p.dtr = False
p.rts = False
p.reset_input_buffer()
out = ""
for c in cmds:
    p.write((c + "\r\n").encode())
    p.flush()
    time.sleep(3.5)
    while True:
        d = p.read(8192)
        if not d:
            break
        out += d.decode("utf-8", "replace")
p.close()
print(out[-3000:])
