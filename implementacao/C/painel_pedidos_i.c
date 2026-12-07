/* WARNING if type checker is not performed, translation could contain errors ! */

#include "painel_pedidos.h"

/* Clause SEES */
#include "configuracao.h"

/* Clause CONCRETE_CONSTANTS */
/* Basic constants */

/* Array and record constants */
/* Clause CONCRETE_VARIABLES */

static int32_t painel_pedidos__estado_interno[configuracao__andar_maximo+1];
static int32_t painel_pedidos__estado_subida[configuracao__andar_maximo+1];
static int32_t painel_pedidos__estado_descida[configuracao__andar_maximo+1];
static int32_t painel_pedidos__piscando_interno[configuracao__andar_maximo+1];
static int32_t painel_pedidos__piscando_subida[configuracao__andar_maximo+1];
static int32_t painel_pedidos__piscando_descida[configuracao__andar_maximo+1];
static int32_t painel_pedidos__historico_paradas[5];
static int32_t painel_pedidos__quantidade_paradas;
/* Clause LOCAL_OPERATIONS */

static void painel_pedidos__proximo_pedido(int32_t valor, int32_t *novo);
static void painel_pedidos__proximo_pedido_externo(int32_t valor, int32_t *novo);
static void painel_pedidos__proxima_piscada(int32_t valor, int32_t *novo);
static void painel_pedidos__escolher_interno_preservado(int32_t *candidato);
static void painel_pedidos__atualizar_estados(void);
static void painel_pedidos__atualizar_piscadas(void);
static void painel_pedidos__registrar_parada(int32_t alvo);
/* Clause INITIALISATION */
void painel_pedidos__INITIALISATION(void)
{
    
    unsigned int i = 0;
    for(i = 0; i <= configuracao__andar_maximo;i++)
    {
        painel_pedidos__estado_interno[i] = 0;
    }
    for(i = 0; i <= configuracao__andar_maximo;i++)
    {
        painel_pedidos__estado_subida[i] = 0;
    }
    for(i = 0; i <= configuracao__andar_maximo;i++)
    {
        painel_pedidos__estado_descida[i] = 0;
    }
    for(i = 0; i <= configuracao__andar_maximo;i++)
    {
        painel_pedidos__piscando_interno[i] = 0;
    }
    for(i = 0; i <= configuracao__andar_maximo;i++)
    {
        painel_pedidos__piscando_subida[i] = 0;
    }
    for(i = 0; i <= configuracao__andar_maximo;i++)
    {
        painel_pedidos__piscando_descida[i] = 0;
    }
    for(i = 0; i <= 4;i++)
    {
        painel_pedidos__historico_paradas[i] = 0;
    }
    painel_pedidos__quantidade_paradas = 0;
}

/* Clause OPERATIONS */

void painel_pedidos__proximo_pedido(int32_t valor, int32_t *novo)
{
    if(valor == 4)
    {
        (*novo) = 0;
    }
    else if((valor == 2) ||
    (valor == 3))
    {
        (*novo) = valor+1;
    }
    else
    {
        (*novo) = valor;
    }
}

void painel_pedidos__proximo_pedido_externo(int32_t valor, int32_t *novo)
{
    if(valor == 4)
    {
        (*novo) = 0;
    }
    else if((valor == 2) ||
    (valor == 3))
    {
        (*novo) = valor+1;
    }
    else
    {
        (*novo) = valor;
    }
}

void painel_pedidos__proxima_piscada(int32_t valor, int32_t *novo)
{
    if(valor == 0)
    {
        (*novo) = 0;
    }
    else
    {
        (*novo) = valor-1;
    }
}

void painel_pedidos__escolher_interno_preservado(int32_t *candidato)
{
    {
        int32_t ii;
        int32_t menor;
        bool sobrevive;
        int32_t interno_atual;
        int32_t subida_atual;
        int32_t descida_atual;
        
        ii = configuracao__andar_maximo;
        menor = -1;
        sobrevive = false;
        while(((ii) >= (0)) &&
        (sobrevive == false))
        {
            interno_atual = painel_pedidos__estado_interno[ii];
            subida_atual = painel_pedidos__estado_subida[ii];
            descida_atual = painel_pedidos__estado_descida[ii];
            if((((((interno_atual) != (0)) &&
                        ((interno_atual) != (4)))) ||
                ((((subida_atual) != (0)) &&
                        ((subida_atual) != (4))))) ||
            ((((descida_atual) != (0)) &&
                    ((descida_atual) != (4)))))
            {
                sobrevive = true;
            }
            else if(interno_atual == 4)
            {
                menor = ii;
            }
            ii = ii-1;
        }
        if(sobrevive == true)
        {
            (*candidato) = -1;
        }
        else
        {
            (*candidato) = menor;
        }
    }
}

