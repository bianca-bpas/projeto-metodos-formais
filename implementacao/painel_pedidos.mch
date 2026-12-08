MACHINE painel_pedidos

SEES configuracao

DEFINITIONS
    /* Relacao entre o estado anterior e o seguinte (um tick). */
    P_PASSO_PEDIDO(antigo, seguinte) ==
        ((antigo = 4 & seguinte = 0) or
         ((antigo = 2 or antigo = 3) & seguinte = antigo + 1) or
         ((antigo = 0 or antigo = 1 or antigo = 5) & seguinte = antigo));
    P_PASSO_PISCA(antigo, seguinte) ==
        ((antigo = 0 & seguinte = 0) or (antigo > 0 & seguinte = antigo - 1));
    P_PEDIDO_ATIVO(aa) ==
        (estado_interno(aa) /= 0 or estado_subida(aa) /= 0 or estado_descida(aa) /= 0);
    P_PEDIDO_RESTANTE(aa) ==
        ((estado_interno(aa) /= 0 & estado_interno(aa) /= 4) or
         (estado_subida(aa) /= 0 & estado_subida(aa) /= 4) or
         (estado_descida(aa) /= 0 & estado_descida(aa) /= 4));
    P_PRESERVAR_INTERNO ==
        ((#aa.(aa : 0..andar_maximo & estado_interno(aa) = 4)) &
         not(#aa.(aa : 0..andar_maximo & P_PEDIDO_RESTANTE(aa))));
    P_MENOR_INTERNO(alvo) ==
        (alvo : 0..andar_maximo & estado_interno(alvo) = 4 &
         !aa.(aa : 0..andar_maximo & aa < alvo => estado_interno(aa) /= 4))

/* Estado de um botao:
   0 = sem pedido; 1 = pedido ativo, botao solto;
   2, 3, 4 = pressionado por 0, 1, 2 segundos;
   5 = cancelamento interno recusado (ate soltar o botao).
   Piscada: 4 e 2 = aceso; 3 e 1 = apagado; 0 = sem piscada. */
CONCRETE_VARIABLES
    estado_interno ,
    estado_subida ,
    estado_descida ,
    piscando_interno ,
    piscando_subida ,
    piscando_descida

ABSTRACT_VARIABLES
    historico_paradas

INVARIANT
    estado_interno : ( 0 .. andar_maximo ) --> ( 0 .. 5 ) &
    estado_subida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
    estado_descida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
    piscando_interno : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
    piscando_subida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
    piscando_descida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
    historico_paradas : seq(0..andar_maximo) &
    size(historico_paradas) <= 5 &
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
    historico_paradas := <>

OPERATIONS

    /* REGISTRO E REINICIO DE CONTAGEM AO PRESSIONAR (HLR-004/005). */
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

    /* Soltar antes dos tres segundos preserva o pedido e encerra a contagem. */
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

    /* Um tick equivale a um segundo. O ultimo pedido interno permanece
       se todos os pedidos expirarem juntos (HLR-005/006). */
    avancar_tempo_botoes =
        BEGIN
            IF P_PRESERVAR_INTERNO THEN
                ANY escolhido WHERE
                    P_MENOR_INTERNO(escolhido)
                THEN
                    ANY novo_estado_interno WHERE
                        novo_estado_interno : ( 0 .. andar_maximo ) --> ( 0 .. 5 ) &
                        novo_estado_interno ( escolhido ) = 5 &
                        ! aa . ( aa : 0 .. andar_maximo & aa /= escolhido => P_PASSO_PEDIDO(estado_interno(aa), novo_estado_interno(aa)) )
                    THEN
                        estado_interno := novo_estado_interno
                    END ||
                    ANY novo_piscando_interno WHERE
                        novo_piscando_interno : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                        novo_piscando_interno ( escolhido ) = 4 &
                        ! aa . ( aa : 0 .. andar_maximo & aa /= escolhido => P_PASSO_PISCA(piscando_interno(aa), novo_piscando_interno(aa)) )
                    THEN
                        piscando_interno := novo_piscando_interno
                    END
                END
            ELSE
                ANY novo_estado_interno WHERE
                    novo_estado_interno : ( 0 .. andar_maximo ) --> ( 0 .. 5 ) &
                    ! aa . ( aa : 0 .. andar_maximo => P_PASSO_PEDIDO(estado_interno(aa), novo_estado_interno(aa)) )
                THEN
                    estado_interno := novo_estado_interno
                END ||
                ANY novo_piscando_interno WHERE
                    novo_piscando_interno : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                    ! aa . ( aa : 0 .. andar_maximo => P_PASSO_PISCA(piscando_interno(aa), novo_piscando_interno(aa)) )
                THEN
                    piscando_interno := novo_piscando_interno
                END
            END ||
            ANY novo_estado_subida WHERE
                novo_estado_subida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                ! aa . ( aa : 0 .. andar_maximo => P_PASSO_PEDIDO(estado_subida(aa), novo_estado_subida(aa)) ) &
                ( estado_subida ( andar_maximo ) = 0 => novo_estado_subida ( andar_maximo ) = 0 )
            THEN
                estado_subida := novo_estado_subida
            END ||
            ANY novo_estado_descida WHERE
                novo_estado_descida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                ! aa . ( aa : 0 .. andar_maximo => P_PASSO_PEDIDO(estado_descida(aa), novo_estado_descida(aa)) ) &
                ( estado_descida ( 0 ) = 0 => novo_estado_descida ( 0 ) = 0 )
            THEN
                estado_descida := novo_estado_descida
            END ||
            ANY novo_piscando_subida WHERE
                novo_piscando_subida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                ! aa . ( aa : 0 .. andar_maximo => P_PASSO_PISCA(piscando_subida(aa), novo_piscando_subida(aa)) ) &
                ( piscando_subida ( andar_maximo ) = 0 => novo_piscando_subida ( andar_maximo ) = 0 )
            THEN
                piscando_subida := novo_piscando_subida
            END ||
            ANY novo_piscando_descida WHERE
                novo_piscando_descida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                ! aa . ( aa : 0 .. andar_maximo => P_PASSO_PISCA(piscando_descida(aa), novo_piscando_descida(aa)) ) &
                ( piscando_descida ( 0 ) = 0 => novo_piscando_descida ( 0 ) = 0 )
            THEN
                piscando_descida := novo_piscando_descida
            END
        END ;

    /* Durante a manutencao, apenas as quatro fases dos LEDs avancam. */
    avancar_piscadas_manutencao =
        BEGIN
            ANY novo_piscando_interno WHERE
                novo_piscando_interno : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                ! aa . ( aa : 0 .. andar_maximo => P_PASSO_PISCA(piscando_interno(aa), novo_piscando_interno(aa)) )
            THEN
                piscando_interno := novo_piscando_interno
            END ||
            ANY novo_piscando_subida WHERE
                novo_piscando_subida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                ! aa . ( aa : 0 .. andar_maximo => P_PASSO_PISCA(piscando_subida(aa), novo_piscando_subida(aa)) ) &
                ( piscando_subida ( andar_maximo ) = 0 => novo_piscando_subida ( andar_maximo ) = 0 )
            THEN
                piscando_subida := novo_piscando_subida
            END ||
            ANY novo_piscando_descida WHERE
                novo_piscando_descida : ( 0 .. andar_maximo ) --> ( 0 .. 4 ) &
                ! aa . ( aa : 0 .. andar_maximo => P_PASSO_PISCA(piscando_descida(aa), novo_piscando_descida(aa)) ) &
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

    /* ATENDIMENTO EM PARADA (HLR-010).
       Relacao de estado seguinte, com tipos e extremos explicitos.
       Cada alternativa determina unicamente o novo estado. */
    atender_pedidos_andar ( alvo , sentido ) =
        PRE alvo : 0 .. andar_maximo & sentido : DIRECOES THEN
            ANY ni, ns, nd, npi, nps, npd, nh WHERE
                ni : (0..andar_maximo) --> (0..5) &
                ns : (0..andar_maximo) --> (0..4) &
                nd : (0..andar_maximo) --> (0..4) &
                npi : (0..andar_maximo) --> (0..4) &
                nps : (0..andar_maximo) --> (0..4) &
                npd : (0..andar_maximo) --> (0..4) &
                nh : seq(0..andar_maximo) &
                size(nh) <= 5 &
                ns(andar_maximo) = 0 & nd(0) = 0 &
                nps(andar_maximo) = 0 & npd(0) = 0 &
                ni = estado_interno <+ {alvo |-> 0} &
                (estado_interno(alvo) /= 0 => npi = piscando_interno <+ {alvo |-> 0}) &
                (estado_interno(alvo) = 0 => npi = piscando_interno) &
                (sentido : {subindo,parado} & estado_subida(alvo) /= 0 =>
                    ns = estado_subida <+ {alvo |-> 0} &
                    nps = piscando_subida <+ {alvo |-> 0}) &
                (not(sentido : {subindo,parado} & estado_subida(alvo) /= 0) =>
                    ns = estado_subida & nps = piscando_subida) &
                (sentido : {descendo,parado} & estado_descida(alvo) /= 0 &
                    not(sentido : {subindo,parado} & estado_subida(alvo) /= 0) =>
                    nd = estado_descida <+ {alvo |-> 0} &
                    npd = piscando_descida <+ {alvo |-> 0}) &
                (not(sentido : {descendo,parado} & estado_descida(alvo) /= 0 &
                    not(sentido : {subindo,parado} & estado_subida(alvo) /= 0)) =>
                    nd = estado_descida & npd = piscando_descida) &
                (size(historico_paradas) < 5 =>
                    size(nh) = size(historico_paradas) + 1 &
                    nh(size(historico_paradas)+1) = alvo &
                    (!pp.(pp : 1..size(historico_paradas) => nh(pp) = historico_paradas(pp)))) &
                (size(historico_paradas) = 5 =>
                    size(nh) = 5 & nh(5) = alvo &
                    (!pp.(pp : 1..4 => nh(pp) = historico_paradas(pp+1))))
            THEN
                estado_interno := ni ||
                estado_subida := ns ||
                estado_descida := nd ||
                piscando_interno := npi ||
                piscando_subida := nps ||
                piscando_descida := npd ||
                historico_paradas := nh
            END
        END ;

    /* ANIMACAO DE PISCA (HLR-008). */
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

    /* CONSULTAS DO PAINEL. */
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

    historico, quantidade <-- consultar_historico_paradas(posicao) =
        PRE posicao : 1..5 THEN
            quantidade := size(historico_paradas) ||
            IF posicao : 1..size(historico_paradas) THEN
                historico := historico_paradas(posicao)
            ELSE
                historico := -1
            END
        END;

    primeira, ultima <-- consultar_extremos_historico =
        PRE size(historico_paradas) > 0 THEN
            primeira := historico_paradas(1) ||
            ultima := historico_paradas(size(historico_paradas))
        END;

    alvo <-- sugerir_pedido_qualquer =
        PRE #aa.(aa : 0..andar_maximo & P_PEDIDO_ATIVO(aa)) THEN
            ANY aa WHERE
                aa : {pp | pp : 0..andar_maximo & P_PEDIDO_ATIVO(pp)}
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
