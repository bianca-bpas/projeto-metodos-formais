MACHINE configuracao

SETS
    DIRECOES = {subindo, descendo, parado};
    PORTAS = {aberta, fechada}

CONCRETE_CONSTANTS
    peso_maximo,
    andar_maximo

ABSTRACT_CONSTANTS
    painel_externo

PROPERTIES
    peso_maximo : NAT &
    peso_maximo = 450 &
    /* Instancia fixa: terreo e quatro pavimentos. */
    andar_maximo : NAT &
    andar_maximo = 4 &
    painel_externo : (0..andar_maximo) <-> DIRECOES &
    painel_externo = ((0..(andar_maximo - 1)) * {subindo}) \/
                     ((1..andar_maximo) * {descendo})

/* Nenhum botao externo corresponde a direcao parado. */
ASSERTIONS
    ran(painel_externo) : POW({subindo, descendo})

END
