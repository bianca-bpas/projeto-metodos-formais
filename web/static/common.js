const $ = id => document.getElementById(id);
const path = location.pathname;
const cabin = path === '/cabine';
const simulation = path === '/simulacao';
const floor = /^\/pavimento\/[0-4]$/.test(path) ? Number(path.at(-1)) : null;
const client = crypto.randomUUID();
let state, online = false, stream, lastEvent = 0, serial = Promise.resolve(), generation = 0;
let sequence = 0;
const held = new Map();
let renderCabin = () => {};

function status(connected) {
  online = connected;
  $('connection').textContent = connected ? 'Conectado · simulação compartilhada' : 'Sem conexão · ações desabilitadas';
  document.querySelectorAll('#panel button, #panel input').forEach(b => b.disabled = !connected || b.dataset.unavailable === 'true');
}
function fail(message) { $('error').textContent = message; }
async function post(url, data, keepalive = false) {
  const r = await fetch(url, {method:'POST', headers:{'Content-Type':'application/json'}, body:JSON.stringify(data), keepalive, signal: keepalive ? undefined : AbortSignal.timeout(4000)});
  const body = await r.json();
  if (!r.ok) { if (r.status === 401) $('login').hidden = false; throw new Error(body.erro); }
  return body;
}
function envelope(data) { return {id:crypto.randomUUID(), cliente:client, sequencia:++sequence, epoca:state.epoca, ...data}; }
export function command(data) {
  if (!online || !state) return Promise.resolve();
  const message = envelope(data), currentGeneration = generation;
  // Serialize press/release; discard queued actions after any connection loss/reset.
  serial = serial.then(async () => {
    if (!online || currentGeneration !== generation) return;
    try { const next = await post('/api/comandos', message); accept(next); }
    catch (e) { fail(e.message); if (e.name === 'TimeoutError' || e.name === 'TypeError') disconnected(); }
  });
  return serial;
}
function accept(next) {
  if (state && next.epoca === state.epoca && next.revisao < state.revisao) return;
  if (state && next.epoca !== state.epoca) { held.clear(); generation++; }
  state = next;
  const direction = ['↑','↓',cabin && !state.aviso_porta ? '■' : ''][state.direcao];
  ($('display-value') || $('display')).textContent = `${state.andar === 0 ? 'T' : state.andar}${direction ? ` ${direction}` : ''}`;
  $('display').setAttribute('aria-label', `Elevador no ${state.andar === 0 ? 'térreo' : 'pavimento '+state.andar}, ${['subindo','descendo','parado'][state.direcao]}${state.aviso_porta ? ', porta aberta há mais de 120 segundos' : ''}`);
  const doorWarningIcon = $('door-warning-icon');
  if (doorWarningIcon) doorWarningIcon.hidden = !state.aviso_porta;
  $('warnings').textContent = [
    !cabin && floor === null && state.aviso_porta && 'Porta aberta há mais de 120 segundos',
    state.porta_retida && 'Porta retida'
  ].filter(Boolean).join(' · ');
  $('warnings').hidden = !$('warnings').textContent;
  for (const [id, active, label] of [
    ['weight-indicator', state.limite_peso_atingido, state.limite_peso_atingido ? 'Sobrecarga: limite de 450 kg' : 'Peso dentro do limite de 450 kg'],
    ['maintenance-indicator', state.manutencao || state.manutencao_pendente, state.manutencao ? 'Em manutenção' : state.manutencao_pendente ? 'Manutenção após a próxima parada' : 'Manutenção desativada']
  ]) {
    const indicator = $(id);
    if (indicator) { indicator.classList.toggle('lit', active); indicator.title=label; indicator.setAttribute('aria-label',label); }
  }
  $('details').textContent = `Porta ${state.porta === 0 ? 'aberta' : 'fechada'} · ${state.peso} kg · ${state.deslocamento} deslocamentos · Histórico: ${state.historico.join(' → ') || '—'} · Revisão ${state.revisao}`;
  document.querySelectorAll('[data-kind]').forEach(b => {
    const k = b.dataset.kind, f = Number(b.dataset.floor);
    b.classList.toggle('active', k === 'reter' ? state.porta_retida : state.leds[k][f]);
    b.classList.toggle('held', k !== 'reter' && state.pedidos[k][f] >= 2);
    b.classList.toggle('flash', k !== 'reter' && [4,2].includes(state.piscadas[k][f]));
  });
  renderCabin(state);
  renderBuilding();
}
export function holdButton(label, kind, floorNumber) {
  const b = document.createElement('button'); b.textContent = label;
  b.dataset.kind = kind; b.dataset.floor = floorNumber;
  function down(key) {
    if (!online || held.has(key)) return;
    const data = {botao:kind, andar:floorNumber, gesto:crypto.randomUUID()};
    held.set(key, data); command({acao:'pressionar', ...data});
  }
  function up(key) { const data = held.get(key); if (!data) return; held.delete(key); command({acao:'soltar', ...data}); }
  b.addEventListener('pointerdown', e => { if (e.button !== 0) return; e.preventDefault(); b.setPointerCapture(e.pointerId); down(e.pointerId); });
  ['pointerup','pointercancel','lostpointercapture'].forEach(name => b.addEventListener(name, e => up(e.pointerId)));
  b.addEventListener('keydown', e => { if ([' ','Enter'].includes(e.key)) { e.preventDefault(); down(b); } });
  b.addEventListener('keyup', e => { if ([' ','Enter'].includes(e.key)) { e.preventDefault(); up(b); } });
  b.addEventListener('blur', () => up(b));
  return b;
}
function releaseAll() {
  generation++;
  held.clear();
  if (state) post('/api/comandos', envelope({acao:'liberar_todos'}), true).catch(() => {});
}
function disconnected() { generation++; releaseAll(); status(false); }
window.addEventListener('blur', releaseAll);
window.addEventListener('pagehide', releaseAll);
document.addEventListener('visibilitychange', () => { if (document.hidden) releaseAll(); });
window.addEventListener('offline', disconnected);
setInterval(() => {
  if (online && Date.now()-lastEvent > 3500) disconnected();
  if (online && held.size) command({acao:'heartbeat'});
}, 1000);

