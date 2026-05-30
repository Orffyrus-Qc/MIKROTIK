# Checks RouterOS container requirements and prepares external storage.
# This script does not format disks. See README.md for the destructive format command.

:global MA_DISK
:global MA_DISK_LABEL
:global MA_BASE_DIR
:global MA_REGISTRY_URL

:if ([:typeof $MA_DISK] = "nothing") do={ :set MA_DISK "usb1" }
:if ([:typeof $MA_DISK_LABEL] = "nothing") do={ :set MA_DISK_LABEL "containers" }
:if ([:typeof $MA_BASE_DIR] = "nothing") do={ :set MA_BASE_DIR ($MA_DISK . "/mikrotik-adguard") }
:if ([:typeof $MA_REGISTRY_URL] = "nothing") do={ :set MA_REGISTRY_URL "https://registry-1.docker.io" }

:put "Checking RouterOS container package..."
:if ([:len [/system/package/find where name="container" disabled=no]] = 0) do={
    :error "The RouterOS container package is missing or disabled. Install the matching container package, reboot, and rerun this script."
}

:put ("Checking disk " . $MA_DISK . "...")
:local diskId [/disk/find where slot=$MA_DISK]
:if ([:len $diskId] = 0) do={
    :error ("Disk " . $MA_DISK . " was not found. Run /disk print and update MA_DISK in 00-variables.rsc.")
}

:local fs [/disk/get $diskId fs]
:if ($fs != "ext4") do={
    :put ("Disk " . $MA_DISK . " filesystem is '" . $fs . "', not ext4.")
    :put ("To format after backing up data: /disk format " . $MA_DISK . " file-system=ext4 label=" . $MA_DISK_LABEL . " mbr-partition-table=no")
    :error "USB storage must be ext4 before using it for containers."
}

:put ("Creating container directories under " . $MA_BASE_DIR . "...")
:if ([:len [/file/find where name=$MA_BASE_DIR]] = 0) do={ /file/add name=$MA_BASE_DIR type=directory }
:if ([:len [/file/find where name=($MA_BASE_DIR . "/tmp")]] = 0) do={ /file/add name=($MA_BASE_DIR . "/tmp") type=directory }
:if ([:len [/file/find where name=($MA_BASE_DIR . "/root")]] = 0) do={ /file/add name=($MA_BASE_DIR . "/root") type=directory }
:if ([:len [/file/find where name=($MA_BASE_DIR . "/work")]] = 0) do={ /file/add name=($MA_BASE_DIR . "/work") type=directory }
:if ([:len [/file/find where name=($MA_BASE_DIR . "/conf")]] = 0) do={ /file/add name=($MA_BASE_DIR . "/conf") type=directory }

:put "Setting container registry and temporary extraction directory..."
/container/config/set registry-url=$MA_REGISTRY_URL tmpdir=($MA_BASE_DIR . "/tmp")

:put "Enabling RouterOS container mode..."
/system/device-mode/update container=yes

:put "If RouterOS asks for physical confirmation, follow the prompt, then rerun the import sequence."

