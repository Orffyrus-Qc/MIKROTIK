# ============================================================
# DNS/DoH Optimizer & Fast-Path Script - Final Version
# Version: 2.0
# Description: Optimized DNS/DoH path with automatic failover,
#              health monitoring, and connection tracking bypass
# ============================================================

# ============================================================
# CONFIGURATION SECTION - ADJUST TO YOUR NETWORK
# ============================================================
:local lanSubnet "192.168.88.0/24"
:local wanInterface "ether1"
:local dnsPort 53
:local dohPort 443
:local healthCheckInterval "5m"
:local maxFailures 3
:local dnsTimeout "2s"
:local dohTimeout "5s"

# Primary and backup DoH servers (hostname, IP pairs to avoid lookup loops)
:local dohServers {
    {"cloudflare-dns.com","1.1.1.1","1.0.0.1"};
    {"dns.google","8.8.8.8","8.8.4.4"};
    {"dns.quad9.net","9.9.9.9","149.112.112.112"};
    {"doh.opendns.com","208.67.222.222","208.67.220.220"};
    {"doh.controld.com","76.76.2.0","76.76.10.0"}
}

# Standard DNS servers for initial resolution
:local standardDns {"1.1.1.1"; "8.8.8.8"; "9.9.9.9"}

# ============================================================
# INITIALIZATION FUNCTIONS
# ============================================================

# Function to log with timestamp
:global logMessage do={
    :local msg $1
    :local level "info"
    :if ([:len $2] > 0) do={ :set level $2 }
    :log $level "DNS-Optimizer: $msg"
}

# Function to check if array contains value
:global arrayContains do={
    :local arr $1
    :local val $2
    :foreach item in=$arr do={
        :if ($item = $val) do={ :return true }
    }
    :return false
}

# ============================================================
# STEP 1: INITIAL DNS RESOLUTION SETUP
# ============================================================
$logMessage "Starting DNS optimization setup"

# Ensure we have standard DNS configured for bootstrapping
/ip dns
:if ([:len [find servers=""]] > 0) do={
    set servers=$standardDns allow-remote-requests=yes \
        cache-max-ttl=1d cache-size=2048KiB
    $logMessage "Configured standard DNS servers"
}

# Add static DNS entries for DoH servers to prevent lookup loops
:foreach server in=$dohServers do={
    :local hostname ($server->0)
    :local primaryIp ($server->1)
    :local secondaryIp ($server->2)
    
    /ip dns static
    :if ([:len [find name=$hostname]] = 0) do={
        add name=$hostname address=$primaryIp ttl=1d \
            comment="DoH Fast-Path: Static entry"
        $logMessage "Added static DNS: $hostname -> $primaryIp"
    }
}

# ============================================================
# STEP 2: CREATE ADDRESS LISTS FOR DNS SERVERS
# ============================================================
$logMessage "Creating DNS server address lists"

# Clear old address lists
/ip firewall address-list
:foreach old in [find list="DNS-FastPath-All"] do={ remove $old }

# Add all DNS server IPs to fast-path list
:foreach server in=$dohServers do={
    :local primaryIp ($server->1)
    :local secondaryIp ($server->2)
    
    :if ([:len [find list="DNS-FastPath-All" address=$primaryIp]] = 0) do={
        add list="DNS-FastPath-All" address=$primaryIp \
            comment="DoH Server: $($server->0)"
    }
    :if ([:len [find list="DNS-FastPath-All" address=$secondaryIp]] = 0) do={
        add list="DNS-FastPath-All" address=$secondaryIp \
            comment="DoH Server (backup): $($server->0)"
    }
}

# Add standard DNS servers too
:foreach dns in=$standardDns do={
    :if ([:len [find list="DNS-FastPath-All" address=$dns]] = 0) do={
        add list="DNS-FastPath-All" address=$dns \
            comment="Standard DNS Server"
    }
}

# ============================================================
# STEP 3: FIREWALL FAST-PATH RULES
# ============================================================

# Remove existing fast-path rules if any
/ip firewall filter
:foreach rule in=[find comment~"DNS-FastPath"] do={ remove $rule }

