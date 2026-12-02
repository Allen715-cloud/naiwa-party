"""V92: load tools/guitar_record_v92.html in headless Edge over the DevTools protocol, await window.__result (the notes recorded with
the 吉他谱播放器 synthesis) and write each note's WAV. Standard library only (a minimal WebSocket client).
Usage: python -I tools/guitar_record_v92.py tools/guitar_record_v92.html assets/audio   (writes gtr_ds5 / gtr_cs5 / gtr_b4.wav)"""
import base64, hashlib, json, os, socket, struct, subprocess, sys, time, urllib.request
from pathlib import Path

html, out = Path(sys.argv[1]).resolve(), Path(sys.argv[2])
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
PORT = 9339
prof = Path(os.environ.get('TEMP', '.')) / 'haqi_edge_cdp_profile'
proc = subprocess.Popen([EDGE, '--headless=new', '--disable-gpu', '--no-first-run', f'--user-data-dir={prof}',
                         '--autoplay-policy=no-user-gesture-required', f'--remote-debugging-port={PORT}', 'about:blank'],
                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
try:
    for _ in range(50):
        try:
            pages = json.load(urllib.request.urlopen(f'http://127.0.0.1:{PORT}/json'))
            page = next(p for p in pages if p.get('type') == 'page')
            break
        except Exception:
            time.sleep(.2)
    ws_url = page['webSocketDebuggerUrl']
    host, path = ws_url[len('ws://'):].split('/', 1)
    h, p = host.split(':')
    s = socket.create_connection((h, int(p)))
    key = base64.b64encode(os.urandom(16)).decode()
    s.sendall((f'GET /{path} HTTP/1.1\r\nHost: {host}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n'
               f'Sec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n').encode())
    resp = b''
    while b'\r\n\r\n' not in resp:
        resp += s.recv(4096)
    assert b' 101 ' in resp.split(b'\r\n')[0], resp
    buf = resp.split(b'\r\n\r\n', 1)[1]

    def recv_exact(n):
        global buf
        while len(buf) < n:
            chunk = s.recv(1 << 20)
            if not chunk:
                raise EOFError
            buf += chunk
        data, buf = buf[:n], buf[n:]
        return data

    def send(obj):
        data = json.dumps(obj).encode(); mask = os.urandom(4); n = len(data)
        head = bytes([0x81]) + (bytes([0x80 | n]) if n < 126 else (bytes([0x80 | 126]) + struct.pack('>H', n) if n < 65536 else bytes([0x80 | 127]) + struct.pack('>Q', n)))
        s.sendall(head + mask + bytes(b ^ mask[i % 4] for i, b in enumerate(data)))

    def recv():
        msg = b''
        while True:
            b1, b2 = recv_exact(2)
            n = b2 & 0x7f
            if n == 126:
                n = struct.unpack('>H', recv_exact(2))[0]
            elif n == 127:
                n = struct.unpack('>Q', recv_exact(8))[0]
            payload = recv_exact(n)
            msg += payload
            if b1 & 0x80:
                return json.loads(msg)

    def call(i, method, params):
        send({'id': i, 'method': method, 'params': params})
        while True:
            m = recv()
            if m.get('id') == i:
                return m

    call(1, 'Page.enable', {})
    call(2, 'Page.navigate', {'url': html.as_uri()})
    time.sleep(1.5)
    r = call(3, 'Runtime.evaluate', {'expression': 'window.__result', 'awaitPromise': True, 'returnByValue': True, 'timeout': 60000})
    text = r['result']['result']['value']
    out.mkdir(parents=True, exist_ok=True)
    for line in text.split('\n'):
        name, midi, hz, b64 = line.split(' ')
        (out / (name + '.wav')).write_bytes(base64.b64decode(b64))
        print('RECORDED', name, 'midi', midi, hz, 'Hz')
finally:
    proc.terminate()
