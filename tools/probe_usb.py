import serial, time, sys

cmds = [
    "lsmod | grep 8822",
    "ls /sys/bus/usb/drivers",
    "cat /sys/bus/usb/devices/*/idVendor",
    "cat /sys/bus/usb/devices/*/idProduct",
    "ls /sys/bus",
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
print(out[-2500:])
