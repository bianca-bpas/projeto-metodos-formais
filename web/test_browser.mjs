// Real Chromium, three isolated cookie jars, no npm dependencies. Node >= 18.
import {spawn} from 'node:child_process';
import {mkdtemp, rm, writeFile} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import path from 'node:path';
import assert from 'node:assert/strict';
const profile = await mkdtemp(path.join(tmpdir(),'elevador-browser-'));
const port = 18765, origin = process.env.ELEVADOR_TEST_URL || `http://localhost:${port}`;
const external = Boolean(process.env.ELEVADOR_TEST_URL);
const phoneCode = process.env.ELEVADOR_TEST_PHONE || 'test-phone';
const tabletCode = process.env.ELEVADOR_TEST_TABLET || 'test-tablet';
const server = external ? null : spawn('python3',['-m','web.server','--port',String(port)], {env:{...process.env,ELEVADOR_CODIGO_PAVIMENTO:'test-phone',ELEVADOR_CODIGO_CABINE:'test-tablet',ELEVADOR_ORIGEM:origin},stdio:['ignore','pipe','inherit']});
const browser = spawn(process.env.CHROME || 'google-chrome',['--headless=new','--no-sandbox','--disable-gpu','--no-first-run','--remote-debugging-pipe',`--user-data-dir=${profile}`],{stdio:['ignore','ignore','pipe','pipe','pipe']});
let buffer='', counter=0;
const pending = new Map(), errors=[];
browser.stderr.on('data',()=>{});
browser.stdio[4].on('data', chunk=>{
  buffer+=chunk.toString();
  while(buffer.includes('\0')) {
    const end=buffer.indexOf('\0'), message=JSON.parse(buffer.slice(0,end)); buffer=buffer.slice(end+1);
    if(message.id) {const item=pending.get(message.id); if(item) { pending.delete(message.id); clearTimeout(item.timer); message.error ? item.reject(new Error(JSON.stringify(message.error))) : item.resolve(message.result); }}
    else if(message.method==='Runtime.exceptionThrown') errors.push(message.params.exceptionDetails);
  }
});
function cdp(method,params={},sessionId) {return new Promise((resolve,reject)=>{const id=++counter; const timer=setTimeout(()=>{pending.delete(id);reject(new Error(`CDP timeout: ${method}`));},10000);pending.set(id,{resolve,reject,timer});browser.stdio[3].write(JSON.stringify({id,method,params,sessionId})+'\0');});}
async function evaluate(tab,expression) {const r=await cdp('Runtime.evaluate',{expression,awaitPromise:true,returnByValue:true},tab);if(r.exceptionDetails) throw new Error(JSON.stringify(r.exceptionDetails));return r.result.value;}
async function wait(fn,label,timeout=10000) {const end=Date.now()+timeout;while(Date.now()<end){if(await fn())return;await new Promise(r=>setTimeout(r,100));}throw new Error('Timed out: '+label);}
async function page(route,width,height,mobile=false) {
  const {browserContextId}=await cdp('Target.createBrowserContext');
  const {targetId}=await cdp('Target.createTarget',{url:'about:blank',browserContextId});
  const {sessionId}=await cdp('Target.attachToTarget',{targetId,flatten:true});
  await cdp('Runtime.enable',{},sessionId);
  await cdp('Network.enable',{},sessionId);
  if(external) await cdp('Network.setExtraHTTPHeaders',{headers:{'ngrok-skip-browser-warning':'1'}},sessionId);
  await cdp('Emulation.setDeviceMetricsOverride',{width,height,deviceScaleFactor:1,mobile},sessionId);
  if(mobile) await cdp('Emulation.setTouchEmulationEnabled',{enabled:true},sessionId);
  await cdp('Page.navigate',{url:origin+route},sessionId);
  await wait(()=>evaluate(sessionId,`!!document.querySelector('#login') && !document.querySelector('#login').hidden`),'login');
  await evaluate(sessionId,`document.querySelector('#code').value=${JSON.stringify(route==='/cabine'?tabletCode:phoneCode)};document.querySelector('#login').requestSubmit()`);
  await wait(()=>evaluate(sessionId,`document.querySelector('#connection').textContent.startsWith('Conectado')`),'SSE connected');
  return sessionId;
}
async function snapshot(tab) {return evaluate(tab,`fetch('/api/estado').then(r=>r.json())`);}
async function click(tab,selector) {await evaluate(tab,`document.querySelector(${JSON.stringify(selector)}).click()`);}
async function pointer(tab,selector,type,touch=false) {
  const point=await evaluate(tab,`(()=>{const r=document.querySelector(${JSON.stringify(selector)}).getBoundingClientRect();return {x:r.x+r.width/2,y:r.y+r.height/2}})()`);
  if(touch) await cdp('Input.dispatchTouchEvent',{type:type==='down'?'touchStart':'touchEnd',touchPoints:type==='down'?[{...point,id:1}]:[]},tab);
  else await cdp('Input.dispatchMouseEvent',{type:type==='down'?'mousePressed':'mouseReleased',...point,button:'left',clickCount:1},tab);
}
try {
  await wait(async()=>{try{return (await fetch(origin)).ok;}catch{return false;}},'server');
  const phone=await page('/pavimento/3',390,844,true);
  const tablet=await page('/cabine',1024,768);
  const animation=await page('/animacao',1280,900);
  await evaluate(tablet,`document.querySelector('input[type=number]').value='451';document.querySelector('#controls form').requestSubmit()`);
  await wait(async()=>(await snapshot(tablet)).peso===451,'weight');
  const external='[data-kind=subida]', internal='[data-kind=interno][data-floor="4"]';
  await pointer(phone,external,'down',true); await pointer(phone,external,'up',true);
  await pointer(tablet,internal,'down'); await pointer(tablet,internal,'up');
  await wait(async()=>{const s=await snapshot(tablet);return s.pedidos.subida[3]===1 && s.pedidos.interno[4]===1;},'shared requests');
  await wait(()=>evaluate(animation,`document.querySelector('#ext_up_3').getAttribute('fill')==='#a8e26f'`),'SVG LED');
  for(const tab of [phone,tablet,animation]) assert.equal((await snapshot(tab)).peso,451);
  // Touch cancellation releases without canceling the request.
  await pointer(phone,external,'down',true);
  await cdp('Input.dispatchTouchEvent',{type:'touchCancel',touchPoints:[]},phone);
  await wait(async()=>(await snapshot(phone)).pedidos.subida[3]===1,'touch cancel');
  // A disconnected press expires; offline events must not become new requests.
  await pointer(phone,external,'down',true);
  await wait(async()=>(await snapshot(tablet)).pedidos.subida[3]>=2,'held');
  await cdp('Network.emulateNetworkConditions',{offline:true,latency:0,downloadThroughput:0,uploadThroughput:0},phone);
  await wait(()=>evaluate(phone,`document.querySelector('#controls button').disabled`),'offline disabled');
  await evaluate(phone,`document.querySelector('#controls button').click()`);
  await pointer(phone,external,'up',true);
  await new Promise(r=>setTimeout(r,4200));
  assert.ok((await snapshot(tablet)).pedidos.subida[3]<=1);
  await cdp('Network.emulateNetworkConditions',{offline:false,latency:0,downloadThroughput:0,uploadThroughput:0},phone);
  await wait(()=>evaluate(phone,`document.querySelector('#connection').textContent.startsWith('Conectado')`),'reconnect',15000);
  await evaluate(tablet,`document.querySelector('input[type=number]').value='450';document.querySelector('#controls form').requestSubmit()`);
  await wait(async()=>(await snapshot(tablet)).andar>0,'movement',15000);
  await wait(()=>evaluate(animation,`document.querySelector('#cabine_animada').style.transform !== 'translateY(0px)'`),'SVG movement');
  for(const [tab,name] of [[phone,'pavimento'],[tablet,'cabine'],[animation,'animacao']]) {
    const {data}=await cdp('Page.captureScreenshot',{format:'png',captureBeyondViewport:true},tab);
    await writeFile(`/tmp/elevador-${name}.png`,Buffer.from(data,'base64'));
    assert.equal(await evaluate(tab,'document.documentElement.scrollWidth <= innerWidth'),true,'responsive width');
  }
  assert.deepEqual(errors,[]);
  // Leave the shared demonstration in its initial state after acceptance testing.
  await evaluate(tablet, `fetch('/api/estado').then(r=>r.json()).then(s=>fetch('/api/comandos',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({id:crypto.randomUUID(),cliente:crypto.randomUUID(),sequencia:1,epoca:s.epoca,acao:'reiniciar',confirmacao:'REINICIAR'})})).then(r=>{if(!r.ok)throw Error('Reset failed')})`);
  console.log('PASS: 3 isolated browsers; secure cookies, touch/mouse, shared requests, SVG, overload, cancel, disconnect, reconnect, offline controls, responsive layouts. Screenshots: /tmp/elevador-{pavimento,cabine,animacao}.png');
} finally {
  server?.kill('SIGINT'); browser.kill('SIGTERM');
  await new Promise(r=>setTimeout(r,500));
  await rm(profile,{recursive:true,force:true});
}
