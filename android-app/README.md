# 顺风·账本 · Android 工程

原生层仅保留 WebView 容器与桌面小组件；业务逻辑、识图、识路、统计与云同步全部在 H5 中实现。**H5 构建源文件是仓库根目录的 `index.html`，构建前需复制到 `app/src/main/assets/index.html`。**

## 构建

- JDK 17 / Android SDK 34 / Gradle Wrapper 8.14.5
- 签名文件 `app/release.jks` 不入库，密码通过 Gradle 属性或环境变量传入：
  `-PSHUNFENG_STORE_PASSWORD=<密码> -PSHUNFENG_KEY_PASSWORD=<密码>`
- 版本号三处同步：根目录 `index.html` 的 `APP_VERSION`、`app/build.gradle.kts` 的 `versionCode/versionName`、复制后的 `assets/index.html`

```bash
cd android-app
JAVA_HOME=/opt/java/jdk-17.0.20.1+1 \
PATH=/opt/java/jdk-17.0.20.1+1/bin:$PATH \
sh gradlew assembleRelease -x lint --no-daemon \
  -PSHUNFENG_STORE_PASSWORD=<密码> \
  -PSHUNFENG_KEY_PASSWORD=<密码>
```

产物位于 `app/build/outputs/apk/release/`。

## 原生职责

- `MainActivity.kt`：WebView 配置、沉浸式系统栏与 `--sat/--sab` 注入、文件选择器、外部分享图片/JSON 导入、微信拉起、订单数据同步到小组件。
- `TodayWidgetProvider.kt`：读取 SharedPreferences 中的订单 JSON，展示今日收入、单数与最近 3 条订单。
- 识图由 H5 调用用户配置的视觉大模型完成；原生层不再包含 Tesseract OCR 引擎与训练数据。

## 目录

```
app/src/main/
├── AndroidManifest.xml
├── assets/index.html                 # H5 构建副本（由根目录复制）
├── java/com/shunfeng/ledger/
│   ├── MainActivity.kt
│   └── TodayWidgetProvider.kt
└── res/                              # 布局 / 图标 / 主题 / 小组件配置
```
