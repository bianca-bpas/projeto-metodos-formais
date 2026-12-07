MACHINE elevador

/* Conjuntos derivados dos arrays do painel; nao sao dados adicionais. */
DEFINITIONS
    PEDIDOS_INTERNOS == (estado_interno~[1..5]);
    PEDIDOS_SUBIDA == (estado_subida~[1..4]);
    SEGURANDO_SUBIDA_2 == (estado_subida~[{4}]);
    PEDIDOS_DESCIDA == (estado_descida~[1..4]);
    SEGURANDO_DESCIDA_2 == (estado_descida~[{4}])

SEES configuracao

INCLUDES
    painel_pedidos,
    cabine_movimento

PROMOTES
    segurar_porta, liberar_porta,
    liberar_interno, liberar_subida, liberar_descida,
    atualizar_peso, ajustar_peso, consultar_peso, consultar_folga,
    consultar_estado, consultar_deslocamento, consultar_visita, consultar_porta,
    consultar_manutencao, consultar_parada_pendente, consultar_leds, consultar_piscadas,
    consultar_botoes_pressionados, consultar_botoes_com_tempo,
    consultar_historico_paradas, consultar_extremos_historico,
    sugerir_pedido_qualquer, remover_chave_manutencao

VARIABLES piscando_abrir, piscando_fechar

INVARIANT
    piscando_abrir : 0..4 &
    piscando_fechar : 0..4 &
    (manutencao = TRUE =>
        estado_interno = (0..andar_maximo) * {0} &
        estado_subida = (0..andar_maximo) * {0} &
        estado_descida = (0..andar_maximo) * {0})

INITIALISATION
    piscando_abrir := 0 ||
    piscando_fechar := 0

