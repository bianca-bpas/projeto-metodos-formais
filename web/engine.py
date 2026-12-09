"""Single-owner C adapter. Only Engine's queue thread may access the CDLL."""
import ctypes as C
import json
import queue
import secrets
import threading
import time
from concurrent.futures import Future

from .build import LIBRARY

HELD_DOOR_SECONDS_PER_TICK = 10


class Rejected(Exception):
    def __init__(self, message, status=400):
        super().__init__(message)
        self.status = status


def require(condition, message, status=400):
    if not condition:
        raise Rejected(message, status)


class Engine:
    def __init__(self, library=LIBRARY, automatic=True, tick_seconds=1.0):
        self.library = library
        self.automatic = automatic
        self.tick_seconds = max(0.25, min(float(tick_seconds), 30.0))
        self.jobs = queue.Queue(maxsize=256)
        self.changed = threading.Condition()
        self.snapshot = None
        self.thread = threading.Thread(target=self._run, daemon=True)
        self.thread.start()
        self.call('state')

    def call(self, operation, *args):
        future = Future()
        try:
            self.jobs.put_nowait((operation, args, future))
        except queue.Full:
            raise Rejected('Servidor ocupado.', 503)
        return future.result()

    def close(self):
        self.call('stop')
        self.thread.join()

    def _run(self):
        self.c = C.CDLL(str(self.library))
        for name in ['elevador__INITIALISATION', 'elevador__passar_tempo',
                     'elevador__passo', 'elevador__inserir_chave',
                     'elevador__pressionar_abrir', 'elevador__pressionar_fechar',
                     'cabine_movimento__remover_chave_manutencao',
                     'cabine_movimento__segurar_porta', 'cabine_movimento__liberar_porta']:
            getattr(self.c, name).argtypes = []
            getattr(self.c, name).restype = None
        for name in ['elevador__pressionar_interno', 'elevador__pressionar_externo_subida',
                     'elevador__pressionar_externo_descida', 'painel_pedidos__liberar_interno',
                     'painel_pedidos__liberar_subida', 'painel_pedidos__liberar_descida',
                     'cabine_movimento__atualizar_peso']:
            getattr(self.c, name).argtypes = [C.c_int32]
            getattr(self.c, name).restype = None
        self.c.cabine_movimento__avancar_tempo_porta.argtypes = [C.c_bool]
        self.c.cabine_movimento__avancar_tempo_porta.restype = None
        self.c.painel_pedidos__consultar_leds.argtypes = [C.c_int32, *([C.POINTER(C.c_bool)] * 3)]
        self.c.painel_pedidos__consultar_leds.restype = None
        self.c.painel_pedidos__consultar_historico_paradas.argtypes = [C.c_int32, C.POINTER(C.c_int32), C.POINTER(C.c_int32)]
        self.c.painel_pedidos__consultar_historico_paradas.restype = None
        self.revision = 0
        self.reset()
        self.publish()
        deadline = time.monotonic() + self.tick_seconds
        while True:
            # Check time before every job: traffic cannot starve the clock.
            if self.automatic and time.monotonic() >= deadline:
                self.tick()
                deadline = time.monotonic() + self.tick_seconds  # no burst of catch-up ticks
            try:
                op, args, future = self.jobs.get(timeout=max(.001, deadline-time.monotonic()) if self.automatic else None)
            except queue.Empty:
                continue
            try:
                if op == 'stop':
                    future.set_result(None)
                    return
                result = getattr(self, op)(*args)
                future.set_result(result)
            except Exception as exc:
                future.set_exception(exc)

    def reset(self):
        self.c.elevador__INITIALISATION()
        self.epoch = secrets.token_hex(16)
        self.holds = {}  # (session, tab, gesture) -> (button, expiry)
        self.ended = set()  # release-before-press protection, for this epoch
        self.seen = {}
        self.sequences = {}
        self.motion_remaining = 0
        self.door_toggle = False

    def scalar(self, name, boolean=False):
        return (C.c_bool if boolean else C.c_int32).in_dll(self.c, 'cabine_movimento__' + name).value

    def array(self, name):
        return list((C.c_int32 * 5).in_dll(self.c, 'painel_pedidos__' + name))

    def state(self):
        return self.snapshot

    def publish(self):
        s = {n: self.scalar(n) for n in ['andar', 'direcao', 'porta', 'peso', 'deslocamento',
                                          'segundos_porta_aberta', 'sentido_atendimento']}
        s.update({n: self.scalar(n, True) for n in ['porta_retida', 'manutencao', 'chave_manutencao',
                                                  'manutencao_pendente', 'limite_peso_atingido']})
        s['pedidos'] = {k: self.array('estado_' + k) for k in ['interno', 'subida', 'descida']}
        s['piscadas'] = {k: self.array('piscando_' + k) for k in s['pedidos']}
        s['leds'] = {k: [] for k in s['pedidos']}
        for floor in range(5):
            values = [C.c_bool() for _ in range(3)]
            self.c.painel_pedidos__consultar_leds(floor, *[C.byref(v) for v in values])
            for kind, value in zip(s['leds'], values):
                s['leds'][kind].append(value.value)
        s['leds_porta'] = {k: C.c_int32.in_dll(self.c, 'elevador__piscando_' + k).value in (4, 2)
                           for k in ['abrir', 'fechar']}
        s['aviso_porta'] = s['segundos_porta_aberta'] > 120
        if not s['porta_retida']:
            self.door_toggle = False
        s['historico'] = []
        for pos in range(1, 6):
            floor, count = C.c_int32(), C.c_int32()
            self.c.painel_pedidos__consultar_historico_paradas(pos, C.byref(floor), C.byref(count))
            if pos <= count.value:
                s['historico'].append(floor.value)
        self.revision += 1
        s.update(revisao=self.revision, epoca=self.epoch)
        s['intervalo_tick'] = self.tick_seconds
        with self.changed:
            self.snapshot = s
            self.changed.notify_all()
        return s

    def release(self, owner):
        item = self.holds.pop(owner, None)
        if item:
            button = item[0]
            if not any(v[0] == button for v in self.holds.values()):
                kind, floor = button
                if kind == 'reter':
                    if not self.door_toggle:
                        self.c.cabine_movimento__liberar_porta()
                else:
                    getattr(self.c, 'painel_pedidos__liberar_' + kind)(floor)

    def disconnect(self, session, client=None):
        for owner in list(self.holds):
            if owner[0] == session and (client is None or owner[1] == client):
                self.ended.add(owner)
                self.release(owner)
        return self.publish()

    def tick(self):
        now = time.monotonic()
        for owner, (_, expiry) in list(self.holds.items()):
            if expiry <= now:
                self.ended.add(owner)
                self.release(owner)
        self.c.elevador__passar_tempo()
        # Accelerate only the held door's timer; movement, buttons and LEDs keep one model step per tick.
        if self.scalar('porta_retida', True) and self.scalar('porta') == 0:
            for _ in range(HELD_DOOR_SECONDS_PER_TICK - 1):
                self.c.cabine_movimento__avancar_tempo_porta(False)
        s = self.publish()
        any_request = any(any(a) for a in s['pedidos'].values())
        enabled = any_request or s['direcao'] != 2 or s['porta'] == 0 or s['sentido_atendimento'] != 2
        compatible = (s['pedidos']['interno'][s['andar']] or
                      (s['pedidos']['subida'][s['andar']] and s['sentido_atendimento'] != 1) or
                      (s['pedidos']['descida'][s['andar']] and s['sentido_atendimento'] != 0))
        dwell = s['porta'] == 0 and s['segundos_porta_aberta'] < 3 and not compatible
        if s['direcao'] != 2:
            self.motion_remaining -= 1
            if self.motion_remaining <= 0:
                if not s['manutencao']:
                    self.c.elevador__passo()
                self.motion_remaining = 5 if self.scalar('direcao') != 2 else 0
        elif not s['manutencao'] and enabled and not dwell:
            self.c.elevador__passo()
            if self.scalar('direcao') != 2:
                self.motion_remaining = 5
        else:
            self.motion_remaining = 0
        return self.publish()

    def command(self, session, role, data):
        require(isinstance(data, dict), 'Objeto JSON esperado.')
        for field in ['id', 'cliente', 'epoca', 'acao']:
            require(isinstance(data.get(field), str) and 0 < len(data[field]) <= 100, 'Campo inválido: ' + field)
        require(data['epoca'] == self.epoch, 'Simulação reiniciada; recarregue o estado.', 409)
        key = (session, data['id'])
        fingerprint = json.dumps(data, sort_keys=True)
        if key in self.seen:
            require(self.seen[key] == fingerprint, 'Identificador reutilizado com outro comando.', 409)
            return self.state()
        require(len(self.seen) < 100000 and len(self.ended) < 100000, 'Reinicie a simulação para renovar o limite de comandos.', 503)
        action, client = data['acao'], data['cliente']
        sequence = data.get('sequencia')
        require(type(sequence) is int and 0 < sequence < 2**53, 'Sequência inválida.')
        require(sequence > self.sequences.get((session, client), 0), 'Comando anterior à última liberação.', 409)
        require(action in ['pressionar', 'soltar', 'heartbeat', 'liberar_todos', 'abrir', 'fechar', 'reter_porta', 'peso', 'pessoa', 'chave', 'reiniciar'], 'Ação inválida.')
        if action in ['abrir', 'fechar', 'reter_porta', 'peso', 'pessoa', 'chave', 'reiniciar']:
            require(role == 'cabine', 'Permissão da cabine necessária.', 403)
        if action in ['pressionar', 'soltar']:
            kind, floor = data.get('botao'), data.get('andar')
            require(kind in ['interno', 'subida', 'descida', 'reter'], 'Botão inválido.')
            require(type(floor) is int and 0 <= floor <= 4, 'Pavimento inválido.')
            require(kind != 'subida' or floor < 4, 'Não há subir no último andar.')
            require(kind != 'descida' or floor > 0, 'Não há descer no térreo.')
            require(kind not in ['interno', 'reter'] or role == 'cabine', 'Permissão da cabine necessária.', 403)
            button = (kind, floor)
            gesture = data.get('gesto')
            require(isinstance(gesture, str) and 0 < len(gesture) <= 100, 'Gesto inválido.')
            owner = (session, client, gesture)
            if action == 'soltar':
                self.ended.add(owner)
                self.release(owner)
            elif owner not in self.ended and owner not in self.holds:
                if not any(v[0] == button for v in self.holds.values()):
                    if kind == 'reter':
                        require(self.scalar('direcao') == 2 and self.scalar('porta') == 0 and not self.scalar('manutencao', True), 'Retenção requer porta aberta fora de manutenção.', 409)
                        self.c.cabine_movimento__segurar_porta()
                    else:
                        name = 'interno' if kind == 'interno' else 'externo_' + kind
                        getattr(self.c, 'elevador__pressionar_' + name)(floor)
                self.holds[owner] = (button, time.monotonic() + 3)
        elif action == 'heartbeat':
            for owner, (button, _) in list(self.holds.items()):
                if owner[:2] == (session, client):
                    self.holds[owner] = (button, time.monotonic() + 3)
        elif action == 'liberar_todos':
            self.disconnect(session, client)
        elif action in ['abrir', 'fechar']:
            getattr(self.c, 'elevador__pressionar_' + action)()
        elif action == 'reter_porta':
            enabled = data.get('valor')
            require(type(enabled) is bool, 'Retenção deve ser booleana.')
            if enabled:
                require(self.scalar('direcao') == 2 and not self.scalar('manutencao', True),
                        'Retenção requer cabine parada fora de manutenção.', 409)
                if self.scalar('porta') != 0:
                    self.c.elevador__pressionar_abrir()
                require(self.scalar('porta') == 0, 'Não foi possível abrir a porta para retenção.', 409)
                self.c.cabine_movimento__segurar_porta()
                self.door_toggle = True
            else:
                self.door_toggle = False
                for owner, (button, _) in list(self.holds.items()):
                    if button[0] == 'reter':
                        self.ended.add(owner)
                        del self.holds[owner]
                self.c.cabine_movimento__liberar_porta()
        elif action in ['peso', 'pessoa']:
            if action == 'pessoa':
                delta = data.get('valor')
                require(type(delta) is int and delta in (-1, 1), 'Use +1 ou -1 pessoa.')
                weight = self.scalar('peso') + delta * 75
                require(weight >= 0, 'Não há pessoa para remover.', 409)
            else:
                weight = data.get('valor')
            require(type(weight) is int and 0 <= weight <= 2147483647, 'Peso fora do domínio NAT do C.')
            require(self.scalar('direcao') == 2, 'Altere o peso somente com a cabine parada.', 409)
            self.c.cabine_movimento__atualizar_peso(weight)
        elif action == 'chave':
            value = data.get('valor')
            require(type(value) is bool, 'Chave deve ser booleana.')
            require(value != self.scalar('chave_manutencao', True), 'A chave já está nessa posição.', 409)
            if value:
                self.c.elevador__inserir_chave()
            else:
                self.c.cabine_movimento__remover_chave_manutencao()
        elif action == 'reiniciar':
            require(data.get('confirmacao') == 'REINICIAR', 'Confirmação necessária.')
            self.reset()
        self.sequences[(session, client)] = sequence
        self.seen[key] = fingerprint
        return self.publish()