function connect() {
  stream?.close();
  stream = new EventSource('/api/eventos');
  stream.onmessage = async e => {
    lastEvent = Date.now();
    const next = JSON.parse(e.data);
    if (!online) {
      // Fresh stream state is sufficient to recover; old gestures are never replayed.
      accept(next); status(true); $('login').hidden = true; $('logout').hidden = false; $('panel').hidden = false;
    } else accept(next);
  };
  stream.onerror = () => { disconnected(); fetch('/api/estado').then(r => { if(r.status === 401) { stream.close(); $('login').hidden = false; } }).catch(()=>{}); };
}
$('login').addEventListener('submit', async e => {
  e.preventDefault();
  try { await post('/api/login', {papel:(cabin || simulation)?'cabine':'pavimento', codigo:$('code').value}); $('code').value=''; fail(''); connect(); }
  catch(e) { fail(e.message); }
});
$('logout').addEventListener('click', async () => {
  releaseAll(); stream?.close(); status(false);
  await post('/api/logout', {}); $('panel').hidden=true; $('login').hidden=false; $('logout').hidden=true;
});
function renderBuilding() {
  const svg = $('building');
  const get = id => svg.querySelector('#'+id);
  if (!get('cabine_animada')) return;
  const lift = get('cabine_animada');
  const ducks = get('patos_cabine');
  const duckCount = Math.max(0, Math.floor(state.peso / 75));
  if (ducks) ducks.setAttribute('visibility', state.porta === 0 ? 'visible' : 'hidden');
  if (ducks && ducks.dataset.count !== String(duckCount)) {
    ducks.dataset.count = String(duckCount);
    ducks.setAttribute('aria-label', `${duckCount} pato${duckCount === 1 ? '' : 's'} na cabine`);
    ducks.replaceChildren();
    const visible = Math.min(duckCount, 12);
    for (let i = 0; i < visible; i++) {
      const row = Math.floor(i / 4);
      const rowSize = Math.min(4, visible - row * 4);
      const x = 185 - (rowSize * 21 + (rowSize - 1) * 2) / 2 + (i % 4) * 23;
      const duck = document.createElementNS('http://www.w3.org/2000/svg', 'use');
      duck.setAttribute('href', '#pato_borracha');
      duck.setAttribute('x', x);
      duck.setAttribute('y', 494 - row * 20);
      duck.setAttribute('width', 21);
      duck.setAttribute('height', 19);
      ducks.append(duck);
    }
    if (duckCount > visible) {
      const extra = document.createElementNS('http://www.w3.org/2000/svg', 'text');
      extra.setAttribute('x', 185);
      extra.setAttribute('y', 450);
      extra.setAttribute('text-anchor', 'middle');
      extra.setAttribute('fill', '#fff');
      extra.setAttribute('font-size', '7');
      extra.textContent = `+${duckCount - visible}`;
      ducks.append(extra);
    }
  }
  const visualFloor = state.direcao === 2 ? state.andar : Math.max(0, Math.min(4, state.andar + (state.direcao === 0 ? 1 : -1)));
  const target = -92 * visualFloor;
  const previous = Number(lift.dataset.floor ?? state.andar);
  if (state.direcao === 2 && previous !== state.andar) {
    lift.style.transition = 'none';
    lift.style.transform = `translateY(${target}px)`;
    void lift.getBoundingClientRect();
  } else {
    lift.style.transition = `transform ${5 * Number(state.intervalo_tick || 1)}s linear`;
    lift.style.transform = `translateY(${target}px)`;
  }
  lift.dataset.floor = visualFloor;
  if (path === '/animacao') {
    const label = document.getElementById('animation-floor');
    if (label) label.textContent = state.andar === 0 ? 'T' : String(state.andar);
    const direction = document.getElementById('animation-direction');
    if (direction) direction.textContent = ['SUBINDO ↑','DESCENDO ↓','PARADO'][state.direcao];
    const door = document.getElementById('animation-door');
    if (door) door.textContent = state.porta === 0 ? 'PORTA ABERTA' : 'PORTA FECHADA';
    const calls = document.getElementById('animation-calls');
    if (calls) calls.textContent = Object.values(state.pedidos).reduce((count, floors) => count + floors.filter(Boolean).length, 0) + ' PEDIDOS';
  }
  get('porta_e').setAttribute('width', state.porta === 0 ? 9 : 53);
  get('porta_d').setAttribute('width', state.porta === 0 ? 9 : 53);
  get('porta_d').setAttribute('x', state.porta === 0 ? 229 : 185);
  const light = get('cabine_luz');
  if (light) light.setAttribute('fill', state.limite_peso_atingido ? '#f87171' : state.manutencao ? '#fbbf24' : '#67e8f9');
  for(let i=0;i<5;i++) {
    get(`vnum_${i}`).textContent=state.andar;
    get(`vdir_${i}`).textContent=['↑','↓','■'][state.direcao];
    get(`vdir_${i}`).setAttribute('visibility',state.aviso_porta?'hidden':'visible');
    get(`aviso_manut_${i}`).setAttribute('visibility',(state.manutencao||state.manutencao_pendente)?'visible':'hidden');
    get(`aviso_peso_${i}`).setAttribute('visibility',state.limite_peso_atingido?'visible':'hidden');
    get(`aviso_porta_visor_${i}`).setAttribute('visibility',state.aviso_porta?'visible':'hidden');
    for(const [k,prefix] of [['subida','up'],['descida','dn']]) {
      const led=get(`ext_${prefix}_${i}`);
      if(led) {
        const active=state.leds[k][i];
        led.setAttribute('fill','url(#door-metal)');
        led.setAttribute('stroke',state.pedidos[k][i]>=2?'white':active?'#a8e26f':'#edf2f4');
        led.style.filter=active?'drop-shadow(0 0 3px #a8e26f)':'drop-shadow(0 2px 2px #0009)';
      }
    }
  }
}
function decorateBuilding(svg) {
  const ns='http://www.w3.org/2000/svg';
  const element=(tag,attrs)=>{const node=document.createElementNS(ns,tag); for(const [key,value] of Object.entries(attrs)) node.setAttribute(key,value); return node;};
  const defs=element('defs',{});
  for(const [id,stops] of [
    ['shaft-metal',[['0%','#2a3541'],['20%','#101820'],['50%','#182532'],['80%','#101820'],['100%','#2a3541']]],
    ['cab-metal',[['0%','#9aa7b2'],['12%','#e0e7eb'],['40%','#657481'],['55%','#bfcbd2'],['90%','#657481'],['100%','#aebbc4']]],
    ['door-metal',[['0%','#b4c0c8'],['18%','#eff4f5'],['45%','#8999a4'],['76%','#d3dce0'],['100%','#6e808b']]],
    ['cab-interior',[['0%','#152938'],['50%','#344f60'],['100%','#142936']]],
    ['building-wall',[['0%','#53606b'],['25%','#75818a'],['50%','#4d5a65'],['80%','#68747e'],['100%','#3f4b55']]],
    ['window-glass',[['0%','#102b3d'],['50%','#32617a'],['100%','#112f42']]]
  ]) {const grad=element('linearGradient',{id,x1:'0%',y1:'0%',x2:'100%',y2:'0%'}); for(const [offset,color] of stops) grad.append(element('stop',{offset,'stop-color':color})); defs.append(grad);}
  const bricks=element('pattern',{id:'brick-wall',width:'60',height:'40',patternUnits:'userSpaceOnUse'});
  bricks.append(element('rect',{width:'60',height:'40',fill:'#a65438'}));
  bricks.append(element('path',{d:'M0 0H60M0 20H60M0 0V10M30 0V10M60 0V10M15 10V20M45 10V20M0 20V30M30 20V30M60 20V30M15 30V40M45 30V40',fill:'none',stroke:'#d39a7e','stroke-width':'2'}));
  bricks.append(element('path',{d:'M2 2H28M32 2H58M17 22H43M2 22H28',fill:'none',stroke:'#c77b5b','stroke-width':'.7',opacity:'.65'}));
  defs.append(bricks);
  const duck=element('symbol',{id:'pato_borracha',viewBox:'0 0 28 24'});
  duck.append(
    element('path',{d:'M3 12 Q1 9 3 7 Q6 7 8 11 Q10 12 13 12 Q18 11 22 14 Q27 18 22 21 Q16 24 9 21 Q4 20 3 12Z',fill:'#facc15',stroke:'#a16207','stroke-width':'.8'}),
    element('circle',{cx:15,cy:8,r:6,fill:'#fde047',stroke:'#ca8a04','stroke-width':'.7'}),
    element('path',{d:'M18 9 Q23 8 27 10 Q27 12 20 13 L18 11Z',fill:'#fb923c',stroke:'#c2410c','stroke-width':'.6'}),
    element('path',{d:'M9 15 Q13 12 18 15 Q17 19 12 19 Q9 18 9 15Z',fill:'#eab308'}),
    element('circle',{cx:17,cy:7,r:1,fill:'#111827'})
  );
  defs.append(duck);
  svg.prepend(defs);
  for (let floor=0;floor<5;floor++) {
    svg.querySelector('#vnum_'+floor)?.setAttribute('fill','#fbbf24');
    svg.querySelector('#vdir_'+floor)?.setAttribute('fill','#fbbf24');
    svg.querySelector('#aviso_porta_'+floor)?.remove();
    const icon=element('svg',{id:`aviso_porta_visor_${floor}`,x:91,y:471-floor*92,width:18,height:20,viewBox:'0 0 32 32',visibility:'hidden',role:'img','aria-label':'Porta aberta há mais de 120 segundos','pointer-events':'none'});
    icon.append(
      element('path',{d:'M4 3h17v26H4z',fill:'none',stroke:'#fbbf24','stroke-width':'2.4','stroke-linejoin':'round'}),
      element('path',{d:'M21 3 29 7v20l-8 2z',fill:'#fbbf2433',stroke:'#fbbf24','stroke-width':'2.4','stroke-linejoin':'round'}),
      element('circle',{cx:25,cy:17,r:1.3,fill:'#fbbf24'})
    );
    svg.append(icon);
  }
  svg.setAttribute('viewBox','15 48 425 490');
  const facade=element('g',{id:'fachada'});
  facade.append(element('rect',{x:20,y:68,width:417,height:460,rx:3,fill:'url(#brick-wall)',stroke:'#653626','stroke-width':'3'}));
  for(let i=0;i<5;i++) {
    const top=70+i*92;
    facade.append(element('rect',{x:20,y:top+85,width:417,height:7,fill:'#293640',stroke:'#98a5af','stroke-width':'.7'}));
    facade.append(element('rect',{x:21,y:top+5,width:95,height:78,fill:'#4a5761',opacity:'.35'}));
    const window=element('g',{});
    window.append(element('rect',{x:365,y:top+16,width:50,height:52,rx:2,fill:'#172a38',stroke:'#b9c6ce','stroke-width':'3'}));
    window.append(element('rect',{x:369,y:top+20,width:42,height:44,fill:'url(#window-glass)'}));
    window.append(element('line',{x1:390,y1:top+20,x2:390,y2:top+64,stroke:'#c6d2d8','stroke-width':'2'}));
    window.append(element('line',{x1:369,y1:top+42,x2:411,y2:top+42,stroke:'#c6d2d8','stroke-width':'2'}));
    window.append(element('rect',{x:362,y:top+68,width:56,height:4,fill:'#abb8bf'}));
    facade.append(window);
    for(let row=0;row<3;row++) facade.append(element('line',{x1:270,y1:top+15+row*21,x2:352,y2:top+15+row*21,stroke:'#8c9aa4','stroke-width':'.8',opacity:'.4'}));
  }
  facade.append(element('rect',{x:18,y:56,width:421,height:15,rx:2,fill:'url(#cab-metal)',stroke:'#e0e7eb','stroke-width':'2'}));
  facade.append(element('rect',{x:25,y:49,width:407,height:8,rx:1,fill:'#5d6973'}));
  facade.append(element('rect',{x:25,y:70,width:7,height:455,fill:'#aebac1',opacity:'.7'}));
  facade.append(element('rect',{x:428,y:70,width:7,height:455,fill:'#293640',opacity:'.8'}));
  facade.append(element('rect',{x:22,y:525,width:415,height:7,fill:'#b7c1c7'}));
  svg.insertBefore(facade,svg.querySelector('#poco'));
  const shaft=svg.querySelector('#poco');
  shaft.setAttribute('fill','url(#shaft-metal)'); shaft.setAttribute('stroke','#8ea0ae'); shaft.setAttribute('stroke-width','3');
  const callPanel=element('g',{id:'call-panels'});
  for(let floor=0;floor<5;floor++) {
    const y=480-floor*92;
    callPanel.append(element('rect',{x:282,y:y-36,width:56,height:72,rx:9,fill:'url(#cab-metal)',stroke:'#e5ebef','stroke-width':'1.4'}));
    callPanel.append(element('rect',{x:286,y:y-32,width:48,height:64,rx:7,fill:'#77838c',stroke:'#dbe1e5','stroke-width':'1'}));
    {
      const maintenance=svg.querySelector(`#aviso_manut_${floor}`);
      const weight=svg.querySelector(`#aviso_peso_${floor}`);
      for(const [icon,x] of [[maintenance,294],[weight,316]]) if(icon) {
        icon.setAttribute('x',x); icon.setAttribute('y',y+20);
        icon.setAttribute('width','10'); icon.setAttribute('height','10');
      }
    }
  }
  // Draw compact metal plates over the old artwork, then redraw active buttons above them.
  svg.append(callPanel);
  for(let floor=0;floor<5;floor++) {
    for(const id of [`aviso_manut_${floor}`,`aviso_peso_${floor}`]) {
      const icon=svg.querySelector('#'+id); if(icon) svg.append(icon);
    }
  }
  for(let floor=0;floor<5;floor++) {
    for(const [prefix,buttonId,textId] of [['up',`ext_up_${floor}`,`ut_${floor}`],['dn',`ext_dn_${floor}`,`dt_${floor}`]]) {
      const button=svg.querySelector('#'+buttonId), label=svg.querySelector('#'+textId);
      if(!button || !label) continue;
      const center=310;
      const y=480-floor*92+(prefix==='up'?-13:13);
      button.setAttribute('cx',center); button.setAttribute('cy',y); button.setAttribute('r','7'); button.setAttribute('fill','url(#door-metal)');
      button.setAttribute('stroke','#edf2f4'); button.setAttribute('stroke-width','1.2');
      button.style.filter='drop-shadow(0 2px 2px #0009)';
      label.setAttribute('x',center); label.setAttribute('y',y+3); label.setAttribute('fill','#394854'); label.setAttribute('font-size','7'); label.setAttribute('font-weight','bold');
      label.textContent=prefix==='up'?'▲':'▼';
      // Original SVG puts each button in its own drawing position. Bring the
      // button and its arrow to the top after adding the backing plates.
      svg.append(button,label);
    }
  }
  const lift=svg.querySelector('#cabine_animada');
  const roof=element('rect',{x:129,y:445,width:112,height:5,rx:2,fill:'url(#cab-metal)',stroke:'#e2e8ec','stroke-width':'.7'});
  const base=element('rect',{x:130,y:518,width:110,height:4,rx:1,fill:'#8fa3ae'});
  const interior=svg.querySelector('#cab'); interior.setAttribute('fill','url(#cab-interior)'); interior.setAttribute('stroke','#dce8ed'); interior.setAttribute('stroke-width','3');
  for(const id of ['porta_e','porta_d']) {const door=svg.querySelector('#'+id);door.setAttribute('fill','url(#door-metal)');door.setAttribute('stroke','#637987');door.setAttribute('stroke-width','1.5');}
  const ducks=element('g',{id:'patos_cabine',role:'img','aria-label':'0 patos na cabine','pointer-events':'none'});
  lift.prepend(roof); lift.append(ducks,base);
  lift.append(element('circle',{id:'cabine_luz',cx:185,cy:455,r:3,fill:'#67e8f9'}));
  svg.querySelector('#peso_ico')?.remove();
}
function setupDoorWarning() {
  const value = document.createElement('span'); value.id = 'display-value';
  const icon = document.createElement('span'); icon.id = 'door-warning-icon'; icon.className = 'door-warning-icon'; icon.hidden = true;
  icon.setAttribute('aria-hidden', 'true');
  icon.title = 'Porta aberta há mais de 120 segundos';
  icon.innerHTML = '<svg viewBox="0 0 32 32"><path d="M4 3h17v26H4z"/><path class="door-leaf" d="M21 3 29 7v20l-8 2z"/><circle cx="25" cy="17" r="1"/></svg>';
  $('display').replaceChildren(value, icon);
}
async function init() {
  if(path === '/') { $('home').hidden=false; $('connection').hidden=true; return; }
  $('title').textContent = simulation ? 'Controle da simulação' : cabin ? 'Painel da cabine' : floor !== null ? (floor === 0 ? 'Térreo' : `Pavimento ${floor}`) : 'Prédio ao vivo';
  if(cabin || simulation) {
    const module = await import('/static/cabin.js'); renderCabin = simulation ? module.setupSimulation($('controls')) : module.setup($('controls'));
  } else if(floor !== null) {
    $('panel').classList.add('floor-panel');
    const face = document.createElement('section'); face.className='call-panel';
    face.append($('display'), $('warnings'));
    const buttons = document.createElement('div'); buttons.className='call-buttons';
    if(floor<4) buttons.append(holdButton('▲','subida',floor));
    if(floor>0) buttons.append(holdButton('▼','descida',floor));
    for (const b of buttons.querySelectorAll('button')) {
      const arrow = document.createElement('span');
      arrow.className = 'call-arrow';
      arrow.setAttribute('aria-hidden', 'true');
      arrow.textContent = b.textContent;
      b.replaceChildren(arrow);
      b.setAttribute('aria-label', b.dataset.kind === 'subida' ? 'Chamar elevador para subir' : 'Chamar elevador para descer');
    }
    face.append(buttons);
    const captions = document.createElement('div'); captions.className='button-captions';
    if(floor<4) captions.append(Object.assign(document.createElement('span'),{textContent:'SUBIR'}));
    if(floor>0) captions.append(Object.assign(document.createElement('span'),{textContent:'DESCER'}));
    face.append(captions);
    $('controls').append(face);
  } else {
    $('panel').classList.add('animation-panel');
    document.body.classList.add('animation-page');
    const stage = document.createElement('div'); stage.className = 'animation-stage';
    const top = document.createElement('div'); top.className = 'animation-top';
    top.innerHTML = '<div><span class="animation-kicker">SIMULAÇÃO AO VIVO</span><h2>ELEVADOR</h2></div><div class="animation-live"><span class="animation-dot"></span> AO VIVO</div>';
    const metrics = document.createElement('div'); metrics.className = 'animation-metrics';
    metrics.innerHTML = '<div class="animation-number"><small>PAVIMENTO</small><strong id="animation-floor">T</strong></div><div class="animation-motion"><strong id="animation-direction">PARADO</strong><span id="animation-door">PORTA FECHADA</span></div>';
    const footer = document.createElement('div'); footer.className = 'animation-footer';
    footer.innerHTML = '<span>5 PAVIMENTOS · 1 CABINE</span><strong id="animation-calls">0 PEDIDOS</strong>';
    stage.append(top,metrics,$('building'),footer);
    $('panel').prepend(stage);
    const svg = await (await fetch('/static/elevador.svg')).text();
    // Trusted, same-origin SVG generated from the repository; server removes embedded scripts.
    const buildingSvg=document.importNode(new DOMParser().parseFromString(svg,'image/svg+xml').documentElement,true);
    decorateBuilding(buildingSvg);
    $('building').append(buildingSvg);
  }
  if(cabin || floor !== null) setupDoorWarning();
  const indicators=document.createElement('div'); indicators.className='panel-indicators';
  indicators.innerHTML='<span id="weight-indicator" class="panel-indicator weight-indicator" role="img" aria-label="Peso" title="Peso"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M9 7V5a3 3 0 0 1 6 0v2M6 7h12l3 14H3Z"/><text x="12" y="17" text-anchor="middle">kg</text></svg></span><span id="maintenance-indicator" class="panel-indicator" role="img" aria-label="Manutenção" title="Manutenção"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M14 3a6 6 0 0 0-5 8L3 17a3 3 0 0 0 4 4l6-6a6 6 0 0 0 8-7l-4 4-4-4 4-4Z"/></svg></span>';
  if(floor !== null) document.querySelector('.call-panel').append(indicators);
  else $('display').after(indicators);
  status(false);
  const r = await fetch('/api/estado');
  if(r.ok) connect(); else $('login').hidden=false;
}
init().catch(e => fail(e.message));
