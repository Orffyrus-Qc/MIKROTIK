# Test DoH connectivity
/tool fetch url=https://1.1.1.1 mode=https

# Check firewall rule hit counts
/ip firewall filter print stats where comment~"DNS-FastPath"

# Monitor logs
/log print where message~"DNS-"

# Check DNS server health
/system scheduler print detail where name="DNS-HealthCheck"

# Manual latency test
$dnsLatencyTest