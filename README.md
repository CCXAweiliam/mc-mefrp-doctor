# mc-mefrp-doctor｜Minecraft Java 联机报错 `getsockopt` 一键体检工具 + 在线仿真实验室

> **在线直接试玩（无需下载，打开即用）**
> - **交互实验室总入口**：<https://ccxaweiliam.github.io/mc-mefrp-doctor/>
> - **NetPulse Lab（NAT 穿透 & `getsockopt` 数据包模拟器）**：<https://ccxaweiliam.github.io/mc-mefrp-doctor/netpulse.html>
> - **TickScope Lab（MC 20 TPS / 50ms 卡顿预算示波器）**：<https://ccxaweiliam.github.io/mc-mefrp-doctor/tickscope.html>

自己和朋友用 **ME Frp V5（幻缘映射）** 联机玩《我的世界》Java 版时，经常遇到两个令人头疼的报错：

- **`Connection timed out: getsockopt`**（握手超时：隧道未启动、远程地址填错或防火墙拦截）
- **`Connection refused: getsockopt`**（连接被拒：本地端口未开启，或「对局域网开放」重开存档后 5 位端口变了但隧道没跟着改）

这个小工具是一个**纯本地只读、零修改系统、无需管理员权限**的 PowerShell 体检脚本。双击即可在 3 秒内帮你自动查清问题出在哪一段，并直接打印出要填进 ME Frp 面板的 TCP 隧道参数。

---

## 一、快速使用（Windows）

1. 下载本仓库 ZIP（右上角 `Code` → `Download ZIP`）并解压到任意目录（如果是独立开服端，放到与 `server.properties` 同目录还能一并读取开服配置）。
2. 先启动 Minecraft 并点 **「对局域网开放」**（或先启动独立开服端）。
3. 双击运行 **`点我一键体检.bat`**（或在终端执行 `.\mc-mefrp-doctor.ps1`）。

> 仅预览输出格式时可执行：`powershell -ExecutionPolicy Bypass -File .\mc-mefrp-doctor.ps1 -Demo`

---

## 二、它会自动帮你查什么？

1. **自动抓出当前 Java 监听端口**：自动识别 `javaw.exe` / `java.exe` 实际监听的端口（解决「对局域网开放」每次重开存档随机生成 5 位端口导致填错的痛点），并检测同目录 `server.properties`。
2. **本机回环实测**：直接向 `127.0.0.1:<端口>` 发起真实 TCP 握手测试，验证游戏本身是否就绪。
3. **Windows 防火墙只读核查**：检查是否存在放行 Java 入站连接的规则，提前发现超时隐患。
4. **生成 ME Frp V5 参数卡**：直接给出需要填入面板的 `协议类型 (TCP)`、`本地 IP (127.0.0.1)` 与 `本地端口`。

---

## 三、常见问题速查

| 现象 | 常见原因 | 对应处理 |
| :--- | :--- | :--- |
| 报错 `Connection refused: getsockopt` | 局域网开放重开存档后本地端口变了，或开服端没启动 | 重开世界后重新跑一次本脚本，把新端口填回 ME Frp 隧道 |
| 报错 `Connection timed out: getsockopt` | 隧道协议错选成 UDP/HTTP、客户端掉线、朋友填成了 `127.0.0.1` 或防火墙拦截 | 确认隧道选 **TCP**、客户端在线、朋友填 **面板远程地址:端口** |
| 服务器列表刷得出延迟但点进去报错 | 网络已通，问题在游戏层 | 核对游戏版本号、Mod 加载器与清单、白名单及正版验证设置 |

---

## 四、官方参考链接

- **ME Frp（幻缘映射）官网**：<https://www.mefrp.com/>
- **ME Frp Minecraft 开服联机官方指南**：<https://docs.mefrp.com/docs/app/minecraft>

---

说明｜本项目为个人开源技术小工具，同步参与 ME Frp 官方用户内容征集活动。
