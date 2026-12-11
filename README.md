# 链接解析下载器 · XCPad 版（Objective-C + UIKit）

按《XCPad 构建 App 规范》实现，可在 iPhone 上用 XCPad 直接编译出 TrollStore 可装的 IPA。
设计向 Claude 应用看齐，颜色令牌与安卓版 `Theme.kt` / 电脑版 `theme.py` 完全一致。

## 文件结构（对照规范）

```
LinkDownloaderXCPad/
├── main.m               ← 源码入口（AppDelegate + main）
├── Info.plist            ← 应用信息（已填实际值，无占位符）
├── entitlements.plist    ← platform-application + get-task-allow（按规范，勿加 no-sandbox）
├── xc_build.sh           ← 构建脚本（占位符已替换；加了 -framework QuartzCore）
├── README.md
└── Sources/              ← 规范允许的唯一额外源码目录（会被编译）
    ├── Theme.h / Theme.m       颜色令牌（浅/深动态色）+ Spark 星芒动画 + Toast + 卡片组件
    ├── Model.h / Model.m       数据模型 + LDStore 全局状态 + Mock 解析引擎
    ├── App.h / App.m           首页（问候/Composer/结果列表）+ 抽屉 + 视频/网盘卡片
    └── Pages.h / Pages.m       下载 / 历史记录 / 设置 三页
```

## 在 XCPad 里使用

1. XCPad 新建 App 项目，**项目名必须是 `linkdownloader`**（与 `Info.plist` 的
   `CFBundleExecutable` 和 `xc_build.sh` 里的 `NAME` 一致；若用别的名字，改这两处即可）
2. 把本目录的文件复制进项目目录（`Sources/` 一起复制）
3. 构建 → 得到 `build/linkdownloader.ipa` → TrollStore 安装

## 已实现界面

- **首页**：橙色星芒 + 衬线问候语（按时段/星期随机）、底部 Composer（黑色「粘贴并解析」↔
  橙色发送箭头、选项胶囊）、「思考中」星芒动画 → 视频卡片 + 网盘卡片
- **视频卡片**：缩略图角标（杜比视界）、清晰度 ActionSheet（选中打勾）、下载进度 →
  「✓ 已完成 · 校验通过」、「⋯」更多操作（分享/存封面/移除）
- **网盘卡片**：单色云朵「封面」、黄色登录提示 + 扫码登录、三态文件树勾选（黑底白勾）、
  CRC64 校验提示
- **抽屉**：衬线软件名、下载/历史/设置、视频分区 + 网盘分区、最近下载、头像
- **下载 / 历史 / 设置**：任务卡进度、筛选胶囊（全部/视频/网盘）、账号卡片（黑色「大会员」
  胶囊）+ 分组行（开关 accent 色）
- **深浅色**跟随系统（dynamic provider，深色用暖灰层级非纯黑）；44×44pt 热区；触感反馈

## 与 SwiftUI 版的关系

`LinkDownloaderiOS/`（SwiftUI + xcodeproj）是给 Mac Xcode 的完整工程；
本目录是同一套 UI 的 ObjC 平移，供 XCPad 设备端编译。两者共用同一设计体系。

## 对接真实解析内核

解析逻辑全部收在 `Model.m` 的 `LDStore`：把 `submit:` 里的 Mock 换成 yt-dlp 内核调用、
`animateProgress:` 换成下载服务推送即可，界面层不用动。
