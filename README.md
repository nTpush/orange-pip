# 小橙搭子 · Pip

> **Pip — a little offline notebook for days, decisions, and ten kilometers.**
> 一个人，零服务器、零账号，也能把一个念头做成能上架的作品。

一个完全离线的 iOS 小 App：住着一只叫「小橙」的橙子，陪你过日子、一起决定、一起跑完 10 公里。

- 零网络请求、零第三方 SDK、零账号与追踪
- 21 个 Swift 文件 / 约 4,900 行代码 / 31 张本地图片 / 0 第三方依赖
- 数据以 SwiftData 存在本机，可导出 JSON 备份，也可一键抹除

## 仓库内容

| 路径 | 说明 |
|---|---|
| `AndTime.xcodeproj` / `AndTime/` | Xcode 工程与全部源码、素材 |
| `AndTime_独立开发手记.html` | 从旧 Vue 原型到可上架的完整制作手记（含真实数字与待办） |
| `AndTime_可替换卡片素材清单.html` | 可按需换皮的素材清单 |
| `AndTime_商店文案.md` | App Store 描述、截图文案、审核备注 |
| `asset_provenance/` | 素材溯源台账模板（原件不公开） |
| `privacy.html` / `terms.html` | 公开版隐私政策与使用条款，与 App 内文本一致 |
| `store_assets/` | App Store 截图成品图：`*_1320x2868.png`（6.9 英寸大屏）与 `iphone_medium/*_1206x2622.png`（App Store Connect 必填的中等屏尺寸） |
| `verify_offline.sh` | 离线自检脚本 |

## 本地构建

用 Xcode 打开 `AndTime.xcodeproj`，选择 iOS 模拟器直接 Build。

> **字体说明**：内嵌字体为霞鹜文楷（LXGW WenKai）子集化并改名后的 `PipWenKai-Regular.ttf`（3.5 MB，含完整 GB2312 常用字，覆盖用户自填内容）与 `PipWenKai-Medium.ttf`（339 KB，仅用于固定点缀文案），共 3.87 MB，遵循 SIL OFL 1.1，授权全文见 `AndTime/Resources/Fonts/OFL-LXGWWenKai.txt`。改名是为了遵守 OFL 的保留字体名条款；新增固定 UI 文案后需用新字重重新子集化 Medium。

构建后可运行离线自检：

```bash
./verify_offline.sh
```

## 状态

- 构建零警告，离线校验三项通过
- 已在 App Store（中国区）上架：`小橙搭子` v1.0，2026-12-26 发布，https://apps.apple.com/cn/app/id6851925436
- 本仓库暂无开源许可证，代码与插画版权归作者所有
