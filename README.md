# tailscale-cgnat-keeper

[English](#english) | [中文](#中文)

Keep Tailscale direct connections alive when one peer is behind CGNAT with unstable port mappings.

让 CGNAT 后端口映射不稳定时，Tailscale 也能保持稳定的直连。

---

## English

### What problem does this solve?

If you run Tailscale on an OpenWrt router behind your ISP's CGNAT (your WAN IP starts with `100.64.x.x`), you may have noticed:

- **Direct connection succeeds at first, then drops to DERP after a while.**
- **The remote side cannot reach you unless you ping out first.**
- **iOS / Apple TV stay direct fine, but Linux / Windows drop frequently.**

This is the **CGNAT edge case**: hole punching works once, but the NAT mapping ages out fast (often 30–60 seconds), and the next inbound packet is dropped.

Standard advice (use a public IP, request one from your ISP, run a self-hosted DERP, or use Peer Relay) doesn't always apply or doesn't fully solve it. This tool keeps the hole open by sending one Tailscale ping per peer every 30 seconds from the CGNAT side.

### Is this for me?

Run `tailscale netcheck` on your CGNAT-side device. This tool helps if you see:

```
* IPv4: yes, 100.64.x.x:xxxx              ← CGNAT range
* MappingVariesByDestIP: false             ← hole punching is technically possible
* PortMapping: UPnP, NAT-PMP, PCP          ← upstream router cooperates
```

It won't help if `MappingVariesByDestIP: true` (true symmetric NAT) — in that case nothing short of a relay will work.

### Install (OpenWrt)

```sh
sh -c "$(wget -qO- https://raw.githubusercontent.com/hyseason82/tailscale-cgnat-keeper/main/install.sh)"
```

Then edit the config and start:

```sh
vi /etc/tailscale-cgnat-keeper.conf       # set TARGETS="peer1 peer2 peer3"
/etc/init.d/ts-keeper start
tail -f /tmp/ts-keeper.log
```

### Configuration

`/etc/tailscale-cgnat-keeper.conf`:

| Variable | Default | Description |
|---|---|---|
| `TARGETS` | (required) | Space-separated Tailscale hostnames to keep alive |
| `INTERVAL` | `30` | Seconds between rounds |
| `PING_TIMEOUT` | `5` | Seconds to wait for each ping |
| `LOG_FILE` | `/tmp/ts-keeper.log` | Log file path |
| `LOG_MAX_LINES` | `200` | Log retention lines |
| `TAILSCALE_BIN` | `/usr/sbin/tailscale` | Path to tailscale binary |

### How it works

```
Every INTERVAL seconds, in parallel:
  for each peer in TARGETS:
    tailscale ping -c 1 <peer>
```

Each outbound ping refreshes the CGNAT translation entry. As long as the entry exists, the remote peer can reach back via the same external IP:port that Tailscale already discovered. No new hole punching needed; the existing one just keeps working.

### Uninstall

```sh
sh -c "$(wget -qO- https://raw.githubusercontent.com/hyseason82/tailscale-cgnat-keeper/main/uninstall.sh)"
```

### Detailed background

- [Why CGNAT breaks Tailscale direct connections](docs/cgnat-explained.md)
- [Troubleshooting checklist](docs/troubleshooting.md)
- [Why this approach is uncommon](docs/why-this-works.md)

---

## 中文

### 这个工具解决什么问题？

如果你在 OpenWrt 路由器上跑 Tailscale，且运营商给你的 WAN IP 是 `100.64.x.x` 开头（CGNAT 地址），你可能遇到过：

- **刚开始能直连，过一会就掉到 DERP 中继**
- **对端主动连你，必须等你先 ping 出去才能通**
- **iOS / Apple TV 直连一直稳定，Linux / Windows 经常掉**

这是 CGNAT 的**边缘场景**：UDP 打洞能成功一次，但 NAT 映射超时很快（通常 30-60 秒），下一个入站包就被丢弃。

常见建议（要公网 IP、自建 DERP、用 Peer Relay）不一定适用或不能完全解决。这个工具在 CGNAT 端定期主动 ping，让"洞"一直开着。

### 我适用吗？

在 CGNAT 端的设备上跑 `tailscale netcheck`，看到下面的输出说明本工具能帮到你：

```
* IPv4: yes, 100.64.x.x:xxxx              ← CGNAT 地址段
* MappingVariesByDestIP: false             ← 理论上能打洞
* PortMapping: UPnP, NAT-PMP, PCP          ← 上游路由配合
```

如果 `MappingVariesByDestIP: true`（真正的对称型 NAT），本工具帮不上，只能用中继。

### 安装（OpenWrt）

```sh
sh -c "$(wget -qO- https://raw.githubusercontent.com/hyseason82/tailscale-cgnat-keeper/main/install.sh)"
```

编辑配置并启动：

```sh
vi /etc/tailscale-cgnat-keeper.conf       # 设置 TARGETS="设备1 设备2 设备3"
/etc/init.d/ts-keeper start
tail -f /tmp/ts-keeper.log
```

### 配置项

`/etc/tailscale-cgnat-keeper.conf`：

| 变量 | 默认值 | 说明 |
|---|---|---|
| `TARGETS` | （必填） | 要保活的 Tailscale 主机名，空格分隔 |
| `INTERVAL` | `30` | 两轮之间的间隔秒数 |
| `PING_TIMEOUT` | `5` | 每次 ping 的超时秒数 |
| `LOG_FILE` | `/tmp/ts-keeper.log` | 日志路径 |
| `LOG_MAX_LINES` | `200` | 日志保留行数 |
| `TAILSCALE_BIN` | `/usr/sbin/tailscale` | tailscale 命令路径 |

### 工作原理

```
每 INTERVAL 秒并行执行：
  for 每个 TARGETS 里的设备:
    tailscale ping -c 1 <设备名>
```

每次出站 ping 都会刷新 CGNAT 上的映射条目。只要这个映射还在，对端就能通过 Tailscale 已经发现的外网 IP:端口直接连过来，不用重新打洞。

### 卸载

```sh
sh -c "$(wget -qO- https://raw.githubusercontent.com/hyseason82/tailscale-cgnat-keeper/main/uninstall.sh)"
```

### 详细背景

- [为什么 CGNAT 会让 Tailscale 直连失败](docs/cgnat-explained.zh.md)
- [排查清单](docs/troubleshooting.zh.md)
- [为什么这个方法不常见](docs/why-this-works.zh.md)

---

## License

MIT
