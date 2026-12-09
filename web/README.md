# Elevador compartilhado pelo navegador

Uma simulação C, cinco pavimentos e quantos painéis forem necessários para a demonstração. O computador executa o C; celulares e tablet acessam o mesmo servidor. Não precisa de ProB, VisB, npm ou pacotes Python externos em execução.

## Iniciar localmente

### Estilos com Tailwind CSS

Os painéis usam Tailwind CSS com layouts responsivos e acabamento metálico. O CSS compilado em `static/style.css` é servido localmente, sem CDN. Para editar os estilos, altere `styles.css` e compile:

```sh
npm ci --prefix web
npm run build:css --prefix web
```

Node/npm são necessários somente para recompilar os estilos. As versões são fixadas em `package-lock.json`.

Requer Linux, Python 3.10+ e compilador C (`cc`). Execute na raiz do repositório:

```sh
export ELEVADOR_CODIGO_PAVIMENTO='escolha-um-codigo-para-os-celulares'
export ELEVADOR_CODIGO_CABINE='escolha-outro-codigo-para-o-tablet'
python3 -m web.build
python3 -m web.server --port 8080
```

O servidor também recompila os quatro módulos ao iniciar. A biblioteca fica em `web/build/libelevador.so`; as fontes geradas não são alteradas. O relógio usa um segundo por tick por padrão; ajuste com `--tick-seconds 3` ou `ELEVADOR_TICK_SECONDS=3`. Abra **http://localhost:8080** no computador. O cookie sempre usa `Secure`, `HttpOnly` e `SameSite=Strict`; o teste local usa a exceção de segurança de localhost dos navegadores. Para outros dispositivos, use o endereço HTTPS público descrito abaixo. A escuta fica restrita a `127.0.0.1`, sem abrir a porta para a rede local.

| Endereço | Uso | Código |
| --- | --- | --- |
| `/` | Escolher a tela | Nenhum |
| `/pavimento/0` a `/pavimento/4` | Pedidos externos e visores | Pavimento |
| `/cabine` | Destinos e porta | Cabine |
| `/simulacao` | Peso, manutenção, reinício e dados da simulação | Cabine |
| `/animacao` | Prédio sincronizado em formato vertical 3:4, somente visualização | Pavimento |

O código do pavimento autoriza somente pedidos externos em pavimentos válidos, leitura e liberação das próprias pressões. O código da cabine permite também os controles internos. As permissões são verificadas no servidor. Abas do mesmo navegador compartilham a sessão; dispositivos ou perfis distintos têm sessões independentes. Cada aba possui seu identificador de pressão. A sessão dura 12 horas. Há um limite global de 20 tentativas de login por minuto, inclusive sucessos, que não depende de cabeçalhos de IP fornecidos pelo cliente.

## Acesso gratuito pela internet: ngrok

O plano Free fornece um endereço HTTPS fixo atribuído à conta, sem comprar domínio. Requer conta gratuita e autenticação do agente. Suporta SSE. Na consulta de 08/12/2026, os limites publicados eram 1 GB de saída e 20 mil requisições HTTP por mês. Um fluxo SSE usa uma requisição por conexão, mas seus eventos consomem transferência. Use durante a demonstração e feche as telas ao terminar.