$logMessage "Installing fast-path firewall rules"

# --- RAW TABLE: Ultimate fast-path for UDP DNS (bypass tracking) ---
/ip firewall raw
:foreach rule in=[find comment~"DNS-FastPath"] do={ remove $rule }

add chain=prerouting action=notrack protocol=udp dst-port=$dnsPort \
    dst-address-list=DNS-FastPath-All \
    comment="DNS-FastPath: Raw UDP bypass" place-before=0

add chain=prerouting action=notrack protocol=udp src-port=$dnsPort \
    src-address-list=DNS-FastPath-All \
    comment="DNS-FastPath: Raw UDP return" place-before=0

# --- MANGLE: Mark DNS packets for priority processing ---
/ip firewall mangle
:foreach rule in=[find comment~"DNS-FastPath"] do={ remove $rule }

# Mark DNS traffic for priority queue
add chain=prerouting action=mark-packet new-packet-mark=dns-priority \
    protocol=udp dst-port=$dnsPort dst-address-list=DNS-FastPath-All \
    comment="DNS-FastPath: Priority mark UDP" place-before=0

add chain=prerouting action=mark-packet new-packet-mark=dns-priority \
    protocol=tcp dst-port=$dohPort dst-address-list=DNS-FastPath-All \
    comment="DNS-FastPath: Priority mark DoH" place-before=0

add chain=output action=mark-packet new-packet-mark=dns-priority \
    protocol=tcp dst-port=$dohPort dst-address-list=DNS-FastPath-All \
    comment="DNS-FastPath: Router DoH priority" place-before=0

# --- FILTER: Accept rules at position 0 (fast-path) ---

# INPUT CHAIN - Router's own DNS/DoH
add chain=input action=accept protocol=tcp dst-port=$dohPort \
    connection-state=established,related \
    comment="DNS-FastPath: Router DoH established" place-before=0

add chain=input action=accept protocol=tcp src-port=$dohPort \
    src-address-list=DNS-FastPath-All connection-state=established,related \
    comment="DNS-FastPath: Router DoH response" place-before=0

# OUTPUT CHAIN - Ensure router can send DNS queries
add chain=output action=accept protocol=tcp dst-port=$dohPort \
    dst-address-list=DNS-FastPath-All \
    comment="DNS-FastPath: Router DoH out" place-before=0

add chain=output action=accept protocol=udp dst-port=$dnsPort \
    dst-address-list=DNS-FastPath-All \
    comment="DNS-FastPath: Router DNS out" place-before=0

# FORWARD CHAIN - Client DNS traffic
add chain=forward action=accept protocol=udp dst-port=$dnsPort \
    src-address=$lanSubnet dst-address-list=DNS-FastPath-All \
    out-interface=$wanInterface \
    comment="DNS-FastPath: Client DNS forward UDP" place-before=0

add chain=forward action=accept protocol=tcp dst-port=$dnsPort \
    src-address=$lanSubnet dst-address-list=DNS-FastPath-All \
    out-interface=$wanInterface \
    comment="DNS-FastPath: Client DNS forward TCP" place-before=0

add chain=forward action=accept protocol=udp src-port=$dnsPort \
    dst-address=$lanSubnet src-address-list=DNS-FastPath-All \
    in-interface=$wanInterface connection-state=established,related \
    comment="DNS-FastPath: Client DNS return UDP" place-before=0

add chain=forward action=accept protocol=tcp src-port=$dnsPort \
    dst-address=$lanSubnet src-address-list=DNS-FastPath-All \
    in-interface=$wanInterface connection-state=established,related \
    comment="DNS-FastPath: Client DNS return TCP" place-before=0

# ============================================================
# STEP 4: NAT BYPASS RULES
# ============================================================
/ip firewall nat
:foreach rule in=[find comment~"DNS-FastPath"] do={ remove $rule }

$logMessage "Installing NAT bypass rules"

# Exclude DNS traffic from unnecessary NAT processing
add chain=srcnat action=accept protocol=udp dst-port=$dnsPort \
    dst-address-list=DNS-FastPath-All \
    comment="DNS-FastPath: NAT bypass UDP" place-before=0

