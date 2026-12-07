# Implementação — Etapas 1 e 2

## `configuracao.mch` e `configuracao_i.imp`

- Separação de `CONSTANTS` em `CONCRETE_CONSTANTS` (`peso_maximo`, `andar_maximo`) e `ABSTRACT_CONSTANTS` (`painel_externo`). A relação dos botões permanece abstrata, pois não precisa ser armazenada no código C.
- Tipagem das constantes concretas com `NAT`.
- Definição de `peso_maximo = 450` e `andar_maximo = 4` na cláusula `VALUES` (cinco pavimentos).
- Nenhuma alteração adicional na etapa 2.

## `cabine_movimento.mch`

- Troca de `NATURAL` por `NAT` em `peso`, `deslocamento` e `novo_peso`, e de `INTEGER` por `INT` em `delta`, para trabalhar com inteiros limitados.
- Saturação de `deslocamento` em `MAXINT`, evitando overflow sem impedir a movimentação. Ao atingir o limite, o contador deixa de aumentar.
- Alteração das interfaces para utilizar parâmetros e retornos escalares compatíveis com B0:

| Operação | Antes | Depois |
|---|---|---|
| `subir`, `descer` | `p_int, p_sub, p_des` (conjuntos) | `pedido_proximo, pedido_adiante` (`BOOL`): pedido compatível no próximo andar e existência de pedidos além dele |
| `abrir_porta`, `manter_porta` | `p_int, p_sub, p_des` (conjuntos) | `pedido_subida, pedido_descida` (`BOOL`): pedidos externos no andar atual |
| `entrar_em_reposo` | `p_int, p_sub, p_des` (conjuntos) | `sem_pedidos` (`BOOL`): ausência de pedidos ativos |
| `consultar_visitas` | Sem entrada; retorna `visitados, nunca_visitados, marcas` (conjuntos) | `consultar_visita(alvo)`; retorna `visitado` (`BOOL`) e `marca` (`NAT`) |
| `consultar_controle` | Não existia | Sem entrada; retorna `sentido_atual` (`DIRECOES`) e `retida` (`BOOL`) |

- Inclusão de pré-condições para garantir a consistência dos parâmetros booleanos nos pavimentos extremos.
- Alteração de `ultima_visita` de função parcial (`+-> NATURAL`) para função total (`--> INT`), com `-1` indicando pavimento não visitado. Inicialização com `-1` e atualização direta em `abrir_porta`.
- Ajuste do invariante para restringir as marcas ao intervalo `-1..deslocamento`.
- Nenhuma alteração adicional na `.mch` durante a etapa 2.

## `cabine_movimento_i.imp`

- Uso de `REFINES cabine_movimento` e `CONCRETE_VARIABLES`.
- Conversão das substituições paralelas (`||`) em sequenciais (`;`), ajustando as expressões que dependem de valores anteriores.
- Implementação determinística das operações, respeitando as pré-condições da `.mch`.
- Inicialmente, `ultima_visita` foi representada por dois arrays (`visitado_c` e `marca_c`), com invariantes de ligação relacionando o domínio e as marcas de visita à função parcial abstrata.
- Na versão final da etapa 1, os dois arrays foram substituídos por `ultima_visita` com o mesmo nome e tipo na `.mch` e na `.imp`. A igualdade implícita elimina os invariantes de ligação explícitos anteriores, que dificultavam a prova automática.
- **Alteração na etapa 2:** em `consultar_visita`, o valor de `ultima_visita(alvo)` passou a ser armazenado na variável local `valor_atual` antes da comparação. Isso corrige a restrição de termos simples do B0, sem alterar a interface ou o comportamento da operação.

## `painel_pedidos.mch`

- Substituição dos 25 conjuntos de pedidos, retenções, recusas e piscadas por seis arrays de inteiros (funções totais), indexados por pavimento:

| Variáveis originais | Nova representação |
|---|---|
| `pedidos_*`, `segurando_*`, `interno_recusado` | `estado_interno`, `estado_subida`, `estado_descida` |
| `piscando_*1` a `piscando_*4` | `piscando_interno`, `piscando_subida`, `piscando_descida` |

