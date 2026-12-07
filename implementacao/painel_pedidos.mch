MACHINE painel_pedidos

SEES configuracao

CONCRETE_CONSTANTS transicao_pedido , transicao_pisca
PROPERTIES
    transicao_pedido : ( 0 .. 5 ) --> ( 0 .. 5 ) &
    transicao_pedido ( 0 ) = 0 & transicao_pedido ( 1 ) = 1 &
    transicao_pedido ( 2 ) = 3 & transicao_pedido ( 3 ) = 4 &
    transicao_pedido ( 4 ) = 0 & transicao_pedido ( 5 ) = 5 &
    ! ss . ( ss : 0 .. 4 => transicao_pedido ( ss ) : 0 .. 4 ) &
    transicao_pisca : ( 0 .. 4 ) --> ( 0 .. 4 ) &
    transicao_pisca ( 0 ) = 0 & transicao_pisca ( 1 ) = 0 &
    transicao_pisca ( 2 ) = 1 & transicao_pisca ( 3 ) = 2 &
    transicao_pisca ( 4 ) = 3

/* Estado de um botao:
   0 = sem pedido; 1 = pedido ativo, botao solto;
   2, 3, 4 = pressionado por 0, 1, 2 segundos;
   5 = cancelamento interno recusado (ate soltar o botao).
   Piscada: 4 e 2 = aceso; 3 e 1 = apagado; 0 = sem piscada. */
ABSTRACT_VARIABLES
    estado_interno ,
    estado_subida ,
    estado_descida ,
    piscando_interno ,
    piscando_subida ,
    piscando_descida ,
    historico_paradas ,
    quantidade_paradas

INVARIANT
    estado_interno : ( 0 .. andar_maximo ) --> ( 0 .. 5 ) &
    estado_subida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
    estado_descida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
    piscando_interno : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
    piscando_subida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
    piscando_descida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
    historico_paradas : ( 1 .. 5 ) --> ( 0 .. andar_maximo ) &
    quantidade_paradas : 0 .. 5 &
    estado_subida ( andar_maximo ) = 0 &
    estado_descida ( 0 ) = 0 &
    piscando_subida ( andar_maximo ) = 0 &
    piscando_descida ( 0 ) = 0

INITIALISATION
    estado_interno := ( 0 .. andar_maximo ) * { 0 } ||
    estado_subida := ( 0 .. andar_maximo ) * { 0 } ||
    estado_descida := ( 0 .. andar_maximo ) * { 0 } ||
    piscando_interno := ( 0 .. andar_maximo ) * { 0 } ||
    piscando_subida := ( 0 .. andar_maximo ) * { 0 } ||
    piscando_descida := ( 0 .. andar_maximo ) * { 0 } ||
    historico_paradas := ( 1 .. 5 ) * { 0 } ||
    quantidade_paradas := 0

