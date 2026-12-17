#!/usr/bin/env python3
"""Transparent TCP relay: 127.0.0.1:18123 -> 10.0.0.178:8123 (Home Assistant).

The lephone's HomeAssistant App posts BLE scan data to http://127.0.0.1:18123.
ADB reverse forwards the phone's 127.0.0.1:18123 to this host's 127.0.0.1:18123,
and this relay carries it to HA over the LAN. No WiFi is used on the phone.
"""
import socket
import threading
import logging

LISTEN_HOST = "127.0.0.1"
LISTEN_PORT = 18123
TARGET_HOST = "10.0.0.178"
TARGET_PORT = 8123
BUF = 65536

logging.basicConfig(level=logging.INFO,
                    format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger("kzs-ha-relay")


def pump(src, dst, tag):
    try:
        while True:
            data = src.recv(BUF)
            if not data:
                break
            dst.sendall(data)
    except Exception as e:
        log.debug("%s: %s", tag, e)
    finally:
        try:
            dst.shutdown(socket.SHUT_WR)
        except Exception:
            pass


def handle(conn, addr):
    log.info("connect from %s", addr)
    try:
        up = socket.create_connection((TARGET_HOST, TARGET_PORT), timeout=10)
    except Exception as e:
        log.error("cannot reach HA %s:%s: %s", TARGET_HOST, TARGET_PORT, e)
        conn.close()
        return
    t1 = threading.Thread(target=pump, args=(conn, up, "phone->ha"), daemon=True)
    t2 = threading.Thread(target=pump, args=(up, conn, "ha->phone"), daemon=True)
    t1.start()
    t2.start()
    t1.join()
    t2.join()
    conn.close()
    up.close()


def main():
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind((LISTEN_HOST, LISTEN_PORT))
    srv.listen(16)
    log.info("listening on %s:%s -> %s:%s", LISTEN_HOST, LISTEN_PORT,
             TARGET_HOST, TARGET_PORT)
    while True:
        conn, addr = srv.accept()
        threading.Thread(target=handle, args=(conn, addr), daemon=True).start()


if __name__ == "__main__":
    main()