- Estados dos pedidos: `0` = sem pedido; `1` = ativo e solto; `2`, `3`, `4` = pressionado por 0, 1 e 2 segundos; `5` = cancelamento interno recusado (exclusivo dos botões internos).
- Fases de piscada: `4` e `2` = aceso; `3` e `1` = apagado; `0` = sem piscada.
- Substituição da sequência `historico_paradas` por um array de cinco posições e pelo contador `quantidade_paradas : 0..5`. A parada mais antiga continua sendo descartada quando o histórico está cheio.
- Novos invariantes de tipagem, intervalos dos estados, quantidade de paradas e ausência de botões de subida no último pavimento e de descida no primeiro. Inicialização dos arrays e do contador com zero.
- Inclusão das constantes concretas `transicao_pedido` e `transicao_pisca`, que definem as transições dos estados e das piscadas. Atualização dos arrays na especificação por expressões lambda (`%`).
- Simplificação de `atender_pedidos_andar` com `IF/ELSIF`, preservando a prioridade da subida quando o sentido está parado.
- Alteração das interfaces de consulta para evitar retornos de conjuntos e sequências:

| Operação | Antes | Depois |
|---|---|---|
| `consultar_leds` | Sem entrada; 3 conjuntos | `alvo`; 3 `BOOL` indicando LEDs acesos |
| `consultar_piscadas` | Sem entrada; 6 conjuntos | `alvo`; 6 `BOOL` indicando as fases 1 e 2 de cada tipo (estados 4 e 3 do contador) |
| `consultar_botoes_pressionados` | Sem entrada; 3 conjuntos | `alvo`; 3 `BOOL` indicando retenção/recusa |
| `consultar_botoes_com_tempo` | `tt`; 3 conjuntos | `tt, alvo`; 3 `BOOL` indicando a correspondência ao tempo solicitado |
| `consultar_historico_paradas` | Sem entrada; sequência e quantidade | `posicao : 1..5`; pavimento (`INT`, ou `-1` se vazia) e quantidade |
| `consultar_pedidos` | Não existia | `alvo`; 6 `BOOL` indicando pedidos ativos e pedidos que chegam ao limite de cancelamento no próximo segundo |

- `alvo : 0..andar_maximo` nas consultas por pavimento; `tt : -1..3` mantido (solto, 0 a 2 segundos, ou recusa do cancelamento interno).
- Preservação dos nomes das operações originais e inclusão de `consultar_pedidos` para auxiliar a futura implementação do controlador.

## `painel_pedidos_i.imp`

- Uso de `REFINES painel_pedidos`, `CONCRETE_VARIABLES` e `VALUES` para concretizar as tabelas de transição.
- A primeira implementação utilizava 25 arrays booleanos e invariantes de ligação relacionando cada conjunto abstrato ao array correspondente. A versão atual utiliza os mesmos seis arrays, histórico e contador da `.mch`, com igualdade implícita entre variáveis homônimas, eliminando esses invariantes de ligação explícitos.
- Conversão de substituições paralelas em sequenciais, preservando os valores anteriores quando necessários.
- Divisão das responsabilidades em seis operações locais (`LOCAL_OPERATIONS`): `proximo_pedido`, `proxima_piscada`, `escolher_interno_preservado`, `atualizar_estados`, `atualizar_piscadas` e `registrar_parada`. Os contratos usam as tabelas de transição; os corpos executáveis utilizam condicionais, atribuições e laços.
- Invariantes de laço para relacionar posições já processadas aos estados anteriores e variantes (`ii + 1` ou `andar_maximo - ii`) para demonstrar a terminação. Esses invariantes permanecem necessários, mesmo sem invariantes de ligação explícitos.
- Em `avancar_tempo_botoes`, escolha do pedido interno a preservar antes da atualização dos arrays. Caso todos os pedidos expirem simultaneamente e haja um interno, preserva-se o menor interno e inicia-se a piscada de recusa.
- Em `sugerir_pedido_qualquer`, substituição da escolha não determinística (`ANY`) por uma busca crescente que retorna o primeiro pavimento com pedido ativo.
- Correção de visibilidade das constantes de transição: declaradas como concretas na `.mch` e valoradas em `VALUES` na `.imp`, permitindo seu uso nos contratos locais.
- Adequação ao B0: leitura dos elementos de arrays em variáveis locais antes de condições, expressões `bool()` e chamadas de operações; cálculo de `tt + 2` em variável local. Ajuste do invariante da busca para manter a correspondência entre as variáveis locais e os arrays.

