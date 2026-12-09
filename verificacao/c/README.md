# Validação da implementação C — 2026-12-08

Executar na raiz:

```sh
cc -std=c11 -Wall -Wextra -Werror -Wno-unused-parameter -fsanitize=undefined,address -g -Iimplementacao/c verificacao/c/testar.c implementacao/c/*_i.c -o /tmp/elevador-teste
ASAN_OPTIONS=detect_leaks=0 /tmp/elevador-teste
```

Resultado: todos os testes passaram, sem diagnóstico de AddressSanitizer ou UndefinedBehaviorSanitizer. LeakSanitizer foi desabilitado porque não funciona sob ptrace neste ambiente. O C gerado possui parâmetro não utilizado (`sem_pedidos`), impedindo compilação com `-Werror` sem a exceção indicada.

Foram enumerados os 8.192 subconjuntos dos 13 botões válidos, a partir de cada um dos cinco pavimentos (40.960 casos). Sem novas chamadas, todos os pedidos foram atendidos em até 100 passos, preservando limites de pavimento, porta fechada em movimento e LEDs apagados ao final. Há ainda cenários dirigidos de HLR-001 a HLR-009: visores, retenção, cancelamento aos três ticks, recusa do último interno e piscadas, parada após cancelamento, manutenção e limite de peso.

HLR-010 mantém a política de varredura: em repouso escolhe o pedido mais próximo, desempata para cima e preserva o sentido enquanto há pedidos adiante. **Não é uma garantia de menor caminho global.** O C reproduziu sete deslocamentos para pedidos 0, 2 e 4 a partir de 1; a alternativa 1 → 0 → 2 → 4 custa cinco. O atendimento dos conjuntos fixos é evidência limitada, não prova de justiça temporal com novas chamadas e intervenções arbitrárias.

O mapeamento usa arrays para pedidos e piscadas, histórico concreto limitado a cinco entradas, consultas escalares e passos discretos. As pré-condições B continuam sendo responsabilidade de quem chama o C: pavimentos válidos, atualização de peso com cabine parada, `passo` fora de manutenção e limites aritméticos. A API gerada não rejeita automaticamente entradas inválidas; HLR-002 descreve botões permitidos pelo contrato, não validação defensiva de índices. Cada tick deve representar um segundo na integração. Estes testes não certificam hardware, equivalência completa B/C nem todas as interações temporais.
