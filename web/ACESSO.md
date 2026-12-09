# Acesso à simulação compartilhada

Endereço público: https://uninvited-pod-graveness.ngrok-free.dev

| Tela | Link | Código |
| --- | --- | --- |
| Celulares e animação | https://uninvited-pod-graveness.ngrok-free.dev | ddd550ab |
| Painel da cabine | https://uninvited-pod-graveness.ngrok-free.dev/cabine | d5ed6ebf08d5 |

Os códigos são compartilhados entre as telas indicadas. A simulação só fica disponível enquanto o servidor local e o túnel ngrok estiverem em execução.

## Como iniciar o programa

Requisitos: Python 3.10+, compilador C (`cc`) e ngrok instalado e autenticado na conta gratuita.

1. Abra um terminal e inicie o túnel:

   ```sh
   ngrok http 8080
   ```

2. Em outro terminal, na pasta do projeto, inicie o servidor:

   ```sh
   cd /home/araujo/Projetos/elevador/projeto-metodos-formais
   export ELEVADOR_CODIGO_PAVIMENTO='ddd550ab'
   export ELEVADOR_CODIGO_CABINE='d5ed6ebf08d5'
   export ELEVADOR_ORIGEM='https://uninvited-pod-graveness.ngrok-free.dev'
   python3 -m web.server --port 8080
   ```

3. Abra o endereço público acima nos celulares e no painel da cabine. Use o código correspondente da tabela.

Mantenha os dois terminais e o computador ligados durante a demonstração. Encerre os processos com `Ctrl+C`. Para acessar só no computador, execute o servidor sem definir `ELEVADOR_ORIGEM` e abra http://localhost:8080; mantenha as duas variáveis de código definidas. O túnel público deixa de funcionar quando o computador ou qualquer um dos processos é desligado.
