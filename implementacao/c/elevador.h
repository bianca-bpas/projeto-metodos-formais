#ifndef _elevador_h
#define _elevador_h

#include <stdint.h>
#include <stdbool.h>
/* Clause INCLUDES */
#include "configuracao.h"
#include "painel_pedidos.h"
#include "cabine_movimento.h"

/* Clause IMPORTS */
#include "configuracao.h"
#include "painel_pedidos.h"
#include "cabine_movimento.h"
#define elevador__segurar_porta cabine_movimento__segurar_porta
#define elevador__liberar_porta cabine_movimento__liberar_porta
#define elevador__liberar_interno painel_pedidos__liberar_interno
#define elevador__liberar_subida painel_pedidos__liberar_subida
#define elevador__liberar_descida painel_pedidos__liberar_descida
#define elevador__atualizar_peso cabine_movimento__atualizar_peso
#define elevador__ajustar_peso cabine_movimento__ajustar_peso
#define elevador__consultar_peso cabine_movimento__consultar_peso
#define elevador__consultar_folga cabine_movimento__consultar_folga
#define elevador__consultar_estado cabine_movimento__consultar_estado
#define elevador__consultar_deslocamento cabine_movimento__consultar_deslocamento
#define elevador__consultar_visita cabine_movimento__consultar_visita
#define elevador__consultar_porta cabine_movimento__consultar_porta
#define elevador__consultar_manutencao cabine_movimento__consultar_manutencao
#define elevador__consultar_parada_pendente cabine_movimento__consultar_parada_pendente
#define elevador__consultar_leds painel_pedidos__consultar_leds
#define elevador__consultar_piscadas painel_pedidos__consultar_piscadas
#define elevador__consultar_botoes_pressionados painel_pedidos__consultar_botoes_pressionados
#define elevador__consultar_botoes_com_tempo painel_pedidos__consultar_botoes_com_tempo
#define elevador__consultar_historico_paradas painel_pedidos__consultar_historico_paradas
#define elevador__consultar_extremos_historico painel_pedidos__consultar_extremos_historico
#define elevador__sugerir_pedido_qualquer painel_pedidos__sugerir_pedido_qualquer
#define elevador__remover_chave_manutencao cabine_movimento__remover_chave_manutencao

#ifdef __cplusplus
extern "C" {
#endif /* __cplusplus */


/* Clause SETS */
typedef enum
{
    elevador__subindo,
    elevador__descendo,
    elevador__parado
    
} elevador__DIRECOES;
#define elevador__DIRECOES__max 3
typedef enum
{
    elevador__aberta,
    elevador__fechada
    
} elevador__PORTAS;
#define elevador__PORTAS__max 2

/* Clause CONCRETE_CONSTANTS */
/* Basic constants */
/* Array and record constants */

/* Clause CONCRETE_VARIABLES */

extern int32_t elevador__piscando_abrir;
extern int32_t elevador__piscando_fechar;
extern void elevador__INITIALISATION(void);

/* Clause OPERATIONS */

extern void elevador__passar_tempo(void);
extern void elevador__inserir_chave(void);
extern void elevador__pressionar_interno(int32_t alvo);
extern void elevador__pressionar_externo_subida(int32_t alvo);
extern void elevador__pressionar_externo_descida(int32_t alvo);
extern void elevador__pressionar_abrir(void);
extern void elevador__pressionar_fechar(void);
extern void elevador__passo(void);
extern void elevador__consultar_leds_porta(bool *led_abrir, bool *led_fechar);
extern void elevador__consultar_visores(int32_t *pavimento_exibido, configuracao__DIRECOES *direcao_exibida, bool *aviso_manutencao_interno, bool *aviso_manutencao_externo, bool *aviso_sobrecarga_interno, bool *aviso_porta_externo);
extern void elevador__consultar_piscadas_porta(int32_t *pisca_abrir, int32_t *pisca_fechar);

#ifdef __cplusplus
}
#endif /* __cplusplus */


#endif /* _elevador_h */
