# 灵动网速 (NetSpeedIsland)

在 iPhone 灵动岛 / 锁屏上实时显示**下载 / 上传网速**的小 App。

- 灵动岛紧凑态：左边 `↓ 2.3M`，右边 `↑ 128K`
- 点开灵动岛：上下行数值 + 两根速度条
- 锁屏也有一块实时活动卡片
- 主界面有圆形仪表和开关

---

## 一、怎么拿到 IPA（不用 Mac）

工程已经配好 GitHub Actions 云编译，你只需要：

1. 把 `NetSpeedIsland` 整个文件夹上传到 GitHub 一个新仓库
2. 仓库的 **Actions** 页面点 `Build unsigned IPA` → `Run workflow`
3. 等 5～10 分钟，进这次运行 → 底部 **Artifacts** → 下载 `NetSpeedIsland-ipa`
4. 解压得到 `NetSpeedIsland.ipa`

> 第一次跑会慢一点（要装 XcodeGen、编译 Widget 扩展）。

## 二、签名安装

你有证书，用 **eSign / 轻松签 / Sideloadly / AltStore** 都行，注意两点：

1. **要签主 App 和 `PlugIns/SpeedWidget.appex` 两个包**（eSign 默认会递归签，Sideloadly 勾选 “Sign Extensions”）
2. 两个包的 Bundle ID 必须符合你证书的 App ID 通配规则：
   - App：`com.yg.netspeedisland`
   - 扩展：`com.yg.netspeedisland.widget`
   签之前可以在工具里改成你自己的前缀，比如 `com.你的名字.netspeedisland`

## 三、怎么用

1. 打开 App → 允许通知（灵动岛要通知权限）
2. 点 **开始灵动岛**
3. 回到桌面，灵动岛就出现实时网速了
4. 不想看了点 **停止灵动岛**

---

## 四、技术说明（为什么这么实现）

### 1. 读网速

`getifaddrs()` 遍历 `AF_LINK` 接口，取 `if_data.ifi_ibytes / ifi_obytes` 累计字节数，每秒做差除时间。
只统计 `en*`（Wi-Fi）和 `pdp_ip*`（蜂窝），排除 `lo0`、`utun`、`awdl` 这些干扰接口。

这部分**不需要任何特殊权限**。

### 2. 灵动岛显示

第三方 App 不能直接往灵动岛画东西，只能通过 **Live Activity（实时活动）**：

- 紧凑态（leading/trailing）显示两个数字
- 展开态显示数值 + 进度条
- 更新靠 App 内 `activity.update()`，每秒一次

### 3. 后台保活（关键）

App 进后台 ~30 秒就会被挂起，`activity.update()` 就停了。
所以这里用了 **静音音频保活**：

- `Info.plist` 声明 `UIBackgroundModes = [audio]`
- 用 `AVAudioEngine` 循环播放一段全 0 的音频
- 音频会话用 `.mixWithOthers`，**不会**打断你正在听的歌
- 因为采样值全是 0，**手机不会出声**

这样 App 在后台能一直跑，实现真正的“实时”。

> 注意：App Store 审核会因为这个拒（音频保活属于灰色手段），**自签自己用没问题**。

### 4. 限制

| 限制 | 说明 |
|---|---|
| 必须先点“开始” | iOS 不允许 App 无提示地启动实时活动 |
| 实时活动最长 8 小时 | 系统会强制结束，重新点一下开始即可 |
| 耗电 | 每秒采样 + 音频保活，约等于后台播放音乐 |
| 需要 iOS 16.2+ | 灵动岛机型（iPhone 14 Pro 及以上） |

---

## 五、目录结构

```
NetSpeedIsland/
├── project.yml                    # XcodeGen 工程描述（CI 自动生成 .xcodeproj）
├── App/
│   ├── NetSpeedIslandApp.swift    # 入口
│   ├── ContentView.swift          # 主界面
│   ├── SpeedBridge.swift          # 采样调度 + 实时活动控制
│   ├── SpeedMonitor.swift         # getifaddrs 网速计算
│   ├── KeepAliveAudio.swift       # 静音音频保活
│   └── Info.plist
├── Shared/
│   └── SpeedActivityAttributes.swift   # App / Widget 共用数据模型
├── Widget/
│   ├── SpeedLiveActivity.swift    # 灵动岛 + 锁屏 UI
│   └── Info.plist
└── .github/workflows/build.yml    # 云编译出 IPA
```

## 六、想改的地方

| 想要 | 改哪 |
|---|---|
| 刷新更快（0.5 秒） | `SpeedBridge.swift` 里 `interval` 改成 `0.5` |
| 灵动岛只显示下载 | `SpeedLiveActivity.swift` 的 `compactTrailing` 换成别的 |
| 单位想用 Mbps | `SpeedMonitor.format()` 里把 `/1024` 换成 `*8/1_000_000` |
| 只在 Wi-Fi 下统计 | `SpeedMonitor.swift` 的 `hasPrefix("en")` 去掉 `pdp_ip` |
