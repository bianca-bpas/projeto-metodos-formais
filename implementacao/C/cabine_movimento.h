#ifndef _cabine_movimento_h
#define _cabine_movimento_h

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

extern void cabine_movimento__INITIALISATION(void);

/* Clause OPERATIONS */

extern void cabine_movimento__inserir_chave_manutencao(void);
extern void cabine_movimento__remover_chave_manutencao(void);
extern void cabine_movimento__atualizar_peso(int32_t novo_peso);
extern void cabine_movimento__ajustar_peso(int32_t delta);
extern void cabine_movimento__avancar_tempo_porta(bool parar);
extern void cabine_movimento__segurar_porta(void);
extern void cabine_movimento__liberar_porta(void);
extern void cabine_movimento__iniciar_subida(void);
extern void cabine_movimento__iniciar_descida(void);
extern void cabine_movimento__subir(bool pedido_proximo, bool pedido_adiante);
extern void cabine_movimento__descer(bool pedido_proximo, bool pedido_adiante);
extern void cabine_movimento__inverter_sentido(void);
extern void cabine_movimento__abrir_porta(bool pedido_subida, bool pedido_descida);
extern void cabine_movimento__fechar_porta(void);
extern void cabine_movimento__manter_porta(bool pedido_subida, bool pedido_descida);
extern void cabine_movimento__entrar_em_reposo(bool sem_pedidos);
extern void cabine_movimento__consultar_parada_pendente(bool *pendente);
extern void cabine_movimento__consultar_estado(int32_t *pavimento_exibido, configuracao__DIRECOES *direcao_exibida);
extern void cabine_movimento__consultar_deslocamento(int32_t *total_deslocamento);
extern void cabine_movimento__consultar_peso(int32_t *peso_atual, bool *alerta_ativo);
extern void cabine_movimento__consultar_folga(int32_t *folga);
extern void cabine_movimento__consultar_porta(configuracao__PORTAS *estado_porta, int32_t *tempo_aberta);
extern void cabine_movimento__consultar_manutencao(bool *chave_inserida, bool *manutencao_ativa, bool *manutencao_aguardando);
extern void cabine_movimento__consultar_visita(int32_t alvo, bool *visitado, int32_t *marca);
extern void cabine_movimento__consultar_controle(configuracao__DIRECOES *sentido_atual, bool *retida);

#ifdef __cplusplus
}
#endif /* __cplusplus */


#endif /* _cabine_movimento_h */