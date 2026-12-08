# Implementação — Especificação, refinamento e B0

## `configuracao.mch` e `configuracao_i.imp`

- Separação de `CONSTANTS` em `CONCRETE_CONSTANTS` (`peso_maximo`, `andar_maximo`) e `ABSTRACT_CONSTANTS` (`painel_externo`). A relação dos botões permanece abstrata, pois não precisa ser armazenada no código C.
- Tipagem das constantes concretas com `NAT`.
- Definição de `peso_maximo = 450` e `andar_maximo = 4` na cláusula `VALUES` (cinco pavimentos).
- A especificação fixa `andar_maximo = 4`, em concordância com `VALUES` e o VisB. A relação `painel_externo` recupera a tipagem original `(0..andar_maximo) <-> DIRECOES`. A asserção derivada `ran(painel_externo) : POW({subindo, descendo})` documenta e verifica a inexistência de botões externos na direção `parado`.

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
- A visão `VISITAS_REGISTRADAS == (ultima_visita |>> {-1})` recupera a função parcial original sem duplicar estado. A asserção de tipagem usa `+-> INT`; a consulta escalar usa `dom` da visão e a atualização recupera a sobrescrita `<+`. A implementação mantém o array total e a sentinela.

## `cabine_movimento_i.imp`

- Uso de `REFINES cabine_movimento` e `CONCRETE_VARIABLES`.
- Conversão das substituições paralelas (`||`) em sequenciais (`;`), ajustando as expressões que dependem de valores anteriores.
- Implementação determinística das operações, respeitando as pré-condições da `.mch`.
- Inicialmente, `ultima_visita` foi representada por dois arrays (`visitado_c` e `marca_c`), com invariantes de ligação relacionando o domínio e as marcas de visita à função parcial abstrata.
- Na versão final da etapa 1, os dois arrays foram substituídos por `ultima_visita` com o mesmo nome e tipo na `.mch` e na `.imp`. A igualdade implícita elimina os invariantes de ligação explícitos anteriores, que dificultavam a prova automática.
- **Alteração na etapa 2:** em `consultar_visita`, o valor de `ultima_visita(alvo)` passou a ser armazenado na variável local `valor_atual` antes da comparação. Isso corrige a restrição de termos simples do B0, sem alterar a interface ou o comportamento da operação.

## `painel_pedidos.mch` e `painel_pedidos_i.imp`

A revisão compacta elimina `painel_pedidos_r.ref`, cujo refinamento intermediário gerou cerca de 5 mil POs segundo o teste no Atelier B. O painel retorna à cadeia direta `painel_pedidos.mch` → `painel_pedidos_i.imp`.

- As seis funções totais dos botões e piscadas têm os mesmos nomes, tipos e interpretação na máquina e na implementação. Os estados de pedido são 0 (inativo), 1 (ativo e solto), 2/3/4 (pressionado há 0/1/2 segundos) e 5 (cancelamento interno recusado). Os estados de piscada são 4/3/2/1 (duas alternâncias) e 0 (sem piscada).
- Os 25 conjuntos originais são representados como vistas matemáticas por inversão e imagem relacional, sem armazenamento separado nem 25 invariantes de ligação. Preservam-se a política de cancelamento e a prioridade de atendimento.
- A sequência `historico_paradas : seq(0..andar_maximo)` é mantida como estado abstrato, com capacidade cinco. Na implementação, `historico_c : (0..4) --> (0..andar_maximo)` e `quantidade_paradas : 0..5` representam a sequência, com os predicados de ligação `quantidade_paradas = size(historico_paradas)` , `dom(historico_paradas) = 1..quantidade_paradas` e `historico_paradas = %pp.(pp : 1..quantidade_paradas | historico_c(pp-1))`.
- A atualização abstrata do histórico usa inserção na cauda, `tail` e concatenação. As consultas usam `dom`, `first` e `last`. A implementação emprega atribuições escalares e preserva a interface pública de consulta 1..5.
- A implementação atual usa contratos locais alinhados aos predicados quantificados da especificação. As atualizações temporais dos seis arrays usam valores escalares previamente calculados e atribuições integrais. A busca de pedidos mantém um laço `WHILE`, com invariante e variante.
- A sobrescrita explícita é usada em `registrar_interno`; a compreensão de conjuntos é usada em `sugerir_pedido_qualquer` para descrever os candidatos ativos. Os contratos abstratos de avanço temporal mantêm `ANY` e quantificação universal; seus predicados repetidos são organizados em `DEFINITIONS`, com a mesma expansão lógica. A escolha de pedido usa `::` sobre a mesma compreensão de conjuntos, mantendo todas as alternativas abstratas.
- As consultas de LEDs recuperam a diferença e união de conjuntos do modelo original. As consultas de retenção usam inversão e imagem relacional; a consulta de tempo aplica restrição/subtração de domínio (`<|`, `<<|`) e restrição de imagem (`|>`) para excluir os botões externos inexistentes.
- Mantidas as 21 assinaturas públicas. O histórico permanece no painel, com uma operação local para registrar a parada.