void painel_pedidos__atualizar_estados(void)
{
    {
        int32_t ii;
        int32_t valor_atual;
        int32_t novo;
        
        ii = configuracao__andar_maximo;
        while((ii) >= (0))
        {
            valor_atual = painel_pedidos__estado_interno[ii];
            painel_pedidos__proximo_pedido(valor_atual, &novo);
            painel_pedidos__estado_interno[ii] = novo;
            valor_atual = painel_pedidos__estado_subida[ii];
            painel_pedidos__proximo_pedido_externo(valor_atual, &novo);
            painel_pedidos__estado_subida[ii] = novo;
            valor_atual = painel_pedidos__estado_descida[ii];
            painel_pedidos__proximo_pedido_externo(valor_atual, &novo);
            painel_pedidos__estado_descida[ii] = novo;
            ii = ii-1;
        }
        ;
    }
}

void painel_pedidos__atualizar_piscadas(void)
{
    {
        int32_t ii;
        int32_t valor_atual;
        int32_t novo;
        
        ii = configuracao__andar_maximo;
        while((ii) >= (0))
        {
            valor_atual = painel_pedidos__piscando_interno[ii];
            painel_pedidos__proxima_piscada(valor_atual, &novo);
            painel_pedidos__piscando_interno[ii] = novo;
            valor_atual = painel_pedidos__piscando_subida[ii];
            painel_pedidos__proxima_piscada(valor_atual, &novo);
            painel_pedidos__piscando_subida[ii] = novo;
            valor_atual = painel_pedidos__piscando_descida[ii];
            painel_pedidos__proxima_piscada(valor_atual, &novo);
            painel_pedidos__piscando_descida[ii] = novo;
            ii = ii-1;
        }
        ;
    }
}

void painel_pedidos__registrar_parada(int32_t alvo)
{
    if((painel_pedidos__quantidade_paradas) < (5))
    {
        painel_pedidos__historico_paradas[painel_pedidos__quantidade_paradas] = alvo;
        painel_pedidos__quantidade_paradas = painel_pedidos__quantidade_paradas+1;
    }
    else
    {
        {
            int32_t segundo;
            int32_t terceiro;
            int32_t quarto;
            int32_t quinto;
            
            segundo = painel_pedidos__historico_paradas[1];
            terceiro = painel_pedidos__historico_paradas[2];
            quarto = painel_pedidos__historico_paradas[3];
            quinto = painel_pedidos__historico_paradas[4];
            painel_pedidos__historico_paradas[0] = segundo;
            painel_pedidos__historico_paradas[1] = terceiro;
            painel_pedidos__historico_paradas[2] = quarto;
            painel_pedidos__historico_paradas[3] = quinto;
            painel_pedidos__historico_paradas[4] = alvo;
        }
    }
}

void painel_pedidos__registrar_interno(int32_t alvo)
{
    painel_pedidos__estado_interno[alvo] = 2;
    painel_pedidos__piscando_interno[alvo] = 0;
}

void painel_pedidos__registrar_externo_subida(int32_t alvo)
{
    painel_pedidos__estado_subida[alvo] = 2;
    painel_pedidos__piscando_subida[alvo] = 0;
}

void painel_pedidos__registrar_externo_descida(int32_t alvo)
{
    painel_pedidos__estado_descida[alvo] = 2;
    painel_pedidos__piscando_descida[alvo] = 0;
}

void painel_pedidos__liberar_interno(int32_t alvo)
{
    {
        int32_t valor_atual;
        
        valor_atual = painel_pedidos__estado_interno[alvo];
        if((valor_atual) >= (2))
        {
            painel_pedidos__estado_interno[alvo] = 1;
        }
    }
}

void painel_pedidos__liberar_subida(int32_t alvo)
{
    {
        int32_t valor_atual;
        
        valor_atual = painel_pedidos__estado_subida[alvo];
        if((valor_atual) >= (2))
        {
            painel_pedidos__estado_subida[alvo] = 1;
        }
    }
}

void painel_pedidos__liberar_descida(int32_t alvo)
{
    {
        int32_t valor_atual;
        
        valor_atual = painel_pedidos__estado_descida[alvo];
        if((valor_atual) >= (2))
        {
            painel_pedidos__estado_descida[alvo] = 1;
        }
    }
}

void painel_pedidos__avancar_tempo_botoes(void)
{
    {
        int32_t manter;
        
        painel_pedidos__escolher_interno_preservado(&manter);
        painel_pedidos__atualizar_estados();
        painel_pedidos__atualizar_piscadas();
        if((manter) != (-1))
        {
            painel_pedidos__estado_interno[manter] = 5;
            painel_pedidos__piscando_interno[manter] = 4;
        }
    }
}

