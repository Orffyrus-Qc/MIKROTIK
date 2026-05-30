# Creates the veth, bridge, outbound NAT, and LAN port forwarding for AdGuard.

:global MA_ROUTER_LAN_IP
:global MA_CONTAINER_BRIDGE
:global MA_CONTAINER_VETH
:global MA_CONTAINER_SUBNET
:global MA_CONTAINER_GATEWAY
:global MA_CONTAINER_GATEWAY_CIDR
:global MA_CONTAINER_IP
:global MA_CONTAINER_IP_CIDR

:if ([:typeof $MA_ROUTER_LAN_IP] = "nothing") do={ :set MA_ROUTER_LAN_IP "192.168.88.1" }
:if ([:typeof $MA_CONTAINER_BRIDGE] = "nothing") do={ :set MA_CONTAINER_BRIDGE "ag-bridge" }
:if ([:typeof $MA_CONTAINER_VETH] = "nothing") do={ :set MA_CONTAINER_VETH "ag-veth" }
:if ([:typeof $MA_CONTAINER_SUBNET] = "nothing") do={ :set MA_CONTAINER_SUBNET "172.17.0.0/24" }
:if ([:typeof $MA_CONTAINER_GATEWAY] = "nothing") do={ :set MA_CONTAINER_GATEWAY "172.17.0.1" }
:if ([:typeof $MA_CONTAINER_GATEWAY_CIDR] = "nothing") do={ :set MA_CONTAINER_GATEWAY_CIDR "172.17.0.1/24" }
:if ([:typeof $MA_CONTAINER_IP] = "nothing") do={ :set MA_CONTAINER_IP "172.17.0.2" }
:if ([:typeof $MA_CONTAINER_IP_CIDR] = "nothing") do={ :set MA_CONTAINER_IP_CIDR "172.17.0.2/24" }

:put "Creating AdGuard container virtual network..."

:if ([:len [/interface/veth/find where name=$MA_CONTAINER_VETH]] = 0) do={
    /interface/veth/add name=$MA_CONTAINER_VETH address=$MA_CONTAINER_IP_CIDR gateway=$MA_CONTAINER_GATEWAY
}

:if ([:len [/interface/bridge/find where name=$MA_CONTAINER_BRIDGE]] = 0) do={
    /interface/bridge/add name=$MA_CONTAINER_BRIDGE comment="MikrotikAdguard container bridge"
}

:if ([:len [/ip/address/find where interface=$MA_CONTAINER_BRIDGE and address=$MA_CONTAINER_GATEWAY_CIDR]] = 0) do={
    /ip/address/add address=$MA_CONTAINER_GATEWAY_CIDR interface=$MA_CONTAINER_BRIDGE comment="MikrotikAdguard container gateway"
}

:if ([:len [/interface/bridge/port/find where bridge=$MA_CONTAINER_BRIDGE and interface=$MA_CONTAINER_VETH]] = 0) do={
    /interface/bridge/port/add bridge=$MA_CONTAINER_BRIDGE interface=$MA_CONTAINER_VETH comment="MikrotikAdguard veth"
}

:if ([:len [/ip/firewall/nat/find where comment="MikrotikAdguard outbound NAT"]] = 0) do={
    /ip/firewall/nat/add chain=srcnat action=masquerade src-address=$MA_CONTAINER_SUBNET comment="MikrotikAdguard outbound NAT"
}

:if ([:len [/ip/firewall/nat/find where comment="MikrotikAdguard DNS UDP to AdGuard"]] = 0) do={
    /ip/firewall/nat/add chain=dstnat action=dst-nat dst-address=$MA_ROUTER_LAN_IP dst-port=53 protocol=udp to-addresses=$MA_CONTAINER_IP to-ports=53 comment="MikrotikAdguard DNS UDP to AdGuard"
}

:if ([:len [/ip/firewall/nat/find where comment="MikrotikAdguard DNS TCP to AdGuard"]] = 0) do={
    /ip/firewall/nat/add chain=dstnat action=dst-nat dst-address=$MA_ROUTER_LAN_IP dst-port=53 protocol=tcp to-addresses=$MA_CONTAINER_IP to-ports=53 comment="MikrotikAdguard DNS TCP to AdGuard"
}

:if ([:len [/ip/firewall/nat/find where comment="MikrotikAdguard setup UI to AdGuard"]] = 0) do={
    /ip/firewall/nat/add chain=dstnat action=dst-nat dst-address=$MA_ROUTER_LAN_IP dst-port=3000 protocol=tcp to-addresses=$MA_CONTAINER_IP to-ports=3000 comment="MikrotikAdguard setup UI to AdGuard"
}

:put ("Virtual network ready. AdGuard will use " . $MA_CONTAINER_IP . " behind router IP " . $MA_ROUTER_LAN_IP)