## `elevador.mch`, `animacao.mch` e VisB

- As vistas dos pedidos são expressões de imagem relacional das funções totais do painel. O controlador preserva a escolha de direção com `LET` e operações de conjuntos.
- O adaptador mantém `CASE`, `NATURAL` e `INTEGER`. Continua fora da cadeia de geração de C.
- `gerar.py` foi ajustado para a representação compacta e aceita somente N=4, coerente com a configuração fixa. O JSON apresenta diretamente a sequência abstrata do histórico. O SVG e JSON foram regenerados; o script de gestos foi preservado.

## Elementos sintáticos exercitados

| Critério | Uso funcional |
|---|---|
| Relações e funções | Funções totais e visão de função parcial, relação dos botões, sobrescrita, inversão, imagem relacional, restrição/subtração de domínio e imagem, domínio e imagem, lambda |
| Sequências | Histórico abstrato, `seq`, `size`, `<-`, `tail`, `^`, `first`, `last` |
| Conjuntos infinitos | `NATURAL` em `animacao`; `INTEGER` em `animacao` |
| Compreensão e conjuntos | Seleção de candidatos, `POW` na asserção do painel externo, união, interseção, diferença, pertinência, continência, produto cartesiano |
| Lógica | Quantificadores universal e existencial, conjunção, disjunção, implicação, equivalência, negação |
| Substituições | `ANY`, `::`, `LET`, `IF`, `SELECT`, `CASE`, atribuição paralela e sequencial, `WHILE`, `INVARIANT`, `VARIANT` |
| Operações | Com e sem retorno; parâmetros escalares; operações locais; promoção (no controlador) |

Não foi introduzido `CHOICE`, pois `ANY` e `::` já descrevem as escolhas reais; não se adicionou comportamento artificial apenas para aumentar a variedade. Não há mais os 25 conjuntos como variáveis independentes nem o refinamento intermediário. Os nomes e expressões matemáticas dos conjuntos são recuperados como vistas usadas nas consultas.

## Estado da revisão de 58 pendências (07/12/2026)

Esta revisão restaura a implementação enviada após o resultado de 74 pendências (`painel_revisao_74/painel_pedidos_i.imp`), que obteve 58 pendências no teste seguinte. Não inclui as alterações posteriores. A única correção adicional em relação ao pacote completo sem máquinas extras é a asserção `VISITAS_REGISTRADAS : (0..andar_maximo) +-> INT`, já testada pelo grupo.

| Componente | POs | Demonstradas | Pendentes |
|---|---:|---:|---:|
| `configuracao` | 1 | 1 | 0 |
| `configuracao_i` | 3 | 3 | 0 |
| `cabine_movimento` | 131 | 131 | 0 |
| `cabine_movimento_i` | 55 | 55 | 0 |
| `elevador` | 381 | 381 | 0 |
| `painel_pedidos` | 370 | 370 | 0 |
| `painel_pedidos_i` | 1046 | 988 | 58 |
| Total (sem animação) | 1987 | 1929 | 58 |

Resultados provenientes dos arquivos de prova fornecidos pelo grupo: `bdp(6).zip` para os demais componentes e `painel_pedidos_i(5).*` para a implementação do painel. Os arquivos estão em `../provas/revisao_58/` como evidência de execuções anteriores, não como uma base de projeto importável. A animação não possui relatório atualizado nessa coleta.

## Instalação e validação

- Importar as cinco máquinas e as três implementações em um projeto limpo do Atelier B. Não adicionar componentes separados do histórico nem o refinamento intermediário.
- Executar Type Check, B0 Check, geração de POs e prova progressiva.
- O painel tem arrays de índices iniciados em zero; a sequência abstrata do histórico é ligada a um array de cinco posições e à quantidade de paradas. `ANY` e quantificadores nos contratos locais descrevem a especificação dessas operações, não os seus corpos executáveis.
- A compatibilidade com C é um objetivo da representação, não um resultado certificado. O B0 Check e o gerador C desta implementação não foram executados neste ambiente; a atribuição integral de arrays precisa ser validada na ferramenta. A geração integral do controlador ainda depende de `elevador_i.imp`, inexistente nesta revisão. `animacao.mch` é um adaptador do VisB, fora da cadeia C.
- Os scripts `python tests/test_equivalencia_painel.py` e `python tests/test_vistas_sintaticas.py` verificam modelos Python e a estrutura de arquivos, não executam nem provam as máquinas B.
- Abrir `animacao.mch` no ProB/VisB para a simulação dos cinco pavimentos (P0 a P4).
- Não versionar o workspace gerado (`bdp/`, `.atelier-work/`, `lang/`, caches). Preservar os documentos e evidências históricas do repositório.
