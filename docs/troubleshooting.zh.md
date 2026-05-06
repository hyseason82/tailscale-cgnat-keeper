# 排查清单

安装本工具前，先按这个清单确认你的情况是否适用。

## 第一步：确认 CGNAT

```sh
tailscale netcheck
```

看 `IPv4` 那行。如果是 `100.64.x.x` 到 `100.127.x.x`，就是 CGNAT。

如果是正常公网 IP，问题不在这里，本工具帮不上。

## 第二步：确认能打洞

继续看 `netcheck` 输出：

```
* MappingVariesByDestIP: false       ← 好，能打洞
* PortMapping: UPnP, NAT-PMP, PCP    ← 好，上游配合
```

如果 `MappingVariesByDestIP: true`，是真对称型 NAT，本工具帮不上，去搞 DERP 或 Peer Relay。

如果 `PortMapping:` 是空的，上游路由不支持 UPnP/NAT-PMP，先去路由器设置里开 UPnP。

## 第三步：确认症状匹配

反复跑：

```sh
tailscale ping <设备名>
```

匹配本工具的症状：

```
pong from peer (100.x.x.x) via 1.2.3.4:5678 in 200ms     ← 直连
pong from peer (100.x.x.x) via 1.2.3.4:5678 in 198ms     ← 直连
```

闲置 2 分钟不发流量，再 ping：

```
pong from peer via DERP(xxx) in 350ms                     ← 掉到中继了
```

匹配的话，本工具能帮你。

## 第四步：确认 Tailscale 流量没被代理劫持

如果你在 OpenWrt 上跑了透明代理（OpenClash / PassWall / SSR 之类），要让 Tailscale 流量绕过代理，否则 STUN 探测到的是代理出口 IP，打洞会失败。

OpenClash 在"本地 IPv4 绕过地址"里加：

```
100.64.0.0/10
```

其他代理工具需要排除 UDP 41641 端口（Tailscale 默认端口）和 Tailscale CGNAT 网段。

## 第五步：确认工具跑起来了

安装后：

```sh
/etc/init.d/ts-keeper status
ps w | grep ts-keeper
tail -n 20 /tmp/ts-keeper.log
```

应该看到：
- 进程在跑
- 日志里每 `INTERVAL` 秒一条 ping 结果

## 第六步：验证有效

从对端设备，工具跑了几分钟之后：

```sh
tailscale ping <openwrt主机名>
```

应该一直显示直连（`via x.x.x.x:端口`），即使长时间闲置后也能保持。

## 常见问题

### "自建 DERP 连不上"

Tailscale 1.94+ 要求 ACL `derpMap` 里同时有 `HostName` 字段，即使用 IPv4 也要加：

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

### "直连恢复一下又掉了"

把 `INTERVAL` 调小，试试 `INTERVAL=20` 或 `INTERVAL=15`。

有些 CGNAT 超时非常激进（15-20 秒）。30 秒不够就再降。

### "Tailscale 自动更新搞坏了"

如果升级到有 bug 的版本（1.96.x 在某些 OpenWrt 上有 nftables 问题），固定到已知可用的版本：

```sh
tailscale set --auto-update=false
```

然后手动装回你想要的版本。