1. Crie a conta gratuita e instale o agente pelo [guia oficial do ngrok](https://ngrok.com/docs/start). Configure o token **no seu terminal**, conforme o painel da conta; não o grave neste repositório nem o compartilhe no chat.
2. Em um terminal, execute:

   ```sh
   ngrok http 8080
   ```

3. Copie o endereço HTTPS exibido (o domínio é atribuído à sua conta). Em outro terminal, na raiz do projeto, defina os dois códigos e a origem **exata**, sem caminho:

   ```sh
   export ELEVADOR_CODIGO_PAVIMENTO='seu-codigo-dos-celulares'
   export ELEVADOR_CODIGO_CABINE='seu-codigo-do-tablet'
   export ELEVADOR_ORIGEM='https://SEU-ENDERECO.ngrok-free.dev'
   python3 -m web.server --port 8080
   ```

4. Abra esse HTTPS no celular, tablet e computador. No plano gratuito, o ngrok pode apresentar uma página inicial de aviso; selecione **Visit Site** antes de entrar na aplicação. Se o domínio tiver sufixo diferente, use exatamente o mostrado pelo ngrok.
5. Mantenha os dois terminais e o computador ligados. Encerre com Ctrl+C. Não há hospedagem permanente: desligar o computador interrompe a simulação.

Fontes: [domínio e CLI gratuitos](https://ngrok.com/docs/gateway/endpoints/agent-cli-quickstart), [limites Free](https://ngrok.com/docs/pricing-limits/free-plan-limits), [SSE pelo ngrok](https://ngrok.com/docs/gateway/api-gateway/mcp-gateway).

Um túnel nomeado Cloudflare também pode ser usado se já houver conta e domínio: publique uma rota para `http://127.0.0.1:8080` e use o hostname HTTPS em `ELEVADOR_ORIGEM`. **Não use Quick Tunnel/trycloudflare.com**, pois não suporta SSE. Consulte [configuração oficial](https://developers.cloudflare.com/tunnel/get-started/) e [restrição de Quick Tunnels](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/). Outros proxies devem preservar `text/event-stream`, cookies e `Origin`, sem acumular os eventos em buffer. O servidor envia `X-Accel-Buffering: no` e não confia em `X-Forwarded-Host` para autorizar comandos.

## Relógio e gestos

- Uma única fila chama o C, incluindo leituras. O navegador não decide movimentos, cancelamentos ou atendimento.
- O relógio avança um tick por segundo por padrão. Enquanto a retenção da porta estiver ativada, somente o contador de porta aberta avança 10 segundos por tick; movimento, botões e LEDs mantêm um passo por tick. Configure `--tick-seconds` para desacelerar ou acelerar a demonstração. Atrasos de execução não geram rajadas de ticks para compensar tempo perdido.
- O elevador leva cinco ticks (cinco segundos no intervalo padrão) para percorrer cada pavimento. Ao chegar, o C decide a próxima transição; pedidos, cancelamentos, porta e avisos continuam avançando no relógio normal. A animação só interpola a posição entre pavimentos que o C efetivamente atingiu.
- Na animação, cada 75 kg completos na cabine aparece como um pato de borracha quando a porta está aberta. Adicionar ou remover uma pessoa atualiza os patos em todos os dispositivos; acima de 12, o excedente aparece como número.
- A porta permanece aberta por três ticks antes de fechar automaticamente; fechar manualmente pode antecipar quando o C permite. O botão da cabine ativa ou desativa a retenção com um clique, sem precisar mantê-lo pressionado, e mostra o tempo simulado logo abaixo. Ativar abre a porta se necessário e exige cabine parada fora de manutenção. A retenção continua ativa após trocar de aba ou perder a conexão; desative-a pelo botão ou reinicie a simulação. O aviso aparece quando o contador passa de 120 segundos; com retenção desde zero, isso ocorre no 13º tick, pois o modelo limita o contador a 121. Nos visores da cabine, dos pavimentos e da animação, ele é mostrado apenas pelo ícone de porta aberta.
- Pressionar e soltar são comandos distintos. A terceira passagem do relógio com botão pressionado tenta cancelar o pedido. Portanto, a duração de parede depende da fase do tick: não é um cronômetro contínuo de três segundos. A preservação do último pedido interno e as piscadas vêm do C.
- Pressões simultâneas sobre o mesmo botão são agregadas. A segunda pressão não reinicia a contagem; somente a última liberação chama a operação de liberar no C.
- Cancelamento de toque, perda de foco, aba oculta e saída enviam liberação. Heartbeat ocorre a cada segundo enquanto há pressão. Na perda abrupta da rede, a pressão expira após três segundos sem heartbeat, verificados no próximo tick; até detectar a perda, o C ainda pode processar ticks. Liberar não apaga um pedido ativo.
- Não há armazenamento nem retransmissão automática de comandos offline. A interface desabilita ações quando detecta perda de conexão. Reconectar recebe um estado completo, sem repetir gestos. Eventos antigos são rejeitados pela época da simulação, sequência por aba e identificador único.
- Reinício pelo tablet exige confirmação, limpa pedidos, histórico, pressões e deduplicação, muda a época e mantém a revisão crescente. Reiniciar o processo inicia outra época e invalida todas as sessões. Use apenas **um processo de servidor** por demonstração; não há armazenamento compartilhado entre processos.

## API

Todas as respostas de estado são fotografias completas, sem campos secretos. `direcao` e `sentido_atendimento`: 0 subir, 1 descer, 2 parado. `porta`: 0 aberta, 1 fechada. `pedidos` contém os estados concretos do C; `leds` usa a consulta C, inclusive piscadas. O histórico é o histórico concreto das últimas cinco paradas.

| Método e rota | Conteúdo |
| --- | --- |
| `POST /api/login` | `{"papel":"pavimento" ou "cabine","codigo":"..."}`; cria cookie |
| `POST /api/logout` | `{}`; revoga sessão e libera pressões |
| `GET /api/estado` | Estado inicial ou inspeção |
| `GET /api/eventos` | SSE autenticado; sempre envia estado completo, inclusive na reconexão |
| `POST /api/comandos` | Envelope e ação descritos abaixo |

POST exige `Content-Type: application/json`, `Origin` igual a `ELEVADOR_ORIGEM` e corpo de até 4096 bytes. Não há CORS aberto. Falhas retornam `{"erro":"..."}`, com 400 para formato/domínio, 401 para sessão, 403 para permissão/origem, 409 para pré-condição/época/ordenação e 429 para tentativas de login.

Cada comando inclui `id` único, `cliente` da aba, `sequencia` inteira crescente, `epoca` recebida no estado e `acao`. Ações:

- `pressionar` / `soltar`: `botao` (`interno`, `subida`, `descida`, `reter`), `andar` inteiro válido e `gesto` único para o par pressionar/soltar. Para reter, use andar 0.
- `reter_porta`: `valor` booleano; ativa ou desativa a retenção sem manter uma pressão. Ativar abre a porta se necessário e exige cabine parada fora de manutenção.
- `heartbeat` e `liberar_todos`: renovam/liberam as pressões da sessão e aba atuais.
- `abrir`, `fechar`: operações instantâneas do controlador.
- `peso`: `valor` inteiro de 0 a 2147483647, somente parado.
- `pessoa`: `valor` +1 ou -1; adiciona ou remove 75 kg de forma serializada, somente parado e sem permitir peso negativo. A interface usa estes botões: seis pessoas somam 450 kg; sete somam 525 kg e ativam a sobrecarga.
- `chave`: `valor` booleano diferente da posição atual.
- `reiniciar`: `confirmacao: "REINICIAR"`, somente cabine.

Não se expõe `passo` nem `passar_tempo` por HTTP. Repetir um ID com o mesmo conteúdo não executa novamente e retorna o estado atual. Reutilizar com conteúdo diferente é erro. O registro é limitado a 100 mil comandos por época; ao atingir, reinicie o processo. A fila suporta 256 trabalhos pendentes e rejeita excesso com 503. Essas proteções são adequadas ao uso demonstrativo previsto, não a um serviço público de grande escala.

## Validação reproduzível

Na raiz, sem servidor em execução:

```sh
python3 -m web.build
python3 -m unittest web.test_web -v
node web/test_browser.mjs
```

O teste de navegador requer Node 18+ e Google Chrome (`CHROME` pode indicar outro executável Chromium). Abre três contextos isolados em modo headless, inicia um servidor de teste em localhost:18765 e termina ambos. Usa códigos de teste somente nesse processo local. Salva prévias em `/tmp/elevador-pavimento.png`, `/tmp/elevador-cabine.png` e `/tmp/elevador-animacao.png`.

Resultado local em 08/12/2026:

- Os [40.960 casos existentes do C](../verificacao/c/README.md) passaram com ASan/UBSan.
- Nove testes de adaptador/API passaram: limites, pré-condições, permissões, sobrecarga 451/450, manutenção em movimento, pressão longa, último interno, agregação, expiração, porta, aviso em 121 ticks, deduplicação concorrente, reinício, ordenação, autenticação, cookies, origem, limite de login e três fluxos SSE.
- Três contextos Chromium simultâneos passaram: celular com toque, tablet com mouse, animação SVG; pedidos sincronizados, sobrecarga, cancelamento de toque, desconexão durante pressão, reconexão e controles offline, sem exceções JavaScript e sem transbordamento horizontal.
- O contraexemplo HLR-010 foi reproduzido no adaptador: partindo de 1, pedidos 0/2/4 custam sete deslocamentos; a alternativa global custa cinco. A política de varredura foi preservada.

**Validação pública concluída em 08/12/2026:** a mesma suíte com três contextos Chromium isolados passou pelo endereço HTTPS do ngrok, incluindo sessões seguras, comandos, SSE, toque cancelado e reconexão. A simulação foi reiniciada ao final. O teste automatizado usa tamanhos de celular/tablet/desktop e ignora a página de boas-vindas do ngrok por um cabeçalho de teste; os dispositivos físicos e essa página inicial continuam exigindo conferência manual. Para conferir nos seus dispositivos: abra `/pavimento/3`, `/cabine` e `/animacao` em três dispositivos, registre chamada externa e destino interno, confirme os LEDs e o movimento compartilhados, desligue/religue a rede do celular durante pressão e confirme recuperação sem novo pedido. Confira também o limite de peso, manutenção e porta retida.

Estes testes não substituem as provas formais pendentes do painel e do controlador e não mudam as limitações de HLR-010. O sistema é demonstrativo, sem integração com equipamento real.

Para repetir a suíte contra um servidor público já iniciado, configure `ELEVADOR_TEST_URL`, `ELEVADOR_TEST_PHONE` e `ELEVADOR_TEST_TABLET` e execute `node web/test_browser.mjs`. Isso modifica e reinicia a simulação compartilhada; execute antes de entregar os painéis aos participantes. Sem essas variáveis, o teste continua usando seu servidor local isolado.
