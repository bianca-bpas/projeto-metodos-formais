MACHINE cabine_movimento

SEES configuracao

VARIABLES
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
            ultima_visita(andar) := deslocamento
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
