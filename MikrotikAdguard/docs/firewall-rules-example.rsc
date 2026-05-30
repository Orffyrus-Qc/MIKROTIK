# Optional firewall filter rules for custom restrictive firewalls.
# Place these before your final forward-chain drop rules if DNS/admin traffic
# to the container is blocked by your existing policy.

/ip/firewall/filter
add chain=forward action=accept protocol=udp dst-address=172.17.0.2 dst-port=53 comment="MikrotikAdguard allow DNS UDP to container"
add chain=forward action=accept protocol=tcp dst-address=172.17.0.2 dst-port=53 comment="MikrotikAdguard allow DNS TCP to container"
add chain=forward action=accept protocol=tcp dst-address=172.17.0.2 dst-port=3000 comment="MikrotikAdguard allow setup UI to container"
add chain=forward action=accept src-address=172.17.0.0/24 comment="MikrotikAdguard allow container outbound traffic"

