MACHINE cabine_movimento

SEES configuracao

CONCRETE_VARIABLES
    andar,
    direcao,
    deslocamento,
    porta,
    porta_retida,
    sentido_atendimento,
    parada_pendente,
    parada_por_cancelamento,
    peso,
    limite_peso_atingido,
    segundos_porta_aberta,
    ultima_visita,
    chave_manutencao,
    manutencao,
    manutencao_pendente

INVARIANT
    andar : 0..andar_maximo &
    direcao : DIRECOES &
    deslocamento : NAT &
    porta : PORTAS &
    porta_retida : BOOL &
    sentido_atendimento : DIRECOES &
    (direcao = subindo => sentido_atendimento = subindo) &
    (direcao = descendo => sentido_atendimento = descendo) &
    parada_pendente : BOOL &
    parada_por_cancelamento : BOOL &
    peso : NAT &
    limite_peso_atingido : BOOL &
    (limite_peso_atingido = TRUE <=> peso > peso_maximo) &
    (direcao /= parado => porta = fechada) &
    (direcao /= parado => limite_peso_atingido = FALSE) &
    (direcao = subindo => andar < andar_maximo) &
    (direcao = descendo => andar > 0) &
    (parada_pendente = TRUE => direcao /= parado) &
    segundos_porta_aberta : 0..121 &
    (porta = fechada => segundos_porta_aberta = 0) &
    ultima_visita : (0..andar_maximo) --> INT &
    ran(ultima_visita) <: (-1..deslocamento) &
    chave_manutencao : BOOL &
    manutencao : BOOL &
    (porta_retida = TRUE => porta = aberta) &
    (porta = fechada => porta_retida = FALSE) &
    (porta_retida = TRUE => direcao = parado) &
    (porta_retida = TRUE => manutencao = FALSE) &
    manutencao_pendente : BOOL &
    (manutencao = TRUE => chave_manutencao = TRUE) &
    (manutencao = TRUE => direcao = parado) &
    (manutencao_pendente = TRUE => chave_manutencao = TRUE) &
    not (manutencao = TRUE & manutencao_pendente = TRUE) &
    (manutencao_pendente = TRUE => direcao /= parado) &
    (parada_pendente = TRUE =>
        (parada_por_cancelamento = TRUE or manutencao_pendente = TRUE)) &
    (parada_por_cancelamento = TRUE => parada_pendente = TRUE) &
    (manutencao_pendente = TRUE => parada_pendente = TRUE)

INITIALISATION
    andar := 0 ||
    direcao := parado ||
    deslocamento := 0 ||
    porta := fechada ||
    porta_retida := FALSE ||
    sentido_atendimento := parado ||
    parada_pendente := FALSE ||
    parada_por_cancelamento := FALSE ||
    peso := 0 ||
    limite_peso_atingido := FALSE ||
    segundos_porta_aberta := 0 ||
    ultima_visita := (0..andar_maximo) * {(-1)} ||
    chave_manutencao := FALSE ||
    manutencao := FALSE ||
    manutencao_pendente := FALSE

