# USB Storage

## Required Format

Use `ext4` for container storage. RouterOS supports formatting disks as ext4, and MikroTik recommends external disk storage for container root directories and volumes.

The AdGuard Home image stores persistent state under:

- `/opt/adguardhome/work`
- `/opt/adguardhome/conf`

Those paths are mounted to:

- `usb1/mikrotik-adguard/work`
- `usb1/mikrotik-adguard/conf`

## Format Command

Formatting is destructive. Confirm the slot first:

```routeros
/disk print
```

Then format the right disk:

```routeros
/disk format usb1 file-system=ext4 label=containers mbr-partition-table=no
```

For a disk that needs an MBR partition table, use:

```routeros
/disk format usb1 file-system=ext4 label=containers mbr-partition-table=yes
```

## Performance

Containers write logs, configuration, blocklists, and extracted image layers. A small SSD is more reliable than a cheap flash drive. MikroTik's container docs recommend fast external media, especially when extracting remote images.

## Safe Removal

Stop the container first, then eject the disk:

```routeros
/container/stop adguardhome
/disk eject usb1
```

