# 代理（iOS 工具）

从你自己的接口拉代理节点 → 选中 → 一键全局代理 → 检测出口 IP / 延迟 / 风险。

## 功能
- 接口拉取：文本行 `host:port:user:pass` 或 JSON（字段名可自定义映射），支持 GET/POST + Token。
- 节点管理：搜索、按低延迟/纯净/原生筛选、一键全量测速（TCP 握手毫秒）。
- 连接：NetworkExtension 隧道 + 系统级 HTTP/HTTPS 代理（`NEProxySettings`），节点为 http 代理端口时生效。
- 出口检测：多源可切
  - ping0.cc 免费（位置、ASN；风险值需付费 key）
  - ipapi.is（免费 1000 次/天，含机房/VPN/代理/Tor + abuser_score）
  - AbuseIPDB（免费 1000 次/天，含 abuseConfidenceScore 0-100 + usageType）
  - 未填 key 自动回退 ip-api（免注册、仅 http、含 proxy/hosting）
- 分流页：iOS 系统限制，第三方 App 无法按 App 分流，只能全局代理（说明已写在页内）。

## 安装（TrollStore / 巨魔）
已按巨魔模式配置，目标 iOS 15.0+，不需要开发者账号，也不需要描述文件：

- 编译后对 `Tunnel.appex` 与主 App 分别 `codesign -f -s -`，并把
  `Sources/Tunnel/Tunnel.entitlements`（`com.apple.developer.network-extension.provider`）、
  `Sources/App/App.entitlements`（`com.apple.developer.network-extensions = packet-tunnel-provider`）
  直接写进二进制。TrollStore 安装时保留这些 entitlements，隧道扩展才能被系统加载。
- 两条出包路径：
  1. `./build_trollstore.sh`（macOS 本地一键，产物 `out/ProxyApp-trollstore.ipa`）
  2. 推到 GitHub 跑 `.github/workflows/build.yml`，下载 artifact `ProxyApp-ipa`
- 装法：用 TrollStore 打开 ipa → Install。**不要再用 Sideloadly 二次签名**，那会丢掉权限。
- 首次点「连接」会弹“添加VPN配置”，允许即可。若连接直接失败，先到「设置 → 通用 → VPN与设备管理」删掉同名旧配置再重连。

## 编译（可选，macOS + Xcode）
```bash
brew install xcodegen
xcodegen generate
open ProxyApp.xcodeproj   # 选择自己的 Team 后 Run
```

## 目录
```
Sources/App        App 界面（SwiftUI，四页：连接/节点/分流/接口）
Sources/Shared     节点模型、接口解析、检测源、延迟测量
Sources/Tunnel     PacketTunnelProvider（系统级代理）
project.yml        XcodeGen 工程定义
```
