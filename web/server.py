"""HTTP/SSE service for one shared simulation (Python standard library)."""
import argparse
import hmac
import json
import os
import secrets
import threading
import time
from http.cookies import CookieError, SimpleCookie
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

from .build import build, ROOT
from .engine import Engine, Rejected, require

STATIC = Path(__file__).parent / 'static'


class Application:
    def __init__(self, engine, passenger, cabin, origin):
        require(bool(passenger) and bool(cabin) and passenger != cabin, 'Defina dois códigos diferentes e não vazios.')
        parsed = urlsplit(origin)
        require(parsed.scheme == 'https' or (parsed.scheme == 'http' and parsed.hostname in ['localhost', '127.0.0.1']), 'Use HTTPS no endereço público.')
        require(parsed.netloc and parsed.path in ['', '/'] and not parsed.query and not parsed.fragment, 'Origem inválida.')
        self.origin = origin.rstrip('/')
        self.engine, self.codes = engine, {'pavimento': passenger, 'cabine': cabin}
        self.sessions, self.attempts = {}, []
        self.lock = threading.RLock()

    def login(self, data):
        with self.lock:
            now = time.monotonic()
            self.attempts = [t for t in self.attempts if t > now - 60]
            require(len(self.attempts) < 20, 'Muitas tentativas. Aguarde um minuto.', 429)
            self.attempts.append(now)  # global: cannot bypass behind a tunnel by spoofing headers
            role, code = data.get('papel'), data.get('codigo')
            require(isinstance(role, str) and role in self.codes and isinstance(code, str) and hmac.compare_digest(code.encode(), self.codes[role].encode()), 'Código inválido.', 401)
            for token, (_, expiry) in list(self.sessions.items()):
                if expiry <= now:
                    del self.sessions[token]
            require(len(self.sessions) < 1000, 'Limite de sessões atingido.', 503)
            token = secrets.token_urlsafe(32)
            self.sessions[token] = (role, now + 43200)
            return token

    def authenticate(self, cookie):
        parsed = SimpleCookie()
        try:
            parsed.load(cookie or '')
            token = parsed['elevador'].value
        except (KeyError, ValueError, CookieError):
            raise Rejected('Entre com o código de acesso.', 401)
        with self.lock:
            role, expiry = self.sessions.get(token, (None, 0))
            require(role and expiry > time.monotonic(), 'Sessão expirada.', 401)
        return token, role


class Server(ThreadingHTTPServer):
    daemon_threads = True
    allow_reuse_address = True


