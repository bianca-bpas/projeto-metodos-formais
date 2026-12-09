import concurrent.futures
import http.client
import json
import threading
import time
import unittest
import uuid
from .build import build
from .engine import Engine, Rejected
from .server import Application, Handler, Server


class AdapterTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        build()

    def setUp(self):
        self.e = Engine(automatic=False)
        self.seq = 0

    def tearDown(self):
        self.e.close()

    def command(self, action, role='cabine', session='tablet', client='tab', **fields):
        self.seq += 1
        data = dict(id=str(uuid.uuid4()), cliente=client, sequencia=self.seq,
                    epoca=self.e.call('state')['epoca'], acao=action, **fields)
        return self.e.call('command', session, role, data)

    def press(self, kind, floor, gesture='g', **kwargs):
        return self.command('pressionar', botao=kind, andar=floor, gesto=gesture, **kwargs)

    def release(self, kind, floor, gesture='g', **kwargs):
        return self.command('soltar', botao=kind, andar=floor, gesto=gesture, **kwargs)

    def tap(self, kind, floor, **kwargs):
        gesture = str(uuid.uuid4())
        self.press(kind, floor, gesture, **kwargs)
        return self.release(kind, floor, gesture, **kwargs)

    def tick(self, count=1):
        for _ in range(count):
            state = self.e.call('tick')
            self.assertTrue(0 <= state['andar'] <= 4)
            if state['direcao'] != 2:
                self.assertEqual(state['porta'], 1)
                self.assertFalse(state['limite_peso_atingido'])
        return state

    def test_invalid_indices_types_permissions_and_weight(self):
        for kind, floor in [('subida', 4), ('descida', 0), ('interno', -1), ('interno', 5), ('interno', True), ('interno', 1.5)]:
            with self.assertRaises(Rejected): self.press(kind, floor)
        for action in ['abrir', 'fechar', 'reter_porta', 'peso', 'chave', 'reiniciar']:
            with self.assertRaises(Rejected): self.command(action, role='pavimento')
        with self.assertRaises(Rejected): self.press('interno', 2, role='pavimento')
        for value in [-1, 2**31, True, 1.5]:
            with self.assertRaises(Rejected): self.command('peso', valor=value)
        self.tap('interno', 4)
        self.tick()
        with self.assertRaises(Rejected): self.command('peso', valor=400)
        with self.assertRaises(Rejected): self.command('passo')

    def test_overload_and_maintenance(self):
        self.command('peso', valor=451)
        self.tap('interno', 4)
        self.assertEqual(self.tick(5)['andar'], 0)
        self.command('peso', valor=450)
        self.assertEqual(self.tick()['direcao'], 0)
        self.command('chave', valor=True)
        s = self.tick(5)
        self.assertEqual(s['andar'], 1)
        self.assertTrue(s['manutencao'])
        self.assertFalse(any(s['pedidos']['interno']))
        self.press('interno', 3)
        self.assertTrue(self.e.call('state')['leds']['interno'][3])
        self.assertEqual(self.tick(10)['andar'], 1)
        self.command('chave', valor=False)
        self.tap('interno', 4)
        self.assertEqual(self.tick(20)['andar'], 4)

    def test_last_internal_and_external_cancellation(self):
        self.command('peso', valor=451)
        self.press('interno', 4)
        s = self.tick(3)
        self.assertNotEqual(s['pedidos']['interno'][4], 0)
        self.assertGreater(s['piscadas']['interno'][4], 0)
        self.press('subida', 3, 'external')
        self.assertEqual(self.tick(3)['pedidos']['subida'][3], 0)

    def test_aggregation_release_before_press_and_expiry(self):
        self.command('peso', valor=451)
        self.press('subida', 3, 'one', session='one')
        self.tick()
        self.press('subida', 3, 'two', session='two')
        self.release('subida', 3, 'one', session='one')
        self.assertEqual(self.tick(2)['pedidos']['subida'][3], 0)
        self.release('subida', 2, 'late')
        self.press('subida', 2, 'late')
        self.assertEqual(self.e.call('state')['pedidos']['subida'][2], 0)
        self.press('subida', 1, 'expire')
        time.sleep(3.05)
        s = self.tick()
        self.assertEqual(s['pedidos']['subida'][1], 1)  # expiry releases, never cancels

    def test_dwell_hold_alert_and_manual_close(self):
        self.command('abrir')
        self.assertEqual(self.tick(2)['porta'], 0)
        self.assertEqual(self.tick()['porta'], 1)
        self.command('abrir')
        self.press('reter', 0)
        for tick in range(1, 13):
            self.command('heartbeat')
            s = self.tick()
            self.assertEqual(s['segundos_porta_aberta'], tick * 10)
        self.assertFalse(s['aviso_porta'])
        self.command('heartbeat')
        s = self.tick()
        self.assertEqual(s['segundos_porta_aberta'], 121)
        self.assertTrue(s['aviso_porta'])
        self.command('fechar')
        self.assertEqual(self.e.call('state')['porta'], 0)
        self.release('reter', 0)
        self.command('fechar')
        self.assertFalse(self.e.call('state')['aviso_porta'])
        self.command('abrir')
        self.assertEqual(self.tick()['segundos_porta_aberta'], 1)
        self.command('fechar')
        self.assertEqual(self.e.call('state')['porta'], 1)

    def test_toggle_retention_without_held_button(self):
        with self.assertRaises(Rejected):
            self.command('reter_porta', valor='true')
        self.command('reter_porta', valor=True)
        self.assertEqual(self.e.call('state')['porta'], 0)
        self.assertTrue(self.e.call('state')['porta_retida'])
        self.e.call('disconnect', 'tablet')
        self.assertTrue(self.tick()['porta_retida'])
        self.assertEqual(self.e.call('state')['segundos_porta_aberta'], 10)
        self.press('reter', 0)
        self.release('reter', 0)
        self.assertTrue(self.e.call('state')['porta_retida'])
        self.command('fechar')
        self.assertEqual(self.e.call('state')['porta'], 0)
        self.command('reter_porta', valor=False)
        self.assertFalse(self.e.call('state')['porta_retida'])
        self.command('fechar')
        self.assertEqual(self.e.call('state')['porta'], 1)
        self.assertEqual(self.e.call('state')['segundos_porta_aberta'], 0)

    def test_duplicate_concurrency_reset_and_old_commands(self):
        data = dict(id='same', cliente='x', sequencia=1, epoca=self.e.call('state')['epoca'],
                    acao='pressionar', botao='subida', andar=3, gesto='same')
        with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
            states = list(pool.map(lambda _: self.e.call('command', 'phone', 'pavimento', data), range(20)))
        self.assertEqual(len({s['revisao'] for s in states}), 1)
        with self.assertRaises(Rejected): self.e.call('command', 'phone', 'pavimento', dict(data, andar=2))
        self.seq = 1
        self.command('liberar_todos', session='phone', client='x')
        with self.assertRaises(Rejected): self.e.call('command', 'phone', 'pavimento', dict(data, id='older'))
        before = self.e.call('state')['revisao']
        self.command('reiniciar', confirmacao='REINICIAR')
        self.assertGreater(self.e.call('state')['revisao'], before)
        with self.assertRaises(Rejected): self.e.call('command', 'phone', 'pavimento', data)
        self.assertEqual(self.tick(5)['deslocamento'], 0)

    def test_disconnect_and_hlr010(self):
        self.press('subida', 3, session='phone')
        self.e.call('disconnect', 'phone')
        self.assertEqual(self.e.call('state')['pedidos']['subida'][3], 1)
        self.command('reiniciar', confirmacao='REINICIAR')
        self.tap('interno', 1)
        self.tick(15)
        baseline = self.e.call('state')['deslocamento']
        for floor in [0, 2, 4]: self.tap('interno', floor)
        s = self.tick(60)
        self.assertEqual(s['deslocamento']-baseline, 7)
        self.assertEqual(s['historico'][-3:], [2, 4, 0])


