# 小橙搭子 · 素材溯源台账（AI 生成记录）

> 用途：为 App 内所有 AI 生成 / 外部图片素材保留来源与时间证据，供上架审核、版权问询或定制交付时查证。
> 原则：**只增不改**——`originals/` 中保存的是带「豆包AI生成」水印或未经加工的原件，App 内使用的去水印/裁切版本不覆盖原件。
> 本目录**不在 `AndTime/AndTime/` 内**，不会被打包进 App。

## 一、原件清单（已归档）

时间戳为剪贴板保存时刻（UTC，北京时间 = UTC+8）。文件均从 `~/.workbuddy/clipboard-images/` 原样复制，MD5 与原件一致。

| 编号 | 用途 / App 内资源 | 原件文件（`originals/`） | 原始来源与时间(UTC) | MD5 | 加工说明 |
|---|---|---|---|---|---|
| A0 | App Icon → `AppIcon.appiconset/AppIcon-1024.png` | `A0_icon_generated_2048.png`（2048²） | ImageGen 以 `expr_grin` 为参考生成，2026-12-24 上午 | `085127a63f72c03b68dfb44da16dd5ce` | `sips` 缩至 1024 → 两轮中值/均值去白点 → 输出不透明 PNG |
| A1 | 首页 Hero 背景 → `Hero/hero_bg.imageset/hero_bg.png` | `A1_hero_raw.jpg`（1807×1305） | `clipboard-2026-12-24T08-08-58-367Z-ecf500be.jpg`，豆包 | `598bacbcd017e68196a67e4e938a6a68` | 水印 bbox(1576,1235–1776,1277) → 垂直插值 + 横向滑动均值 ±14 + 8px 羽化 + 颗粒噪声 → 1080×780 |
| C1 | 决定页/破 PB 彩屑 → `Decor/deco_confetti.imageset/` | `C1_confetti_raw.png`（1536² 透明） | `clipboard-2026-12-24T07-57-25-593Z-5a98bae1.png`，豆包 | `922420f92ca882060297cb6f987b8acf` | 水印 y1451–1506 / x1262–1503 → 清空 y≥1270 → 裁 y296..1260 → 1200×753 透明 PNG |
| E1 | 日子 tab → `Tabs/tab_time.imageset/` | `E1_tab_time_raw.jpg`（1536²） | `clipboard-2026-12-24T08-23-19-185Z-f80ca4ca.jpg`，豆包 | `bf2cce8f9271d497ac70ddf60217f05b` | 泛洪去白底(min≥224)+羽化 → 清 x≥1240/y≥1432 水印 → 内容 bbox 正方形×1.12 → 30/60/90px |
| E2 | 安排 tab → `Tabs/tab_plan.imageset/` | `E2_tab_plan_raw.jpg`（1536²） | `clipboard-2026-12-24T08-30-24-147Z-2117c2dc.jpg`，豆包 | `99b2ef5641bd82c0aa126dfc752a2498` | 同上 |
| E3 | 决定 tab → `Tabs/tab_decide.imageset/` | `E3_tab_decide_raw.jpg`（1536²） | `clipboard-2026-12-24T08-23-19-189Z-f0d1aff3.jpg`，豆包 | `dc16be1f6e2da0ac56125146729e91fc` | 同上 |
| E4 | 奔跑 tab（第一版，未采用） | `E4_tab_run_v1_raw.jpg`（1536²） | `clipboard-2026-12-24T08-14-31-809Z-8a436e8a.jpg`，豆包 | `a2a7dc5f5195b4918c493273c4c09ea5` | 与 E1 同期批次，后被用户指定替换 |
| E5 | 奔跑 tab（现用）→ `Tabs/tab_run.imageset/` | `E5_tab_run_final_raw.jpg`（1536²） | `clipboard-2026-12-24T08-43-16-634Z-cb81e15c.jpg`，豆包 | `ec10dd7b236205ed97acb0a373821dec` | 水印 x1265–1499 / y1454–1503 → 清 x≥1240/y≥1432 → 去白底 → 裁角色+画册 bbox(163,205,1226,1330) 正方形×1.12 → 30/60/90px |
| F1 | 9 个基础表情 → `Expressions/expr_{shy,smug,blank,angry,cry,laugh,sad,wink,grin}` | `F1_expr_sheet_3500.png`（3500²） | 用户下载：`~/Downloads/tukuppt_5e8705dadb1fd1585907162375.png`，图库 PPT 素材 | `92e11c36378ca358c32615e948c191b4` | 按表情中心裁 9 格 → 边界 flood fill 去白底 → 统一 256×256；`grin` 后因右侧缺角改用 `expr_laugh` 覆盖 |
| F2 | 7 个扩展表情 → `Expressions/expr_{dull,surprised,confused,sob,star,joytears,sweat}` | `F2_expr_sheet_1920.jpg`（1920²） | `clipboard-2026-12-24T07-17-18-072Z-943716d0.jpg`，豆包 | `e8637947af4913a9b4e98e5cd465b81c` | 按实测橙子包围盒裁 7 个差异最大的表情 → flood fill 去白底 + 边缘柔化 → 256×256 |

> 其他：界面手绘星、胶带、雪花、文字贴纸等均为代码绘制，无外部素材；字体已改为霞鹜文楷（LXGW WenKai，SIL OFL 1.1）子集化改名版 `PipWenKai-Regular/Medium.ttf`，授权全文见 `AndTime/AndTime/Resources/Fonts/OFL-LXGWWenKai.txt`；旧商业字体原件留存于本地 `.local_fonts_backup/`，不随 App 或公开仓库分发。

## 二、待补证据（上架前请补齐）

- [ ] `prompts/` 下补每次豆包生成的**完整提示词、模型/功能名、账号与日期**（豆包对话记录请勿删除；可按 `prompts/` 里的模板逐条填写）。
- [ ] `terms/` 下放**豆包《用户协议》与 AI 生成内容商用说明截图**，截图需带日期；以素材生成当时的版本为准。
- [x] **F1 表情原图（图库 PPT）的授权确认**：用户已于 2026-12-25 确认可商用及 App 内嵌；如手头有授权页面或购买凭证，建议截图存入 `terms/` 一并留档。
- [ ] **A0 图标的 ImageGen 提示词**：从对话历史补录（参考图 `expr_grin`）。
- [ ] 若做私人定制交付：客户项目的素材用客户账号生成，或在合同中写明授权转授。

## 三、留档规范（以后新增素材照此执行）

1. 收到 AI 图后，先把**带水印原件**复制到 `originals/`，命名 `编号_用途_raw.扩展名`，不要改动或覆盖。
2. 在 `prompts/` 新建同名 `.md`，写清「生成日期 / 账号 / 工具与模型 / 完整 Prompt / 原始文件名 / MD5」。
3. 在 `terms/` 保存平台条款截图（带日期），条款更新时另存新文件，不覆盖旧的。
4. 在本表增加一行，记录加工坐标与最终 App 资源名。
5. App 内呈现可以去水印、去白底、裁切；**本目录的原件永远保留水印原样**，以便自证来源。
