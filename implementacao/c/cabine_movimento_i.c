/* WARNING if type checker is not performed, translation could contain errors ! */

#include "cabine_movimento.h"

/* Clause SEES */
#include "configuracao.h"

/* Clause CONCRETE_CONSTANTS */
/* Basic constants */

/* Array and record constants */
/* Clause CONCRETE_VARIABLES */

int32_t cabine_movimento__andar;
configuracao__DIRECOES cabine_movimento__direcao;
int32_t cabine_movimento__deslocamento;
configuracao__PORTAS cabine_movimento__porta;
bool cabine_movimento__porta_retida;
configuracao__DIRECOES cabine_movimento__sentido_atendimento;
bool cabine_movimento__parada_pendente;
bool cabine_movimento__parada_por_cancelamento;
int32_t cabine_movimento__peso;
bool cabine_movimento__limite_peso_atingido;
int32_t cabine_movimento__segundos_porta_aberta;
int32_t cabine_movimento__ultima_visita[configuracao__andar_maximo+1];
bool cabine_movimento__chave_manutencao;
bool cabine_movimento__manutencao;
bool cabine_movimento__manutencao_pendente;
/* Clause INITIALISATION */
void cabine_movimento__INITIALISATION(void)
{
    
    unsigned int i = 0;
    cabine_movimento__andar = 0;
    cabine_movimento__direcao = configuracao__parado;
    cabine_movimento__deslocamento = 0;
    cabine_movimento__porta = configuracao__fechada;
    cabine_movimento__porta_retida = false;
    cabine_movimento__sentido_atendimento = configuracao__parado;
    cabine_movimento__parada_pendente = false;
    cabine_movimento__parada_por_cancelamento = false;
    cabine_movimento__peso = 0;
    cabine_movimento__limite_peso_atingido = false;
    cabine_movimento__segundos_porta_aberta = 0;
    cabine_movimento__chave_manutencao = false;
    cabine_movimento__manutencao = false;
    cabine_movimento__manutencao_pendente = false;
    for(i = 0; i <= configuracao__andar_maximo;i++)
    {
        cabine_movimento__ultima_visita[i] = (-1);
    }
}

/* Clause OPERATIONS */

void cabine_movimento__inserir_chave_manutencao(void)
{
    cabine_movimento__chave_manutencao = true;
    if(cabine_movimento__direcao == configuracao__parado)
    {
        cabine_movimento__manutencao = true;
        cabine_movimento__manutencao_pendente = false;
        cabine_movimento__porta_retida = false;
    }
    else
    {
        cabine_movimento__manutencao_pendente = true;
        cabine_movimento__parada_pendente = true;
    }
}

void cabine_movimento__remover_chave_manutencao(void)
{
    cabine_movimento__chave_manutencao = false;
    cabine_movimento__manutencao = false;
    cabine_movimento__manutencao_pendente = false;
    cabine_movimento__parada_pendente = cabine_movimento__parada_por_cancelamento;
}

void cabine_movimento__atualizar_peso(int32_t novo_peso)
{
    cabine_movimento__peso = novo_peso;
    if((cabine_movimento__peso) > (configuracao__peso_maximo))
    {
        cabine_movimento__limite_peso_atingido = true;
    }
    else
    {
        cabine_movimento__limite_peso_atingido = false;
    }
}

void cabine_movimento__ajustar_peso(int32_t delta)
{
    cabine_movimento__peso = cabine_movimento__peso+delta;
    if((cabine_movimento__peso) > (configuracao__peso_maximo))
    {
        cabine_movimento__limite_peso_atingido = true;
    }
    else
    {
        cabine_movimento__limite_peso_atingido = false;
    }
}

void cabine_movimento__avancar_tempo_porta(bool parar)
{
    if((cabine_movimento__porta == configuracao__aberta) &&
    ((cabine_movimento__segundos_porta_aberta) < (121)))
    {
        cabine_movimento__segundos_porta_aberta = cabine_movimento__segundos_porta_aberta+1;
    }
    if(parar == true)
    {
        cabine_movimento__parada_por_cancelamento = true;
        cabine_movimento__parada_pendente = true;
    }
}

void cabine_movimento__segurar_porta(void)
{
    if(((cabine_movimento__direcao == configuracao__parado) &&
        (cabine_movimento__porta == configuracao__aberta)) &&
    (cabine_movimento__manutencao == false))
    {
        cabine_movimento__porta_retida = true;
    }
}

void cabine_movimento__liberar_porta(void)
{
    cabine_movimento__porta_retida = false;
}

void cabine_movimento__iniciar_subida(void)
{
    cabine_movimento__direcao = configuracao__subindo;
    cabine_movimento__sentido_atendimento = configuracao__subindo;
}

