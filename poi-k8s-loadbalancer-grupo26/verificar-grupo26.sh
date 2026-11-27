#!/usr/bin/env bash
# Somente leitura: listeners, pools, membros e health monitors do grupo 26.
os=~/.venv-openstack/bin/openstack
for l in ssh-grupo26 app-cpu-grupo26 app-mem-grupo26 app-io-grupo26; do
  echo "=== listener $l ==="
  $os loadbalancer listener show $l -c protocol -c protocol_port -c default_pool_id -c provisioning_status -c operating_status
  pool=$($os loadbalancer listener show $l -f value -c default_pool_id)
  [ -z "$pool" ] || [ "$pool" = "None" ] && continue
  $os loadbalancer pool show $pool -c name -c protocol -c healthmonitor_id -c provisioning_status -c operating_status
  echo "membros:"
  $os loadbalancer member list $pool -c id -c address -c protocol_port -c provisioning_status -c operating_status
  hm=$($os loadbalancer pool show $pool -f value -c healthmonitor_id)
  [ -n "$hm" ] && [ "$hm" != "None" ] && $os loadbalancer healthmonitor show $hm -c type -c url_path -c delay -c expected_codes
done
