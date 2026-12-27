# High Availability in OpenStack

A four-node OpenStack cloud that recovered by itself all three times we crashed the active controller.
It was built with kolla-ansible 2026.1 on one laptop, then tested by powering off live controllers without warning.

## Results

| Measured over three crashes | Average | Range |
|---|---|---|
| Virtual IP moves to another controller | **4.8 s** | 4.2 to 5.1 s |
| Last Keystone API failure ends | **31.0 s** | 27.9 to 33.1 s |
| Last Nova API failure ends | **41.5 s** | 28.6 to 60.7 s |
| Instance does not answer ping (one run) | **about 7 s** | |

![Timeline of run 3: the instance was unreachable for about 7 seconds, Keystone was down for about 17 and Nova for about 22, with a few late failures up to 61 seconds](results/run3-timeline.png)

Bars are accurate to about one second. Each failed API request is drawn as 2 s, the time limit of the probe.
Run 3 used a slightly different setup (router HA on, QEMU, one instance running), so the averages are a rough guide.

After all three runs, the crashed controller rejoined the cluster by itself once it was switched on again.
This is not zero downtime. Details and caveats: [results/failover-runs.md](results/failover-runs.md).

The OpenStack dashboard, opened through the virtual IP, with one instance, one HA router and one floating IP in use:

![OpenStack dashboard overview showing one running instance, one router and one floating IP](screenshots/14-dashboard-overview.png)

The instance kept running through the crash of run 3. The picture was taken about half an hour later, and its age of
54 minutes shows it is still the same instance:

![demo-vm, Active and Running, with its internal and floating addresses](screenshots/15-dashboard-instances.png)

## Architecture

```mermaid
flowchart TB
    U[Users and API clients] --> VIP["Virtual IP 192.168.83.100<br/>Keepalived"]
    VIP --> C1 & C2 & C3
    subgraph Controllers
        C1["ctl1 .11<br/>HAProxy, APIs, router"]
        C2["ctl2 .12<br/>HAProxy, APIs, router"]
        C3["ctl3 .13<br/>HAProxy, APIs, router"]
    end
    C1 & C2 & C3 --- DB[("MariaDB Galera<br/>a copy on each controller")]
    C1 & C2 & C3 --- MQ[("RabbitMQ<br/>a member on each controller")]
    Controllers --> CP["compute1 .21<br/>runs the instances"]
```

| Part | How it stays available |
|---|---|
| Entry point | Keepalived keeps one virtual IP on a living controller |
| APIs and dashboard | HAProxy spreads requests over the three controllers |
| Database | Galera, three copies, works while a majority can reach each other |
| Messages between services | RabbitMQ cluster with three members |
| Instance network | HA router: one active copy, two on standby |

The instance network. The router is drawn once, but it has a copy on every controller:

![Network topology: external network, router, demo-net and demo-vm](screenshots/17-network-topology.png)

## What happens when a controller dies

1. The controller holding the virtual IP is powered off without warning.
2. Keepalived on the other controllers stops hearing from it, and one of them takes over the address.
3. A standby copy of the router becomes active, so instances are reachable again.
4. Galera and RabbitMQ drop the dead member and continue with two of three, which is still a majority.
5. HAProxy notices the failed health checks and stops sending requests to the dead controller.
6. When the controller is switched on again, it catches up and rejoins as a standby.

**Why three controllers and not two?** The database only works while a majority of its members is alive.
Two of three is a majority. One of two is not, so a two-controller cloud would stop at the first crash.

## Nodes

| Node | Address | Role |
|---|---|---|
| ctl1 | 192.168.83.11 | Controller, also runs the deployment |
| ctl2 | 192.168.83.12 | Controller |
| ctl3 | 192.168.83.13 | Controller |
| compute1 | 192.168.83.21 | Compute |
| Virtual IP | 192.168.83.100 | On one controller at a time |

Each node is a VMware VM with 4 vCPUs, 6 GB RAM and a 40 GB disk, running Ubuntu Server 24.04.

![The four nodes in VMware, suspended, with compute1's hardware settings](screenshots/16-vmware-four-nodes.png)

## Tests

| Script | What it does |
|---|---|
| [`scripts/health.sh`](scripts/health.sh) | Shows the VIP holder, cluster sizes and live services |
| [`scripts/full-test.sh`](scripts/full-test.sh) | 17 checks, including starting a real instance and pinging it |
| [`scripts/failover-test.sh`](scripts/failover-test.sh) | **Powers off** the controller holding the VIP and measures recovery. Lab use only |

The failover script stops without touching anything if the cluster is not healthy first.

The full test after all three crashes (the blank lines are Enter key presses while it was running):

![17 checks passed, 0 failed](screenshots/11-full-test.png)

The result of run 3:

![Terminal output of the failover test: VIP moved from ctl3 to ctl2 after 4.2 seconds](screenshots/13-failover-run3.png)

A laptop outside the cloud reaching the instance through the HA router:

![Four of four pings answered by the instance](screenshots/12b-ping-floating-ip.png)

## Known limits

- All nodes run on one laptop, so the laptop itself is a single point of failure.
- Only ctl2 and ctl3 were crashed. ctl1 runs the tests and the only image service, so losing it is untested and may be worse.
- There is one compute node. If it fails, its instances stop.
- The image service (Glance) runs only on ctl1, because images are stored on its local disk.
- Instances use QEMU emulation, which is slower than hardware virtualization.
- The nodes have 6 GB RAM. Kolla recommends 8 GB.
- The images are kolla's public test images, not production builds.

## Things I did while half asleep

High availability protects you from dead servers. It does not protect you from yourself at 9 p.m.

- **I pinged the wrong planet.** I typed `129.168.83.2` instead of `192.168.83.2`, then patiently watched it for 84 seconds.
  83 packets sent, 0 received. The network was fine. I was not.

  ![83 packets sent to the wrong address, 100% lost](screenshots/18-sleepy-ping.png)

- **I debugged servers that were switched off.** ctl1 could not reach any of the other nodes. The root cause, after careful
  analysis: I had not turned them on.
- **I pressed Ctrl+C on a perfectly healthy install** because it had been quiet for a minute. It was busy. I was impatient.
- **I uninstalled a game to make room for a cloud.** The cloud now has three controllers. I have no game.

Lesson learned: three controllers, one tired operator. The operator is the real single point of failure.

## Future work

Tune HAProxy and compare before and after, power off two controllers to show the majority limit,
test single-service and network failures, restart crashed instances with Masakari, and add shared storage with Ceph.

## Contents

- [docs/rebuild.md](docs/rebuild.md): how to build it again
- [docs/problems.md](docs/problems.md): what went wrong and how it was fixed
- [docs/presentation-notes.md](docs/presentation-notes.md): notes for the slides
- [results/evidence.md](results/evidence.md): command output
- [config/](config): the settings used

## Team

Class project by a team of four. Build and testing: [@Abdirhman0](https://github.com/Abdirhman0).