OPERATIONS

    registrar_interno ( alvo ) =
        PRE alvo : 0 .. andar_maximo THEN
            estado_interno ( alvo ) := 2 ||
            piscando_interno ( alvo ) := 0
        END ;

    registrar_externo_subida ( alvo ) =
        PRE alvo : 0 .. ( andar_maximo - 1 ) & alvo |-> subindo : painel_externo THEN
            estado_subida ( alvo ) := 2 ||
            piscando_subida ( alvo ) := 0
        END ;

    registrar_externo_descida ( alvo ) =
        PRE alvo : 1 .. andar_maximo & alvo |-> descendo : painel_externo THEN
            estado_descida ( alvo ) := 2 ||
            piscando_descida ( alvo ) := 0
        END ;

    liberar_interno ( alvo ) =
        PRE alvo : 0 .. andar_maximo THEN
            IF estado_interno ( alvo ) >= 2 THEN
                estado_interno ( alvo ) := 1
            END
        END ;

    liberar_subida ( alvo ) =
        PRE alvo : 0 .. ( andar_maximo - 1 ) THEN
            IF estado_subida ( alvo ) >= 2 THEN
                estado_subida ( alvo ) := 1
            END
        END ;

    liberar_descida ( alvo ) =
        PRE alvo : 1 .. andar_maximo THEN
            IF estado_descida ( alvo ) >= 2 THEN
                estado_descida ( alvo ) := 1
            END
        END ;

    avancar_tempo_botoes =
        BEGIN
            IF ( # aa . ( aa : 0 .. andar_maximo & estado_interno ( aa ) = 4 ) ) &
                not ( # aa . ( aa : 0 .. andar_maximo &
                    ( ( estado_interno ( aa ) /= 0 & estado_interno ( aa ) /= 4 ) or
                     ( estado_subida ( aa ) /= 0 & estado_subida ( aa ) /= 4 ) or
                     ( estado_descida ( aa ) /= 0 & estado_descida ( aa ) /= 4 ) ) ) ) THEN
                estado_interno := ( % aa . ( aa : 0 .. andar_maximo | transicao_pedido ( estado_interno ( aa ) ) ) ) <+ { min ( { aa | aa : 0 .. andar_maximo & estado_interno ( aa ) = 4 } ) |-> 5 } ||
                piscando_interno := ( % aa . ( aa : 0 .. andar_maximo | transicao_pisca ( piscando_interno ( aa ) ) ) ) <+ { min ( { aa | aa : 0 .. andar_maximo & estado_interno ( aa ) = 4 } ) |-> 4 }
            ELSE
                estado_interno := ( % aa . ( aa : 0 .. andar_maximo | transicao_pedido ( estado_interno ( aa ) ) ) ) ||
                piscando_interno := ( % aa . ( aa : 0 .. andar_maximo | transicao_pisca ( piscando_interno ( aa ) ) ) )
            END ||
            estado_subida := ( % aa . ( aa : 0 .. andar_maximo | transicao_pedido ( estado_subida ( aa ) ) ) ) ||
            estado_descida := ( % aa . ( aa : 0 .. andar_maximo | transicao_pedido ( estado_descida ( aa ) ) ) ) ||
            piscando_subida := ( % aa . ( aa : 0 .. andar_maximo | transicao_pisca ( piscando_subida ( aa ) ) ) ) ||
            piscando_descida := ( % aa . ( aa : 0 .. andar_maximo | transicao_pisca ( piscando_descida ( aa ) ) ) )
        END ;

    avancar_piscadas_manutencao =
        BEGIN
            piscando_interno := ( % aa . ( aa : 0 .. andar_maximo | transicao_pisca ( piscando_interno ( aa ) ) ) ) ||
            piscando_subida := ( % aa . ( aa : 0 .. andar_maximo | transicao_pisca ( piscando_subida ( aa ) ) ) ) ||
            piscando_descida := ( % aa . ( aa : 0 .. andar_maximo | transicao_pisca ( piscando_descida ( aa ) ) ) )
        END ;

    cancelar_todos =
        BEGIN
            estado_interno := ( 0 .. andar_maximo ) * { 0 } ||
            estado_subida := ( 0 .. andar_maximo ) * { 0 } ||
            estado_descida := ( 0 .. andar_maximo ) * { 0 } ||
            piscando_interno := ( 0 .. andar_maximo ) * { 0 } ||
            piscando_subida := ( 0 .. andar_maximo ) * { 0 } ||
            piscando_descida := ( 0 .. andar_maximo ) * { 0 }
        END ;

    atender_pedidos_andar ( alvo , sentido ) =
        PRE alvo : 0 .. andar_maximo & sentido : DIRECOES THEN
            IF estado_interno ( alvo ) /= 0 THEN
                estado_interno ( alvo ) := 0 ||
                piscando_interno ( alvo ) := 0
            END ||
            /* Em repouso, a subida tem prioridade sobre a descida. */
            IF ( sentido = subindo or sentido = parado ) & estado_subida ( alvo ) /= 0 THEN
                estado_subida ( alvo ) := 0 ||
                piscando_subida ( alvo ) := 0
            ELSIF ( sentido = descendo or sentido = parado ) & estado_descida ( alvo ) /= 0 THEN
                estado_descida ( alvo ) := 0 ||
                piscando_descida ( alvo ) := 0
            END ||
            IF quantidade_paradas < 5 THEN
                historico_paradas ( quantidade_paradas + 1 ) := alvo ||
                quantidade_paradas := quantidade_paradas + 1
            ELSE
                historico_paradas :=
                    (((((historico_paradas <+ {1 |-> historico_paradas(2)})
                        <+ {2 |-> historico_paradas(3)})
                        <+ {3 |-> historico_paradas(4)})
                        <+ {4 |-> historico_paradas(5)})
                        <+ {5 |-> alvo})
            END
        END ;

    piscar_interno ( alvo ) =
        PRE alvo : 0 .. andar_maximo THEN
            piscando_interno ( alvo ) := 4
        END ;

    piscar_subida ( alvo ) =
        PRE alvo : 0 .. ( andar_maximo - 1 ) & alvo |-> subindo : painel_externo THEN
            piscando_subida ( alvo ) := 4
        END ;

    piscar_descida ( alvo ) =
        PRE alvo : 1 .. andar_maximo & alvo |-> descendo : painel_externo THEN
            piscando_descida ( alvo ) := 4
        END ;

    leds_internos , leds_subida , leds_descida <-- consultar_leds ( alvo ) =
        PRE alvo : 0 .. andar_maximo THEN
            leds_internos := bool ( ( estado_interno ( alvo ) /= 0 & piscando_interno ( alvo ) = 0 ) or piscando_interno ( alvo ) = 4 or piscando_interno ( alvo ) = 2 ) ||
            leds_subida := bool ( ( estado_subida ( alvo ) /= 0 & piscando_subida ( alvo ) = 0 ) or piscando_subida ( alvo ) = 4 or piscando_subida ( alvo ) = 2 ) ||
            leds_descida := bool ( ( estado_descida ( alvo ) /= 0 & piscando_descida ( alvo ) = 0 ) or piscando_descida ( alvo ) = 4 or piscando_descida ( alvo ) = 2 )
        END ;

    internos_fase1 , internos_fase2 , subida_fase1 , subida_fase2 , descida_fase1 , descida_fase2 <-- consultar_piscadas ( alvo ) =
        PRE alvo : 0 .. andar_maximo THEN
            internos_fase1 := bool ( piscando_interno ( alvo ) = 4 ) ||
            internos_fase2 := bool ( piscando_interno ( alvo ) = 3 ) ||
            subida_fase1 := bool ( piscando_subida ( alvo ) = 4 ) ||
            subida_fase2 := bool ( piscando_subida ( alvo ) = 3 ) ||
            descida_fase1 := bool ( piscando_descida ( alvo ) = 4 ) ||
            descida_fase2 := bool ( piscando_descida ( alvo ) = 3 )
        END ;

    botoes_internos , botoes_subida , botoes_descida <-- consultar_botoes_pressionados ( alvo ) =
        PRE alvo : 0 .. andar_maximo THEN
            botoes_internos := bool ( estado_interno ( alvo ) >= 2 ) ||
            botoes_subida := bool ( estado_subida ( alvo ) >= 2 ) ||
            botoes_descida := bool ( estado_descida ( alvo ) >= 2 )
        END ;

    internos_com_tempo , subida_com_tempo , descida_com_tempo <-- consultar_botoes_com_tempo ( tt , alvo ) =
        PRE tt : ( - 1 .. 3 ) & alvo : 0 .. andar_maximo THEN
            internos_com_tempo := bool ( ( ( tt = - 1 & estado_interno ( alvo ) <= 1 ) or ( tt >= 0 & estado_interno ( alvo ) = tt + 2 ) ) ) ||
            subida_com_tempo := bool ( alvo < andar_maximo & ( ( tt = - 1 & estado_subida ( alvo ) <= 1 ) or ( tt >= 0 & estado_subida ( alvo ) = tt + 2 ) ) ) ||
            descida_com_tempo := bool ( alvo > 0 & ( ( tt = - 1 & estado_descida ( alvo ) <= 1 ) or ( tt >= 0 & estado_descida ( alvo ) = tt + 2 ) ) )
        END ;

    historico , quantidade <-- consultar_historico_paradas ( posicao ) =
        PRE posicao : 1 .. 5 THEN
            quantidade := quantidade_paradas ||
            IF posicao <= quantidade_paradas THEN
                historico := historico_paradas ( posicao )
            ELSE
                historico := - 1
            END
        END ;

    primeira , ultima <-- consultar_extremos_historico =
        PRE quantidade_paradas > 0 THEN
            primeira := historico_paradas ( 1 ) ||
            ultima := historico_paradas ( quantidade_paradas )
        END ;

    alvo <-- sugerir_pedido_qualquer =
        PRE # aa . ( aa : 0 .. andar_maximo & ( estado_interno ( aa ) /= 0 or estado_subida ( aa ) /= 0 or estado_descida ( aa ) /= 0 ) ) THEN
            ANY aa WHERE
                aa : 0 .. andar_maximo & ( estado_interno ( aa ) /= 0 or estado_subida ( aa ) /= 0 or estado_descida ( aa ) /= 0 )
            THEN
                alvo := aa
            END
        END ;

    interno_ativo , subida_ativa , descida_ativa , interno_vence , subida_vence , descida_vence <-- consultar_pedidos ( alvo ) =
        PRE alvo : 0 .. andar_maximo THEN
            interno_ativo := bool ( estado_interno ( alvo ) /= 0 ) ||
            subida_ativa := bool ( estado_subida ( alvo ) /= 0 ) ||
            descida_ativa := bool ( estado_descida ( alvo ) /= 0 ) ||
            interno_vence := bool ( estado_interno ( alvo ) = 4 ) ||
            subida_vence := bool ( estado_subida ( alvo ) = 4 ) ||
            descida_vence := bool ( estado_descida ( alvo ) = 4 )
        END
END