class Handler(BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'

    @property
    def app(self):
        return self.server.app

    def log_message(self, format, *args):
        pass  # URLs/cookies/codes are not logged

    def headers_out(self, status, mime, length=None, cookie=None):
        self.send_response(status)
        self.send_header('Content-Type', mime)
        self.send_header('Cache-Control', 'no-store')
        self.send_header('X-Content-Type-Options', 'nosniff')
        self.send_header('Referrer-Policy', 'no-referrer')
        self.send_header('Content-Security-Policy', "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; object-src 'none'; frame-ancestors 'none'; base-uri 'none'")
        if length is not None:
            self.send_header('Content-Length', str(length))
        if cookie:
            self.send_header('Set-Cookie', cookie)
        if mime.startswith('text/event-stream'):
            self.send_header('X-Accel-Buffering', 'no')
        self.end_headers()

    def respond(self, value, status=200, cookie=None):
        body = json.dumps(value, ensure_ascii=False).encode()
        self.headers_out(status, 'application/json; charset=utf-8', len(body), cookie)
        self.wfile.write(body)

    def do_POST(self):
        try:
            require(self.headers.get('Origin') == self.app.origin, 'Origem não autorizada.', 403)
            require(self.headers.get('Content-Type', '').split(';')[0] == 'application/json', 'Envie JSON.', 415)
            require(not self.headers.get('Transfer-Encoding'), 'Transferência inválida.')
            length = int(self.headers.get('Content-Length', '0'))
            require(0 < length <= 4096, 'Corpo inválido.', 413)
            self.connection.settimeout(10)
            data = json.loads(self.rfile.read(length))
            require(isinstance(data, dict), 'Objeto JSON esperado.')
            if self.path == '/api/login':
                old = None
                try:
                    old, _ = self.app.authenticate(self.headers.get('Cookie'))
                except Rejected:
                    pass
                token = self.app.login(data)
                if old:
                    with self.app.lock:
                        self.app.sessions.pop(old, None)
                    self.app.engine.call('disconnect', old)
                self.respond({'ok': True}, cookie=f'elevador={token}; Path=/; HttpOnly; Secure; SameSite=Strict; Max-Age=43200')
                return
            token, role = self.app.authenticate(self.headers.get('Cookie'))
            if self.path == '/api/logout':
                with self.app.lock:
                    self.app.sessions.pop(token, None)
                self.app.engine.call('disconnect', token)
                self.respond({'ok': True}, cookie='elevador=; Path=/; HttpOnly; Secure; SameSite=Strict; Max-Age=0')
            elif self.path == '/api/comandos':
                self.respond(self.app.engine.call('command', token, role, data))
            else:
                raise Rejected('Não encontrado.', 404)
        except Rejected as exc:
            self.respond({'erro': str(exc)}, exc.status)
        except (ValueError, UnicodeError):
            self.respond({'erro': 'JSON ou tamanho inválido.'}, 400)
        except (BrokenPipeError, ConnectionResetError, TimeoutError):
            self.close_connection = True

    def do_GET(self):
        try:
            path = urlsplit(self.path).path
            if path in ['/api/estado', '/api/eventos']:
                self.app.authenticate(self.headers.get('Cookie'))
                if path == '/api/estado':
                    self.respond(self.app.engine.call('state'))
                else:
                    self.events()
                return
            if path in ['/', '/cabine', '/simulacao', '/animacao', *[f'/pavimento/{i}' for i in range(5)]]:
                file, mime = STATIC / 'index.html', 'text/html; charset=utf-8'
            elif path == '/static/elevador.svg':
                # Reuse source geometry, excluding all VisB scripts and controls outside the building.
                import xml.etree.ElementTree as ET
                root = ET.parse(ROOT / 'implementacao/elevador.svg').getroot()
                for parent in root.iter():
                    for child in list(parent):
                        if child.tag.rsplit('}', 1)[-1] == 'script':
                            parent.remove(child)
                root.set('viewBox', '15 65 425 470')
                root.set('width', '425')
                root.set('height', '470')
                body = ET.tostring(root)
                self.headers_out(200, 'image/svg+xml', len(body))
                self.wfile.write(body)
                return
            elif path in ['/static/common.js', '/static/cabin.js', '/static/style.css']:
                file = STATIC / path.rsplit('/', 1)[-1]
                mime = 'text/css' if file.suffix == '.css' else 'text/javascript'
            else:
                raise Rejected('Não encontrado.', 404)
            body = file.read_bytes()
            self.headers_out(200, mime, len(body))
            self.wfile.write(body)
        except Rejected as exc:
            self.respond({'erro': str(exc)}, exc.status)
        except (BrokenPipeError, ConnectionResetError, TimeoutError):
            self.close_connection = True

    def events(self):
        self.close_connection = True
        self.connection.settimeout(5)
        self.headers_out(200, 'text/event-stream; charset=utf-8')
        revision = -1
        while True:
            try:
                self.app.authenticate(self.headers.get('Cookie'))
            except Rejected:
                return
            with self.app.engine.changed:
                self.app.engine.changed.wait_for(lambda: self.app.engine.snapshot['revisao'] != revision, timeout=1)
                state = self.app.engine.snapshot
            revision = state['revisao']
            # Full snapshots on every event, including reconnect; never replay commands.
            self.wfile.write(f'id: {revision}\ndata: {json.dumps(state)}\n\n'.encode())
            self.wfile.flush()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--port', type=int, default=8080)
    parser.add_argument('--tick-seconds', type=float, default=float(os.environ.get('ELEVADOR_TICK_SECONDS', '1')),
                        help='intervalo do relógio da simulação em segundos (padrão: 1)')
    args = parser.parse_args()
    passenger, cabin = os.environ.get('ELEVADOR_CODIGO_PAVIMENTO', ''), os.environ.get('ELEVADOR_CODIGO_CABINE', '')
    origin = os.environ.get('ELEVADOR_ORIGEM', f'http://localhost:{args.port}')
    # Validate configuration before starting the engine thread.
    app = Application(None, passenger, cabin, origin)
    engine = Engine(build(), tick_seconds=args.tick_seconds)
    app.engine = engine
    server = Server(('127.0.0.1', args.port), Handler)
    server.app = app
    print(f'Elevador em {origin} (escuta local 127.0.0.1:{args.port})', flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
        engine.close()


if __name__ == '__main__':
    main()
