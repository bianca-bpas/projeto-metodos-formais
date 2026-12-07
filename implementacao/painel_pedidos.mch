MACHINE painel_pedidos

SEES configuracao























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
    historico_paradas : ( 0 .. 4 ) --> ( 0 .. andar_maximo ) &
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
    historico_paradas := ( 0 .. 4 ) * { 0 } ||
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
            IF ( ( # aa . ( aa : 0 .. andar_maximo & estado_interno ( aa ) = 4 ) ) & not ( # aa . ( aa : 0 .. andar_maximo & ( ( estado_interno ( aa ) /= 0 & estado_interno ( aa ) /= 4 ) or ( estado_subida ( aa ) /= 0 & estado_subida ( aa ) /= 4 ) or ( estado_descida ( aa ) /= 0 & estado_descida ( aa ) /= 4 ) ) ) ) ) THEN
                ANY escolhido WHERE
                    escolhido : 0 .. andar_maximo & ( escolhido : 0 .. andar_maximo & estado_interno ( escolhido ) = 4 & ! aa . ( aa : 0 .. andar_maximo & aa < escolhido => estado_interno ( aa ) /= 4 ) )
                THEN
                    ANY novo_estado_interno WHERE
                        novo_estado_interno : ( 0 .. andar_maximo ) --> ( 0 .. 5 ) &
                        novo_estado_interno ( escolhido ) = 5 &
                        ! aa . ( aa : 0 .. andar_maximo & aa /= escolhido => ( ( estado_interno ( aa ) = 4 & novo_estado_interno ( aa ) = 0 ) or ( ( estado_interno ( aa ) = 2 or estado_interno ( aa ) = 3 ) & novo_estado_interno ( aa ) = estado_interno ( aa ) + 1 ) or ( ( estado_interno ( aa ) = 0 or estado_interno ( aa ) = 1 or estado_interno ( aa ) = 5 ) & novo_estado_interno ( aa ) = estado_interno ( aa ) ) ) )
                    THEN
                        estado_interno := novo_estado_interno
                    END ||
                    ANY novo_piscando_interno WHERE
                        novo_piscando_interno : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                        novo_piscando_interno ( escolhido ) = 4 &
                        ! aa . ( aa : 0 .. andar_maximo & aa /= escolhido => ( ( piscando_interno ( aa ) = 0 & novo_piscando_interno ( aa ) = 0 ) or ( piscando_interno ( aa ) > 0 & novo_piscando_interno ( aa ) = piscando_interno ( aa ) - 1 ) ) )
                    THEN
                        piscando_interno := novo_piscando_interno
                    END
                END
            ELSE
                ANY novo_estado_interno WHERE
                    novo_estado_interno : ( 0 .. andar_maximo ) --> ( 0 .. 5 ) &
                    ! aa . ( aa : 0 .. andar_maximo => ( ( estado_interno ( aa ) = 4 & novo_estado_interno ( aa ) = 0 ) or ( ( estado_interno ( aa ) = 2 or estado_interno ( aa ) = 3 ) & novo_estado_interno ( aa ) = estado_interno ( aa ) + 1 ) or ( ( estado_interno ( aa ) = 0 or estado_interno ( aa ) = 1 or estado_interno ( aa ) = 5 ) & novo_estado_interno ( aa ) = estado_interno ( aa ) ) ) )
                THEN
                    estado_interno := novo_estado_interno
                END ||
                ANY novo_piscando_interno WHERE
                    novo_piscando_interno : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                    ! aa . ( aa : 0 .. andar_maximo => ( ( piscando_interno ( aa ) = 0 & novo_piscando_interno ( aa ) = 0 ) or ( piscando_interno ( aa ) > 0 & novo_piscando_interno ( aa ) = piscando_interno ( aa ) - 1 ) ) )
                THEN
                    piscando_interno := novo_piscando_interno
                END
            END ||
            ANY novo_estado_subida WHERE
                novo_estado_subida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                ! aa . ( aa : 0 .. andar_maximo => ( ( estado_subida ( aa ) = 4 & novo_estado_subida ( aa ) = 0 ) or ( ( estado_subida ( aa ) = 2 or estado_subida ( aa ) = 3 ) & novo_estado_subida ( aa ) = estado_subida ( aa ) + 1 ) or ( ( estado_subida ( aa ) = 0 or estado_subida ( aa ) = 1 or estado_subida ( aa ) = 5 ) & novo_estado_subida ( aa ) = estado_subida ( aa ) ) ) ) &
                ( estado_subida ( andar_maximo ) = 0 => novo_estado_subida ( andar_maximo ) = 0 )
            THEN
                estado_subida := novo_estado_subida
            END ||
            ANY novo_estado_descida WHERE
                novo_estado_descida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                ! aa . ( aa : 0 .. andar_maximo => ( ( estado_descida ( aa ) = 4 & novo_estado_descida ( aa ) = 0 ) or ( ( estado_descida ( aa ) = 2 or estado_descida ( aa ) = 3 ) & novo_estado_descida ( aa ) = estado_descida ( aa ) + 1 ) or ( ( estado_descida ( aa ) = 0 or estado_descida ( aa ) = 1 or estado_descida ( aa ) = 5 ) & novo_estado_descida ( aa ) = estado_descida ( aa ) ) ) ) &
                ( estado_descida ( 0 ) = 0 => novo_estado_descida ( 0 ) = 0 )
            THEN
                estado_descida := novo_estado_descida
            END ||
            ANY novo_piscando_subida WHERE
                novo_piscando_subida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                ! aa . ( aa : 0 .. andar_maximo => ( ( piscando_subida ( aa ) = 0 & novo_piscando_subida ( aa ) = 0 ) or ( piscando_subida ( aa ) > 0 & novo_piscando_subida ( aa ) = piscando_subida ( aa ) - 1 ) ) ) &
                ( piscando_subida ( andar_maximo ) = 0 => novo_piscando_subida ( andar_maximo ) = 0 )
            THEN
                piscando_subida := novo_piscando_subida
            END ||
            ANY novo_piscando_descida WHERE
                novo_piscando_descida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                ! aa . ( aa : 0 .. andar_maximo => ( ( piscando_descida ( aa ) = 0 & novo_piscando_descida ( aa ) = 0 ) or ( piscando_descida ( aa ) > 0 & novo_piscando_descida ( aa ) = piscando_descida ( aa ) - 1 ) ) ) &
                ( piscando_descida ( 0 ) = 0 => novo_piscando_descida ( 0 ) = 0 )
            THEN
                piscando_descida := novo_piscando_descida
            END
        END ;

    avancar_piscadas_manutencao =
        BEGIN
            ANY novo_piscando_interno WHERE
                novo_piscando_interno : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                ! aa . ( aa : 0 .. andar_maximo => ( ( piscando_interno ( aa ) = 0 & novo_piscando_interno ( aa ) = 0 ) or ( piscando_interno ( aa ) > 0 & novo_piscando_interno ( aa ) = piscando_interno ( aa ) - 1 ) ) )
            THEN
                piscando_interno := novo_piscando_interno
            END ||
            ANY novo_piscando_subida WHERE
                novo_piscando_subida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                ! aa . ( aa : 0 .. andar_maximo => ( ( piscando_subida ( aa ) = 0 & novo_piscando_subida ( aa ) = 0 ) or ( piscando_subida ( aa ) > 0 & novo_piscando_subida ( aa ) = piscando_subida ( aa ) - 1 ) ) ) &
                ( piscando_subida ( andar_maximo ) = 0 => novo_piscando_subida ( andar_maximo ) = 0 )
            THEN
                piscando_subida := novo_piscando_subida
            END ||
            ANY novo_piscando_descida WHERE
                novo_piscando_descida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                ! aa . ( aa : 0 .. andar_maximo => ( ( piscando_descida ( aa ) = 0 & novo_piscando_descida ( aa ) = 0 ) or ( piscando_descida ( aa ) > 0 & novo_piscando_descida ( aa ) = piscando_descida ( aa ) - 1 ) ) ) &
                ( piscando_descida ( 0 ) = 0 => novo_piscando_descida ( 0 ) = 0 )
            THEN
                piscando_descida := novo_piscando_descida
            END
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
                historico_paradas ( quantidade_paradas ) := alvo ||
                quantidade_paradas := quantidade_paradas + 1
            ELSE
                ANY novo_historico WHERE
                    novo_historico : ( 0 .. 4 ) --> ( 0 .. andar_maximo ) &
                    novo_historico ( 0 ) = historico_paradas ( 1 ) &
                    novo_historico ( 1 ) = historico_paradas ( 2 ) &
                    novo_historico ( 2 ) = historico_paradas ( 3 ) &
                    novo_historico ( 3 ) = historico_paradas ( 4 ) &
                    novo_historico ( 4 ) = alvo
                THEN
                    historico_paradas := novo_historico
                END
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
                historico := historico_paradas ( posicao - 1 )
            ELSE
                historico := - 1
            END
        END ;

    primeira , ultima <-- consultar_extremos_historico =
        PRE quantidade_paradas > 0 THEN
            primeira := historico_paradas ( 0 ) ||
            ultima := historico_paradas ( quantidade_paradas - 1 )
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