OPERATIONS

    /* MANUTENÇÃO (HLR-008) */
    inserir_chave_manutencao =
        PRE chave_manutencao = FALSE THEN
            chave_manutencao := TRUE ||
            IF direcao = parado THEN
                manutencao := TRUE || manutencao_pendente := FALSE || porta_retida := FALSE
            ELSE
                manutencao_pendente := TRUE ||
                parada_pendente := TRUE
            END
        END;

    remover_chave_manutencao =
        PRE chave_manutencao = TRUE & ((manutencao = TRUE & direcao = parado) or manutencao_pendente = TRUE) THEN
            chave_manutencao := FALSE || manutencao := FALSE || manutencao_pendente := FALSE ||
            /* Preserva a parada do HLR-006, independente da chave. */
            parada_pendente := parada_por_cancelamento
        END;

    /* CONTROLE DE PESO (HLR-009) */
    atualizar_peso(novo_peso) =
        PRE novo_peso : NAT & direcao = parado THEN
            peso := novo_peso ||
            limite_peso_atingido := bool(novo_peso > peso_maximo)
        END;

    ajustar_peso(delta) =
        PRE delta : INT & direcao = parado & peso + delta : NAT THEN
            peso := peso + delta ||
            limite_peso_atingido := bool(peso + delta > peso_maximo)
        END;

    /* TEMPORIZADOR DE PORTA (HLR-007) */
    avancar_tempo_porta(parar) =
        PRE parar : BOOL & (parar = TRUE => direcao /= parado) THEN
            IF porta = aberta & segundos_porta_aberta < 121 THEN
                segundos_porta_aberta := segundos_porta_aberta + 1
            END ||
            IF parar = TRUE THEN
                parada_por_cancelamento := TRUE || parada_pendente := TRUE
            END
        END;

    /* Controle do ambiente: nao abre a porta nem registra pedidos. */
    segurar_porta =
        BEGIN
            IF direcao = parado & porta = aberta & manutencao = FALSE THEN
                porta_retida := TRUE
            END
        END;

    liberar_porta =
        BEGIN porta_retida := FALSE END;

    /* MOVIMENTAÇÃO E SEGURANÇA (HLR-006) */
    /* A politica de pedidos pertence ao controlador; aqui ficam as segurancas. */
    iniciar_subida =
        PRE
            direcao = parado & porta = fechada &
            limite_peso_atingido = FALSE & manutencao = FALSE &
            andar < andar_maximo &
            (sentido_atendimento = parado or sentido_atendimento = subindo)
        THEN
            direcao := subindo || sentido_atendimento := subindo
        END;

    /* A politica de pedidos pertence ao controlador; aqui ficam as segurancas. */
    iniciar_descida =
        PRE
            direcao = parado & porta = fechada &
            limite_peso_atingido = FALSE & manutencao = FALSE &
            andar > 0 &
            (sentido_atendimento = parado or sentido_atendimento = descendo)
        THEN
            direcao := descendo || sentido_atendimento := descendo
        END;

    subir(pedido_proximo, pedido_adiante) =
        PRE
            pedido_proximo : BOOL & pedido_adiante : BOOL &
            direcao = subindo & porta = fechada & limite_peso_atingido = FALSE &
            manutencao = FALSE & andar < andar_maximo &
            (andar = andar_maximo - 1 => pedido_adiante = FALSE)
        THEN
            andar := andar + 1 ||
            /* Contador saturado: nunca impede o movimento da cabine. */
            IF deslocamento < MAXINT THEN
                deslocamento := deslocamento + 1
            END ||
            IF andar + 1 = andar_maximo or parada_pendente = TRUE or pedido_proximo = TRUE or
               pedido_adiante = FALSE
            THEN
                direcao := parado ||
                IF manutencao_pendente = TRUE THEN
                    manutencao := TRUE ||
                    manutencao_pendente := FALSE
                END
            END ||
            parada_pendente := FALSE || parada_por_cancelamento := FALSE
        END;

    descer(pedido_proximo, pedido_adiante) =
        PRE
            pedido_proximo : BOOL & pedido_adiante : BOOL &
            direcao = descendo & porta = fechada & limite_peso_atingido = FALSE &
            manutencao = FALSE & andar > 0 &
            (andar = 1 => pedido_adiante = FALSE)
        THEN
            andar := andar - 1 ||
            /* Contador saturado: nunca impede o movimento da cabine. */
            IF deslocamento < MAXINT THEN
                deslocamento := deslocamento + 1
            END ||
            IF parada_pendente = TRUE or pedido_proximo = TRUE or
               pedido_adiante = FALSE
            THEN
                direcao := parado ||
                IF manutencao_pendente = TRUE THEN
                    manutencao := TRUE ||
                    manutencao_pendente := FALSE
                END
            END ||
            parada_pendente := FALSE || parada_por_cancelamento := FALSE
        END;

    inverter_sentido =
        PRE
            direcao = parado & porta = fechada &
            sentido_atendimento : {subindo, descendo}
        THEN
            IF sentido_atendimento = subindo THEN sentido_atendimento := descendo ELSE sentido_atendimento := subindo END
        END;

    abrir_porta(pedido_subida, pedido_descida) =
        PRE
            pedido_subida : BOOL & pedido_descida : BOOL &
            (andar = andar_maximo => pedido_subida = FALSE) &
            (andar = 0 => pedido_descida = FALSE) &
            direcao = parado & porta = fechada & manutencao = FALSE
        THEN
            porta := aberta ||
            IF sentido_atendimento = parado & pedido_subida = TRUE THEN sentido_atendimento := subindo
            ELSIF sentido_atendimento = parado & pedido_descida = TRUE THEN sentido_atendimento := descendo END ||
            ultima_visita := ultima_visita <+ {andar |-> deslocamento}
        END;

    fechar_porta =
        PRE porta = aberta & porta_retida = FALSE THEN
            porta := fechada || segundos_porta_aberta := 0
        END;

    /* caso onde o pedido é no andar atual e a porta está aberta*/
    manter_porta(pedido_subida, pedido_descida) =
        PRE
            pedido_subida : BOOL & pedido_descida : BOOL &
            (andar = andar_maximo => pedido_subida = FALSE) &
            (andar = 0 => pedido_descida = FALSE) &
            direcao = parado & porta = aberta & manutencao = FALSE
        THEN
            IF sentido_atendimento = parado & pedido_subida = TRUE THEN sentido_atendimento := subindo
            ELSIF sentido_atendimento = parado & pedido_descida = TRUE THEN sentido_atendimento := descendo END
        END;

    entrar_em_reposo(sem_pedidos) =
        PRE
            sem_pedidos : BOOL &
            direcao = parado & porta = fechada & sem_pedidos = TRUE
        THEN
            sentido_atendimento := parado
        END;

    /* Consulta para observar a parada solicitada pelo HLR-006. */
    /* Interface interna do controlador. Uma transicao relacional em vez de
       expandir as nove operacoes de movimento/porta dentro do controlador.
       0: espera; 1/2: deslocamento; 3: manter; 4: fechar; 5: repouso;
       6: abrir; 7: inverter; 8/9: iniciar subida/descida. */
    executar_acao_cabine(acao, pedido_proximo, pedido_adiante, pedido_subida, pedido_descida) =
        PRE
            acao : 0..9 & pedido_proximo : BOOL & pedido_adiante : BOOL &
            pedido_subida : BOOL & pedido_descida : BOOL &
            manutencao = FALSE &
            (acao = 1 => direcao = subindo & porta = fechada &
                limite_peso_atingido = FALSE & andar < andar_maximo &
                (andar = andar_maximo-1 => pedido_adiante = FALSE)) &
            (acao = 2 => direcao = descendo & porta = fechada &
                limite_peso_atingido = FALSE & andar > 0 &
                (andar = 1 => pedido_adiante = FALSE)) &
            (acao = 3 => direcao = parado & porta = aberta) &
            (acao = 4 => direcao = parado & porta = aberta & porta_retida = FALSE) &
            (acao = 5 => direcao = parado & porta = fechada) &
            (acao = 6 => direcao = parado & porta = fechada) &
            (acao : {3,6} => (andar = andar_maximo => pedido_subida = FALSE) &
                (andar = 0 => pedido_descida = FALSE)) &
            (acao = 7 => direcao = parado & porta = fechada & sentido_atendimento : {subindo,descendo}) &
            (acao = 8 => direcao = parado & porta = fechada & limite_peso_atingido = FALSE &
                andar < andar_maximo & sentido_atendimento : {parado,subindo}) &
            (acao = 9 => direcao = parado & porta = fechada & limite_peso_atingido = FALSE &
                andar > 0 & sentido_atendimento : {parado,descendo})
        THEN
            ANY na, nx, nm, nma, nmp, npp, npc, npo, nt, nv, nse WHERE
                na : 0..andar_maximo & nx : NAT & nm : DIRECOES &
                nma : BOOL & nmp : BOOL & npp : BOOL & npc : BOOL &
                npo : PORTAS & nt : 0..121 & nv : (0..andar_maximo) --> INT &
                nse : DIRECOES &
                (acao = 1 => na = andar+1) &
                (acao = 2 => na = andar-1) &
                (acao /: {1,2} => na = andar) &
                (acao : {1,2} & deslocamento < MAXINT => nx = deslocamento+1) &
                (not(acao : {1,2} & deslocamento < MAXINT) => nx = deslocamento) &
                deslocamento <= nx &
                (acao = 8 => nm = subindo) & (acao = 9 => nm = descendo) &
                (acao = 1 =>
                    ((andar+1 = andar_maximo or parada_pendente = TRUE or pedido_proximo = TRUE or pedido_adiante = FALSE) => nm = parado) &
                    (not(andar+1 = andar_maximo or parada_pendente = TRUE or pedido_proximo = TRUE or pedido_adiante = FALSE) => nm = subindo)) &
                (acao = 2 =>
                    ((parada_pendente = TRUE or pedido_proximo = TRUE or pedido_adiante = FALSE) => nm = parado) &
                    (not(parada_pendente = TRUE or pedido_proximo = TRUE or pedido_adiante = FALSE) => nm = descendo)) &
                (acao /: {1,2,8,9} => nm = direcao) &
                (acao : {1,2} => nma = manutencao_pendente & nmp = FALSE & npp = FALSE & npc = FALSE) &
                (acao /: {1,2} => nma = manutencao & nmp = manutencao_pendente & npp = parada_pendente & npc = parada_por_cancelamento) &
                (acao = 6 => npo = aberta) & (acao = 4 => npo = fechada) &
                (acao /: {4,6} => npo = porta) &
                (acao = 4 => nt = 0) & (acao /= 4 => nt = segundos_porta_aberta) &
                (acao = 6 => nv = ultima_visita <+ {andar |-> deslocamento}) &
                (acao /= 6 => nv = ultima_visita) &
                ran(nv) <: (-1..nx) &
                (acao = 8 => nse = subindo) & (acao = 9 => nse = descendo) &
                (acao = 5 => nse = parado) &
                (acao = 7 & sentido_atendimento = subindo => nse = descendo) &
                (acao = 7 & sentido_atendimento = descendo => nse = subindo) &
                (acao : {3,6} & sentido_atendimento = parado & pedido_subida = TRUE => nse = subindo) &
                (acao : {3,6} & sentido_atendimento = parado & pedido_subida = FALSE & pedido_descida = TRUE => nse = descendo) &
                (acao : {3,6} & not(sentido_atendimento = parado & (pedido_subida = TRUE or pedido_descida = TRUE)) => nse = sentido_atendimento) &
                (acao /: {3,5,6,7,8,9} => nse = sentido_atendimento) &
                (nma = TRUE => nm = parado) &
                (nma = TRUE => acao : {1,2} & manutencao_pendente = TRUE) &
                (nm /= parado => npo = fechada) &
                (nm /= parado => limite_peso_atingido = FALSE) &
                (porta_retida = TRUE => nma = FALSE) &
                (nm = subindo => na < andar_maximo & nse = subindo) &
                (nm = descendo => na > 0 & nse = descendo)
            THEN
                andar := na || deslocamento := nx || direcao := nm ||
                manutencao := nma || manutencao_pendente := nmp ||
                parada_pendente := npp || parada_por_cancelamento := npc ||
                porta := npo || segundos_porta_aberta := nt ||
                ultima_visita := nv || sentido_atendimento := nse
            END
        END;

    pendente <-- consultar_parada_pendente =
        BEGIN pendente := parada_pendente END;

    /* CONSULTAS (HLR-001 / HLR-009) */
    pavimento_exibido, direcao_exibida <-- consultar_estado =
        BEGIN pavimento_exibido := andar || direcao_exibida := direcao END;

    total_deslocamento <-- consultar_deslocamento =
        BEGIN total_deslocamento := deslocamento END;

    peso_atual, alerta_ativo <-- consultar_peso =
        BEGIN peso_atual := peso || alerta_ativo := limite_peso_atingido END;

    folga <-- consultar_folga =
        BEGIN folga := peso_maximo - peso END;

    estado_porta, tempo_aberta <-- consultar_porta =
        BEGIN
            estado_porta := porta ||
            tempo_aberta := segundos_porta_aberta
        END;

    chave_inserida, manutencao_ativa, manutencao_aguardando <-- consultar_manutencao =
        BEGIN
            chave_inserida := chave_manutencao ||
            manutencao_ativa := manutencao ||
            manutencao_aguardando := manutencao_pendente
        END;

    /* Consulta escalar: a marca zero so e significativa se visitado = TRUE. */
    visitado, marca <-- consultar_visita(alvo) =
        PRE alvo : 0..andar_maximo THEN
            IF ultima_visita(alvo) /= -1 THEN
                visitado := TRUE || marca := ultima_visita(alvo)
            ELSE
                visitado := FALSE || marca := 0
            END
        END;

    /* Estado adicional necessario ao controlador concreto. */
    sentido_atual, retida <-- consultar_controle =
        BEGIN sentido_atual := sentido_atendimento || retida := porta_retida END
END
