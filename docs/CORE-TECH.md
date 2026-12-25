# Reloc 核心技术

作者 Tong · 微信 CintaLt（保留上游开源出处，AGPL-3.0）

## 核心机制
1. 本机虚拟外设：App 在本机起一个软件虚拟配件端点，冒充 MFi 外置 GPS 配件与 iOS 的 accessoryd/locationd 对话，不需要真实硬件。
2. iAP2 协议：用 iAP2 帧格式完成配件识别（Identification，声明 LocationInformationComponent/GPS）、认证挑战签名（MFi 证书+私钥签名，RLMFiSigner）、会话与控制包（SYN/RST）。
3. NMEA 注入：把目标坐标合成标准 NMEA-0183 句子 GPGGA/GPRMC（校验和、UTC 时间、卫星数、HDOP、海拔、EGM96 大地水准面差距、速度/航向），经 iAP2 Location 报文喂给系统，locationd 把它当外置 GPS 定位源，系统级定位随之改变。
4. 遥测合成：NMEATelemetrySynthesizer 做长跳预热、静止微噪声、速度航向连续性，避免定位跳变被系统丢弃；停止时先发降级 HDOP+void 句子（GGA quality=0/RMC V）再发 RST，让系统干净切回真实定位（防回弹/防残留）。
5. 轨迹引擎：TrajectoryEngine 按路线点插值出连续坐标（速度、循环、停靠、海拔剖面、真实运动模型），定时刷新目标坐标再走同一条 NMEA 注入链；摇杆模式同理。
6. 坐标系：WGS-84 为注入基准，国内地图显示做 GCJ-02 互转，微抖动可选。
7. 保活与刷新：后台定位保活防挂起（无静默音频；audio 后台模式仅服务画中画刷新浮窗），LocationRefreshPresenter 引导系统重新订阅定位服务，让外置源被重新采纳；防回弹规则拦截 gs-loc.apple.com 等网络定位回源。
8. 凭据：MFi 证书/私钥可导入存 Keychain，无凭据时能编译能打开界面，但配件认证过不了、注入不生效——这是「用不了」最常见原因。

## 性能
日志批量发布（2Hz）+上限 300 条、快照节流、路线抽稀渲染、海拔图缓存、搜索防抖+缓存，避免主线程被高频发布拖卡。
