# Screenshots

| File | Shows |
|---|---|
| `01-slow-boot.png` | Boot waiting for an address on ens34 |
| `02-clone-new-identity.png` | ctl3 before and after the clone fix |
| `03-virtual-ip.png` | The virtual IP on exactly one controller |
| `04-database-cluster.png` | Galera with three members, Synced |
| `05-rabbitmq-cluster.png` | RabbitMQ with three running nodes |
| `06-nova-services.png` | Nova services, all up |
| `07-apis-with-ctl2-off.png` | APIs still answering with ctl2 off |
| `08-full-health.png` | Cluster health at full numbers after run 3 |
| `09-network-agents.png` | All 13 network agents alive |
| `10-compute1-crash.png` | VMware error when the first instance started |
| `11-full-test.png` | 17 of 17 checks passed, after all three crashes |
| `11b-qemu-fix-and-health.png` | QEMU switch and full cluster health |
| `12-router-ha.png` | Router on three controllers, active on ctl2 after run 3 |
| `12b-ping-floating-ip.png` | Laptop reaching the instance |
| `13-failover-run3.png` | Result of run 3 |
| `14-dashboard-overview.png` | OpenStack dashboard through the virtual IP |
| `15-dashboard-instances.png` | demo-vm active, with both addresses |
| `16-vmware-four-nodes.png` | The four nodes in VMware (suspended) |
| `17-network-topology.png` | External network, router, demo-net and demo-vm |
| `18-sleepy-ping.png` | 83 pings to the wrong address |

The text of the other steps is in [`results/evidence.md`](../results/evidence.md).
