#!/usr/bin/env bash
# Verificações somente leitura do LB compartilhado e da VM do grupo 26.
# Uso: source ~/Downloads/Provisionamento-openrc.sh && bash verificar-lb.sh
os=~/.venv-openstack/bin/openstack
LB=57c2b14a-b746-4f34-8719-d0627e409609

echo "=== LB ==="
$os loadbalancer show $LB -c name -c provisioning_status -c operating_status -c vip_address

echo "=== Listeners do LB (porta -> pool) ==="
$os loadbalancer listener list --loadbalancer $LB -c name -c protocol_port -c default_pool_id -c provisioning_status -c operating_status

echo "=== Membros dos pools da atividade 5 ==="
for p in c336436d-7bea-473f-a92d-fd57024d02f2 8333ab10-bed4-44f9-8324-a7f6e37b7c18 794e6d3f-0803-4447-ac0d-b9ba852b5f22; do
  echo "--- pool $p"
  $os loadbalancer pool show $p -c name -c protocol -c lb_algorithm -c healthmonitor_id
  $os loadbalancer member list $p -c name -c address -c protocol_port -c operating_status
done

echo "=== Pools que já apontam para 10.5.10.3 (VM atual) ==="
for p in $($os loadbalancer pool list --loadbalancer $LB -f value -c id); do
  $os loadbalancer member list $p -f value -c address -c protocol_port | grep -q "^10.5.10.3 " && \
    echo "$p: $($os loadbalancer member list $p -f value -c address -c protocol_port | tr '\n' ' ')"
done

echo "=== VMs ==="
$os server show vm-k8s-grupo26 -c status -c addresses -c security_groups -c key_name
$os server show vm-atividade5-k8s -c status -c addresses -c key_name 2>&1

echo "=== Regras do(s) security group(s) da VM atual ==="
for sg in $($os port list --server vm-k8s-grupo26 -f value -c ID | xargs -I{} $os port show {} -f value -c security_group_ids | tr -d "[]',"); do
  echo "--- SG $sg"
  $os security group rule list $sg -c "IP Protocol" -c "Port Range" -c "IP Range" -c Direction
done
