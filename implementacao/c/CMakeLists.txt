project(testeee)

cmake_minimum_required(VERSION 2.4)

SET(testeee_SOURCES
    cabine_movimento_i.c
    configuracao_i.c
    elevador_i.c
    painel_pedidos_i.c
)
SET(testeee_HEADERS
    cabine_movimento.h
    configuracao.h
    elevador.h
    painel_pedidos.h
)

add_library(testeee ${testeee_SOURCES} ${testeee_HEADERS})
