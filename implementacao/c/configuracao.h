#ifndef _configuracao_h
#define _configuracao_h

#include <stdint.h>
#include <stdbool.h>
#ifdef __cplusplus
extern "C" {
#endif /* __cplusplus */


/* Clause SETS */
typedef enum
{
    configuracao__subindo,
    configuracao__descendo,
    configuracao__parado
    
} configuracao__DIRECOES;
#define configuracao__DIRECOES__max 3
typedef enum
{
    configuracao__aberta,
    configuracao__fechada
    
} configuracao__PORTAS;
#define configuracao__PORTAS__max 2

/* Clause CONCRETE_CONSTANTS */
/* Basic constants */
#define configuracao__peso_maximo 450
#define configuracao__andar_maximo 4
/* Array and record constants */



/* Clause CONCRETE_VARIABLES */

extern void configuracao__INITIALISATION(void);


#ifdef __cplusplus
}
#endif /* __cplusplus */


#endif /* _configuracao_h */
