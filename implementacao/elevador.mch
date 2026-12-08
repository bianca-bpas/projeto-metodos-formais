MACHINE elevador

/* Vistas matematicas; nenhum conjunto duplicado no estado. */
DEFINITIONS
    PEDIDOS_INTERNOS == (estado_interno~[1..5]);
    PEDIDOS_SUBIDA == (estado_subida~[1..4]);
    PEDIDOS_DESCIDA == (estado_descida~[1..4]);
    SEGURANDO_SUBIDA_2 == (estado_subida~[{4}]);
    SEGURANDO_DESCIDA_2 == (estado_descida~[{4}]);
    C_INT == (estado_interno~[1..5]);
    C_SUB == (estado_subida~[1..4]);
    C_DES == (estado_descida~[1..4]);
    C_PEDIDOS == (C_INT \/ C_SUB \/ C_DES);
    C_COMPATIVEL == (estado_interno(andar) /= 0 or
        (estado_subida(andar) /= 0 & sentido_atendimento /= descendo) or
        (estado_descida(andar) /= 0 & sentido_atendimento /= subindo));
    C_ACIMA == (C_PEDIDOS /\ ((andar+1)..andar_maximo));
    C_ABAIXO == (C_PEDIDOS /\ (0..(andar-1)));
    C_INVERTER == ((sentido_atendimento = subindo & C_ACIMA = {}) or
        (sentido_atendimento = descendo & C_ABAIXO = {}));
    C_ESCOLHER_SUBIDA == (sentido_atendimento = subindo or
        (sentido_atendimento = parado & andar < andar_maximo &
         (andar = 0 or C_ABAIXO = {} or
          (C_ACIMA /= {} &
           min(C_ACIMA \/ {andar_maximo}) - andar <=
           andar - max(C_ABAIXO \/ {0})))));
    C_ESCOLHER_MOVIMENTO == (direcao = parado & porta = fechada &
        C_PEDIDOS /= {} & not(C_COMPATIVEL) &
        limite_peso_atingido = FALSE & not(C_INVERTER));
    C_ACAO(ac) ==
        ((ac = 1 & direcao = subindo) or
                 (ac = 2 & direcao = descendo) or
                 (ac = 3 & direcao = parado & porta = aberta & C_COMPATIVEL) or
                 (ac = 4 & direcao = parado & porta = aberta &
                    not(C_COMPATIVEL) & porta_retida = FALSE) or
                 (ac = 5 & direcao = parado & porta = fechada & C_PEDIDOS = {}) or
                 (ac = 6 & direcao = parado & porta = fechada & C_COMPATIVEL) or
                 (ac = 7 & direcao = parado & porta = fechada &
                    C_PEDIDOS /= {} & not(C_COMPATIVEL) &
                    limite_peso_atingido = FALSE & C_INVERTER) or
                 (ac = 8 & C_ESCOLHER_MOVIMENTO & C_ESCOLHER_SUBIDA) or
                 (ac = 9 & C_ESCOLHER_MOVIMENTO & not(C_ESCOLHER_SUBIDA)) or
                 (ac = 0 & direcao = parado &
                    ((porta = aberta & not(C_COMPATIVEL) & porta_retida = TRUE) or
                     (porta = fechada & C_PEDIDOS /= {} & not(C_COMPATIVEL) &
                      limite_peso_atingido = TRUE))));
    C_GUARD(ac) ==
        ((ac = 1 => direcao = subindo & porta = fechada & limite_peso_atingido = FALSE & andar < andar_maximo) &
         (ac = 2 => direcao = descendo & porta = fechada & limite_peso_atingido = FALSE & andar > 0) &
         (ac = 3 => direcao = parado & porta = aberta) &
         (ac = 4 => direcao = parado & porta = aberta & porta_retida = FALSE) &
         (ac : {5,6} => direcao = parado & porta = fechada) &
         (ac = 7 => direcao = parado & porta = fechada & sentido_atendimento : {subindo,descendo}) &
         (ac = 8 => direcao = parado & porta = fechada & limite_peso_atingido = FALSE &
                       andar < andar_maximo & sentido_atendimento : {parado,subindo}) &
         (ac = 9 => direcao = parado & porta = fechada & limite_peso_atingido = FALSE &
                       andar > 0 & sentido_atendimento : {parado,descendo}));
    C_PARAM(ac,pc,pa,ps,pd) ==
        (pc : BOOL & pa : BOOL & ps : BOOL & pd : BOOL &
         (ac = 1 => pc = bool((andar+1) : (C_INT \/ C_SUB)) &
                    pa = bool(C_PEDIDOS /\ ((andar+2)..andar_maximo) /= {})) &
         (ac = 2 => pc = bool((andar-1) : (C_INT \/ C_DES)) &
                    pa = bool(C_PEDIDOS /\ (0..(andar-2)) /= {})) &
         (ac /: {1,2} => pc = FALSE & pa = FALSE) &
         ps = bool(andar : C_SUB) & pd = bool(andar : C_DES) &
         (andar = andar_maximo => ps = FALSE) & (andar = 0 => pd = FALSE) &
         (ac = 1 & andar = andar_maximo-1 => pa = FALSE) &
         (ac = 2 & andar = 1 => pa = FALSE))

INCLUDES
    configuracao,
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

CONCRETE_VARIABLES piscando_abrir, piscando_fechar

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
            abrir_porta(bool(andar < andar_maximo & (andar) : PEDIDOS_SUBIDA),
                           bool(andar > 0 & (andar) : PEDIDOS_DESCIDA)) ||
            IF (andar) : PEDIDOS_INTERNOS or
               ((andar) : PEDIDOS_SUBIDA & sentido_atendimento /= descendo) or
               ((andar) : PEDIDOS_DESCIDA & sentido_atendimento /= subindo)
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
            ANY acao, pc, pa, ps, pd WHERE
                acao : 0..9 & C_ACAO(acao) & C_GUARD(acao) & C_PARAM(acao,pc,pa,ps,pd)
            THEN
                executar_acao_cabine(acao,pc,pa,ps,pd) ||
                IF acao : {1,2} & manutencao_pendente = TRUE THEN
                    cancelar_todos
                ELSIF acao : {3,6} THEN
                    atender_pedidos_andar(andar,sentido_atendimento)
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