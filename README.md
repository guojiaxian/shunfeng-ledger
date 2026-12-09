<div align="center">

# 🚗 顺风·账本

一个面向顺风车司机的收支记账 Android 应用，支持 **拍照识别订单 → 一键入账 → 数据统计** 的完整闭环。

![platform](https://img.shields.io/badge/platform-Android-2E8B7E.svg?style=flat-square)
![minSdk](https://img.shields.io/badge/minSdk-23-6B9E5E.svg?style=flat-square)
![targetSdk](https://img.shields.io/badge/targetSdk-34-6B9E5E.svg?style=flat-square)
[![Kotlin](https://img.shields.io/badge/Kotlin-1.9.24-7F52FF.svg?style=flat-square)](https://kotlinlang.org)
[![AGP](https://img.shields.io/badge/AGP-8.5.2-3DDC84.svg?style=flat-square)](https://developer.android.com/build/releases/gradle-plugin)
[![Release](https://img.shields.io/github/v/release/guojiaxian/shunfeng-ledger?style=flat-square&label=Release)](https://github.com/guojiaxian/shunfeng-ledger/releases)

*本地优先 · 可选云同步 · 支持桌面小组件*

</div>

---

## 📌 项目简介

「顺风·账本」是一款为网约车 / 顺风车司机打造的轻量记账工具。司机每天会接到大量平台订单（滴滴、高德等），逐笔手动登记耗时费力。本应用通过 **智能大模型识别订单截图**，自动提取车费、时间、起终点、人数、拼座 / 独享等信息并一键入账，同时提供 **里程 / 耗时估算** 与丰富的 **经营数据统计**。

应用采用 **原生 Android + WebView(H5) 混合架构**，原生侧负责 WebView 容器、文件导入与桌面小组件，H5 侧负责业务逻辑与界面交互；v3.0.0 起支持可选的 FastAPI + SQLite 云端同步。

- ✅ **本地优先**：读写先落设备 `localStorage`，断网可用；配置云同步后自动对齐多端数据。
- ✅ **AI 驱动录入**：拍照 / 截图即可由视觉大模型自动识别订单，无需手动填写。
- ✅ **经营统计**：收入、利润、客单价、里程、时长等多维度可视化。

## ✨ 功能特性

| 模块 | 说明 |
|------|------|
| 📷 **智能识别** | 视觉大模型识别订单截图，自动提取时间、起终点、人数、车费、拼座/独享、奖励车费等 |
| 🧭 **里程估算** | 按起终点调用百度/高德地图真实路网，计算驾车里程与耗时（支持同名地点候选） |
| ⚡ **一键入账** | 识别结果需经一次确认即可入账，支持手动增改删 |
| 👤 **首页看板** | 今日订单、今日收入、起终点、类型（拼座/独享）、人数分层展示 |
| 📊 **数据统计** | 总收入、总利润、客单价、总里程、总单数、总天数；独享/拼座占比、里程与耗时分布 |
| 🗓️ **日历视图** | 按日查看历史订单与每日明细 |
| 🧭 **出行足迹** | 出行路网、常去地点词云、黄金线路榜、跨区流向、时刻热力、里程单价散点 |
| ☁️ **云端同步** | 订单、地点缓存与地点合并可同步到自建服务端，多端自动合并 |
| 🖥️ **桌面小组件** | 无解锁即可查看今日收入、单数与最近订单列表 |
| 🧩 **内置提示词** | 识图提示词随版本升级，不提供用户修改，避免误改导致识别不稳定 |
| 🔌 **连接测试** | 设置页内一键测试识图模型与地图 Key 连通性 |

## 📱 应用截图
<p align="center">
  <img src="docs/screenshots/screen-6-settings.jpg" width="30%" alt="首页展示" />
  <img src="docs/screenshots/screen-5-calendar.jpg" width="30%" alt="订单列表" />&nbsp;
  <img src="docs/screenshots/screen-4-stats.jpg" width="30%" alt="日历视图" />&nbsp;
 </p>

<p align="center">
  <sub>首页展示&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;订单列表&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;日历视图</sub>
  
<p align="center">
  <img src="docs/screenshots/screen-1-home.jpg" width="30%" alt="数据统计" />&nbsp;
  <img src="docs/screenshots/screen-2-records.jpg" width="30%" alt="平台对比" />&nbsp;
  <img src="docs/screenshots/screen-3-recognition.jpg" width="30%" alt="统计看板" />
</p>

<p align="center">
  <sub>数据统计&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;平台对比&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;统计看板</sub>
</p>


</p>

## 🛠️ 技术栈

- **语言**：Kotlin 1.9.24 / JavaScript (ES6+)
- **架构**：原生 Android + WebView 混合开发
- **UI**：自定义 H5 界面（暖纸主题）+ 原生布局（小组件 / 启动页）
- **识图**：OpenAI 兼容视觉大模型（豆包 / 千问 / 智谱 / GPT 等可配置）
- **识路**：百度地图 / 高德地图 Web 服务（真实路网驾车路线）
- **云同步**：FastAPI + SQLite 多行表服务端（可选，自建）
- **小组件**：Android AppWidget（`RemoteViews` + `SharedPreferences` 数据桥）
- **网络**：INTERNET / ACCESS_NETWORK_STATE

## 📦 安装

### APK 安装（推荐）

1. 前往 **Releases** 页面下载最新的 `app-release.apk`。
2. 将 APK 传输到手机（或扫码下载）。
3. 点击安装，允许「安装未知来源应用」。
4. 打开「顺风·账本」，进入 **设置** 配置识图大模型与识路地图 Key 后即可使用。

> 最低支持 Android 6.0（API 23）。

### 从源码构建

```bash
# 1. 克隆仓库
git clone https://github.com/guojiaxian/shunfeng-ledger.git
cd shunfeng-ledger

# 2. 配置签名（可选，仅发布 release 需要）
#    将签名文件放在 app/release.jks，并设置环境变量：
export SHUNFENG_STORE_PASSWORD=your_store_password
export SHUNFENG_KEY_PASSWORD=your_key_password

# 3. 构建（debug 免签名）
./gradlew assembleDebug

#    或构建 release（需签名配置）
./gradlew assembleRelease
```

构建产物位于 `app/build/outputs/apk/`。

## 🚀 使用方法

### 1. 配置识图与识路（首次必做）

进入 **设置**：

- **识图大模型**：用于解析订单截图，推荐智谱视觉模型（如 `glm-4.5v` / `glm-4.6v`）。
- **识路**：二选一使用百度地图（AK + SK）或高德地图（Web 服务 Key），按真实路网估算里程与耗时。
- 分别填入对应凭证，可点击 **🔌 连接测试** 验证连通性。
- 识图提示词已内置在代码中，随版本升级，不提供用户修改。

### 2. 录入订单

1. 首页点击「识别订单」。
2. 选择或拍摄一张订单截图。
3. 大模型自动识别出订单信息，**确认一次**即可入账。
4. 识别或手动录入的订单可在流水/日历中查看、修改或删除。

### 3. 查看统计

进入「统计」页查看：
- 总收入、总利润、客单价、总里程、总单数、总天数。
- 独享 / 拼座比例、里程分布、耗时分布图表。
- 「足迹」页查看出行路网、地点词云、线路榜、跨区流向、时刻热力与里程单价散点。

### 4. 云端同步（可选）

进入 **设置 → ☁️ 云端同步**，填入自建服务端地址与访问令牌，点「保存并同步」。服务端部署见 [server/README.md](server/README.md)。订单、地点缓存与地点合并会上云；API 密钥、电耗与同步凭证仅保留本机。

### 5. 桌面小组件

在桌面长按 → 添加「顺风·账本」小组件，即可实时查看今日数据。

## 🤝 贡献指南

欢迎提交 PR 与 Issue！

1. **Fork** 本仓库并创建你的分支。
2. 遵循现有代码风格（Kotlin 官方风格、前端 ES6）。
3. 修改后请自测，确保持模块不影响其余功能。
4. 提交时**严禁包含 API Key、签名文件 `*.jks` 或任何敏感数据**。
5. 通过 Pull Request 提交，并附带清晰的改动说明。

开发环境要求：Android Studio Ladybug+ / JDK 17 / Android SDK 34。

## 📄 目录结构

```
shunfeng-ledger/
├── index.html                     # H5 主界面（业务逻辑，单文件应用）
├── android-app/                   # Android 工程
│   ├── app/
│   │   ├── build.gradle.kts       # 模块构建脚本（含签名配置）
│   │   └── src/main/
│   │       ├── AndroidManifest.xml    # 组件与权限声明
│   │       ├── assets/
│   │       │   └── index.html         # 主界面（业务逻辑构建副本）
│   │       ├── java/com/shunfeng/ledger/
│   │       │   ├── MainActivity.kt    # 主入口 & WebView 桥接
│   │       │   └── TodayWidgetProvider.kt  # 桌面小组件
│   │       └── res/                   # 布局 / 资源 / 主题
│   ├── build.gradle.kts           # 根构建脚本
│   ├── settings.gradle.kts        # 工程配置
│   └── gradlew / gradlew.bat      # Gradle Wrapper
├── server/                        # 云端同步服务端（FastAPI + SQLite）
│   ├── app.py                     # 服务入口
│   ├── scripts/                   # 启停 / 备份等运维脚本
│   └── README.md                  # 部署指南
├── docs/                          # 项目文档
│   ├── reports/                   # 里程重算等历史报告
│   ├── 软件著作权申请资料/          # 软著申报材料归档
│   └── screenshots/               # README 中展示的应用截图
├── archive/                       # 历史一次性脚本与原型归档
│   ├── viz-prototype/             # 早期可视化原型（preview-viz 等）
│   └── recalc-scripts/            # 里程重算一次性脚本与测试素材
├── releases/                      # 本地构建的 APK 产物（不入库）
└── .github/workflows/android-ci.yml # CI 自动构建
```

## 🔒 安全说明

- **API Key**：请写在应用内设置页并保存在设备本地，**切勿提交到仓库**。
- **签名密钥**：签名文件与密码通过环境变量 / Gradle 属性注入，仓库中不存在真实密钥；CI 通过 Secrets 恢复 keystore。
- **数据隐私**：默认仅保存在设备本地；启用云同步后订单、地点缓存与地点合并会发送到你自建的服务端。建议为服务端配置 HTTPS，避免明文传输。

## 📄 许可证

本项目当前未发布正式开源许可证，保留所有权利。如需使用或二次开发请联系作者。

---

<div align="center">Made with 💛 for independent drivers</div>
