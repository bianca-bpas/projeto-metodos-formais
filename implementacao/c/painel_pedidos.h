#ifndef _painel_pedidos_h
#define _painel_pedidos_h

#include <stdint.h>
#include <stdbool.h>
/* Clause SEES */
#include "configuracao.h"

#ifdef __cplusplus
extern "C" {
#endif /* __cplusplus */


/* Clause SETS */

/* Clause CONCRETE_CONSTANTS */
/* Basic constants */
/* Array and record constants */

/* Clause CONCRETE_VARIABLES */

extern int32_t painel_pedidos__estado_interno[configuracao__andar_maximo+1];
extern int32_t painel_pedidos__estado_subida[configuracao__andar_maximo+1];
extern int32_t painel_pedidos__estado_descida[configuracao__andar_maximo+1];
extern int32_t painel_pedidos__piscando_interno[configuracao__andar_maximo+1];
extern int32_t painel_pedidos__piscando_subida[configuracao__andar_maximo+1];
extern int32_t painel_pedidos__piscando_descida[configuracao__andar_maximo+1];
extern void painel_pedidos__INITIALISATION(void);

/* Clause OPERATIONS */

extern void painel_pedidos__registrar_interno(int32_t alvo);
extern void painel_pedidos__registrar_externo_subida(int32_t alvo);
extern void painel_pedidos__registrar_externo_descida(int32_t alvo);
extern void painel_pedidos__liberar_interno(int32_t alvo);
extern void painel_pedidos__liberar_subida(int32_t alvo);
extern void painel_pedidos__liberar_descida(int32_t alvo);
extern void painel_pedidos__avancar_tempo_botoes(void);
extern void painel_pedidos__avancar_piscadas_manutencao(void);
extern void painel_pedidos__cancelar_todos(void);
extern void painel_pedidos__atender_pedidos_andar(int32_t alvo, configuracao__DIRECOES sentido);
extern void painel_pedidos__piscar_interno(int32_t alvo);
extern void painel_pedidos__piscar_subida(int32_t alvo);
extern void painel_pedidos__piscar_descida(int32_t alvo);
extern void painel_pedidos__consultar_leds(int32_t alvo, bool *leds_internos, bool *leds_subida, bool *leds_descida);
extern void painel_pedidos__consultar_piscadas(int32_t alvo, bool *internos_fase1, bool *internos_fase2, bool *subida_fase1, bool *subida_fase2, bool *descida_fase1, bool *descida_fase2);
extern void painel_pedidos__consultar_botoes_pressionados(int32_t alvo, bool *botoes_internos, bool *botoes_subida, bool *botoes_descida);
extern void painel_pedidos__consultar_botoes_com_tempo(int32_t tt, int32_t alvo, bool *internos_com_tempo, bool *subida_com_tempo, bool *descida_com_tempo);
extern void painel_pedidos__consultar_historico_paradas(int32_t posicao, int32_t *historico, int32_t *quantidade);
extern void painel_pedidos__consultar_extremos_historico(int32_t *primeira, int32_t *ultima);
extern void painel_pedidos__sugerir_pedido_qualquer(int32_t *alvo);
extern void painel_pedidos__consultar_pedidos(int32_t alvo, bool *interno_ativo, bool *subida_ativa, bool *descida_ativa, bool *interno_vence, bool *subida_vence, bool *descida_vence);

#ifdef __cplusplus
}
#endif /* __cplusplus */


#endif /* _painel_pedidos_h */