void cabine_movimento__iniciar_descida(void)
{
    cabine_movimento__direcao = configuracao__descendo;
    cabine_movimento__sentido_atendimento = configuracao__descendo;
}

void cabine_movimento__subir(bool pedido_proximo, bool pedido_adiante)
{
    cabine_movimento__andar = cabine_movimento__andar+1;
    if((cabine_movimento__deslocamento) < (2147483647))
    {
        cabine_movimento__deslocamento = cabine_movimento__deslocamento+1;
    }
    if((((cabine_movimento__andar == configuracao__andar_maximo) ||
            (cabine_movimento__parada_pendente == true)) ||
        (pedido_proximo == true)) ||
    (pedido_adiante == false))
    {
        cabine_movimento__direcao = configuracao__parado;
        if(cabine_movimento__manutencao_pendente == true)
        {
            cabine_movimento__manutencao = true;
            cabine_movimento__manutencao_pendente = false;
        }
    }
    cabine_movimento__parada_pendente = false;
    cabine_movimento__parada_por_cancelamento = false;
}

void cabine_movimento__descer(bool pedido_proximo, bool pedido_adiante)
{
    cabine_movimento__andar = cabine_movimento__andar-1;
    if((cabine_movimento__deslocamento) < (2147483647))
    {
        cabine_movimento__deslocamento = cabine_movimento__deslocamento+1;
    }
    if(((cabine_movimento__parada_pendente == true) ||
        (pedido_proximo == true)) ||
    (pedido_adiante == false))
    {
        cabine_movimento__direcao = configuracao__parado;
        if(cabine_movimento__manutencao_pendente == true)
        {
            cabine_movimento__manutencao = true;
            cabine_movimento__manutencao_pendente = false;
        }
    }
    cabine_movimento__parada_pendente = false;
    cabine_movimento__parada_por_cancelamento = false;
}

void cabine_movimento__inverter_sentido(void)
{
    if(cabine_movimento__sentido_atendimento == configuracao__subindo)
    {
        cabine_movimento__sentido_atendimento = configuracao__descendo;
    }
    else
    {
        cabine_movimento__sentido_atendimento = configuracao__subindo;
    }
}

void cabine_movimento__abrir_porta(bool pedido_subida, bool pedido_descida)
{
    cabine_movimento__porta = configuracao__aberta;
    if((cabine_movimento__sentido_atendimento == configuracao__parado) &&
    (pedido_subida == true))
    {
        cabine_movimento__sentido_atendimento = configuracao__subindo;
    }
    else if((cabine_movimento__sentido_atendimento == configuracao__parado) &&
    (pedido_descida == true))
    {
        cabine_movimento__sentido_atendimento = configuracao__descendo;
    }
    cabine_movimento__ultima_visita[cabine_movimento__andar] = cabine_movimento__deslocamento;
}

void cabine_movimento__fechar_porta(void)
{
    cabine_movimento__porta = configuracao__fechada;
    cabine_movimento__segundos_porta_aberta = 0;
}

void cabine_movimento__manter_porta(bool pedido_subida, bool pedido_descida)
{
    if((cabine_movimento__sentido_atendimento == configuracao__parado) &&
    (pedido_subida == true))
    {
        cabine_movimento__sentido_atendimento = configuracao__subindo;
    }
    else if((cabine_movimento__sentido_atendimento == configuracao__parado) &&
    (pedido_descida == true))
    {
        cabine_movimento__sentido_atendimento = configuracao__descendo;
    }
}

void cabine_movimento__entrar_em_reposo(bool sem_pedidos)
{
    cabine_movimento__sentido_atendimento = configuracao__parado;
}

