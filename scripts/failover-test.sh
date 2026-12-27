#!/bin/bash
# Powers off the controller that holds the VIP and measures the recovery time.
source /etc/kolla/admin-openrc.sh
VIP=192.168.83.100
D=~/results/$(date +%Y%m%d-%H%M%S); mkdir -p "$D"
has_vip() { ssh -n -o BatchMode=yes -o ConnectTimeout=2 "$1" "ip -4 a show ens33" 2>/dev/null | grep -q "$VIP/"; }
OLD=""; for h in ctl1 ctl2 ctl3; do has_vip $h && OLD=$h; done
case "$OLD" in
  ctl2|ctl3) echo "VIP holder: $OLD" ;;
  *) echo "STOP: VIP is on '$OLD'. Nothing was powered off."; exit 1 ;;
esac
TOKEN=$(~/os-venv/bin/openstack token issue -f value -c id) || { echo "STOP: login failed"; exit 1; }
H=$(~/health.sh 2>/dev/null)
for want in 'Galera size: 3 of 3' 'RabbitMQ nodes: 3 of 3' 'Nova services up: 7 of 7' 'Network agents alive: 13 of 13'; do
  grep -qxF "$want" <<<"$H" || { echo "STOP: expected '$want'. Nothing was powered off."; exit 1; }
done
[ "$(grep '^VIP on: ' <<<"$H")" = "VIP on: $OLD" ] || { echo "STOP: the VIP moved or is on more than one controller. Nothing was powered off."; exit 1; }
probe() { while :; do t=$(date +%s.%3N); c=$(curl -s -o /dev/null -m 2 -w '%{http_code}' -H "X-Auth-Token: $TOKEN" "$2"); echo "$t $c"; sleep 0.5; done >> "$D/$1.log"; }
probe keystone http://$VIP:5000/v3 & P1=$!
probe nova http://$VIP:8774/v2.1/servers & P2=$!
trap 'kill $P1 $P2 2>/dev/null' EXIT
echo "Checking 10 seconds of normal traffic..."; sleep 10
if [ ! -s "$D/nova.log" ] || awk '$2!=200{b=1} END{exit !b}' "$D/keystone.log" "$D/nova.log"; then
  echo "STOP: the API is not healthy before the test. Nothing was powered off."; tail -3 "$D"/*.log; exit 1
fi
has_vip "$OLD" || { echo "STOP: the VIP moved. Nothing was powered off."; exit 1; }
T0=$(date +%s.%3N); echo "$(date +%T) POWER OFF $OLD"
timeout 5 ssh -n $OLD "sudo sh -c 'echo 1 > /proc/sys/kernel/sysrq; echo o > /proc/sysrq-trigger'" >/dev/null 2>&1 &
NEW=""; TV=""
while [ -z "$NEW" ] && awk -v a=$T0 -v b=$(date +%s) 'BEGIN{exit !(b-a<60)}'; do
  for h in ctl1 ctl2 ctl3; do [ $h = $OLD ] || { has_vip $h && { NEW=$h; TV=$(date +%s.%3N); break; }; }; done; sleep 0.2
done
echo "$(date +%T) VIP now on: ${NEW:-NOWHERE}"; echo "Watching the API until 2 minutes after the power-off..."
while awk -v a=$T0 -v b=$(date +%s) 'BEGIN{exit !(b-a<120)}'; do sleep 1; done
{ echo "===== FAILOVER RESULT ====="; echo "Powered off: $OLD   New VIP holder: ${NEW:-NONE}"
  [ -n "$TV" ] && awk -v a=$T0 -v b=$TV 'BEGIN{printf "VIP moved after: %.1f s\n", b-a}'
  for s in keystone nova; do
    awk -v t0=$T0 -v s=$s '$1>=t0{n++; if($2!=200){f++; g=0} else if(f&&!g) g=$1}
     END{if(!f) printf "%s: 0 of %d requests failed\n",s,n; else if(!g) printf "%s: NOT recovered (%d of %d failed)\n",s,f,n; else printf "%s: back after %.1f s (%d of %d requests failed)\n",s,g-t0,f,n}' "$D/$s.log"
  done; } | tee "$D/result.txt"
echo "Saved in $D"
