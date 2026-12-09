#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

usage() {
  echo "Uso: $0 [--publico|--local]" >&2
  exit 2
}

[[ $# -le 1 ]] || usage
mode="${1:---publico}"
[[ "$mode" == --publico || "$mode" == --local ]] || usage

port="${ELEVADOR_PORTA:-8080}"
[[ "$port" =~ ^[0-9]+$ ]] && (( port >= 1 && port <= 65535 )) || {
  echo 'ELEVADOR_PORTA deve ser um número entre 1 e 65535.' >&2
  exit 2
}

command -v python3 >/dev/null || { echo 'Python 3 não encontrado.' >&2; exit 1; }
command -v cc >/dev/null || { echo 'Compilador C não encontrado.' >&2; exit 1; }

# A tabela de web/ACESSO.md é a fonte dos códigos da demonstração.
read_code() {
  awk -F '|' -v target="$1" '
    { label=$2; code=$4; gsub(/^[[:space:]]+|[[:space:]]+$/, "", label); gsub(/^[[:space:]]+|[[:space:]]+$/, "", code) }
    label == target { print code; exit }
  ' web/ACESSO.md
}
export ELEVADOR_CODIGO_PAVIMENTO="${ELEVADOR_CODIGO_PAVIMENTO:-$(read_code 'Celulares e animação')}"
export ELEVADOR_CODIGO_CABINE="${ELEVADOR_CODIGO_CABINE:-$(read_code 'Painel da cabine')}"
if [[ -z "$ELEVADOR_CODIGO_PAVIMENTO" || -z "$ELEVADOR_CODIGO_CABINE" || "$ELEVADOR_CODIGO_PAVIMENTO" == "$ELEVADOR_CODIGO_CABINE" ]]; then
  echo 'Defina dois códigos diferentes na tabela de web/ACESSO.md ou nas variáveis de ambiente.' >&2
  exit 1
fi

if [[ "$mode" == --local ]]; then
  unset ELEVADOR_ORIGEM
  exec python3 -m web.server --port "$port"
fi

export ELEVADOR_ORIGEM="${ELEVADOR_ORIGEM:-https://uninvited-pod-graveness.ngrok-free.dev}"
if command -v ngrok >/dev/null; then
  ngrok_bin="$(command -v ngrok)"
elif [[ -x web/build/ngrok ]]; then
  ngrok_bin="$PWD/web/build/ngrok"
else
  echo 'ngrok não encontrado. Instale-o ou use --local.' >&2
  exit 1
fi

server_pid=''
tunnel_pid=''
cleanup() {
  [[ -z "$tunnel_pid" ]] || kill "$tunnel_pid" 2>/dev/null || true
  [[ -z "$server_pid" ]] || kill "$server_pid" 2>/dev/null || true
  [[ -z "$tunnel_pid" ]] || wait "$tunnel_pid" 2>/dev/null || true
  [[ -z "$server_pid" ]] || wait "$server_pid" 2>/dev/null || true
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

python3 -m web.server --port "$port" &
server_pid=$!
"$ngrok_bin" http "$port" --url "$ELEVADOR_ORIGEM" --log stdout --log-level info &
tunnel_pid=$!
echo "Acesso público: $ELEVADOR_ORIGEM"
wait -n "$server_pid" "$tunnel_pid"