void cabine_movimento__executar_acao_cabine(int32_t acao, bool pedido_proximo, bool pedido_adiante, bool pedido_subida, bool pedido_descida)
{
    switch(acao)
    {
        case 1 : {
            
            cabine_movimento__andar = cabine_movimento__andar+1;
            if((cabine_movimento__deslocamento) < (2147483647))
            {
                cabine_movimento__deslocamento = cabine_movimento__deslocamento+1;
            }
            if((((cabine_movimento__andar == configuracao__andar_maximo) ||
                    (cabine_movimento__parada_pendente == true)) ||
                (pedido_proximo == true)) ||
            (pedido_adiante == false))
            {
                cabine_movimento__direcao = configuracao__parado;
            }
            cabine_movimento__manutencao = cabine_movimento__manutencao_pendente;
            cabine_movimento__manutencao_pendente = false;
            cabine_movimento__parada_pendente = false;
            cabine_movimento__parada_por_cancelamento = false;
            break;
        }
        case 2 : {
            
            cabine_movimento__andar = cabine_movimento__andar-1;
            if((cabine_movimento__deslocamento) < (2147483647))
            {
                cabine_movimento__deslocamento = cabine_movimento__deslocamento+1;
            }
            if(((cabine_movimento__parada_pendente == true) ||
                (pedido_proximo == true)) ||
            (pedido_adiante == false))
            {
                cabine_movimento__direcao = configuracao__parado;
            }
            cabine_movimento__manutencao = cabine_movimento__manutencao_pendente;
            cabine_movimento__manutencao_pendente = false;
            cabine_movimento__parada_pendente = false;
            cabine_movimento__parada_por_cancelamento = false;
            break;
        }
        case 3 : {
            
            if((cabine_movimento__sentido_atendimento == configuracao__parado) &&
            (pedido_subida == true))
            {
                cabine_movimento__sentido_atendimento = configuracao__subindo;
            }
            else if((cabine_movimento__sentido_atendimento == configuracao__parado) &&
            (pedido_descida == true))
            {
                cabine_movimento__sentido_atendimento = configuracao__descendo;
            }
            break;
        }
        case 4 : {
            
            cabine_movimento__porta = configuracao__fechada;
            cabine_movimento__segundos_porta_aberta = 0;
            break;
        }
        case 5 : {
            
            cabine_movimento__sentido_atendimento = configuracao__parado;
            break;
        }
        case 6 : {
            
            cabine_movimento__porta = configuracao__aberta;
            if((cabine_movimento__sentido_atendimento == configuracao__parado) &&
            (pedido_subida == true))
            {
                cabine_movimento__sentido_atendimento = configuracao__subindo;
            }
            else if((cabine_movimento__sentido_atendimento == configuracao__parado) &&
            (pedido_descida == true))
            {
                cabine_movimento__sentido_atendimento = configuracao__descendo;
            }
            cabine_movimento__ultima_visita[cabine_movimento__andar] = cabine_movimento__deslocamento;
            break;
        }
        case 7 : {
            
            if(cabine_movimento__sentido_atendimento == configuracao__subindo)
            {
                cabine_movimento__sentido_atendimento = configuracao__descendo;
            }
            else
            {
                cabine_movimento__sentido_atendimento = configuracao__subindo;
            }
            break;
        }
        case 8 : {
            
            cabine_movimento__direcao = configuracao__subindo;
            cabine_movimento__sentido_atendimento = configuracao__subindo;
            break;
        }
        case 9 : {
            
            cabine_movimento__direcao = configuracao__descendo;
            cabine_movimento__sentido_atendimento = configuracao__descendo;
            break;
        }
        default : {
            
            ;
            break;
        }
    }
}

void cabine_movimento__consultar_parada_pendente(bool *pendente)
{
    (*pendente) = cabine_movimento__parada_pendente;
}

void cabine_movimento__consultar_estado(int32_t *pavimento_exibido, configuracao__DIRECOES *direcao_exibida)
{
    (*pavimento_exibido) = cabine_movimento__andar;
    (*direcao_exibida) = cabine_movimento__direcao;
}

void cabine_movimento__consultar_deslocamento(int32_t *total_deslocamento)
{
    (*total_deslocamento) = cabine_movimento__deslocamento;
}

void cabine_movimento__consultar_peso(int32_t *peso_atual, bool *alerta_ativo)
{
    (*peso_atual) = cabine_movimento__peso;
    (*alerta_ativo) = cabine_movimento__limite_peso_atingido;
}

void cabine_movimento__consultar_folga(int32_t *folga)
{
    (*folga) = configuracao__peso_maximo-cabine_movimento__peso;
}

void cabine_movimento__consultar_porta(configuracao__PORTAS *estado_porta, int32_t *tempo_aberta)
{
    (*estado_porta) = cabine_movimento__porta;
    (*tempo_aberta) = cabine_movimento__segundos_porta_aberta;
}

void cabine_movimento__consultar_manutencao(bool *chave_inserida, bool *manutencao_ativa, bool *manutencao_aguardando)
{
    (*chave_inserida) = cabine_movimento__chave_manutencao;
    (*manutencao_ativa) = cabine_movimento__manutencao;
    (*manutencao_aguardando) = cabine_movimento__manutencao_pendente;
}

void cabine_movimento__consultar_visita(int32_t alvo, bool *visitado, int32_t *marca)
{
    {
        int32_t valor_atual;
        
        valor_atual = cabine_movimento__ultima_visita[alvo];
        if((valor_atual) != (-1))
        {
            (*visitado) = true;
            (*marca) = valor_atual;
        }
        else
        {
            (*visitado) = false;
            (*marca) = 0;
        }
    }
}

void cabine_movimento__consultar_controle(configuracao__DIRECOES *sentido_atual, bool *retida)
{
    (*sentido_atual) = cabine_movimento__sentido_atendimento;
    (*retida) = cabine_movimento__porta_retida;
}

