# Why this approach is uncommon

If keeping CGNAT mappings alive with periodic pings is so simple, why doesn't every CGNAT user do it?

## Most CGNAT users don't hit this exact case

The "ping to keep alive" approach only helps a narrow band of CGNAT setups:

```
Hole punching success rate
  high │ ┌─── Easy NAT (full cone, tool not needed)
       │ │
       │ │     ← This tool helps here
       │ │       (mappings work but expire fast)
       │ │
   low │ │___ Hard NAT (symmetric, tool can't help)
       └─────────────────────────────
         short      mapping timeout      long
```

Most users fall into "hard NAT" or "easy NAT" — both ends. The intermediate case (hole punching works, but mappings age out before the next packet arrives) is less common, so the obvious solution is less talked about.

## Tailscale already does some keep-alive

Tailscale's wireguard implementation sends keepalive packets between connected peers. So in normal usage, the hole stays open as long as both peers are exchanging traffic.

The problem comes when:
- Both peers go idle (no application traffic).
- The CGNAT timeout is shorter than wireguard's keepalive interval.
- The remote peer initiates contact — its packets are dropped because the mapping aged out.

In that case, only the CGNAT-side peer can re-open the hole, by sending an outbound packet first.

## The ecosystem pushes alternatives

When users complain about unstable CGNAT, the standard advice from the community is:

1. Get a public IP (best, but often impossible).
2. Use IPv6 (best when available, but partial deployment).
3. Self-host a DERP (good, but requires a VPS).
4. Tailscale Peer Relay (good, official feature, requires a public IP node).

All four sidestep the problem by routing around it. Periodic pings, by contrast, accept the limitation and work within it. The community focus on "proper" solutions means the workaround stays under the radar.

## The official position

Tailscale's [NAT traversal blog post](https://tailscale.com/blog/nat-traversal-improvements-pt-1) explicitly says:

> Mobile networks and large Internet Service Providers (ISPs) often use carrier-grade NAT (CGNAT) [...] These systems tend to be very restrictive—they typically employ short port timeouts and symmetric mapping [...] If you have two mobile devices trying to connect peer-to-peer from different cellular networks, there's a good chance they'll have to use DERP.

The official answer is "use DERP/Peer Relay". This works, but loses the throughput advantage of direct connections.

This tool exists for the case where you'd rather pay a small overhead (one ping every 30 seconds) to keep the direct connection.

## Trade-offs to be aware of

- **Tiny extra traffic**: a few packets every 30 seconds, negligible.
- **Tiny extra battery on mobile**: don't run this on battery-powered devices, only on always-on routers/servers.
- **Logs grow**: rotation handles this, but be aware if you point logs to flash storage.
- **Doesn't help if the CGNAT changes its external IP**: if your ISP rotates IPs (rare), Tailscale needs to re-discover and re-punch.

## Why publish this at all

Two reasons:

1. **The narrow case is real**. There are users in this exact situation, and a focused tool helps more than yet another generic Tailscale wrapper.
2. **Document the diagnostic process**. The repo includes troubleshooting docs that walk through identifying whether you're in this specific edge case. Even users who don't end up using the tool may learn something about their network.