## `elevador.mch`

- Adaptação das chamadas de `subir`, `descer`, `abrir_porta`, `manter_porta` e `entrar_em_reposo` às novas assinaturas da cabine, incluindo verificações dos limites dos pavimentos.
- Atualização de `consultar_visitas` para `consultar_visita` no `PROMOTES` (etapa 1).
- Na etapa 2, inclusão de `DEFINITIONS` para recuperar os conjuntos de pedidos a partir dos arrays do painel, utilizando inversa (`~`) e imagem relacional (`[]`): `PEDIDOS_INTERNOS`, `PEDIDOS_SUBIDA`, `PEDIDOS_DESCIDA`, `SEGURANDO_SUBIDA_2` e `SEGURANDO_DESCIDA_2`.
- Substituição de testes locais de pertinência por acessos diretos aos arrays, mantendo as buscas por faixas de pavimentos e a política original de atendimento em `passo`.
- Reformulação do invariante de manutenção: os três arrays de estados devem estar zerados, em vez de os três conjuntos de pedidos estarem vazios.
- As assinaturas das operações próprias do controlador foram mantidas; as consultas promovidas acompanham as novas interfaces das máquinas incluídas.

## `animacao.mch` e VisB

- Adaptação das referências aos pedidos para os novos arrays do painel e da guarda de ajuste de peso para `INT`/`NAT`.
- Atualização de `elevador_visb.json` e `gerar.py` para interpretar os estados dos pedidos, piscadas, histórico e visitas na representação atual.
- Sincronização do JavaScript embutido em `elevador.svg` com `gestos.js`, utilizando os intervalos já definidos de 750 ms para reenvio e 16 ms para atualização gráfica.
- `animacao` permanece como adaptador do VisB, sem implementação própria.

## Revisão dos contratos e do histórico

- `painel_pedidos_i.imp`: explicitação das tipagens dos arrays e demais dados nas pré-condições dos contratos locais de `escolher_interno_preservado`, `atualizar_estados`, `atualizar_piscadas` e `registrar_parada`. As 39 POs de boa definição anteriormente pendentes foram demonstradas.
- `painel_pedidos.mch` e `painel_pedidos_i.imp`: atualização do histórico cheio por sobrescritas sucessivas (`<+`) na especificação e no contrato de `registrar_parada`; na implementação, os valores anteriores são copiados para variáveis locais antes das atribuições. A ordem das paradas foi preservada. A revisão não reduziu as pendências de prova.
- Mantida a versão anterior das transições dos pedidos externos, sem a restrição de domínio adicional que aumentava as pendências.
- Nenhuma alteração adicional na configuração, cabine, controlador ou arquivos do VisB.

## Execução no VisB

- Manter os arquivos de visualização e as máquinas na mesma pasta.
- Abrir `animacao.mch` no ProB 2 UI, selecionar `andar_maximo = 4` e executar `INITIALISATION`.
- Se necessário, carregar `elevador_visb.json` manualmente na aba VisB.

## Situação atual

- Implementações criadas: `configuracao_i.imp`, `cabine_movimento_i.imp` e `painel_pedidos_i.imp`.
- Type Check e B0 Check aprovados nas três implementações no resultado anterior do Atelier B; os registros de prova mais recentes são os do `bdp(3).zip`.
- Obrigações pendentes (registros do `bdp(3).zip`): 10 de `painel_pedidos.mch` (283/293 provadas) e 49 de `painel_pedidos_i.imp` (621/670 provadas), totalizando 59 pendências. Os demais componentes estão com todas as POs demonstradas. As forças 0 a 3 já foram tentadas.
- Próximas etapas: concluir as provas do painel, implementar `elevador_i.imp` e gerar o código C.
- A justiça temporal e a minimização global do HLR-010 ainda não estão integralmente demonstradas.
