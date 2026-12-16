"""A stand-in for greetd: accepts the password "test". Usage: fakegreetd.py <socket>"""
import json, os, socket, struct, sys
path = sys.argv[1]
if os.path.exists(path): os.unlink(path)
server = socket.socket(socket.AF_UNIX); server.bind(path); server.listen()
while True:
    client, _ = server.accept()
    while len(head := client.recv(4)) == 4:
        m = json.loads(client.recv(struct.unpack("=I", head)[0]))
        print({k: (f"<{len(v or '')} chars>" if k == "response" else v) for k, v in m.items()}, flush=True)
        r = {"type": "success"}
        if m["type"] == "create_session":
            r = {"type": "auth_message", "auth_message_type": "secret", "auth_message": "Password: "}
        elif m["type"] == "post_auth_message_response" and m.get("response") != "test":
            r = {"type": "error", "error_type": "auth_error", "description": "bad"}
        b = json.dumps(r).encode(); client.sendall(struct.pack("=I", len(b)) + b)
