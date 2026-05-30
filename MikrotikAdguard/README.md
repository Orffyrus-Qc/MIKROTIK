# MikrotikAdguard

Run AdGuard Home on a MikroTik RB5009UG+S+IN, or another RouterOS v7 arm64 router with container support, using external USB storage.

This project gives you importable RouterOS scripts for:

- RouterOS container requirements and USB storage checks
- Container virtual network setup
- AdGuard Home container mounts and image configuration
- First-run AdGuard startup and optional DHCP DNS handoff
- Updating the AdGuard Home image later

## What This Builds

Default topology:

| Item | Default |
| --- | --- |
| Router LAN IP | `192.168.88.1` |
| USB disk slot | `usb1` |
| Container bridge | `ag-bridge` |
| Container veth | `ag-veth` |
| Container gateway | `172.17.0.1/24` |
| AdGuard container IP | `172.17.0.2/24` |
| AdGuard setup URL | `http://192.168.88.1:3000` |
| DNS forwarded to AdGuard | `192.168.88.1:53` to `172.17.0.2:53` |
| Container image | `adguard/adguardhome:latest` |
| Persistent data | `usb1/mikrotik-adguard` |

## Requirements

- RouterOS v7 with the `container` package installed.
- A router architecture supported by the container package. The RB5009UG+S+IN is arm64.
- Physical access to the router. MikroTik requires reset-button confirmation or a cold reboot when enabling container mode.
- External storage formatted as `ext4`.
- A current backup or export of your RouterOS config before importing scripts.

## USB Storage Format

Use `ext4` for the USB key or SSD. AdGuard Home containers need Linux filesystem behavior such as Unix permissions, ownership, symlinks, and reliable writes. FAT32 and exFAT are poor choices for container root directories and persistent volumes.

Check the disk:

```routeros
/disk print
/file print
```

Format the USB device only after confirming the correct disk slot. This destroys data on that disk:

```routeros
/disk format usb1 file-system=ext4 label=containers mbr-partition-table=no
```

The scripts refuse to continue if the configured disk is not mounted as `ext4`.

## Quick Start

1. Edit `scripts/00-variables.rsc` for your LAN IP, USB disk slot, and preferred container subnet.
2. Upload the `scripts/*.rsc` files to the router using WinBox Files, SFTP, or WebFig.
3. In a RouterOS terminal, import the scripts in this order:

```routeros
/import file-name=00-variables.rsc
/import file-name=01-docker-requirements.rsc
/import file-name=02-configure-virtual-network.rsc
/import file-name=03-configure-container.rsc
/import file-name=04-configure-adguard.rsc
```

If RouterOS asks you to confirm container mode, press the reset button when prompted or perform the cold reboot RouterOS requests, then rerun the import sequence.

## First AdGuard Login

After the container is running, open:

```text
http://192.168.88.1:3000
```

During the AdGuard Home setup wizard:

- Set the DNS listen interface to all interfaces or the container IP `172.17.0.2`.
- Keep the admin interface on port `3000` unless you also add port-forwarding for port `80`.
- After setup, configure clients or DHCP to use `192.168.88.1` as DNS. The RouterOS NAT rules forward DNS traffic to the container.

If you want the script to update the RouterOS DHCP network DNS server automatically, edit `scripts/00-variables.rsc` and set:

```routeros
:global MA_SET_DHCP_DNS "yes"
```

## Scripts

- `scripts/00-variables.rsc`: shared settings.
- `scripts/01-docker-requirements.rsc`: checks the container package, confirms ext4 USB storage, creates directories, and sets the Docker Hub registry.
- `scripts/02-configure-virtual-network.rsc`: creates the bridge, veth, outbound NAT, and DNS/admin dst-nat rules.
- `scripts/03-configure-container.rsc`: creates AdGuard Home persistent mounts and the RouterOS container.
- `scripts/04-configure-adguard.rsc`: starts the container and optionally updates DHCP DNS.
- `scripts/update-adguard.rsc`: stops and updates the AdGuard Home container image.

## Notes

- RouterOS containers are powerful but carry real security risk. Run only images you trust.
- Use a good USB 3.0 stick at minimum. A small SSD on a USB adapter is better for long-term writes.
- Keep RouterOS WebFig on a non-conflicting port if you later forward AdGuard admin to port `80`.
- The default rules expose only DNS `53/tcp`, `53/udp`, and the first-run admin port `3000/tcp` on the router LAN IP.

## References

- MikroTik RouterOS Container documentation: <https://help.mikrotik.com/docs/spaces/ROS/pages/84901929/Container>
- MikroTik RouterOS Disks documentation: <https://help.mikrotik.com/docs/spaces/ROS/pages/91193346/Disks>
- MikroTik RouterOS Files documentation: <https://help.mikrotik.com/docs/spaces/ROS/pages/2555971/Files>
- AdGuard Home Docker image documentation: <https://hub.docker.com/r/adguard/adguardhome>

