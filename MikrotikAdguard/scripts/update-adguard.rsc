# Updates the AdGuard Home container image.
# Persistent work/conf directories are kept on USB storage.

:global MA_CONTAINER_NAME
:if ([:typeof $MA_CONTAINER_NAME] = "nothing") do={ :set MA_CONTAINER_NAME "adguardhome" }

:local containerId [/container/find where name=$MA_CONTAINER_NAME]
:if ([:len $containerId] = 0) do={
    :error ("Container " . $MA_CONTAINER_NAME . " does not exist.")
}

:put ("Stopping " . $MA_CONTAINER_NAME . "...")
/container/stop $containerId
:delay 5s

:put ("Updating " . $MA_CONTAINER_NAME . " image...")
/container/update $containerId

:put "Monitor progress with: /container/print detail"
:put ("When status returns to stopped, start it with: /container/start " . $MA_CONTAINER_NAME)