add chain=srcnat action=accept protocol=tcp dst-port=$dnsPort \
    dst-address-list=DNS-FastPath-All \
    comment="DNS-FastPath: NAT bypass TCP" place-before=0

# ============================================================
# STEP 5: CONNECTION TRACKING OPTIMIZATION
# ============================================================
$logMessage "Optimizing connection tracking"

/ip firewall connection tracking
set enabled=yes \
    udp-timeout=10s \
    udp-stream-timeout=30s \
    tcp-close-wait-timeout=10s \
    tcp-fin-wait-timeout=10s \
    tcp-syn-received-timeout=30s

# ============================================================
# STEP 6: DNS SERVER HEALTH CHECK & FAILOVER
# ============================================================

$logMessage "Setting up DNS health monitoring"

# Create health check function
:global dnsHealthCheck do={
    :local dohServersArg $1
    :local maxFailuresArg $2
    
    :foreach server in=$dohServersArg do={
        :local hostname ($server->0)
        :local primaryIp ($server->1)
        :local secondaryIp ($server->2)
        :local failureCount 0
        
        # Check if failure counter exists, if not create it
        :local counterName "dns-fail-$hostname"
        :if ([:typeof [:global $counterName]] != "num") do={
            :global $counterName 0
        }
        
        # Test DoH connectivity
        :do {
            /tool fetch url="https://$hostname" mode=https \
                http-method=get check-certificate=no \
                timeout=5s output=none
            :if ($? = true) do={
                :global $counterName 0
                :log info "DNS-Health: $hostname OK"
            } else={
                :set failureCount ([:global $counterName] + 1)
                :global $counterName $failureCount
                :log warning "DNS-Health: $hostname failed ($failureCount/$maxFailuresArg)"
            }
        } on-error={
            :set failureCount ([:global $counterName] + 1)
            :global $counterName $failureCount
            :log warning "DNS-Health: $hostname unreachable ($failureCount/$maxFailuresArg)"
        }
        
        # Mark as failed if threshold exceeded
        :if ($failureCount >= $maxFailuresArg) do={
            /ip firewall address-list
            :local listEntry [find list="DNS-FastPath-All" address=$primaryIp]
            :if ([:len $listEntry] > 0) do={
                disable $listEntry
                :log error "DNS-Health: Disabled $hostname ($primaryIp) - too many failures"
            }
        } else={
            # Re-enable if it was disabled
            /ip firewall address-list
            :local listEntry [find list="DNS-FastPath-All" address=$primaryIp disabled]
            :if ([:len $listEntry] > 0) do={
                enable $listEntry
                :log info "DNS-Health: Re-enabled $hostname ($primaryIp)"
            }
        }
    }
}

# Run initial health check
$dnsHealthCheck $dohServers $maxFailures

# Create scheduler for periodic health checks
/system scheduler
:if ([:len [find name="DNS-HealthCheck"]] = 0) do={
    add name="DNS-HealthCheck" interval=$healthCheckInterval \
        on-event="\$dnsHealthCheck \$dohServers \$maxFailures" \
        comment="DNS-FastPath: Periodic health monitoring"
    $logMessage "Created health check scheduler (every $healthCheckInterval)"
}

# ============================================================
# STEP 7: DYNAMIC DNS SERVER DISCOVERY
# ============================================================

# Function to test and rank DNS servers by latency
:global dnsLatencyTest do={
    :local testHosts {"1.1.1.1"; "8.8.8.8"; "9.9.9.9"; "208.67.222.222"; "76.76.2.0"}
    :local bestServer ""
    :local bestLatency 999ms
    :local results ""
    
    :foreach host in=$testHosts do={
        :do {
            :local startTime [:time]
            /ping $host count=1 timeout=1s
            :local latency $?
            :if ($latency = 0 && $bestLatency > $[:time - $startTime]) do={
                :set bestLatency ([:time - $startTime])
                :set bestServer $host
            }
        } on-error={}
    }
    
    :if ($bestServer != "") do={
        :log info "DNS-Latency: Fastest server is $bestServer ($bestLatency)"
    }
    :return $bestServer
}

