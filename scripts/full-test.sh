#!/bin/bash
# Full check: cluster, containers, APIs, and one real instance.
source /etc/kolla/admin-openrc.sh
O=~/os-venv/bin/openstack; VIP=192.168.83.100; P=0; F=0
ok() { if [ "$2" = "$3" ]; then echo "PASS  $1"; P=$((P+1)); else echo "FAIL  $1 (got '$2', want '$3')"; F=$((F+1)); fi; }
H=$(~/health.sh 2>/dev/null)
ok "VIP on exactly one controller" "$(grep -c '^VIP on' <<<"$H")" 1
ok "Database cluster" "$(grep -c 'Galera size: 3 ' <<<"$H")" 1
ok "RabbitMQ cluster" "$(grep -c 'nodes: 3 ' <<<"$H")" 1
ok "Nova services" "$(grep -c 'up: 7 ' <<<"$H")" 1
ok "Network agents" "$(grep -c 'alive: 13 ' <<<"$H")" 1
for h in ctl1 ctl2 ctl3 compute1; do
  ok "Containers on $h" "$({ ssh -n $h 'sudo docker ps -a --format "{{.Status}}"' || echo Exited; } | grep -cE 'unhealthy|Exited|Restarting')" 0
done
for x in "Keystone 5000/v3" "Glance 9292/healthcheck" "Nova 8774/" "Neutron 9696/" "Placement 8780/"; do
  set -- $x; ok "$1 API through the VIP" "$(curl -s -o /dev/null -m 10 -w '%{http_code}' http://$VIP:$2 | grep -cE '^(200|300)$')" 1
done
ok "Dashboard through the VIP" "$(curl -sL -o /dev/null -m 60 -w '%{http_code}' http://$VIP/)" 200
IMG=cirros-0.6.3-x86_64-disk.img
if ! $O image show cirros >/dev/null 2>&1; then
  [ -s ~/$IMG ] || curl -sfL -o ~/$IMG https://download.cirros-cloud.net/0.6.3/$IMG
  $O image create cirros --disk-format qcow2 --container-format bare --file ~/$IMG >/dev/null
fi
$O flavor show demo-tiny >/dev/null 2>&1 || $O flavor create demo-tiny --ram 256 --disk 1 --vcpus 1 >/dev/null
$O network show demo-net >/dev/null 2>&1 || $O network create demo-net >/dev/null
$O subnet show demo-subnet >/dev/null 2>&1 || $O subnet create demo-subnet --network demo-net --subnet-range 10.10.10.0/24 >/dev/null
$O security group show demo-sg >/dev/null 2>&1 || { $O security group create demo-sg >/dev/null; $O security group rule create --protocol icmp demo-sg >/dev/null; }
$O server show demo-vm >/dev/null 2>&1 || $O server create demo-vm --image cirros --flavor demo-tiny --network demo-net --security-group demo-sg --wait >/dev/null
ok "Instance demo-vm is running" "$($O server show demo-vm -f value -c status 2>/dev/null)" ACTIVE
IP=$($O server show demo-vm -f json -c addresses 2>/dev/null | grep -oE '10\.10\.10\.[0-9]+' | head -1)
NS=qdhcp-$($O network show demo-net -f value -c id); R=0; W=none
for i in $(seq 12); do
  for h in ctl1 ctl2 ctl3; do
    [ -n "$IP" ] && ssh -n $h "sudo ip netns exec $NS ping -c 3 -W 2 $IP" >/dev/null 2>&1 && { R=1; W=$h; break 2; }
  done; sleep 10
done
ok "Instance answers ping ($IP from $W)" $R 1
echo "===== $P passed, $F failed ====="
