# RouterOS Notes

## Container Mode

RouterOS disables container mode by default. The requirements script runs:

```routeros
/system/device-mode/update container=yes
```

MikroTik requires physical confirmation. Follow the terminal prompt exactly, then rerun the scripts after the router applies the change.

## Networking Model

This project uses MikroTik's bridge-with-NAT container pattern:

- RouterOS bridge: `ag-bridge`
- RouterOS bridge IP: `172.17.0.1/24`
- Container veth IP: `172.17.0.2/24`
- Outbound masquerade for `172.17.0.0/24`
- Dst-nat from the router LAN IP to AdGuard for DNS and the setup UI

This keeps AdGuard isolated from the LAN while still allowing clients to use the router LAN IP as DNS.

## Why Not Layer 2 Mode?

Layer 2 mode puts the container directly on your LAN. It can be useful, but every open service in the container is exposed on the LAN. The NAT mode in this project is quieter and easier to reason about for DNS filtering.

## RouterOS DNS Service

The scripts do not disable `/ip dns` and do not rewrite your whole DHCP setup by default. They forward DNS traffic sent to the router LAN IP on port `53` into AdGuard. If you want DHCP leases to advertise the router LAN IP as DNS, set `MA_SET_DHCP_DNS` to `"yes"` in `scripts/00-variables.rsc`.

## Admin Port

AdGuard Home starts its setup wizard on port `3000`. Keep it there unless you also update the NAT and firewall rules. Forwarding port `80` can conflict with RouterOS WebFig.

