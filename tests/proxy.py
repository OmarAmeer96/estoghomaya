"""A web proxy for the Android test: Android's own network code uses it, Godot's does not.
So with everything else blocked, the game must go through Android's way, as on Omar's phone."""
import socket, sys, threading

def pump(a, b):
    try:
        while data := a.recv(65536):
            b.sendall(data)
    except OSError:
        pass
    for s in (a, b):
        try: s.shutdown(socket.SHUT_RDWR)
        except OSError: pass

def serve(c):
    head = b""
    while b"\r\n\r\n" not in head:
        got = c.recv(4096)
        if not got: return
        head += got
    method, target = head.split()[:2]
    if method != b"CONNECT":
        c.close(); return
    host, port = target.decode().rsplit(":", 1)
    print(host, flush=True)
    out = socket.create_connection((host, int(port)), 10)
    c.sendall(b"HTTP/1.1 200 OK\r\n\r\n")
    threading.Thread(target=pump, args=(out, c), daemon=True).start()
    pump(c, out)

s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("0.0.0.0", int(sys.argv[1]))); s.listen(50)
while True:
    threading.Thread(target=serve, args=(s.accept()[0],), daemon=True).start()
