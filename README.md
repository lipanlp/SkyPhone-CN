<!-- Modified by SkyPhone CN contributors. -->
<p align="center">
  <img src="Examples/CellUseDemo/App.xcassets/AppIcon.appiconset/Skydive.png" width="104" alt="SkyPhone CN">
</p>

<h1 align="center">SkyPhone CN</h1>
<p align="center">用中文语音控制 iPhone，保留现有的网络分流。</p>
<p align="center">iOS 27+ · SwiftUI · WebRTC · Apache-2.0</p>

SkyPhone CN 是一个非官方的开源 iOS 客户端。它通过 Skydive 理解你共享的屏幕和语音，在已配对的 iPhone 上执行点按、滑动和输入。完成安装、设备准备和配对后，日常使用可以断开 Mac。实时会话仍需要联网，并使用具有 Skydive 访问权限的 ChatGPT 账号。

**第一次测试**可以打开计算器，清零后说「点一下数字 7」。看到结果后回到 SkyPhone CN，点「停止」。建议在熟悉暂停和停止操作后再尝试跨应用任务。

> [!IMPORTANT]
> 共享期间，OpenAI 可以接收麦克风声音和整个屏幕，包括可见通知。打开密码、支付或私人消息页面前请停止共享。请全程监督自动操作。此项目独立于 OpenAI 和 Apple，第三方服务变更可能影响登录和会话。

## 这个版本做了什么

- **简体中文**　覆盖登录、设备配对、故障提示、实时活动和快捷指令。未翻译的内容回退到英文。
- **中英文识别**　本地指令支持「点击通用」「点按 通用」「向下滚动」等写法。标签有重名时停止点按。
- **文字输入**　实时会话通过剪贴板处理中文、表情和长文本，系统可能要求允许粘贴。独立的本地单步测试仍限于 32 个可打印 ASCII 字符。
- **两种连接方式**　默认使用已有 VPN 的本机回环。内置 VPN 可单独构建。两种方式都保留实时活动扩展。
- **隐私默认值**　默认不配置 Mixpanel 令牌、不开启单独代理和上游反馈入口。公开代码不包含签名证书、配对记录、订阅或节点。

## 选择连接方式

| 构建参数 | 适用情况 | 注意事项 |
| --- | --- | --- |
| `external`（默认） | 已有能把 `10.7.0.1` 的连接送回本机的 VPN，例如支持回环的 Clash Mi 配置 | 可用个人开发团队尝试自签。SkyPhone 只验证现有回环，不会主动切换 VPN |
| `embedded` | 希望 SkyPhone 自己建立本地隧道 | 需要支持 Network Extensions 的签名团队。启用时可能中断原有 VPN |

### 在 Clash Mi 中配置回环

先备份现有配置。如果已有覆写脚本，请在原有脚本中合并下面的设置，避免替换策略组、订阅或 DNS。

```yaml
tun:
  loopback-address:
    - 10.7.0.1
```

若使用 JavaScript，可在原有 `main(config)` 返回配置对象前加入以下两行，保留其他回环地址。

```js
config.tun = config.tun || {};
config.tun["loopback-address"] = [...new Set([...(config.tun["loopback-address"] || []), "10.7.0.1"])];
```

重连后，在 SkyPhone CN 中进入「设置 → 手机控制」并继续。应用会检测本机往返，UDP 未通过时再尝试 TCP。单独添加一条 `DIRECT` 分流规则无法产生回环。若已有 VPN 负责上网，保持「自动代理」关闭即可。请分别核对登录、语音和屏幕传输实际采用的线路。

## 从源码构建

准备一台 Mac、Xcode 27、Git、Python 3、XcodeGen、ripgrep 和 rustup。脚本使用 Rust 1.95.0，首次构建会下载依赖。支持使用 `DEVELOPER_DIR` 选择并存的 Xcode。

