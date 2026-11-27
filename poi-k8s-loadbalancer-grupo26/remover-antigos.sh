#!/usr/bin/env bash
# Remove dos pools do grupo 26 os membros antigos 10.5.9.99 (VM fora do ar),
# que fazem cada requisição via LB demorar ~3s. Não toca em nada de outros grupos.
set -e
os=~/.venv-openstack/bin/openstack

wait_lb() {
  for i in $(seq 1 60); do
    s=$($os loadbalancer show 57c2b14a-b746-4f34-8719-d0627e409609 -f value -c provisioning_status)
    [ "$s" = "ACTIVE" ] && return 0
    echo "  LB em $s, aguardando..."; sleep 5
  done
  echo "LB não voltou para ACTIVE"; exit 1
}

for pool in pool-cpu-grupo26 pool-mem-grupo26 pool-io-grupo26; do
  for m in $($os loadbalancer member list $pool -f value -c id -c address | awk '$2=="10.5.9.99"{print $1}'); do
    wait_lb
    echo "-> removendo $m (10.5.9.99) de $pool"
    $os loadbalancer member delete $pool $m
  done
done
wait_lb

for pool in pool-cpu-grupo26 pool-mem-grupo26 pool-io-grupo26; do
  echo "--- $pool"
  $os loadbalancer member list $pool -c address -c protocol_port -c provisioning_status
done
for p in 8026 8126 8226; do
  curl -s -o /dev/null -w "$p: HTTP %{http_code} em %{time_total}s\n" http://150.165.85.77:$p/health
done
echo FIM
