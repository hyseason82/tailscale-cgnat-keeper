# Troubleshooting checklist

Before installing this tool, run through this checklist to confirm it's actually what you need.

## Step 1: confirm CGNAT

```sh
tailscale netcheck
```

Look for the `IPv4` line. If it starts with `100.64.x.x` to `100.127.x.x`, you're behind CGNAT.

If you see a normal public IP, the problem is elsewhere. This tool won't help you.

## Step 2: confirm hole punching is possible

In the same `netcheck` output:

```
* MappingVariesByDestIP: false       ← good, hole punching can work
* PortMapping: UPnP, NAT-PMP, PCP    ← good, upstream cooperates
```

If `MappingVariesByDestIP: true`, you have true symmetric NAT. This tool can't help — go set up a DERP or Peer Relay.

If `PortMapping:` is empty, your upstream router doesn't support UPnP/NAT-PMP. Try enabling UPnP in your router's settings first.

## Step 3: confirm the symptom matches

Run repeatedly:

```sh
tailscale ping <peer>
```

Symptom that matches this tool's purpose:

```
pong from peer (100.x.x.x) via 1.2.3.4:5678 in 200ms     ← direct
pong from peer (100.x.x.x) via 1.2.3.4:5678 in 198ms     ← direct
```

Wait 2 minutes without any traffic, then ping again:

```
pong from peer via DERP(xxx) in 350ms                     ← dropped to relay
```

If this matches, the tool will help.

## Step 4: confirm Tailscale traffic is not being proxied

If you run a transparent proxy on the same OpenWrt (OpenClash, PassWall, SSR, etc.), make sure Tailscale traffic bypasses the proxy. Otherwise STUN sees a proxied IP and hole punching breaks.

For OpenClash, add to "Local IPv4 Bypass":

```
100.64.0.0/10
```

For other proxies, exclude UDP port 41641 (Tailscale's default) and the Tailscale CGNAT range.

## Step 5: confirm the tool is running

After installation:

```sh
/etc/init.d/ts-keeper status
ps w | grep ts-keeper
tail -n 20 /tmp/ts-keeper.log
```

You should see:
- A running process
- Log entries every `INTERVAL` seconds with ping results

## Step 6: verify it works

From the remote peer, after the tool has been running for a few minutes:

```sh
tailscale ping <openwrt-hostname>
```

Should show direct connection (`via x.x.x.x:port`) consistently, even after long idle periods.

## Common issues

### "Self-hosted DERP not connecting"

Tailscale 1.94+ requires the `HostName` field in the ACL `derpMap` even when using IPv4. Add both:

```json
{
    "Name": "myderp",
    "RegionID": 901,
    "HostName": "1.2.3.4",
    "IPv4": "1.2.3.4",
    "DERPPort": 3478,
    "InsecureForTests": true
}
```

### "Direct connection comes back briefly then drops"

Increase `INTERVAL` frequency by lowering its value. Try `INTERVAL=20` or `INTERVAL=15`.

Some CGNAT deployments have very aggressive timeouts (15-20s). If 30s isn't enough, lower it.

### "Tailscale auto-updates broke something"

If you upgraded to a version with bugs (1.96.x had nftables issues on some OpenWrt builds), pin to a known-good version:

```sh
tailscale set --auto-update=false
```

Then manually install the version you want.
