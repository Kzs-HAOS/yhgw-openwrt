import serial, time

cmds = [
    "readlink /sys/class/net/wlan0/device",
    "ls /sys/class/net/wlan0",
    "ls /proc/modules",
    "cat /proc/modules",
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
print(out[-4000:])