```sh
git clone https://github.com/lipanlp/SkyPhone-CN.git
cd SkyPhone-CN
cp Config/Local.xcconfig.example Config/Local.xcconfig
```

在 `Config/Local.xcconfig` 中把 `PROBE_BUNDLE_ID` 改为自己的唯一应用标识，用 `PROBE_TEAM` 指定开发团队。这个文件已加入 Git 忽略列表。只做未签名构建时可以跳过本地配置。

```sh
bash Scripts/build-macos.sh external
```

需要内置隧道时将参数换成 `embedded`。两种构建会生成同一个 `CellUseDemo.xcodeproj`。请用构建脚本选择模式，直接运行 XcodeGen 会采用上游的内置隧道配置。

构建产生的 `.build/cell-use-demo-unsigned.ipa` 需要签名才能安装。也可打开生成的工程，选择 `CellUseDemo`、自己的签名团队和 iPhone，再运行安装。签名时保留主应用和实时活动扩展。

**Xcode 26.6 兼容构建**同样只面向 iOS 27 及以上真机。构建脚本在独立副本中适配 DeviceHub 的 Swift 6.3 语法，使用 [兼容声明](Config/Compatibility) 链接设备上的 ScreenCaptureKit。旧版 Xcode 可能无法为较新的机型准备开发者镜像。建议优先使用 Xcode 27。

## 首次配对

1. 保持 iPhone 解锁，打开无线局域网，确认所选回环方式可用。
2. 在「设置 → 手机控制」中允许本地网络访问。按系统提示打开「隐私与安全性 → 开发者模式」，重启后确认。
3. 点「开始配对」，等应用显示配对码，再到 iOS 的开发者模式中选择对应设备并确认。不要分享配对码或配对文件。
4. 如需准备开发者镜像，先查看设备信息提交给 Apple 的提示，再决定是否继续。完成后运行屏幕和触控检查。
5. 在 OpenAI 页面授权自己的账号，确认要共享的内容后再开始会话。

## 验证与排障

- `swift test` 检查基础连接和路由行为。
- `python3 Scripts/bootstrap.py` 准备固定版本的依赖，随后可在 Mac 上运行 `bash Scripts/check-cn.sh`。
- `bash Scripts/test-glass.sh` 在支持 Metal 的 Mac 上渲染三种姿态。
- `python3 Scripts/verify-cn-ipa.py .build/cell-use-demo-unsigned.ipa --mode external` 检查未签名包的架构、扩展、中文资源和框架链接。
- [设备准备](Docs/setup.md) · [连接恢复和文字输入](Docs/live-control.md) · [可选应用内代理](Docs/AutomaticProxy.md) · [贡献指南](CONTRIBUTING.md)

提交问题时请说明机型、iOS 版本、构建模式和能复现问题的最少步骤。请勿上传订阅、节点凭据、账号信息、配对资料或私人屏幕截图。

## 来源与许可

基于 [anandx/skydive-ios Build 122](https://github.com/anandx/skydive-ios/tree/2f957e9a3b7a6e0a7d97584fbb6cbc2edb5c5605)，移植 [wznyun/skydive-ios](https://github.com/wznyun/skydive-ios/commit/9979c8a) 的中文翻译与指令，参考其外部回环方案。感谢 [cell-use](https://github.com/Raynan00/cell-use)、[DeviceHub](https://github.com/JaviSoto/device-hub-ios)、[idevice](https://github.com/jkcoxson/idevice)、[WebRTC](https://github.com/stasel/WebRTC)、[Mobile Dive](https://github.com/PallavAg/mobile-dive) 和 [Freefall](https://github.com/colonelpanic8/freefall) 项目。

本项目采用 [Apache License 2.0](LICENSE)。上游署名与第三方许可见 [NOTICE](NOTICE)、[第三方声明](THIRD_PARTY_NOTICES.md) 和 [Licenses](Licenses)。公开版使用独立绘制的图标和启动图。
