# DNS/DoH Optimizer

RouterOS script for optimizing DNS and DNS-over-HTTPS traffic with fast-path firewall rules, health checks, latency discovery, and emergency fallback to standard DNS.

## Features

| Feature | Benefit |
| --- | --- |
| Dynamic Discovery | Automatically finds fastest DNS server by latency |
| Health Monitoring | Continuously checks DoH servers, disables failed ones |
| Automatic Failover | Switches to standard DNS if DoH completely fails |
| Performance Stats | Monitors cache hit ratios and fast-path bytes |
| Priority Queuing | Marks DNS packets for QoS priority processing |
| Static Bootstrap | Pre-resolves DoH hostnames to prevent lookup loops |
| NAT Bypass | DNS traffic skips NAT processing entirely |
| Emergency Mode | Falls back to standard DNS if DoH is unreachable |

## Files

- `dns-doh-optimizer.rsc` - main RouterOS installer script.
- `dns-doh-optimizer-checks.rsc` - quick RouterOS terminal commands for connectivity, logs, scheduler status, and firewall counters.

## What It Configures

- Static DNS entries for known DoH hostnames.
- Address lists for DoH and standard DNS servers.
- Raw, mangle, filter, and NAT firewall rules marked with `DNS-FastPath`.
- Packet marks for `dns-priority` QoS processing.
- Connection tracking timeout tuning for DNS-heavy traffic.
- Scheduled DoH health checks.
- Scheduled performance monitoring.
- Disabled emergency bypass rule that can be enabled when DoH fails.

## Before You Import

Review the configuration section at the top of `dns-doh-optimizer.rsc` and adjust it for your network:

```routeros
:local lanSubnet "192.168.88.0/24"
:local wanInterface "ether1"
:local healthCheckInterval "5m"
```

Create a backup or export before importing because the script changes firewall, NAT, DNS, scheduler, and connection tracking settings.

## Install

Upload the script to the router and import it:

```routeros
/import file-name=dns-doh-optimizer.rsc
```

Or paste the contents of `dns-doh-optimizer.rsc` directly into the RouterOS Terminal.

## Verify

Run the checks from `dns-doh-optimizer-checks.rsc`, or run them manually:

```routeros
/tool fetch url=https://1.1.1.1 mode=https
/ip firewall filter print stats where comment~"DNS-FastPath"
/log print where message~"DNS-"
/system scheduler print detail where name="DNS-HealthCheck"
$dnsLatencyTest
```

## Schedulers

The script creates these schedulers when they do not already exist:

| Scheduler | Interval | Purpose |
| --- | --- | --- |
| `DNS-HealthCheck` | `5m` by default | Checks DoH endpoints and disables failed servers after repeated failures |
| `DNS-PerformanceMonitor` | `30m` | Logs DNS cache entry count and fast-path firewall bytes |
| `DNS-EmergencyCheck` | `2m` | Switches to standard DNS if DoH becomes unreachable |

## Notes

- Existing rules with comments matching `DNS-FastPath` are removed and recreated.
- `DNS-FastPath-All` address-list entries are rebuilt during import.
- The default DoH providers include Cloudflare, Google, Quad9, OpenDNS, and Control D.
- If your firewall depends on strict rule ordering, review the inserted `place-before=0` rules before running this on a production router.
