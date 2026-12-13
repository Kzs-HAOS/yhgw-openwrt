import serial, time

cmds = [
    "ls /proc/device-tree | tr '\\n' ' '",
    "cat /sys/class/net/wlan0/uevent",
    "cat /proc/net/wireless",
    "cat /sys/module/*/parameters/* 2>/dev/null | grep -i 8822",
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
