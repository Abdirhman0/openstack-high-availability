# Notes for the presentation

Suggested order, one idea per slide:

1. **The problem.** With one controller, one crash stops the whole cloud.
2. **The design.** Three controllers behind one address (the diagram in the README).
3. **Why three and not two.** The database needs a majority. Two of three is a majority, one of two is not.
4. **What takes over.** Keepalived moves the address, HAProxy spreads requests, Galera and RabbitMQ keep copies, the router has two standbys.
5. **The test.** Power off the controller that holds the address without warning, and measure.
6. **The result.** Address moved in about 5 s. The instance was unreachable for about 7 s. In run 3 the Keystone API was down for about 17 s and the Nova API for about 22 s. Across the three runs, the last failure ended 28 to 61 s after the crash.
7. **It heals itself.** After each of the three crashes, the controller rejoined without manual repair. In run 1 it took about 3 minutes.
8. **Problems and fixes.** Best story: the compute node crash and how it was traced.
9. **Limits.** One laptop, one compute node, images only on ctl1.
10. **Conclusion.** High availability is not zero downtime. It is a short outage that repairs itself.

## Do not say

- "Zero downtime." It was not.
- "Only 6% of requests failed." See `results/failover-runs.md` for why that number misleads.
- "Galera was down." Ansible *Galaxy*, the download site, was down. *Galera* is the database cluster.

## Likely questions

- **What happens if two controllers die?** By design the database should stop, because one of three is not a majority. We have not tested this.
- **What if compute1 dies?** Its instances stop. Moving them needs a second compute node and shared storage.
- **What if the laptop dies?** Everything stops. Real deployments use separate servers.
- **Why did the APIs need longer than the address?** HAProxy drops a server only after 5 failed checks, 2 s apart. The database also has to drop its dead member. We think this explains part of the delay, but have not proven it yet.
