# Troubleshooting

## The Container Package Is Missing

Install the matching `container` package for your RouterOS version and architecture, reboot, then run:

```routeros
/system/package/print where name="container"
```

The scripts stop if the package is not present.

## The USB Disk Is Not ext4

Run:

```routeros
/disk print
```

If the filesystem is not `ext4`, back up anything important and format the correct disk:

```routeros
/disk format usb1 file-system=ext4 label=containers mbr-partition-table=no
```

Replace `usb1` with the slot shown by `/disk print`.

## The Container Stays Extracting

Image pulls and extraction can take a long time on slow USB flash. Use:

```routeros
/container/print detail
/log print where topics~"container"
```

A better USB 3.0 stick or USB SSD usually helps.

## The Setup UI Does Not Open

Check:

```routeros
/container/print detail where name="adguardhome"
/ip/firewall/nat/print where comment~"MikrotikAdguard"
/interface/veth/print detail where name="ag-veth"
```

The container should be running, the NAT rule for port `3000/tcp` should exist, and `ag-veth` should have `172.17.0.2/24`.

## DNS Does Not Resolve

Check that AdGuard Home completed its setup wizard and is listening on port `53`. Then test from a LAN client using `192.168.88.1` as DNS.

If you have a restrictive forward-chain firewall, import or adapt `docs/firewall-rules-example.rsc` and place the rules before your final drop rules.

