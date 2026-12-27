#!/bin/bash
# One-screen health check of the whole cluster. Run on ctl1.
source /etc/kolla/admin-openrc.sh
O=~/os-venv/bin/openstack
PW=$(awk '/^database_password:/{print $2}' /etc/kolla/passwords.yml)
for h in ctl1 ctl2 ctl3; do ssh -n -o ConnectTimeout=3 $h 'ip -4 a show ens33' 2>/dev/null | grep -q '192.168.83.100/' && echo "VIP on: $h"; done
echo "Galera size: $(sudo docker exec mariadb mariadb -N -h 192.168.83.11 -uroot -p"$PW" -e "SHOW STATUS LIKE 'wsrep_cluster_size'" | awk '{print $2}') of 3"
echo "RabbitMQ nodes: $(sudo docker exec rabbitmq rabbitmqctl cluster_status --formatter json | python3 -c 'import json,sys; print(len(json.load(sys.stdin)["running_nodes"]))') of 3"
echo "Nova services up: $($O compute service list -f value -c State | grep -c '^up$') of 7"
echo "Network agents alive: $($O network agent list -f value -c Alive | grep -cE 'True|:-\)') of 13"
