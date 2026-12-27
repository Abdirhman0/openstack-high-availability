# Problems encountered

| Problem | Cause | Fix |
|---|---|---|
| First VM used Ubuntu 26.04 | kolla-ansible 2026.1 does not list it as a supported host | Reinstalled with Ubuntu 24.04 |
| Cloned VMs all got the same IP | Clones shared the hostname and machine-id, so DHCP treated them as one machine | New hostname, new machine-id and a static IP on each node |
| Slow boot | The system waited for an address on `ens34`, which has none on purpose | `optional: true` in netplan |
| `kolla-ansible install-deps` failed | Ansible Galaxy, the download site, returned HTTP 503 | Installed the `ansible` 12.3.0 Python package, which contains the needed Galaxy collections. Kolla's own collection comes from opendev.org and had already been installed |
| Prechecks refused to continue | Kolla's public images are meant for testing only | `prechecks --use-test-images`. Production should build its own images |
| Root disk was 19 GB, not 40 GB | The Ubuntu installer leaves half of the volume group unused | Extended the logical volume on all nodes |
| Nova services down on ctl2 and ctl3 after a suspend | They did not come back after the VMs were resumed. Their last heartbeat was at the suspend | Restarted `nova_scheduler` and `nova_conductor` |
| compute1 crashed when the first instance started | VMware stopped with `unrecoverable error (vcpu-2)`, 44 s after the instance was created. Most likely nested hardware virtualization | Switched Nova from KVM to QEMU. A new, identical instance then ran without a crash |

The slow boot, waiting 57 s for a network address that never comes:

![Boot waiting on systemd-networkd-wait-online](../screenshots/01-slow-boot.png)

ctl3 before and after it got its own identity. The first output still shows the name `ctl1` and a shared DHCP address:

![ctl3 with the cloned identity, then with its own name and static address](../screenshots/02-clone-new-identity.png)

The crash of compute1:

![VMware Workstation unrecoverable error on compute1](../screenshots/10-compute1-crash.png)

After the switch to QEMU, with the whole cluster healthy again:

![Reconfigure finished without failures, all cluster numbers full](../screenshots/11b-qemu-fix-and-health.png)

## Mistakes in our own measurements

- The full test first reported `PASS` for a controller that was powered off, because "could not connect" was counted
  as "no bad containers". The check now fails when a node cannot be reached.
- The ping summary printed `LOST: 0` when 5 pings were lost. The count was redone from the raw output.
