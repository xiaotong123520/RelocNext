# Fork 借鉴记录（AGPL-3.0）

作者 Tong · 微信 CintaLt。上游 Reukix/Reloc 已停更，保留上游开源出处。本 fork RelocNext（xiaotong123520/RelocNext）参考了其他开源 fork 的功能与优化思路，代码为本仓库自写实现，遵循 AGPL-3.0。以下逐项注明来源与合入状态。

## hankinsus/MFi-v3

已合入：

- 地图链接粘贴选点（`MapLinkParser`）
- 阶梯式刷新倒计时（`RefreshCountdownPreset.effectiveSeconds`）
- QX 等防回弹规则（`ProxyRuleFormat`，含 Quantumult X 格式）
- MFi 凭据运行时导入：设置页两步选文件（certificate.p7b → identity.pk8），校验文件大小与签名器可构造后存入钥匙串（`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`），导入凭据优先于内置、可移除（`MFiCredentialKeychain`）
- LongJump 冷启动预热：>15 km 跳转时卫星数 6→11、HDOP 2.2→0.7 渐进接入 NMEA 生成（`NMEATelemetrySynthesizer.beginLongJumpWarmup`，会话启动与中途跳点均触发）
- WiFi 模式设置（自动/保持开启/关闭）+ 刷新指引文案（设置页与画中画浮窗；非越狱应用无法直接开关 Wi-Fi，仅作指引）
- 预置收藏城市：东京、纽约、洛杉矶、伦敦、新加坡、香港、首尔，30 km 内已有收藏则不重复添加，仅播种一次
- 协议日志开关：关闭后不再写入新的协议事件
- SideStore/AltStore 源：仓库根目录 `source.json`（发布 Release 时需上传名为 `Reloc-unsigned.ipa` 的资产并同步版本号/大小）
- `scripts/check-no-credentials.sh`：CI 凭据守卫（检查凭据文件、MFi 目录非空文件、PEM 私钥块）
- 默认值：NMEA 间隔默认 2 s、微漂移默认开启（已有用户设置不受影响）

未采纳：移除轨迹/摇杆（本 fork 保留轨迹模拟与虚拟摇杆）。

## copymuse/iReloc

已合入：

- 应用内手动检查更新：设置「关于」区按钮调用 GitHub Releases API（xiaotong123520/RelocNext），比较版本号并可打开 Release 页面；无 Release 时明确提示
- 全球搜索增加 Photon 源：与 Nominatim 并发查询、合并去重（`GlobalPlaceSearch`）
- PiP 设置路径提示：设置「关于」区注明「设置 > 通用 > 画中画 > 自动开启画中画」（此前无此提示，本次新增）

未采纳：品牌绑定凭据保险库/防篡改（与开源自签分发相冲突，且凭据改为用户运行时导入钥匙串）。

## NepetaDev/Relocate（CatLoc）

已合入：

- 收藏重排：列表 `onMove` 拖动排序并持久化（筛选状态下重排可见子集，其余收藏相对位置不变）
- 关于页使用说明入口：设置「关于」区打开内置使用说明

未采纳：

- DVT 双模式（开发者定位模拟引擎 + 隧道扩展）：需要整套开发者模拟引擎、设备配对与 Packet Tunnel 扩展，与本 fork 的本机虚拟外设路线不同，未合入
- 按 App 覆盖位置、NoGPS、ControlCenter 模块等：属越狱能力，非越狱设备做不到，未合入
- 删除轨迹/摇杆、删除语言：本 fork 保留（轨迹、摇杆、6 语）

## 本 fork 已有（非借鉴）

轨迹/摇杆 GPX 导入导出、6 语本地化、路线统计与海拔剖面、KML/GeoJSON 导出、多格式坐标复制等。

## 1.2.0（作者 Tong · 微信 CintaLt）

- 首次须知弹窗 10 秒倒计时（严禁倒卖），设置可重看；关于页作者行
- 未导入 MFi 凭据时主页横幅明示原因并直达设置（修用不了无提示）
- 防回弹规则 Quantumult X 与 Clash 分开格式，可直接复制导入
- 摇杆移动时 NMEA 提升至 4Hz（修卡）；detection 回声错位立即失败重建传输
- 设置关于区：复制当前目标坐标、在地图打开当前目标

## 1.3.0（合并 Reukix/Reloc + copymuse/iReloc，作者 Tong）

- iReloc 思路自写合入：高置信 NMEA（未锁定/突发/远距离 12 星 HDOP 0.4，确认后 0.4–0.6）、平滑静止漂移（有界随机游走替代 ±0.6m 独立跳点）、软重连/热更新不发 void 空帧（突发 12s）、WhenInUse 隐藏指示器时强制持有后台活动会话防挂起、BD-09 手动坐标+整组智能粘贴（经纬对调自动识别）、搜索历史 chips、最近记录分类（定格/轨迹/摇杆）、途经点搜索替换接口、`ireloc://` 与 `relocnext://` URL Scheme 兼容
- Reukix 最新说明合入：iOS 27.4+ 系统硬拦截虚拟外设通道，App 内启动前明确提示，README 兼容范围改为 16.0–27.3.1
- 凭据不再打包：移除 MFi 目录资源打包阶段，凭据仅运行时导入钥匙串，IPA 内无明文密钥（不采纳品牌绑定加密保险库/防篡改/强制更新）
- 元数据统一：更新检查与 source.json 指向 RelocNext，版本 1.3.0 build13

## ios151/wloc-ios-source（wloc 1.3，AGPL-3.0）

20 点审计结论：wloc 双路线——内置隧道+设备配对（路线/跑步环线/摇杆）与不配对 iAP2 虚拟配件（仅固定位置、私钥内置）。RelocNext 单路线虚拟外设已覆盖固定/路线/摇杆，超集于其不配对路线。

已合入（自写实现，`WlocFeatures.swift` / `WlocRunningLoopSheet.swift`）：

- 跑步环线生成器：圆形/椭圆/圆角矩形闭合环线，以当前选点为中心，单圈距离、配速、圈数可调，生成后存为已保存路线走现有轨迹注入链；设置页「wloc 功能」入口
- 定位路线诊断摘要：路线模式、凭据导入状态、路线/收藏计数（环线页内展示）

未采纳：

- 内置隧道+设备配对第二路线：Packet Tunnel 扩展需 NetworkExtension entitlement，未签名侧载拿不到；配对需配对文件+开发者镜像，与本 fork 不配对路线冲突
- 内置私钥：凭据永不进仓库/IPA，保留用户运行时导入钥匙串
