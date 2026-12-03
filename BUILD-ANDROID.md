# 松间音乐 1.0 Android 构建

迁移基线为上游 MusicFree `v1.0.0`（`164bd255`）。此版包名为 `com.fengye.songjian`，Android `versionCode` 为 `400012`。

## Windows 构建

安装 JDK 17、Node.js 22.22.1 或以上及 Android SDK Command-line Tools。构建需要 Android SDK Platform 37.0、Build Tools 37.0.0（应用）和 36.0.0（部分库）、NDK 27.1.12297006、CMake 3.31.6 及递归初始化的 TagLib 子模块。Gradle Wrapper 固定 9.4.1。Windows 上启用长路径支持，或者在路径较短的位置检出。

```powershell
.\scripts\build-android.ps1 -Variant Debug -InstallDependencies -InstallSdk
.\scripts\build-android.ps1 -Variant Release
.\scripts\build-android.ps1 -Variant Release -Abi all
```

默认构建 `arm64-v8a`，输出到 `android/app/build/outputs/apk/`。脚本默认沿用本机 `E:\tools` 安装位置，其他电脑可传入 `-JavaHome`、`-AndroidSdk` 和 `-GradleHome`。如 SDK 许可未在当前机器接受，可先用 SDK Manager 记录许可。网络访问受限的机器沿用 Gradle 用户目录的 Maven 镜像配置。

Release 使用 `android/keystore.properties` 和原有松间音乐签名密钥。文件里的 `RELEASE_STORE_FILE` 相对于 `android/app` 解析。Debug 使用仓库的调试签名并依赖 Metro。要验证脱离 Metro 的启动，安装签名 Release APK。密钥和属性文件均由 Git 忽略。

## 验证与发版

1. 执行 `npx tsc --noEmit` 与 `npm test -- --runInBand`。
2. 用 Build Tools 的 `aapt2 dump badging` 和 `apksigner verify --print-certs` 检查包名、版本、ABI 与签名。将签名证书指纹与旧版松间音乐 APK 对照。用 `tar -tf` 确认 APK 包含 `assets/index.android.bundle`。
3. 在装有两款应用的测试机用 `adb install -r` 覆盖松间音乐，核对 `com.fengye.songjian` 和 `fun.upup.musicfree` 均存在。检查旧歌单、收藏、插件、播放历史、下载记录、主题和重启后的状态。随后实测车机、四款小部件、均衡器、悬浮歌词、本地扫描、批量下载及 WebDAV。
4. 将已验证的签名 APK 上传到松间音乐的发布渠道后，更新 `l1005268416/MusicFree` 的 `master` 分支上的 `release/version.json`。沿用 `version`、`changeLog`、`download` 字段，下载地址使用松间音乐 HTTPS 发布链接。客户端读 GitHub Raw 与 jsDelivr 上的同一份清单。

## 本次 Android 验证

- ARM64 Release 签名包构建成功，校验通过。包内含 Hermes JS bundle，签名证书与测试机原安装包一致，APK 通过 16 KiB ZIP 对齐检查。
- Android 17 测试机完成 0.6.2 → 1.0.0 覆盖安装和冷启动。原版 MusicFree 的安装路径一致。
- 对比升级前后导出的备份，5 个歌单、177 首歌及 54 个可导出的网络插件来源均保留。新版备份导出和插件安装链接确认界面可用。
- 在播放页打开均衡器，确认系统预设和五段调节控件显示正常。系统识别到四款桌面小部件和车机媒体服务。车机播放、桌面小部件交互、实时 WebDAV 连接和 iOS 构建待对应环境验证。
