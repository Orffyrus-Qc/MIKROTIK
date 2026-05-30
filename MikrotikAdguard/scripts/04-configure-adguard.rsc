# Starts AdGuard Home and optionally points RouterOS DHCP DNS to the router LAN IP.

:global MA_CONTAINER_NAME
:global MA_ROUTER_LAN_IP
:global MA_DHCP_NETWORK
:global MA_SET_DHCP_DNS
:global MA_DHCP_DNS_SERVER

:if ([:typeof $MA_CONTAINER_NAME] = "nothing") do={ :set MA_CONTAINER_NAME "adguardhome" }
:if ([:typeof $MA_ROUTER_LAN_IP] = "nothing") do={ :set MA_ROUTER_LAN_IP "192.168.88.1" }
:if ([:typeof $MA_DHCP_NETWORK] = "nothing") do={ :set MA_DHCP_NETWORK "192.168.88.0/24" }
:if ([:typeof $MA_SET_DHCP_DNS] = "nothing") do={ :set MA_SET_DHCP_DNS "no" }
:if ([:typeof $MA_DHCP_DNS_SERVER] = "nothing") do={ :set MA_DHCP_DNS_SERVER $MA_ROUTER_LAN_IP }

:local containerId [/container/find where name=$MA_CONTAINER_NAME]
:if ([:len $containerId] = 0) do={
    :error ("Container " . $MA_CONTAINER_NAME . " does not exist. Run 03-configure-container.rsc first.")
}

:put ("Starting container " . $MA_CONTAINER_NAME . "...")
/container/start $containerId

:if ($MA_SET_DHCP_DNS = "yes") do={
    :local dhcpNet [/ip/dhcp-server/network/find where address=$MA_DHCP_NETWORK]
    :if ([:len $dhcpNet] = 0) do={
        :put ("No DHCP network found for " . $MA_DHCP_NETWORK . ". Update DHCP DNS manually if needed.")
    } else={
        /ip/dhcp-server/network/set $dhcpNet dns-server=$MA_DHCP_DNS_SERVER
        :put ("DHCP network " . $MA_DHCP_NETWORK . " now advertises DNS server " . $MA_DHCP_DNS_SERVER)
    }
}

:put ("Open AdGuard Home setup at http://" . $MA_ROUTER_LAN_IP . ":3000")
:put "During setup, make AdGuard listen on all interfaces or on the container IP."