class HTTPTests(unittest.TestCase):
    def setUp(self):
        self.e = Engine(automatic=False)
        self.server = Server(('127.0.0.1', 0), Handler)
        self.origin = f'http://localhost:{self.server.server_port}'
        self.server.app = Application(self.e, 'phone-code', 'tablet-code', self.origin)
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()

    def tearDown(self):
        self.server.shutdown()
        self.server.server_close()
        self.e.close()

    def request(self, method, path, data=None, cookie='', origin=None):
        c = http.client.HTTPConnection('localhost', self.server.server_port, timeout=3)
        c.request(method, path, json.dumps(data) if data is not None else None,
                  {'Content-Type': 'application/json', 'Origin': origin or self.origin, 'Cookie': cookie})
        r = c.getresponse()
        body = r.read()
        result = r.status, body, r.getheader('Set-Cookie')
        c.close()
        return result

    def test_auth_csrf_cookie_and_sse(self):
        self.assertEqual(self.request('GET', '/api/estado')[0], 401)
        self.assertEqual(self.request('POST', '/api/login', {'papel': [], 'codigo': 'bad'})[0], 401)
        self.assertEqual(self.request('POST', '/api/login', {'papel':'cabine','codigo':'wrong'})[0], 401)
        self.assertEqual(self.request('POST', '/api/login', {}, origin='https://evil.example')[0], 403)
        status, _, cookie = self.request('POST', '/api/login', {'papel':'pavimento','codigo':'phone-code'})
        self.assertEqual(status, 200)
        for flag in ['HttpOnly', 'Secure', 'SameSite=Strict']: self.assertIn(flag, cookie)
        cookie = cookie.split(';')[0]
        s = json.loads(self.request('GET', '/api/estado', cookie=cookie)[1])
        command = dict(id='a', cliente='a', sequencia=1, epoca=s['epoca'], acao='peso', valor=10)
        self.assertEqual(self.request('POST', '/api/comandos', command, cookie)[0], 403)
        clients = [http.client.HTTPConnection('localhost', self.server.server_port, timeout=3) for _ in range(3)]
        try:
            for c in clients:
                c.request('GET', '/api/eventos', headers={'Cookie':cookie})
            streams = [c.getresponse() for c in clients]
            states=[]
            for r in streams:
                self.assertEqual(r.status, 200)
                self.assertEqual(r.getheader('X-Accel-Buffering'), 'no')
                r.readline()
                states.append(json.loads(r.readline().decode().removeprefix('data: ')))
            self.assertEqual(states, [s]*3)
        finally:
            for c in clients: c.close()
        self.request('POST', '/api/logout', {}, cookie)
        self.assertEqual(self.request('GET', '/api/estado', cookie=cookie)[0], 401)

    def test_rate_limit_and_routes(self):
        for _ in range(20): self.request('POST', '/api/login', {'papel':'cabine','codigo':'bad'})
        self.assertEqual(self.request('POST', '/api/login', {'papel':'cabine','codigo':'tablet-code'})[0], 429)
        for path in ['/', '/cabine', '/animacao', '/pavimento/0', '/pavimento/4']:
            self.assertEqual(self.request('GET', path)[0], 200)
        self.assertEqual(self.request('GET', '/pavimento/5')[0], 404)
        self.assertNotIn(b'<script', self.request('GET', '/static/elevador.svg')[1])
        self.assertEqual(self.request('GET', '/static/../../web/server.py')[0], 404)


if __name__ == '__main__':
    unittest.main()
