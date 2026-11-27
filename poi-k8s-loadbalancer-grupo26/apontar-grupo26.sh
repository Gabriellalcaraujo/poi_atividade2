#!/usr/bin/env bash
# Aponta os pools do grupo 26 (portas 8026/8126/8226 do LB) para a VM atual 10.5.10.3
# nos NodePorts 30081/30082/30083 e libera essas portas no sg-grupo26.
# Só toca em recursos do grupo 26. Remove os membros antigos (10.5.9.99) só se a VM nova responder.
set -e
os=~/.venv-openstack/bin/openstack
VM=10.5.10.3

wait_lb() {
  for i in $(seq 1 30); do
    s=$($os loadbalancer show 57c2b14a-b746-4f34-8719-d0627e409609 -f value -c provisioning_status)
    [ "$s" = "ACTIVE" ] && return 0
    echo "  LB em $s, aguardando..."; sleep 5
  done
  echo "LB não voltou para ACTIVE"; exit 1
}

echo "=== Security group: liberar 30082 e 30083 para a rede do LB ==="
for port in 30082 30083; do
  $os security group rule create sg-grupo26 --ingress --protocol tcp --dst-port $port --remote-ip 10.5.8.0/22 -f value -c id \
    || echo "  regra $port já existe?"
done

echo "=== Adicionar membros ==="
for par in pool-cpu-grupo26:30081 pool-mem-grupo26:30082 pool-io-grupo26:30083; do
  pool=${par%%:*}; port=${par##*:}
  wait_lb
  echo "-> $pool: $VM:$port"
  $os loadbalancer member create $pool --name vm-k8s-grupo26 --address $VM --protocol-port $port -f value -c id
done
wait_lb

echo "=== Estado final ==="
for pool in pool-cpu-grupo26 pool-mem-grupo26 pool-io-grupo26; do
  echo "--- $pool"
  $os loadbalancer member list $pool -c name -c address -c protocol_port -c provisioning_status
done

testar() {
  for lp in 8026 8126 8226; do
    printf "  %s:" $lp
    for i in 1 2 3 4; do printf " %s" "$(curl -s -m8 -o /dev/null -w '%{http_code}' http://150.165.85.77:$lp/health)"; done
    echo
  done
}

echo "=== Teste externo (com membros antigos ainda no pool) ==="
sleep 10
testar | tee /tmp/teste1.txt

echo "=== Remover membros antigos 10.5.9.99 se a VM nova respondeu ==="
for par in pool-cpu-grupo26:8026 pool-mem-grupo26:8126 pool-io-grupo26:8226; do
  pool=${par%%:*}; lp=${par##*:}
  if grep "^  $lp:" /tmp/teste1.txt | grep -q 200; then
    for m in $($os loadbalancer member list $pool -f value -c id -c address | awk '$2=="10.5.9.99"{print $1}'); do
      wait_lb
      echo "-> removendo $m (10.5.9.99) de $pool"
      $os loadbalancer member delete $pool $m
    done
  else
    echo "-> $pool: VM nova não respondeu na porta $lp, mantendo membro antigo"
  fi
done
wait_lb
rm -f /tmp/teste1.txt

echo "=== Estado final dos pools ==="
for pool in pool-cpu-grupo26 pool-mem-grupo26 pool-io-grupo26; do
  echo "--- $pool"
  $os loadbalancer member list $pool -c address -c protocol_port -c provisioning_status
done

echo "=== Teste externo final ==="
sleep 5
testar
echo FIM
