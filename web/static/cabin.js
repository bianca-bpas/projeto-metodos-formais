import {command, holdButton} from './common.js';
export function setup(root) {
  const panel = document.getElementById('panel');
  panel.classList.add('cabin-panel');
  const plate = document.createElement('div'); plate.className='cabin-plate';
  panel.insertBefore(plate, panel.firstChild);
  const badge = document.createElement('p'); badge.className='cabin-badge'; badge.textContent='ELEVADOR · 450 kg';
  plate.append(badge, document.getElementById('display'), document.getElementById('warnings'), root);
  const destinations = document.createElement('div'); destinations.className='buttons cabin-destinations';
  for(const i of [3,4,1,2,0]) {
    const b=holdButton(i===0?'T':String(i),'interno',i);
    b.setAttribute('aria-label',i===0?'Destino térreo':`Destino pavimento ${i}`);
    destinations.append(b);
  }
  root.append(destinations);
  const controls=document.createElement('div'); controls.className='buttons cabin-doors';
  function button(label, callback) {const b=document.createElement('button'); b.textContent=label; b.onclick=callback; controls.append(b); return b;}
  const open=button('◀ | ▶',()=>command({acao:'abrir'}));
  const close=button('▶ | ◀',()=>command({acao:'fechar'}));
  open.setAttribute('aria-label','Abrir porta'); open.title='Abrir porta';
  close.setAttribute('aria-label','Fechar porta'); close.title='Fechar porta';
  const captions=document.createElement('div'); captions.className='door-captions';
  captions.innerHTML='<span>ABRIR</span><span>FECHAR</span>';
  root.append(controls,captions);
  const hold=document.createElement('button'); hold.className='cabin-hold'; hold.type='button';
  hold.textContent='Ativar retenção da porta';
  hold.setAttribute('aria-pressed','false');
  hold.onclick=()=>command({acao:'reter_porta',valor:hold.getAttribute('aria-pressed')!=='true'});
  const timer=document.createElement('div'); timer.className='cabin-door-timer';
  timer.innerHTML='<span>Tempo de porta aberta</span><strong role="timer" aria-live="off">00:00</strong>';
  root.append(hold,timer);
  const simulation=document.createElement('section'); simulation.className='simulation-section';
  simulation.setAttribute('aria-labelledby','simulation-heading');
  const heading=document.createElement('h2'); heading.id='simulation-heading'; heading.textContent='Controle da simulação';
  const simulationControls=document.createElement('div'); simulationControls.id='simulation-controls';
  simulation.append(heading,simulationControls,document.getElementById('details'));
  panel.append(simulation);
  const renderSimulation=setupSimulation(simulationControls, false);
  return state=>{
    open.classList.toggle('flash',state.leds_porta.abrir);
    close.classList.toggle('flash',state.leds_porta.fechar);
    hold.textContent=state.porta_retida?'Desativar retenção da porta':'Ativar retenção da porta';
    hold.setAttribute('aria-pressed',String(state.porta_retida));
    hold.classList.toggle('active',state.porta_retida);
    hold.title=!state.porta_retida?'Abre a porta, se necessário, e mantém a retenção ativa até o próximo clique':'';
    const seconds=state.segundos_porta_aberta;
    timer.querySelector('strong').textContent=state.aviso_porta?'02:01+':`${String(Math.floor(seconds/60)).padStart(2,'0')}:${String(seconds%60).padStart(2,'0')}`;
    renderSimulation(state);
  };
}

