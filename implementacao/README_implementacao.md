# Implementação — Etapa 1

## `configuracao.mch` e `configuracao_i.imp`

- Separação de `CONSTANTS` em `CONCRETE_CONSTANTS` (`peso_maximo`, `andar_maximo`) e `ABSTRACT_CONSTANTS` (`painel_externo`). A relação dos botões permanece abstrata, pois não precisa ser armazenada no código C.
- Tipagem das constantes concretas com `NAT`.
- Definição de `peso_maximo = 450` e `andar_maximo = 4` na cláusula `VALUES` da implementação (cinco pavimentos).

## `cabine_movimento.mch`

- Troca de `NATURAL` por `NAT` em `peso`, `deslocamento` e `novo_peso`, e de `INTEGER` por `INT` em `delta`, para trabalhar com inteiros limitados.
- Saturação de `deslocamento` em `MAXINT`, evitando overflow sem impedir a movimentação. Ao atingir o limite, o contador deixa de aumentar.
- Alteração das interfaces das operações para utilizar parâmetros e retornos escalares, compatíveis com B0:

| Operação | Antes | Depois |
|---|---|---|
| `subir`, `descer` | `p_int, p_sub, p_des` (conjuntos) | `pedido_proximo, pedido_adiante` (`BOOL`): pedido compatível no próximo andar e existência de pedidos além dele |
| `abrir_porta`, `manter_porta` | `p_int, p_sub, p_des` (conjuntos) | `pedido_subida, pedido_descida` (`BOOL`): pedidos externos no andar atual |
| `entrar_em_reposo` | `p_int, p_sub, p_des` (conjuntos) | `sem_pedidos` (`BOOL`): ausência de pedidos ativos |
| `consultar_visitas` | Sem entrada; retorna `visitados, nunca_visitados, marcas` (conjuntos) | `consultar_visita(alvo)`; retorna `visitado` (`BOOL`) e `marca` (`NAT`) |
| `consultar_controle` | Não existia | Sem entrada; retorna `sentido_atual` (`DIRECOES`) e `retida` (`BOOL`) |

- Inclusão de pré-condições para garantir a consistência dos parâmetros booleanos nos pavimentos extremos.
- Alteração de `ultima_visita` de função parcial (`+-> NATURAL`) para função total (`--> INT`), com `-1` indicando pavimento não visitado. Inicialização de todas as posições com `-1` e atualização direta em `abrir_porta`.
- Ajuste do invariante para restringir as marcas ao intervalo `-1..deslocamento`.

## `cabine_movimento_i.imp`

- Uso de `REFINES cabine_movimento` e `CONCRETE_VARIABLES`.
- Conversão das substituições paralelas (`||`) em sequenciais (`;`), ajustando as expressões que dependem de valores anteriores.
- Implementação das operações com atribuições e condicionais determinísticas compatíveis com B0, respeitando as pré-condições da `.mch`.
- Inicialmente, `ultima_visita` foi representada por dois arrays (`visitado_c` e `marca_c`), ligados à função parcial abstrata por invariantes que relacionavam o domínio e as marcas de visita.
- Na versão final desta etapa, os dois arrays foram substituídos por `ultima_visita` com o mesmo nome e tipo na `.mch` e na `.imp`. A ligação por igualdade implícita elimina os invariantes de ligação explícitos anteriores, que dificultavam a prova automática.

## `elevador.mch`

- Adaptação das chamadas de `subir`, `descer`, `abrir_porta`, `manter_porta` e `entrar_em_reposo` às novas assinaturas, calculando os booleanos a partir dos conjuntos de pedidos.
- Inclusão de verificações explícitas dos limites dos pavimentos para satisfazer as novas pré-condições.
- Atualização de `consultar_visitas` para `consultar_visita` no `PROMOTES`.

## Situação

- Implementações criadas: `configuracao_i.imp` e `cabine_movimento_i.imp`.
