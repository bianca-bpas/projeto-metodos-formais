# Acesso à simulação compartilhada

Endereço público: https://uninvited-pod-graveness.ngrok-free.dev

| Tela | Link | Código |
| --- | --- | --- |
| Celulares e animação | https://uninvited-pod-graveness.ngrok-free.dev | ddd550ab |
| Painel da cabine | https://uninvited-pod-graveness.ngrok-free.dev/cabine | d5ed6ebf08d5 |

Os códigos são compartilhados entre as telas indicadas. A simulação só fica disponível enquanto o servidor local e o túnel ngrok estiverem em execução.

## Como iniciar o programa

Requisitos: Python 3.10+, compilador C (`cc`) e ngrok instalado e autenticado na conta gratuita.

Na raiz do projeto, execute um único comando para iniciar o servidor e o túnel:

```sh
./iniciar-servidor.sh
```

O script lê os códigos diretamente da tabela desta página e usa o endereço HTTPS acima. Para usar somente no computador:

```sh
./iniciar-servidor.sh --local
```

Abra o endereço público acima nos celulares e no painel da cabine. Use o código correspondente da tabela. As variáveis `ELEVADOR_CODIGO_PAVIMENTO`, `ELEVADOR_CODIGO_CABINE`, `ELEVADOR_ORIGEM` e `ELEVADOR_PORTA` podem ser definidas antes de executar o script.

Mantenha o terminal e o computador ligados durante a demonstração. Encerre os processos com `Ctrl+C`. No modo local, abra http://localhost:8080. O túnel público deixa de funcionar quando o computador ou qualquer um dos processos é desligado.