void painel_pedidos__avancar_piscadas_manutencao(void)
{
    painel_pedidos__atualizar_piscadas();
}

void painel_pedidos__cancelar_todos(void)
{
    unsigned int i = 0;
    {
        for(i = 0; i <= configuracao__andar_maximo;i++)
        {
            painel_pedidos__estado_interno[i] = 0;
        }
        for(i = 0; i <= configuracao__andar_maximo;i++)
        {
            painel_pedidos__estado_subida[i] = 0;
        }
        for(i = 0; i <= configuracao__andar_maximo;i++)
        {
            painel_pedidos__estado_descida[i] = 0;
        }
        for(i = 0; i <= configuracao__andar_maximo;i++)
        {
            painel_pedidos__piscando_interno[i] = 0;
        }
        for(i = 0; i <= configuracao__andar_maximo;i++)
        {
            painel_pedidos__piscando_subida[i] = 0;
        }
        for(i = 0; i <= configuracao__andar_maximo;i++)
        {
            painel_pedidos__piscando_descida[i] = 0;
        }
    }
}

void painel_pedidos__atender_pedidos_andar(int32_t alvo, configuracao__DIRECOES sentido)
{
    {
        int32_t interno_atual;
        int32_t subida_atual;
        int32_t descida_atual;
        
        interno_atual = painel_pedidos__estado_interno[alvo];
        subida_atual = painel_pedidos__estado_subida[alvo];
        descida_atual = painel_pedidos__estado_descida[alvo];
        if((((sentido == configuracao__subindo) ||
                (sentido == configuracao__parado))) &&
        ((subida_atual) != (0)))
        {
            painel_pedidos__estado_subida[alvo] = 0;
            painel_pedidos__piscando_subida[alvo] = 0;
        }
        else if((((sentido == configuracao__descendo) ||
                (sentido == configuracao__parado))) &&
        ((descida_atual) != (0)))
        {
            painel_pedidos__estado_descida[alvo] = 0;
            painel_pedidos__piscando_descida[alvo] = 0;
        }
        if((interno_atual) != (0))
        {
            painel_pedidos__estado_interno[alvo] = 0;
            painel_pedidos__piscando_interno[alvo] = 0;
        }
        painel_pedidos__registrar_parada(alvo);
    }
}

void painel_pedidos__piscar_interno(int32_t alvo)
{
    painel_pedidos__piscando_interno[alvo] = 4;
}

void painel_pedidos__piscar_subida(int32_t alvo)
{
    painel_pedidos__piscando_subida[alvo] = 4;
}

void painel_pedidos__piscar_descida(int32_t alvo)
{
    painel_pedidos__piscando_descida[alvo] = 4;
}

void painel_pedidos__consultar_leds(int32_t alvo, bool *leds_internos, bool *leds_subida, bool *leds_descida)
{
    {
        int32_t interno_atual;
        int32_t subida_atual;
        int32_t descida_atual;
        int32_t pisca_interno;
        int32_t pisca_subida;
        int32_t pisca_descida;
        
        interno_atual = painel_pedidos__estado_interno[alvo];
        subida_atual = painel_pedidos__estado_subida[alvo];
        descida_atual = painel_pedidos__estado_descida[alvo];
        pisca_interno = painel_pedidos__piscando_interno[alvo];
        pisca_subida = painel_pedidos__piscando_subida[alvo];
        pisca_descida = painel_pedidos__piscando_descida[alvo];
        (*leds_internos) = (((((((interno_atual) != (0)) &&(pisca_interno == 0))) ||(pisca_interno == 4)) ||(pisca_interno == 2)) ? true : false);
        (*leds_subida) = (((((((subida_atual) != (0)) &&(pisca_subida == 0))) ||(pisca_subida == 4)) ||(pisca_subida == 2)) ? true : false);
        (*leds_descida) = (((((((descida_atual) != (0)) &&(pisca_descida == 0))) ||(pisca_descida == 4)) ||(pisca_descida == 2)) ? true : false);
    }
}

void painel_pedidos__consultar_piscadas(int32_t alvo, bool *internos_fase1, bool *internos_fase2, bool *subida_fase1, bool *subida_fase2, bool *descida_fase1, bool *descida_fase2)
{
    {
        int32_t pisca_interno;
        int32_t pisca_subida;
        int32_t pisca_descida;
        
        pisca_interno = painel_pedidos__piscando_interno[alvo];
        pisca_subida = painel_pedidos__piscando_subida[alvo];
        pisca_descida = painel_pedidos__piscando_descida[alvo];
        (*internos_fase1) = ((pisca_interno == 4) ? true : false);
        (*internos_fase2) = ((pisca_interno == 3) ? true : false);
        (*subida_fase1) = ((pisca_subida == 4) ? true : false);
        (*subida_fase2) = ((pisca_subida == 3) ? true : false);
        (*descida_fase1) = ((pisca_descida == 4) ? true : false);
        (*descida_fase2) = ((pisca_descida == 3) ? true : false);
    }
}

