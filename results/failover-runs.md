# Failover runs (before tuning)

Each run powers off the controller holding the VIP immediately, through the kernel (SysRq `o`), without stopping any
service first. This is close to a power cut, but not identical.
Two probes on ctl1 call the APIs through the VIP, 0.5 s after the previous answer, with a 2 s timeout.
The Keystone probe reads the public version page (`/v3`). It shows that the API answers, not that a login works.
The Nova probe lists servers with a login token. Only the ping in run 3 came from outside the cloud.
Times are UTC, 27 December 2026.

| | Run 1 | Run 2 | Run 3 | Average |
|---|---|---|---|---|
| Controller powered off | ctl3 | ctl2 | ctl3 | |
| New VIP holder | ctl2 | ctl3 | ctl2 | |
| VIP moved after | 5.1 s | 5.1 s | 4.2 s | 4.8 s |
| Last Keystone failure ended after | 33.1 s | 27.9 s | 32.0 s | 31.0 s |
| Last Nova API failure ended after | 28.6 s | 35.3 s | 60.7 s | 41.5 s |
| Failed Keystone requests | 11 of 173 | 9 of 184 | 9 of 191 | |
| Failed Nova requests | 7 of 170 | 11 of 168 | 14 of 159 | |
| Instance connection lost | not measured | not measured | about 7 s (5 pings) | |

## How to read this

- "Ended after" is the time from the power-off to the first good answer after the last failure.
  It is not continuous downtime: some requests succeed in between.
- Do not quote the failed-request percentage. A failed request takes up to 2 s and a good one
  takes milliseconds, so the percentage makes the outage look smaller than it was.
- The continuous outage, when every probe failed, is shorter. After it, single requests still failed now and then.

  | Continuous outage | Run 1 | Run 3 |
  |---|---|---|
  | Keystone | about 20 s | about 17 s |
  | Nova API | on and off, no single block | about 22 s |

  The single failure times of run 2 are not in this repo yet.
- Before run 3 the setup changed: router HA was switched on, Nova moved from KVM to QEMU, and one
  instance was running.
- Nova's 60.7 s in run 3 is not a 60 s outage. It failed for about 22 s, then five single requests took longer than
  the 2 s limit, the last at 05:42:06. The cause of those late ones is not known yet.
- Three runs show a range, not a statistic.

## Run 1: failed probes

```
Keystone: 04:46:28 04:46:31 04:46:33 04:46:36 04:46:38 04:46:41 04:46:43 04:46:46 04:46:50 04:46:53 04:46:58
Nova:     04:46:29 04:46:34 04:46:38 04:46:43 04:46:46 04:46:49 04:46:53
```

## Run 3: failed probes

Every one of these returned code 000, which means no answer within the 2 s limit.

```
Keystone: 05:41:09 05:41:11 05:41:14 05:41:16 05:41:19 05:41:21 05:41:24 05:41:29 05:41:37
Nova:     05:41:08 05:41:11 05:41:13 05:41:16 05:41:18 05:41:21 05:41:23 05:41:26 05:41:28
          05:41:32 05:41:37 05:41:50 05:41:57 05:42:06
```

## Run 3: instance ping from outside the cloud

The VIP and the active router were both on ctl3, checked just before the run, so one crash hit both. `run3-ping.txt` has all 444 pings.

```
08:41:08 OK
08:41:09 LOST
08:41:11 LOST
08:41:12 LOST
08:41:14 LOST
08:41:15 LOST
08:41:16 OK
```

(Local time, UTC+3. The power-off was at 08:41:07.)
