/* WARNING if type checker is not performed, translation could contain errors ! */

#include "elevador.h"

/* Clause IMPORTS */
#include "configuracao.h"
#include "painel_pedidos.h"
#include "cabine_movimento.h"

/* Clause CONCRETE_CONSTANTS */
/* Basic constants */

/* Array and record constants */
/* Clause CONCRETE_VARIABLES */

int32_t elevador__piscando_abrir;
int32_t elevador__piscando_fechar;
/* Clause LOCAL_OPERATIONS */

static void elevador__existe_pedido_no_pavimento(int32_t pav, bool *ativo);
static void elevador__buscar_acima(int32_t base, int32_t *vizinho);
static void elevador__buscar_abaixo(int32_t base, int32_t *vizinho);
static void elevador__verificar_expiracao_externa(bool *expiram);
static void elevador__reduzir_pisca(int32_t valor, int32_t *novo);
static void elevador__decidir_passo(int32_t *acao);
static void elevador__parametros_movimento(int32_t pav, configuracao__DIRECOES mov, bool *compativel, bool *adiante);
static void elevador__preparar_parametros_passo(int32_t acao, bool *pc, bool *pa, bool *ps, bool *pd);
/* Clause INITIALISATION */
void elevador__INITIALISATION(void)
{
    
    configuracao__INITIALISATION();
    cabine_movimento__INITIALISATION();
    painel_pedidos__INITIALISATION();
    elevador__piscando_abrir = 0;
    elevador__piscando_fechar = 0;
}

/* Clause OPERATIONS */

void elevador__existe_pedido_no_pavimento(int32_t pav, bool *ativo)
{
    {
        bool pi;
        bool ps;
        bool pd;
        bool vi;
        bool vs;
        bool vd;
        
        painel_pedidos__consultar_pedidos(pav, &pi, &ps, &pd, &vi, &vs, &vd);
        (*ativo) = ((((pi == true) ||(ps == true)) ||(pd == true)) ? true : false);
    }
}

void elevador__buscar_acima(int32_t base, int32_t *vizinho)
{
    {
        int32_t indice;
        int32_t candidato;
        bool existe;
        int32_t sentinela;
        
        indice = base+1;
        sentinela = configuracao__andar_maximo+1;
        candidato = sentinela;
        while(((indice) <= (configuracao__andar_maximo)) &&
        (candidato == sentinela))
        {
            elevador__existe_pedido_no_pavimento(indice, &existe);
            if(existe == true)
            {
                candidato = indice;
            }
            indice = indice+1;
        }
        (*vizinho) = candidato;
    }
}

void elevador__buscar_abaixo(int32_t base, int32_t *vizinho)
{
    {
        int32_t indice;
        int32_t candidato;
        bool existe;
        
        indice = base-1;
        candidato = -1;
        while(((indice) >= (0)) &&
        (candidato == -1))
        {
            elevador__existe_pedido_no_pavimento(indice, &existe);
            if(existe == true)
            {
                candidato = indice;
            }
            indice = indice-1;
        }
        (*vizinho) = candidato;
    }
}

void elevador__verificar_expiracao_externa(bool *expiram)
{
    {
        int32_t indice;
        bool todos;
        bool algum;
        bool pi;
        bool ps;
        bool pd;
        bool vi;
        bool vs;
        bool vd;
        
        indice = 0;
        todos = true;
        algum = false;
        while((indice) <= (configuracao__andar_maximo))
        {
            painel_pedidos__consultar_pedidos(indice, &pi, &ps, &pd, &vi, &vs, &vd);
            todos = (((todos == true) &&(!(((pi == true) ||(((ps == true) &&(vs == false)))) ||(((pd == true) &&(vd == false)))))) ? true : false);
            algum = ((((algum == true) ||(ps == true)) ||(pd == true)) ? true : false);
            indice = indice+1;
        }
        (*expiram) = (((todos == true) &&(algum == true)) ? true : false);
    }
}

