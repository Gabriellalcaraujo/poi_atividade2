#!/usr/bin/env bash
# Roda DENTRO da VM. Registra, a cada 5 s, réplicas, uso e requests/limits dos Pods de um Deployment.
# Uso: ./coleta-k8s.sh saida.csv segundos deployment
OUT=$1; SECS=${2:-120}; APP=$3
echo "ts,pod,cpu_m,mem_mi,cpu_req,mem_req,cpu_lim,mem_lim,replicas_prontas" > "$OUT"
end=$(( $(date +%s) + SECS ))
while [ "$(date +%s)" -lt "$end" ]; do
  ts=$(date +%s)
  reps=$(kubectl get deploy "$APP" -o jsonpath='{.status.readyReplicas}')
  kubectl top pods -l app="$APP" --no-headers 2>/dev/null | while read -r pod cpu mem; do
    res=$(kubectl get pod "$pod" -o jsonpath='{.spec.containers[0].resources.requests.cpu},{.spec.containers[0].resources.requests.memory},{.spec.containers[0].resources.limits.cpu},{.spec.containers[0].resources.limits.memory}' 2>/dev/null)
    echo "$ts,$pod,${cpu%m},${mem%Mi},$res,${reps:-0}" >> "$OUT"
  done
  sleep 5
done