void painel_pedidos__consultar_botoes_pressionados(int32_t alvo, bool *botoes_internos, bool *botoes_subida, bool *botoes_descida)
{
    {
        int32_t interno_atual;
        int32_t subida_atual;
        int32_t descida_atual;
        
        interno_atual = painel_pedidos__estado_interno[alvo];
        subida_atual = painel_pedidos__estado_subida[alvo];
        descida_atual = painel_pedidos__estado_descida[alvo];
        (*botoes_internos) = (((interno_atual) >= (2)) ? true : false);
        (*botoes_subida) = (((subida_atual) >= (2)) ? true : false);
        (*botoes_descida) = (((descida_atual) >= (2)) ? true : false);
    }
}

void painel_pedidos__consultar_botoes_com_tempo(int32_t tt, int32_t alvo, bool *internos_com_tempo, bool *subida_com_tempo, bool *descida_com_tempo)
{
    {
        int32_t interno_atual;
        int32_t subida_atual;
        int32_t descida_atual;
        int32_t tempo_estado;
        
        interno_atual = painel_pedidos__estado_interno[alvo];
        subida_atual = painel_pedidos__estado_subida[alvo];
        descida_atual = painel_pedidos__estado_descida[alvo];
        tempo_estado = tt+2;
        (*internos_com_tempo) = ((((((tt == -1) &&((interno_atual) <= (1)))) ||((((tt) >= (0)) &&(interno_atual == tempo_estado))))) ? true : false);
        (*subida_com_tempo) = ((((alvo) < (configuracao__andar_maximo)) &&(((((tt == -1) &&((subida_atual) <= (1)))) ||((((tt) >= (0)) &&(subida_atual == tempo_estado)))))) ? true : false);
        (*descida_com_tempo) = ((((alvo) > (0)) &&(((((tt == -1) &&((descida_atual) <= (1)))) ||((((tt) >= (0)) &&(descida_atual == tempo_estado)))))) ? true : false);
    }
}

void painel_pedidos__consultar_historico_paradas(int32_t posicao, int32_t *historico, int32_t *quantidade)
{
    (*quantidade) = painel_pedidos__quantidade_paradas;
    if((posicao) <= (painel_pedidos__quantidade_paradas))
    {
        {
            int32_t indice;
            
            indice = posicao-1;
            (*historico) = painel_pedidos__historico_paradas[indice];
        }
    }
    else
    {
        (*historico) = -1;
    }
}

void painel_pedidos__consultar_extremos_historico(int32_t *primeira, int32_t *ultima)
{
    {
        int32_t indice;
        
        indice = painel_pedidos__quantidade_paradas-1;
        (*primeira) = painel_pedidos__historico_paradas[0];
        (*ultima) = painel_pedidos__historico_paradas[indice];
    }
}

void painel_pedidos__sugerir_pedido_qualquer(int32_t *alvo)
{
    {
        int32_t ii;
        int32_t interno_atual;
        int32_t subida_atual;
        int32_t descida_atual;
        
        ii = 0;
        interno_atual = painel_pedidos__estado_interno[ii];
        subida_atual = painel_pedidos__estado_subida[ii];
        descida_atual = painel_pedidos__estado_descida[ii];
        while(((((ii) < (configuracao__andar_maximo)) &&
                (interno_atual == 0)) &&
            (subida_atual == 0)) &&
        (descida_atual == 0))
        {
            ii = ii+1;
            interno_atual = painel_pedidos__estado_interno[ii];
            subida_atual = painel_pedidos__estado_subida[ii];
            descida_atual = painel_pedidos__estado_descida[ii];
        }
        (*alvo) = ii;
    }
}

void painel_pedidos__consultar_pedidos(int32_t alvo, bool *interno_ativo, bool *subida_ativa, bool *descida_ativa, bool *interno_vence, bool *subida_vence, bool *descida_vence)
{
    {
        int32_t interno_atual;
        int32_t subida_atual;
        int32_t descida_atual;
        
        interno_atual = painel_pedidos__estado_interno[alvo];
        subida_atual = painel_pedidos__estado_subida[alvo];
        descida_atual = painel_pedidos__estado_descida[alvo];
        (*interno_ativo) = (((interno_atual) != (0)) ? true : false);
        (*subida_ativa) = (((subida_atual) != (0)) ? true : false);
        (*descida_ativa) = (((descida_atual) != (0)) ? true : false);
        (*interno_vence) = ((interno_atual == 4) ? true : false);
        (*subida_vence) = ((subida_atual == 4) ? true : false);
        (*descida_vence) = ((descida_atual == 4) ? true : false);
    }
}
