import serial, time

cmds = [
    "grep -i 8822 /proc/kallsyms | sed -n 1,6p",
    "grep -i rtw_ /proc/kallsyms | sed -n 1,6p",
    "grep -iE 'pci_|_pcie' /proc/kallsyms | sed -n 1,8p",
    "cat /proc/cmdline",
]

p = serial.Serial("COM6", 115200, timeout=0.2)
p.dtr = False
p.rts = False
p.reset_input_buffer()
out = ""
for c in cmds:
    p.write((c + "\r\n").encode())
    p.flush()
    time.sleep(4)
    while True:
        d = p.read(8192)
        if not d:
            break
        out += d.decode("utf-8", "replace")
p.close()
print(out[-3000:])
