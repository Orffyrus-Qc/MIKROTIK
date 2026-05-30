# MikrotikAdguard shared variables.
# Edit these before importing the other scripts.

:global MA_DISK "usb1"
:global MA_DISK_LABEL "containers"
:global MA_BASE_DIR ($MA_DISK . "/mikrotik-adguard")

:global MA_ROUTER_LAN_IP "192.168.88.1"
:global MA_DHCP_NETWORK "192.168.88.0/24"
:global MA_SET_DHCP_DNS "no"
:global MA_DHCP_DNS_SERVER $MA_ROUTER_LAN_IP

:global MA_CONTAINER_BRIDGE "ag-bridge"
:global MA_CONTAINER_VETH "ag-veth"
:global MA_CONTAINER_SUBNET "172.17.0.0/24"
:global MA_CONTAINER_GATEWAY "172.17.0.1"
:global MA_CONTAINER_GATEWAY_CIDR "172.17.0.1/24"
:global MA_CONTAINER_IP "172.17.0.2"
:global MA_CONTAINER_IP_CIDR "172.17.0.2/24"

:global MA_CONTAINER_NAME "adguardhome"
:global MA_IMAGE "adguard/adguardhome:latest"
:global MA_REGISTRY_URL "https://registry-1.docker.io"
:global MA_UPSTREAM_DNS "1.1.1.1"

:put ("MikrotikAdguard variables loaded for disk " . $MA_DISK . " and router IP " . $MA_ROUTER_LAN_IP)

