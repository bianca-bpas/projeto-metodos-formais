# Provas da implementação — 2026-12-08

Fontes de `implementacao/`, identificadas em `fontes.sha256`. Base nova `validacao_implementacao_20261208`, Atelier B 24.04.2, provador nativo.

Resultado: **2.255/2.387 obrigações demonstradas (94,47%), 132 pendentes**. Tipagem e geração de obrigações passaram nos oito componentes. Ver `resultado.txt`.

- `configuracao`: 0/0; `configuracao_i`: 3/3.
- `cabine_movimento`: 148/148; `cabine_movimento_i`: 642/642.
- `painel_pedidos`: 377/377; `painel_pedidos_i`: 582/629 (47 pendentes).
- `elevador`: 132/132; `elevador_i`: 371/456 (85 pendentes).

`executar.batch` cria a base, adiciona as fontes, gera obrigações e solicita prova de nível 3. A tentativa de nível 3 do painel foi interrompida após vários minutos na operação do histórico; o erro de prova no fim de `execucao.log` corresponde a essa interrupção. `concluir.batch` regenerou e executou nível 1 para painel implementado e controlador abstrato/concreto, encerrando normalmente. Os logs locais estão nesta pasta, ignorados pelo Git; o resumo e os lotes são versionáveis. Os caminhos do primeiro lote devem ser ajustados se o repositório mudar de local; para repetir na mesma base, omitir sua criação e cadastro.

Não foram executados provadores externos nesta rodada. Não foi repetida a geração de C nem a análise B0. Pendências não são contraexemplos, mas impedem afirmar refinamento integralmente demonstrado. As provas de segurança/refinamento não demonstram justiça temporal nem menor percurso global do HLR-010. Os testes C estão em `verificacao/c/`.
