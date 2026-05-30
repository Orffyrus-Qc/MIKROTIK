# Creates the AdGuard Home container with persistent USB-backed mounts.

:global MA_BASE_DIR
:global MA_CONTAINER_NAME
:global MA_CONTAINER_VETH
:global MA_IMAGE
:global MA_UPSTREAM_DNS

:if ([:typeof $MA_BASE_DIR] = "nothing") do={ :set MA_BASE_DIR "usb1/mikrotik-adguard" }
:if ([:typeof $MA_CONTAINER_NAME] = "nothing") do={ :set MA_CONTAINER_NAME "adguardhome" }
:if ([:typeof $MA_CONTAINER_VETH] = "nothing") do={ :set MA_CONTAINER_VETH "ag-veth" }
:if ([:typeof $MA_IMAGE] = "nothing") do={ :set MA_IMAGE "adguard/adguardhome:latest" }
:if ([:typeof $MA_UPSTREAM_DNS] = "nothing") do={ :set MA_UPSTREAM_DNS "1.1.1.1" }

:put "Creating AdGuard Home container mounts..."

:if ([:len [/container/mounts/find where list="MOUNT_ADGUARD_WORK"]] = 0) do={
    /container/mounts/add list=MOUNT_ADGUARD_WORK src=($MA_BASE_DIR . "/work") dst=/opt/adguardhome/work
}

:if ([:len [/container/mounts/find where list="MOUNT_ADGUARD_CONF"]] = 0) do={
    /container/mounts/add list=MOUNT_ADGUARD_CONF src=($MA_BASE_DIR . "/conf") dst=/opt/adguardhome/conf
}

:if ([:len [/container/find where name=$MA_CONTAINER_NAME]] = 0) do={
    /container/add name=$MA_CONTAINER_NAME remote-image=$MA_IMAGE interface=$MA_CONTAINER_VETH root-dir=($MA_BASE_DIR . "/root") mountlists=MOUNT_ADGUARD_WORK,MOUNT_ADGUARD_CONF dns=$MA_UPSTREAM_DNS start-on-boot=yes logging=yes
    :put ("Container " . $MA_CONTAINER_NAME . " added. Wait until status becomes stopped before starting it.")
} else={
    :put ("Container " . $MA_CONTAINER_NAME . " already exists. Leaving it unchanged.")
}

/container/print detail where name=$MA_CONTAINER_NAME