OPERATIONS

    /* AVANÇO GLOBAL DE TEMPO (HLR-005 / HLR-007) */
    passar_tempo =
        BEGIN
            /* Durante a manutencao, os pedidos estao vazios pelo
               invariante do controlador. O tempo de porta continua contando. */
            IF manutencao = TRUE THEN
                avancar_piscadas_manutencao ||
                avancar_tempo_porta(FALSE)
            ELSE
                avancar_tempo_botoes ||
                IF direcao /= parado &
                   PEDIDOS_INTERNOS = {} &
                   PEDIDOS_SUBIDA = SEGURANDO_SUBIDA_2 &
                   PEDIDOS_DESCIDA = SEGURANDO_DESCIDA_2 &
                   PEDIDOS_SUBIDA \/ PEDIDOS_DESCIDA /= {}
                THEN
                    avancar_tempo_porta(TRUE)
                ELSE
                    avancar_tempo_porta(FALSE)
                END
            END ||
            /* Maximo com zero equivale aos IFs anteriores, sem
               quatro casos redundantes para o provador. */
            piscando_abrir := max({0, piscando_abrir - 1}) ||
            piscando_fechar := max({0, piscando_fechar - 1})
        END;

    /* GERENCIAMENTO DE CHAVE DE MANUTENÇÃO (HLR-008) */
    inserir_chave =
        PRE chave_manutencao = FALSE THEN
            inserir_chave_manutencao ||
            IF direcao = parado THEN
                cancelar_todos
            END
        END;

    /* INTERACAO COM OS PAINEIS (HLR-003 / HLR-004 / HLR-008) */
    pressionar_interno(alvo) =
        PRE alvo : 0..andar_maximo THEN
            SELECT manutencao = TRUE THEN
                piscar_interno(alvo)
            WHEN manutencao = FALSE THEN
                registrar_interno(alvo)
            END
        END;

    pressionar_externo_subida(alvo) =
        PRE alvo : 0..(andar_maximo - 1) & alvo |-> subindo : painel_externo THEN
            SELECT manutencao = TRUE THEN
                piscar_subida(alvo)
            WHEN manutencao = FALSE THEN
                registrar_externo_subida(alvo)
            END
        END;

    pressionar_externo_descida(alvo) =
        PRE alvo : 1..andar_maximo & alvo |-> descendo : painel_externo THEN
            SELECT manutencao = TRUE THEN
                piscar_descida(alvo)
            WHEN manutencao = FALSE THEN
                registrar_externo_descida(alvo)
            END
        END;

    pressionar_abrir =
        SELECT manutencao = TRUE THEN
            piscando_abrir := 4
        WHEN manutencao = FALSE & direcao = parado & porta = fechada THEN
            abrir_porta(bool(andar < andar_maximo & estado_subida(andar) /= 0),
                           bool(andar > 0 & estado_descida(andar) /= 0)) ||
            IF estado_interno(andar) /= 0 or
               (estado_subida(andar) /= 0 & sentido_atendimento /= descendo) or
               (estado_descida(andar) /= 0 & sentido_atendimento /= subindo)
            THEN
                atender_pedidos_andar(andar, sentido_atendimento)
            END
        ELSE
            skip
        END;

    pressionar_fechar =
        SELECT manutencao = TRUE THEN
            piscando_fechar := 4
        WHEN manutencao = FALSE & direcao = parado & porta = aberta & porta_retida = FALSE THEN
            fechar_porta
        ELSE
            skip
        END;

    /* LOOP DE EXECUCAO EXISTENTE: politica HLR-010 preservada. */
    passo =
        PRE
            manutencao = FALSE &
            (#pp.(pp : PEDIDOS_INTERNOS \/ PEDIDOS_SUBIDA \/ PEDIDOS_DESCIDA) or direcao /= parado or
             porta = aberta or sentido_atendimento /= parado)
        THEN
            IF direcao = subindo THEN
                subir(
                    bool(estado_interno(andar + 1) /= 0 or estado_subida(andar + 1) /= 0),
                    bool(andar < andar_maximo - 1 &
                         ((PEDIDOS_INTERNOS \/ PEDIDOS_SUBIDA \/ PEDIDOS_DESCIDA) /\
                          ((andar + 2)..andar_maximo)) /= {})
                ) ||
                IF manutencao_pendente = TRUE THEN
                    cancelar_todos
                END
            ELSIF direcao = descendo THEN
                descer(
                    bool(estado_interno(andar - 1) /= 0 or estado_descida(andar - 1) /= 0),
                    bool(andar > 1 &
                         ((PEDIDOS_INTERNOS \/ PEDIDOS_SUBIDA \/ PEDIDOS_DESCIDA) /\
                          (0..(andar - 2))) /= {})
                ) ||
                IF manutencao_pendente = TRUE THEN
                    cancelar_todos
                END
            ELSIF porta = aberta &
                  (estado_interno(andar) /= 0 or
                   (estado_subida(andar) /= 0 & sentido_atendimento /= descendo) or
                   (estado_descida(andar) /= 0 & sentido_atendimento /= subindo)) THEN
                manter_porta(bool(andar < andar_maximo & estado_subida(andar) /= 0),
                           bool(andar > 0 & estado_descida(andar) /= 0)) ||
                atender_pedidos_andar(andar, sentido_atendimento)
            ELSIF porta = aberta THEN
                IF porta_retida = FALSE THEN fechar_porta END
            ELSIF PEDIDOS_INTERNOS \/ PEDIDOS_SUBIDA \/ PEDIDOS_DESCIDA = {} THEN
                entrar_em_reposo(TRUE)
            ELSIF estado_interno(andar) /= 0 or
                  (estado_subida(andar) /= 0 & sentido_atendimento /= descendo) or
                  (estado_descida(andar) /= 0 & sentido_atendimento /= subindo) THEN
                abrir_porta(bool(andar < andar_maximo & estado_subida(andar) /= 0),
                           bool(andar > 0 & estado_descida(andar) /= 0)) ||
                atender_pedidos_andar(andar, sentido_atendimento)
            ELSIF limite_peso_atingido = TRUE THEN
                /* Sobrecarga impede apenas movimento, nao abertura/fechamento. */
                skip
            ELSIF (sentido_atendimento = subindo &
                   ((PEDIDOS_INTERNOS \/ PEDIDOS_SUBIDA \/ PEDIDOS_DESCIDA) /\ ((andar+1)..andar_maximo)) = {}) or
                  (sentido_atendimento = descendo &
                   ((PEDIDOS_INTERNOS \/ PEDIDOS_SUBIDA \/ PEDIDOS_DESCIDA) /\ (0..(andar-1))) = {}) THEN
                inverter_sentido
            ELSIF sentido_atendimento = subindo THEN
                iniciar_subida
            ELSIF sentido_atendimento = descendo THEN
                iniciar_descida
            ELSIF andar = andar_maximo THEN
                iniciar_descida
            ELSIF andar = 0 THEN
                iniciar_subida
            ELSIF ((PEDIDOS_INTERNOS \/ PEDIDOS_SUBIDA \/ PEDIDOS_DESCIDA) /\ (0..(andar-1))) = {} THEN
                iniciar_subida
            ELSIF ((PEDIDOS_INTERNOS \/ PEDIDOS_SUBIDA \/ PEDIDOS_DESCIDA) /\ ((andar+1)..andar_maximo)) = {} THEN
                iniciar_descida
            ELSE
                IF min(((PEDIDOS_INTERNOS \/ PEDIDOS_SUBIDA \/ PEDIDOS_DESCIDA) /\ ((andar+1)..andar_maximo)) \/ {andar_maximo}) - andar <=
                   andar - max(((PEDIDOS_INTERNOS \/ PEDIDOS_SUBIDA \/ PEDIDOS_DESCIDA) /\ (0..(andar-1))) \/ {0}) THEN
                    iniciar_subida
                ELSE
                    iniciar_descida
                END
            END
        END;

    /* HLR-005/006: a contagem de 3 segundos e o cancelamento sao
       atomicos em passar_tempo. Quando o ultimo pedido externo expira,
       avancar_tempo_porta(TRUE) arma parada_pendente na cabine. */

    led_abrir, led_fechar <-- consultar_leds_porta =
        BEGIN
            led_abrir := bool(piscando_abrir = 4 or piscando_abrir = 2) ||
            led_fechar := bool(piscando_fechar = 4 or piscando_fechar = 2)
        END;

    /* ESTADO DOS VISORES E DOS BOTOES INSTANTANEOS */
    pavimento_exibido, direcao_exibida,
    aviso_manutencao_interno, aviso_manutencao_externo,
    aviso_sobrecarga_interno, aviso_porta_externo <-- consultar_visores =
        BEGIN
            pavimento_exibido := andar ||
            direcao_exibida := direcao ||
            aviso_manutencao_interno := manutencao ||
            aviso_manutencao_externo := manutencao ||
            aviso_sobrecarga_interno := limite_peso_atingido ||
            aviso_porta_externo := bool(segundos_porta_aberta > 120)
        END;

    pisca_abrir, pisca_fechar <-- consultar_piscadas_porta =
        BEGIN
            pisca_abrir := piscando_abrir ||
            pisca_fechar := piscando_fechar
        END
END