void elevador__passar_tempo(void)
{
    {
        bool chave;
        bool modo;
        bool aguarda;
        int32_t pav;
        configuracao__DIRECOES mov;
        bool cancelar;
        
        cabine_movimento__consultar_manutencao(&chave, &modo, &aguarda);
        if(modo == true)
        {
            painel_pedidos__avancar_piscadas_manutencao();
            cabine_movimento__avancar_tempo_porta(false);
        }
        else
        {
            cabine_movimento__consultar_estado(&pav, &mov);
            cancelar = false;
            if((mov) != (configuracao__parado))
            {
                elevador__verificar_expiracao_externa(&cancelar);
            }
            cabine_movimento__avancar_tempo_porta(cancelar);
            painel_pedidos__avancar_tempo_botoes();
        }
    }
    {
        int32_t novo_abrir;
        int32_t novo_fechar;
        
        elevador__reduzir_pisca(elevador__piscando_abrir, &novo_abrir);
        elevador__reduzir_pisca(elevador__piscando_fechar, &novo_fechar);
        elevador__piscando_abrir = novo_abrir;
        elevador__piscando_fechar = novo_fechar;
    }
}

void elevador__inserir_chave(void)
{
    {
        int32_t pav;
        configuracao__DIRECOES mov;
        
        cabine_movimento__consultar_estado(&pav, &mov);
        cabine_movimento__inserir_chave_manutencao();
        if(mov == configuracao__parado)
        {
            painel_pedidos__cancelar_todos();
        }
    }
}

void elevador__pressionar_interno(int32_t alvo)
{
    {
        bool chave;
        bool modo;
        bool aguarda;
        
        cabine_movimento__consultar_manutencao(&chave, &modo, &aguarda);
        if(modo == true)
        {
            painel_pedidos__piscar_interno(alvo);
        }
        else
        {
            painel_pedidos__registrar_interno(alvo);
        }
    }
}

void elevador__pressionar_externo_subida(int32_t alvo)
{
    {
        bool chave;
        bool modo;
        bool aguarda;
        
        cabine_movimento__consultar_manutencao(&chave, &modo, &aguarda);
        if(modo == true)
        {
            painel_pedidos__piscar_subida(alvo);
        }
        else
        {
            painel_pedidos__registrar_externo_subida(alvo);
        }
    }
}

void elevador__pressionar_externo_descida(int32_t alvo)
{
    {
        bool chave;
        bool modo;
        bool aguarda;
        
        cabine_movimento__consultar_manutencao(&chave, &modo, &aguarda);
        if(modo == true)
        {
            painel_pedidos__piscar_descida(alvo);
        }
        else
        {
            painel_pedidos__registrar_externo_descida(alvo);
        }
    }
}

void elevador__pressionar_abrir(void)
{
    {
        bool chave;
        bool modo;
        bool aguarda;
        int32_t pav;
        configuracao__DIRECOES mov;
        configuracao__PORTAS estado_porta_lido;
        int32_t tempo;
        configuracao__DIRECOES sentido;
        bool retida;
        bool pi;
        bool ps;
        bool pd;
        bool vi;
        bool vs;
        bool vd;
        
        cabine_movimento__consultar_manutencao(&chave, &modo, &aguarda);
        if(modo == true)
        {
            elevador__piscando_abrir = 4;
        }
        else
        {
            cabine_movimento__consultar_estado(&pav, &mov);
            cabine_movimento__consultar_porta(&estado_porta_lido, &tempo);
            if((mov == configuracao__parado) &&
            (estado_porta_lido == configuracao__fechada))
            {
                cabine_movimento__consultar_controle(&sentido, &retida);
                painel_pedidos__consultar_pedidos(pav, &pi, &ps, &pd, &vi, &vs, &vd);
                cabine_movimento__abrir_porta(ps, pd);
                if(((pi == true) ||
                    (((ps == true) &&
                            ((sentido) != (configuracao__descendo))))) ||
                (((pd == true) &&
                        ((sentido) != (configuracao__subindo)))))
                {
                    painel_pedidos__atender_pedidos_andar(pav, sentido);
                }
            }
        }
    }
}

