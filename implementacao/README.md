# Implementação — Especificação, refinamento e B0

## `configuracao.mch` e `configuracao_i.imp`

- Separação de `CONSTANTS` em `CONCRETE_CONSTANTS` (`peso_maximo`, `andar_maximo`) e `ABSTRACT_CONSTANTS` (`painel_externo`). A relação dos botões permanece abstrata, pois não precisa ser armazenada no código C.
- Tipagem das constantes concretas com `NAT`.
- Definição de `peso_maximo = 450` e `andar_maximo = 4` na cláusula `VALUES` (cinco pavimentos).
- A especificação fixa `andar_maximo = 4`, em concordância com `VALUES` e o VisB. A relação `painel_externo` recupera a tipagem original `(0..andar_maximo) <-> DIRECOES`. A inexistência de botões externos na direção `parado` decorre da própria definição de `painel_externo`.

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
- A consulta escalar verifica diretamente se `ultima_visita(alvo) /= -1`; a atualização usa a sobrescrita `<+`, como na primeira entrega. A implementação mantém o array total e a sentinela.

## `cabine_movimento_i.imp`

- Uso de `REFINES cabine_movimento` e `CONCRETE_VARIABLES`.
- Conversão das substituições paralelas (`||`) em sequenciais (`;`), ajustando as expressões que dependem de valores anteriores.
- Implementação determinística das operações, respeitando as pré-condições da `.mch`.
- Inicialmente, `ultima_visita` foi representada por dois arrays (`visitado_c` e `marca_c`), com invariantes de ligação relacionando o domínio e as marcas de visita à função parcial abstrata.
- Os dois arrays foram substituídos por `ultima_visita` com o mesmo nome e tipo na `.mch` e na `.imp`. A igualdade implícita elimina os invariantes de ligação explícitos anteriores, que dificultavam a prova automática.
- Em `consultar_visita`, o valor de `ultima_visita(alvo)` passou a ser armazenado na variável local `valor_atual` antes da comparação. Isso corrige a restrição de termos simples do B0, sem alterar a interface ou o comportamento da operação.

## `painel_pedidos.mch` e `painel_pedidos_i.imp`

O painel utiliza refinamento direto, `painel_pedidos.mch` → `painel_pedidos_i.imp`, sem refinamento intermediário nem máquinas adicionais.

- As seis funções totais dos botões e piscadas têm os mesmos nomes, tipos e interpretação na máquina e na implementação. Os estados de pedido são 0 (inativo), 1 (ativo e solto), 2/3/4 (pressionado há 0/1/2 segundos) e 5 (cancelamento interno recusado). Os estados de piscada são 4/3/2/1 (duas alternâncias) e 0 (sem piscada).
- Os 25 conjuntos originais foram compactados nas seis funções totais. O controlador recupera apenas os conjuntos de pedidos e de retenções que utiliza, sem armazenamento separado nem 25 invariantes de ligação. Preservam-se a política de cancelamento e a prioridade de atendimento.
- A sequência `historico_paradas : seq(0..andar_maximo)` é mantida como estado abstrato, com capacidade cinco. Na implementação, `historico_c : (0..4) --> (0..andar_maximo)` e `quantidade_paradas : 0..5` representam a sequência, com os predicados de ligação `quantidade_paradas = size(historico_paradas)`, `dom(historico_paradas) = 1..quantidade_paradas` e `historico_paradas = %pp.(pp : 1..quantidade_paradas | historico_c(pp-1))`.
- A atualização abstrata do histórico usa inserção na cauda, `tail` e concatenação. As consultas usam `dom`, `first` e `last`. A implementação emprega atribuições escalares e preserva a interface pública de consulta 1..5.
- A implementação atual usa contratos locais alinhados aos predicados quantificados da especificação. As atualizações temporais dos seis arrays usam valores escalares previamente calculados e atribuições integrais. A busca de pedidos mantém um laço `WHILE`, com invariante e variante.
- `registrar_interno` atualiza diretamente o elemento correspondente da função. A compreensão de conjuntos descreve os candidatos de `sugerir_pedido_qualquer`, que usa `ANY` como na primeira entrega. Os contratos abstratos de avanço temporal mantêm `ANY` e quantificação universal; seus predicados repetidos são organizados em `DEFINITIONS`, com a mesma expansão lógica.
- As consultas de LEDs, retenção e tempo usam diretamente os estados escalares e as condições dos pavimentos extremos, alinhadas às implementações. Não armazenam conjuntos auxiliares.
- Mantidas as 21 assinaturas públicas. O histórico permanece no painel, com uma operação local para registrar a parada.

## `elevador.mch`, `animacao.mch` e VisB

- As vistas dos pedidos são expressões de imagem relacional das funções totais do painel. O controlador preserva a expressão de escolha de direção com `min`, `max` e operações de conjuntos da primeira entrega.
- O adaptador mantém `CASE`, `NATURAL` e `INTEGER`. Continua fora da cadeia de geração de C.
- `gerar.py` foi ajustado para a representação compacta e aceita somente N=4, coerente com a configuração fixa. O JSON apresenta diretamente a sequência abstrata do histórico. O SVG e JSON foram regenerados; o script de gestos foi preservado.

## Recursos da etapa de implementação

- `IMPLEMENTATION`, `REFINES`, `CONCRETE_VARIABLES` e `VALUES` para distinguir especificação e implementação concreta.
- Invariante de ligação da sequência abstrata ao array do histórico, com expressão lambda e quantidade de elementos.
- `LOCAL_OPERATIONS`, contratos abstratos, variáveis locais (`VAR`) e substituições sequenciais para decompor os algoritmos.
- `WHILE`, `INVARIANT` e `VARIANT` na busca concreta dos pedidos.

## Estado das demonstrações

Resultados da versão atual, conforme os relatórios de prova do Atelier B:

| Componente | POs | Demonstradas | Pendentes |
|---|---:|---:|---:|
| `configuracao` | 0 | 0 | 0 |
| `configuracao_i` | 3 | 3 | 0 |
| `cabine_movimento` | 132 | 132 | 0 |
| `cabine_movimento_i` | 53 | 53 | 0 |
| `elevador` | 381 | 381 | 0 |
| `painel_pedidos` | 408 | 408 | 0 |
| `painel_pedidos_i` | 1038 | 986 | 52 |
| **Total** | **2015** | **1963** | **52** |

Foram demonstradas **97,42%** das obrigações de prova contabilizadas. As 52 pendências estão exclusivamente em `painel_pedidos_i.imp`. A máquina `animacao` não está incluída na contagem, pois não há relatório de prova atualizado para ela nesta coleta.

As implementações de configuração, cabine e painel estão disponíveis. A implementação do controlador (`elevador_i.imp`) ainda não foi concluída. A representação concreta visa à compatibilidade com B0 e C, mas a geração de C não é certificada pelos relatórios de prova.
