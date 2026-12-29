# NewsWorld 构建记录

> 结论先说：**本地（本机 VM）没有编出 APK；APK 由 GitHub Actions 出。**
> 源码、数据、analyze、单元测试在本机全部通过。下面如实记录本地尝试的过程与失败原因，
> 不把未完成说成完成。

## 本机已验证通过

| 检查 | 结果 |
| --- | --- |
| `python3 tools/validate_data.py` | 通过：287 词（数量、无重复、顺序与 cet6-vocab.md 一致、字段完整）；三期早报 7/11/11 条、趋势 3/3/4 |
| `flutter analyze` | No issues found |
| `flutter test` | 8/8 通过（种子数据 3 个 + SM-2/同步格式 5 个） |
| `flutter pub get` | 通过（Flutter 3.35.4 stable） |

## 本机环境（已装好，可复用）

- Flutter SDK 3.35.4 stable：`~/flutter`（官方 tarball，`--no-same-owner` 解压）。
- JDK 17：Temurin 17.0.21，`~/jdk17`。
- Android SDK：`~/android-sdk`，手动组装（见下）。
- Gradle 8.12（-bin）：已预置到 Gradle 用户目录的 wrapper dists。

## Android SDK 是怎么装上的（sdkmanager 在本机走不通）

本机出口走一个 HTTP 代理（`hatch-egress-proxy:3128`，需认证）。
`curl` 走该代理正常，但 **Java 的 `HttpURLConnection` 在代理 CONNECT 隧道阶段
必然失败**（`NoSuchElementException`，`StringTokenizer.nextToken`，位置在
`doTunneling0`；即使把代理 host/port/用户名/密码写进 JVM 参数也一样）。
因此 `sdkmanager --licenses` 与 `sdkmanager install` 在本机无法使用。

绕过办法（均已做完，可复现）：

1. 用 `curl` 下载 `repository2-1.xml`，从中找到准确的包名；
2. 用 `curl` 直接下载三个 zip 并解压到正确位置：
   - `platform-tools_r37.0.4-linux.zip` → `~/android-sdk/platform-tools`
   - `platform-36_r02.zip` → `~/android-sdk/platforms/android-36`
   - `build-tools_r36_linux.zip` → `~/android-sdk/build-tools/36.0.0`
   - 注意：两个 zip 内都多一层目录（platform-36 内是 `android-36/`，
     build-tools 内是 `android-16/`），需把内容上移一层；
3. 手动写 `~/android-sdk/licenses/android-sdk-license`（标准接受哈希）；
4. `flutter config --android-sdk ~/android-sdk` 与
   `flutter config --jdk-dir ~/jdk17`。

## Gradle wrapper 预置（一个容易踩的坑）

- `android/gradle/wrapper/gradle-wrapper.properties` 已改为
  `gradle-8.12-bin.zip`（-bin 比 -all 小，CI 同样适用）。
- wrapper 的 dist 目录名**不是 URL 的 SHA-256**，而是 Gradle 自定义的哈希编码。
  正确的目录名要用 wrapper 自身的 `PathAssembler` 算（本机实测）：
  `~/.gradle/wrapper/dists/gradle-8.12-bin/cetblhg4pflnnks72fxwobvgv/`，
  内含 `gradle-8.12-bin.zip`、`gradle-8.12/`（已解压）、
  `gradle-8.12-bin.zip.ok`（空标记文件，缺了它 wrapper 会重新下载）。
- 另一个坑：Java 的 `user.home` 是 `/root`，而 shell 的 `$HOME` 是
  `/home/hatch`。Gradle 用户目录默认取 `user.home/.gradle`，
  所以必须显式设置 `GRADLE_USER_HOME=$HOME/.gradle`，否则 wrapper
  与 `~/.gradle/gradle.properties`（含代理 systemProp）都不会被读到。

## 本地 `flutter build apk` 失败原因（已查到根因，不再重试）

共尝试 6 次，错误收敛到同一种：

```
FAILURE: Build failed with an exception.
* What went wrong:
Could not receive a message from the daemon.
```

排查过程：

1. 第 1 次：wrapper 下载 Gradle 失败（Java 代理隧道问题，同上）。
2. 预置 wrapper dist 后，daemon 能正常启动（daemon 日志显示它已监听
   `localhost:37913`，并写下 “Completed writing the daemon greeting”），
   但客户端始终收不到 daemon 的启动问候，约 10 秒后超时，daemon
   因 “no longer found in the daemon registry” 自行退出。
3. `--no-daemon` 也一样失败（Gradle 仍会 fork 一个一次性 daemon，
   同样收不到问候）。
4. 已排除：loopback TCP 本机实测可用（Python socket 127.0.0.1 连通）；
   daemon 进程本身能启动、能写日志，不存在秒退或 crash。

最可能的根因是本机沙箱对嵌套子进程管道/进程间通信的限制
（flutter → gradlew → Gradle 客户端 JVM → daemon JVM，问候消息走
进程管道传递），与本项目代码无关。另有一个次要风险：本机当前可用内存
仅约 200MB（`free` 显示 MemAvailable ~200MB），即使通信通了，
Gradle + Kotlin 编译也很可能触及内存上限。

**因此本地不再重试。GitHub Actions 的标准 Ubuntu runner 没有这些限制，
APK 由 CI 出（见 `.github/workflows/build-apk.yml`）。**

## CI 构建（GitHub Actions，预期通过）

- Runner：`ubuntu-latest`（自带 Android SDK，7GB 内存）。
- 步骤：checkout → setup-java 17（Temurin）→ flutter-action 3.35.4 stable →
  `flutter doctor -v` → `flutter pub get` → `tools/validate_data.py` →
  `flutter analyze` → `flutter test` → `flutter build apk --release` →
  上传 `app-release.apk` 为 Artifact（保留 30 天）。
- 触发：push 到 main、PR、打 tag、手动 workflow_dispatch、release 发布。
- `android/gradle.properties` 里堆内存设为 `-Xmx4G`（脚手架默认 8G，
  在 7GB runner 上不安全，已下调）。

## 用户下一步

1. 在 GitHub 新建仓库（如 `newsworld`），把本项目推上去；
2. Actions → Build APK 变绿后，在 Artifacts 下载 `newsworld-apk`，
   传到手机安装（首次需允许“安装未知应用”）；
3. 在 App 设置页填入同步地址（或先用文件导入 `updates.json`），
   之后每日更新由 RR 生成并更新到该地址。