export function setupSimulation(root, standalone=true) {
  const serviceControls=document.createElement('div'); serviceControls.className='service-controls mx-auto max-w-lg'; root.append(serviceControls);
  if(standalone) document.querySelector('.hint').hidden=true;
  serviceControls.classList.add('simulation-controls');
  const overview=document.createElement('div'); overview.className='sim-overview';
  overview.innerHTML='<div><span>Cabine</span><strong data-floor>—</strong></div><div><span>Porta</span><strong data-door>—</strong></div><div><span>Percurso</span><strong data-travel>—</strong></div>';
  serviceControls.append(overview);
  const weightCard=document.createElement('section'); weightCard.className='sim-card';
  weightCard.innerHTML='<div class="sim-card-heading"><h3>Carga da cabine</h3><span class="sim-badge" data-weight-status>Normal</span></div><p class="sim-weight"><strong data-weight>0</strong> <span>kg <small>/ 450 kg</small></span></p><meter class="sim-meter" min="0" max="450" value="0" aria-label="Carga em relação ao limite de 450 kg"></meter>';
  serviceControls.append(weightCard);
  const maintenanceCard=document.createElement('section'); maintenanceCard.className='sim-card';
  maintenanceCard.innerHTML='<div class="sim-card-heading"><h3>Manutenção</h3><span class="sim-badge" data-mode>Desativada</span></div><p class="sim-description">Acione a chave para colocar o elevador em manutenção.</p>';
  let state;
  const key=document.createElement('button'); key.textContent='Inserir chave';
  key.onclick=()=>command({acao:'chave',valor:!state.chave_manutencao});
  key.className='sim-secondary'; maintenanceCard.append(key);
  const people=document.createElement('p'); people.className='sim-description'; people.setAttribute('aria-live','polite');
  const actions=document.createElement('div'); actions.className='mt-4 grid grid-cols-1 gap-3';
  const add=document.createElement('button'); add.textContent='Adicionar pessoa (+75 kg)'; add.className='sim-primary';
  const remove=document.createElement('button'); remove.textContent='Remover pessoa (−75 kg)'; remove.className='sim-secondary';
  add.onclick=()=>command({acao:'pessoa',valor:1});
  remove.onclick=()=>command({acao:'pessoa',valor:-1});
  actions.append(add,remove); weightCard.append(people,actions);
  serviceControls.append(maintenanceCard);
  const resetCard=document.createElement('section'); resetCard.className='sim-card sim-reset';
  resetCard.innerHTML='<h3>Nova demonstração</h3><p class="sim-description">Volta ao térreo e limpa os pedidos e o histórico de todos os dispositivos.</p>';
  const reset=document.createElement('button'); reset.textContent='Reiniciar simulação'; reset.className='danger';
  reset.onclick=()=>{if(confirm('Reiniciar para todos os dispositivos? Pedidos, pressões e histórico serão apagados.')) command({acao:'reiniciar',confirmacao:'REINICIAR'});}; resetCard.append(reset); serviceControls.append(resetCard);
  return next=>{
    state=next; key.textContent=state.chave_manutencao?'Remover chave':'Inserir chave';
    people.textContent=`${Math.floor(state.peso/75)} pessoa(s) de 75 kg${state.peso%75 ? ` + ${state.peso%75} kg adicionais` : ''} · limite de 6 pessoas`;
    for(const [button,unavailable] of [[add,state.direcao!==2],[remove,state.direcao!==2 || state.peso<75]]) {
      button.dataset.unavailable=String(unavailable); button.disabled=unavailable;
      button.title=state.direcao!==2?'Aguarde a cabine parar.':'';
    }
    overview.querySelector('[data-floor]').textContent=state.andar===0?'Térreo':`${state.andar}º andar`;
    overview.querySelector('[data-door]').textContent=state.porta===0?'Aberta':'Fechada';
    overview.querySelector('[data-travel]').textContent=state.deslocamento;
    weightCard.querySelector('[data-weight]').textContent=state.peso;
    weightCard.querySelector('meter').value=state.peso;
    weightCard.classList.toggle('overloaded',state.limite_peso_atingido);
    weightCard.querySelector('[data-weight-status]').textContent=state.limite_peso_atingido?'Sobrecarga':'Normal';
    maintenanceCard.classList.toggle('maintenance-on',state.chave_manutencao);
    maintenanceCard.querySelector('[data-mode]').textContent=state.manutencao?'Ativa':state.manutencao_pendente?'Aguardando parada':'Desativada';
  };
}
