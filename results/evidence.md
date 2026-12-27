# Command output

## The healthy cluster, after all three crashes

The virtual IP is on exactly one controller:

![Virtual IP on ctl2 only](../screenshots/03-virtual-ip.png)

The database and the message queue have all three members:

![Galera cluster size 3, Synced](../screenshots/04-database-cluster.png)

![RabbitMQ running on ctl1, ctl2 and ctl3](../screenshots/05-rabbitmq-cluster.png)

Every Nova service and network agent is up:

![Seven Nova services, all up](../screenshots/06-nova-services.png)

![Thirteen network agents, all alive](../screenshots/09-network-agents.png)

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

## APIs with ctl2 powered off

All API checks and the dashboard still passed through the virtual IP. The cluster checks fail as expected, because
one of three members is missing. ctl1 and ctl3 also each reported one container that was not healthy. We did not record
which one. `PASS Containers on ctl2` is a false pass from an early version of the script,
fixed since (see [problems.md](../docs/problems.md)).

![Full test with ctl2 off: every API check passes](../screenshots/07-apis-with-ctl2-off.png)

## Health after ctl3 was powered on again (after run 1, 3 minutes uptime, no manual repair)

```
VIP on: ctl2
Galera size: 3 of 3
RabbitMQ nodes: 3 of 3
Nova services up: 7 of 7
Network agents alive: 13 of 13
```

## Health after ctl2 was powered on again (after run 2)

ctl2 was back in both clusters. The missing Nova service and network agent belonged to compute1, which had crashed for
another reason (see [problems.md](../docs/problems.md)).

```
VIP on: ctl3
Galera size: 3 of 3
RabbitMQ nodes: 3 of 3
Nova services up: 6 of 7
Network agents alive: 12 of 13
```

## Health after ctl3 was powered on again (after run 3)

![Cluster health at full numbers](../screenshots/08-full-health.png)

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

## Router on all three controllers, right after router HA was switched on

| Host | Agent | Alive | HA state |
|---|---|---|---|
| ctl1 | L3 agent | yes | active |
| ctl2 | L3 agent | yes | standby |
| ctl3 | L3 agent | yes | standby |

Before run 3 the active copy was moved to ctl3, to put it on the same controller as the VIP:

```
ROUTER active on: ctl3
VIP on: ctl3
```

After run 3 the router was active on ctl2, one of the former standbys, and ctl3 was back as a standby:

![Router active on ctl2, standby on ctl1 and ctl3](../screenshots/12-router-ha.png)

## compute1 crash

The instance was created at 05:03:50 UTC and VMware stopped compute1 at 05:04:34 UTC, 44 s later:

```
created      2026-12-27T05:03:50Z
task_state   spawning
status       BUILD

2026-12-27T05:04:34.856Z  [msg.panic.requestSupport.vmSupport.windowsOrLinux]
```

After the switch to QEMU, a new instance with the same name, image, flavor and network started and answered ping.
