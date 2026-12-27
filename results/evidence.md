# Command output

## VIP on exactly one controller, before any failure

```
== ctl1
ens33            UP             192.168.83.11/24
== ctl2
ens33            UP             192.168.83.12/24 192.168.83.100/32
== ctl3
ens33            UP             192.168.83.13/24
```

## Database and message queue clusters

```
wsrep_cluster_size      3
wsrep_local_state_comment       Synced

Running Nodes
rabbit@ctl1
rabbit@ctl2
rabbit@ctl3
```

## Health with ctl3 powered off (after run 1)

```
VIP on: ctl2
Galera size: 2 of 3
RabbitMQ nodes: 2 of 3
Nova services up: 5 of 7
Network agents alive: 9 of 13
```

## Health after ctl3 was powered on again (3 minutes uptime, no manual repair)

```
VIP on: ctl2
Galera size: 3 of 3
RabbitMQ nodes: 3 of 3
Nova services up: 7 of 7
Network agents alive: 13 of 13
```

## Health after ctl3 was powered on again (after run 3)

```
VIP on: ctl2
Galera size: 3 of 3
RabbitMQ nodes: 3 of 3
Nova services up: 7 of 7
Network agents alive: 13 of 13
```

## Full test

```
PASS  VIP on exactly one controller
PASS  Database cluster
PASS  RabbitMQ cluster
PASS  Nova services
PASS  Network agents
PASS  Containers on ctl1
PASS  Containers on ctl2
PASS  Containers on ctl3
PASS  Containers on compute1
PASS  Keystone API through the VIP
PASS  Glance API through the VIP
PASS  Nova API through the VIP
PASS  Neutron API through the VIP
PASS  Placement API through the VIP
PASS  Dashboard through the VIP
PASS  Instance demo-vm is running
PASS  Instance answers ping (10.10.10.242 from ctl1)
===== 17 passed, 0 failed =====
```

## Router on all three controllers

| Host | Agent | Alive | HA state |
|---|---|---|---|
| ctl1 | L3 agent | yes | active |
| ctl2 | L3 agent | yes | standby |
| ctl3 | L3 agent | yes | standby |
