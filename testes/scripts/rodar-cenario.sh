#!/usr/bin/env bash
# Roda na máquina local. Executa um cenário: monitor da VM + coleta do cluster + k6.
# Uso: ./rodar-cenario.sh NOME DEPLOYMENT URL RATE [DURACAO]
set -e
NOME=$1; APP=$2; URL=$3; RATE=$4; DUR=${5:-60s}
VM="ssh -p 2226 ubuntu@150.165.85.77"
RES=~/resultados-poi
REPO=~/poi_atividade2
mkdir -p "$RES"
$VM "cd ~/poi_atividade2 && mkdir -p testes/resultados && \
  (nohup bash vm/monitor.sh testes/resultados/$NOME-monitor.csv 80 >/dev/null 2>&1 </dev/null &) && \
  (nohup bash testes/scripts/coleta-k8s.sh testes/resultados/$NOME-k8s.csv 90 $APP >/dev/null 2>&1 </dev/null &)"
sleep 5
k6 run -q -e URL="$URL" -e RATE="$RATE" -e DURATION="$DUR" -e OUT="$RES/$NOME.json" "$REPO/load/load-test.js" 2>&1 | grep -E 'rate=|thr=' || true
sleep 25
scp -q -P 2226 "ubuntu@150.165.85.77:~/poi_atividade2/testes/resultados/$NOME-{monitor,k8s}.csv" "$RES/"
echo "ok: $NOME"