# Run latency test
:local fastestDns [$dnsLatencyTest]

# Update DoH configuration if we found a faster server
:if ($fastestDns != "" && $fastestDns != "1.1.1.1") do={
    :log info "DNS-Optimizer: Fastest DNS is $fastestDns, consider updating DoH settings"
}

# ============================================================
# STEP 8: PERFORMANCE MONITORING & STATISTICS
# ============================================================

# Create DNS performance monitoring function
:global dnsPerformanceMonitor do={
    :local dnsEntries [/ip dns cache all find]
    :local cacheSize [:len $dnsEntries]
    :local cacheUsed [/ip dns cache get [:pick $dnsEntries 0] ttl]
    
    # Get firewall rule hit counts
    :local fastPathHits 0
    :foreach rule in=[/ip firewall filter find comment~"DNS-FastPath"] do={
        :set fastPathHits ($fastPathHits + [/ip firewall filter get $rule bytes])
    }
    
    :log info "DNS-Stats: Cache entries: $cacheSize, Fast-path bytes: $fastPathHits"
    
    # Alert if cache hit ratio is low
    :if ($cacheSize < 50) do={
        :log warning "DNS-Stats: Low cache entries, possible DNS issues"
    }
}

# Run initial monitoring
$dnsPerformanceMonitor

# Add monitoring to scheduler
/system scheduler
:if ([:len [find name="DNS-PerformanceMonitor"]] = 0) do={
    add name="DNS-PerformanceMonitor" interval=30m \
        on-event="\$dnsPerformanceMonitor" \
        comment="DNS-FastPath: Performance monitoring"
    $logMessage "Created performance monitor (every 30 minutes)"
}

# ============================================================
# STEP 9: EMERGENCY FALLBACK SETUP
# ============================================================

# Create emergency DNS bypass if DoH completely fails
:global dnsEmergencyFallback do={
    :local dohStatus [/tool fetch url="https://1.1.1.1" mode=https timeout=3s output=none as-value]
    
    :if ($dohStatus->"status" != "finished") do={
        :log error "DNS-EMERGENCY: DoH completely failed! Switching to standard DNS"
        
        # Switch to standard DNS temporarily
        /ip dns set use-doh-server="" servers="1.1.1.1,8.8.8.8"
        
        # Enable emergency bypass rule
        /ip firewall filter
        :local emergencyRule [find comment="DNS-EMERGENCY-BYPASS"]
        :if ([:len $emergencyRule] > 0) do={
            enable $emergencyRule
        }
    }
}

# Create emergency bypass rule (disabled by default)
/ip firewall filter
:if ([:len [find comment="DNS-EMERGENCY-BYPASS"]] = 0) do={
    add chain=forward action=accept protocol=udp dst-port=53 \
        src-address=$lanSubnet comment="DNS-EMERGENCY-BYPASS" \
        disabled=yes place-before=0
}

# Schedule emergency check
/system scheduler
:if ([:len [find name="DNS-EmergencyCheck"]] = 0) do={
    add name="DNS-EmergencyCheck" interval=2m \
        on-event="\$dnsEmergencyFallback" \
        comment="DNS-FastPath: Emergency fallback check"
    $logMessage "Created emergency fallback monitor (every 2 minutes)"
}

# ============================================================
# FINAL VERIFICATION
# ============================================================
$logMessage "========================================"
$logMessage "DNS Optimization Setup Complete!"
$logMessage "========================================"
$logMessage "Summary of optimizations:"
$logMessage "- Raw table UDP bypass: Enabled"
$logMessage "- Priority marking: Enabled"
$logMessage "- Fast-path firewall rules: Installed"
$logMessage "- NAT bypass: Configured"
$logMessage "- Connection tracking: Optimized"
$logMessage "- Health monitoring: Active (every $healthCheckInterval)"
$logMessage "- Emergency failover: Ready"
$logMessage "========================================"
$logMessage "Run these commands to test:"
$logMessage "1. /tool fetch url=https://1.1.1.1"
$logMessage "2. /log print where message~\"DNS\""
$logMessage "3. /ip firewall filter print stats where comment~\"DNS-FastPath\""