void elevador__pressionar_fechar(void)
{
    {
        bool chave;
        bool modo;
        bool aguarda;
        int32_t pav;
        configuracao__DIRECOES mov;
        configuracao__PORTAS estado_porta_lido;
        int32_t tempo;
        configuracao__DIRECOES sentido;
        bool retida;
        
        cabine_movimento__consultar_manutencao(&chave, &modo, &aguarda);
        if(modo == true)
        {
            elevador__piscando_fechar = 4;
        }
        else
        {
            cabine_movimento__consultar_estado(&pav, &mov);
            cabine_movimento__consultar_porta(&estado_porta_lido, &tempo);
            cabine_movimento__consultar_controle(&sentido, &retida);
            if(((mov == configuracao__parado) &&
                (estado_porta_lido == configuracao__aberta)) &&
            (retida == false))
            {
                cabine_movimento__fechar_porta();
            }
        }
    }
}

void elevador__reduzir_pisca(int32_t valor, int32_t *novo)
{
    if((valor) > (0))
    {
        (*novo) = valor-1;
    }
    else
    {
        (*novo) = 0;
    }
}

void elevador__decidir_passo(int32_t *acao)
{
    {
        int32_t pav;
        configuracao__DIRECOES mov;
        configuracao__DIRECOES sentido;
        bool retida;
        configuracao__PORTAS estado_porta_lido;
        int32_t tempo;
        int32_t peso_lido;
        bool sobrecarga;
        bool pi;
        bool ps;
        bool pd;
        bool vi;
        bool vs;
        bool vd;
        int32_t viz_acima;
        int32_t viz_abaixo;
        bool compativel;
        int32_t sentinela;
        int32_t distancia_acima;
        int32_t distancia_abaixo;
        
        cabine_movimento__consultar_estado(&pav, &mov);
        if(mov == configuracao__subindo)
        {
            (*acao) = 1;
        }
        else if(mov == configuracao__descendo)
        {
            (*acao) = 2;
        }
        else
        {
            cabine_movimento__consultar_porta(&estado_porta_lido, &tempo);
            cabine_movimento__consultar_controle(&sentido, &retida);
            painel_pedidos__consultar_pedidos(pav, &pi, &ps, &pd, &vi, &vs, &vd);
            compativel = ((((pi == true) ||(((ps == true) &&((sentido) != (configuracao__descendo))))) ||(((pd == true) &&((sentido) != (configuracao__subindo))))) ? true : false);
            if(estado_porta_lido == configuracao__aberta)
            {
                if(compativel == true)
                {
                    (*acao) = 3;
                }
                else if(retida == false)
                {
                    (*acao) = 4;
                }
                else
                {
                    (*acao) = 0;
                }
            }
            else
            {
                elevador__buscar_acima(pav, &viz_acima);
                elevador__buscar_abaixo(pav, &viz_abaixo);
                sentinela = configuracao__andar_maximo+1;
                distancia_acima = viz_acima-pav;
                distancia_abaixo = pav-viz_abaixo;
                if(((((pi == false) &&
                            (ps == false)) &&
                        (pd == false)) &&
                    (viz_acima == sentinela)) &&
                (viz_abaixo == -1))
                {
                    (*acao) = 5;
                }
                else if(compativel == true)
                {
                    (*acao) = 6;
                }
                else
                {
                    cabine_movimento__consultar_peso(&peso_lido, &sobrecarga);
                    if(sobrecarga == true)
                    {
                        (*acao) = 0;
                    }
                    else if((((sentido == configuracao__subindo) &&
                            (viz_acima == sentinela))) ||
                    (((sentido == configuracao__descendo) &&
                            (viz_abaixo == -1))))
                    {
                        (*acao) = 7;
                    }
                    else if((sentido == configuracao__subindo) ||
                    ((((sentido == configuracao__parado) &&
                                ((pav) < (configuracao__andar_maximo))) &&
                            ((((pav == 0) ||
                                        (viz_abaixo == -1)) ||
                                    ((((viz_acima) <= (configuracao__andar_maximo)) &&
                                            ((distancia_acima) <= (distancia_abaixo)))))))))
                    {
                        (*acao) = 8;
                    }
                    else
                    {
                        (*acao) = 9;
                    }
                }
            }
        }
    }
}

