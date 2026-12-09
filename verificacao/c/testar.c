#include "elevador.h"
#include <assert.h>
#include <stdio.h>
static int ativos(void) {
 int n=0; for(int f=0;f<5;f++) n += !!painel_pedidos__estado_interno[f]+!!painel_pedidos__estado_subida[f]+!!painel_pedidos__estado_descida[f]; return n;
}
static void seguro(void) {
 assert(cabine_movimento__andar>=0 && cabine_movimento__andar<=4);
 assert(cabine_movimento__direcao==configuracao__parado || (cabine_movimento__porta==configuracao__fechada && !cabine_movimento__limite_peso_atingido));
}
static void drenar(void) {
 for(int t=0;t<100;t++) { seguro(); if(!ativos() && cabine_movimento__sentido_atendimento==configuracao__parado) return; elevador__passo(); }
 assert(!"Pedidos sem atendimento em 100 passos");
}
static void interno(int f) { elevador__pressionar_interno(f); elevador__liberar_interno(f); }
static void posicionar(int f) { elevador__INITIALISATION(); if(f) { interno(f); drenar(); } }
static void ticks(int n) { while(n--) elevador__passar_tempo(); }
int main(void) {
 /* Todos os subconjuntos dos 13 botoes validos, a partir dos 5 andares. */
 for(int f=0;f<5;f++) for(int mask=0;mask<8192;mask++) {
  posicionar(f);
  for(int i=0;i<5;i++) if(mask&(1<<i)) interno(i);
  for(int i=0;i<4;i++) if(mask&(1<<(5+i))) { elevador__pressionar_externo_subida(i); elevador__liberar_subida(i); }
  for(int i=1;i<5;i++) if(mask&(1<<(8+i))) { elevador__pressionar_externo_descida(i); elevador__liberar_descida(i); }
  drenar();
  for(int i=0;i<5;i++) { bool a,b,c; elevador__consultar_leds(i,&a,&b,&c); assert(!a&&!b&&!c); }
 }
 puts("HLR-002/003/004/010: 40960 conjuntos fixos atendidos, LEDs apagados e movimento seguro");
 posicionar(1); int base=cabine_movimento__deslocamento; interno(0); interno(2); interno(4); drenar(); assert(cabine_movimento__deslocamento-base==7);
 puts("HLR-010: contraexemplo confirmado: 7 deslocamentos, alternativa global de 5");
 elevador__INITIALISATION(); elevador__pressionar_interno(4); ticks(3); assert(ativos()==1);
 for(int t=0;t<5;t++) { bool a,b,c; elevador__consultar_leds(4,&a,&b,&c); assert(a==(t%2==0)); ticks(1); }
 elevador__liberar_interno(4); interno(2); elevador__pressionar_interno(4); ticks(3); assert(!painel_pedidos__estado_interno[4]);
 puts("HLR-005: recusa do ultimo interno, piscadas e cancelamento com outro pedido");
 elevador__INITIALISATION(); elevador__pressionar_externo_descida(4); elevador__passo(); ticks(3); assert(!ativos()); elevador__passo(); assert(cabine_movimento__andar==1 && cabine_movimento__direcao==configuracao__parado);
 puts("HLR-006: ultimo externo cancelado em movimento para no proximo andar");
 elevador__INITIALISATION(); elevador__pressionar_abrir(); elevador__segurar_porta(); ticks(120);
 int32_t f; configuracao__DIRECOES d; bool m,n,s,p;
 elevador__consultar_visores(&f,&d,&m,&n,&s,&p); assert(f==0 && d==configuracao__parado && !p);
 ticks(1); elevador__consultar_visores(&f,&d,&m,&n,&s,&p); assert(p); elevador__pressionar_fechar(); assert(cabine_movimento__porta==configuracao__aberta); elevador__liberar_porta(); elevador__pressionar_fechar(); assert(cabine_movimento__segundos_porta_aberta==0);
 puts("HLR-001/003/007: visor, retencao, aviso em 121 segundos e reinicio ao fechar");
 elevador__INITIALISATION(); interno(4); elevador__passo(); elevador__pressionar_abrir(); assert(cabine_movimento__porta==configuracao__fechada); elevador__inserir_chave(); elevador__passo(); assert(cabine_movimento__andar==1 && cabine_movimento__manutencao && !ativos());
 elevador__consultar_visores(&f,&d,&m,&n,&s,&p); assert(m&&n); elevador__pressionar_interno(3); assert(!ativos());
 for(int t=0;t<5;t++) { bool a,b,c; elevador__consultar_leds(3,&a,&b,&c); assert(a==(t==0||t==2)); ticks(1); }
 cabine_movimento__remover_chave_manutencao(); assert(!cabine_movimento__manutencao);
 puts("HLR-008: manutencao no proximo andar, cancelamento, avisos, recusa e piscadas");
 elevador__INITIALISATION(); interno(4); elevador__atualizar_peso(451); elevador__passo(); assert(cabine_movimento__direcao==configuracao__parado); elevador__consultar_visores(&f,&d,&m,&n,&s,&p); assert(s); elevador__atualizar_peso(450); elevador__passo(); assert(cabine_movimento__direcao==configuracao__subindo);
 puts("HLR-009: bloqueio em 451 kg, movimento permitido em 450 kg");
}
