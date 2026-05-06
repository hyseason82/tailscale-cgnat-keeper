# Why CGNAT breaks Tailscale direct connections

## What is CGNAT

Carrier-Grade NAT (CGNAT) is an extra layer of NAT operated by your ISP. Instead of giving you a real public IPv4 address, your ISP assigns you an address from `100.64.0.0/10` (RFC 6598), and shares one real public IP among many subscribers.

```
Your devices  →  Your router NAT  →  ISP CGNAT  →  Real public IP  →  Internet
                                     ↑
                                You don't control this layer
```

You can confirm you're behind CGNAT if your WAN IP starts with `100.64.x.x` through `100.127.x.x`.

## Why this breaks Tailscale's hole punching

Tailscale establishes direct connections by **UDP hole punching**:

1. Both peers contact a coordination server (DERP) and report their observed external IP:port.
2. The server tells each peer the other's address.
3. Both peers send a UDP packet to the other's address simultaneously.
4. Each NAT sees outbound traffic to the other's address, so it allows return packets.
5. Direct connection established.

This works when each peer's NAT keeps a **stable, predictable** external port mapping.

CGNAT typically does the opposite:

- **Short timeouts**: mappings expire in 30 seconds to 2 minutes.
- **Symmetric mapping** (sometimes): different external port for each destination — hole punching fails entirely.
- **Endpoint-dependent filtering**: even if a port is open, only specific remote IPs can use it.

## The edge case this tool addresses

Some CGNAT deployments are **endpoint-independent** (good for hole punching) but use **short timeouts** (bad for keeping the connection alive). Symptom:

- First few minutes after Tailscale starts: direct connection works.
- After idle: NAT mapping ages out.
- Remote peer tries to connect: packets dropped at CGNAT, fall back to DERP.
- Local peer pings: outbound packet creates a new mapping, direct works again until idle.

In other words: hole punching succeeds, but the hole closes too fast.

## Solutions, ranked

| Solution | Pros | Cons |
|---|---|---|
| Get a public IPv4 from ISP | Cleanest fix | Often impossible, especially mobile/satellite |
| IPv6 dual stack | Bypasses NAT entirely | Both peers need IPv6 |
| Self-hosted DERP near CGNAT side | Faster hole punching coordination | Requires VPS, bandwidth-limited |
| Tailscale Peer Relay | Easy to set up | Still relayed, not direct |
| **Periodic ping from CGNAT side** | **Maintains existing direct connection** | **Only works for short-timeout, easy-mapping CGNAT** |

This tool is the last option. It's not a replacement for the others — it's complementary, addressing a specific subset of CGNAT issues.

## When this tool will NOT help

- True symmetric NAT (`MappingVariesByDestIP: true` in `tailscale netcheck`).
- Strict firewalls blocking all unsolicited UDP.
- Peer is also behind hard NAT — both ends need to coordinate, ping alone won't help.

In those cases, use a relay (DERP / Peer Relay).