void elevador__parametros_movimento(int32_t pav, configuracao__DIRECOES mov, bool *compativel, bool *adiante)
{
    {
        int32_t proximo;
        bool pi;
        bool ps;
        bool pd;
        bool vi;
        bool vs;
        bool vd;
        int32_t vizinho;
        
        if(mov == configuracao__subindo)
        {
            proximo = pav+1;
            painel_pedidos__consultar_pedidos(proximo, &pi, &ps, &pd, &vi, &vs, &vd);
            (*compativel) = (((pi == true) ||(ps == true)) ? true : false);
            elevador__buscar_acima(proximo, &vizinho);
            (*adiante) = (((vizinho) <= (configuracao__andar_maximo)) ? true : false);
        }
        else
        {
            proximo = pav-1;
            painel_pedidos__consultar_pedidos(proximo, &pi, &ps, &pd, &vi, &vs, &vd);
            (*compativel) = (((pi == true) ||(pd == true)) ? true : false);
            elevador__buscar_abaixo(proximo, &vizinho);
            (*adiante) = (((vizinho) >= (0)) ? true : false);
        }
    }
}

void elevador__preparar_parametros_passo(int32_t acao, bool *pc, bool *pa, bool *ps, bool *pd)
{
    {
        int32_t pav;
        configuracao__DIRECOES mov;
        bool pi;
        bool vi;
        bool vs;
        bool vd;
        
        cabine_movimento__consultar_estado(&pav, &mov);
        painel_pedidos__consultar_pedidos(pav, &pi, ps, pd, &vi, &vs, &vd);
        if(acao == 1)
        {
            elevador__parametros_movimento(pav, configuracao__subindo, pc, pa);
        }
        else if(acao == 2)
        {
            elevador__parametros_movimento(pav, configuracao__descendo, pc, pa);
        }
        else
        {
            (*pc) = false;
            (*pa) = false;
        }
    }
}

void elevador__passo(void)
{
    {
        int32_t acao;
        int32_t pav;
        configuracao__DIRECOES mov;
        bool chave;
        bool modo;
        bool aguarda;
        configuracao__DIRECOES sentido;
        bool retida;
        bool pc;
        bool pa;
        bool ps;
        bool pd;
        
        elevador__decidir_passo(&acao);
        cabine_movimento__consultar_estado(&pav, &mov);
        cabine_movimento__consultar_manutencao(&chave, &modo, &aguarda);
        cabine_movimento__consultar_controle(&sentido, &retida);
        elevador__preparar_parametros_passo(acao, &pc, &pa, &ps, &pd);
        cabine_movimento__executar_acao_cabine(acao, pc, pa, ps, pd);
        if((((acao == 1) ||
                (acao == 2))) &&
        (aguarda == true))
        {
            painel_pedidos__cancelar_todos();
        }
        else if((acao == 3) ||
        (acao == 6))
        {
            painel_pedidos__atender_pedidos_andar(pav, sentido);
        }
    }
}

void elevador__consultar_leds_porta(bool *led_abrir, bool *led_fechar)
{
    (*led_abrir) = (((elevador__piscando_abrir == 4) ||(elevador__piscando_abrir == 2)) ? true : false);
    (*led_fechar) = (((elevador__piscando_fechar == 4) ||(elevador__piscando_fechar == 2)) ? true : false);
}

void elevador__consultar_visores(int32_t *pavimento_exibido, configuracao__DIRECOES *direcao_exibida, bool *aviso_manutencao_interno, bool *aviso_manutencao_externo, bool *aviso_sobrecarga_interno, bool *aviso_porta_externo)
{
    {
        bool chave;
        bool modo;
        bool aguarda;
        int32_t peso_lido;
        bool sobrecarga;
        configuracao__PORTAS estado_porta_lido;
        int32_t tempo;
        
        cabine_movimento__consultar_estado(pavimento_exibido, direcao_exibida);
        cabine_movimento__consultar_manutencao(&chave, &modo, &aguarda);
        (*aviso_manutencao_interno) = modo;
        (*aviso_manutencao_externo) = modo;
        cabine_movimento__consultar_peso(&peso_lido, &sobrecarga);
        (*aviso_sobrecarga_interno) = sobrecarga;
        cabine_movimento__consultar_porta(&estado_porta_lido, &tempo);
        (*aviso_porta_externo) = (((tempo) > (120)) ? true : false);
    }
}

void elevador__consultar_piscadas_porta(int32_t *pisca_abrir, int32_t *pisca_fechar)
{
    (*pisca_abrir) = elevador__piscando_abrir;
    (*pisca_fechar) = elevador__piscando_fechar;
}

