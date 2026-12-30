# 校园寻物 · CampusLostFound

基于 HarmonyOS NEXT / ArkTS / ArkUI 的校园失物招领智能匹配应用，对应《校园失物招领智能匹配平台_系统设计方案》。

## 当前状态

- 已完成 HarmonyOS 工程源码：本地 RDB、种子数据、发布/浏览/详情/地图选点/匹配/认领/通知/我的等页面。
- 已完成核心算法：五因子加权匹配、字符二元组 TF-IDF、Haversine、pHash(DCT)、五态认领状态机。
- 种子数据为 20 条带实拍照片的帖子（`rawfile/photo/seed-*.jpg` + 预计算 pHash；10 失物 + 10 招领，7 对匹配 + 6 条干扰项）。
- 已提供 Node 核心逻辑测试：`tests/core.test.mjs`（8 项通过）与 `tests/seed_match_check.mjs`（7 对命中、6 条干扰无匹配）。
- **已在 DevEco Studio 6.1.1.460 + HarmonyOS SDK 6.1.1(24) 下通过 `assembleHap` 编译**，ArkTS 编译无错误；产物为 `dist/entry-default-unsigned.hap`（2 375 057 字节，未签名）。
- 已在 API 24 模拟器上执行设备端测试 44 条用例（40 条 UI/数据库自动化 + 4 条构建/包体/单元）全部通过；历史缺陷 BUG-001/002/003 已修复并回归（记录见 `../测试记录/`，报告见 `../报告/`）。
- 尚未完成真机安装验证（本机没有签名证书）；在 DevEco 配置自动签名后 Run 即可。

## 运行环境

- DevEco Studio 6.1.1.460（本机已安装：`D:\DevEco Studio`）
- HarmonyOS SDK 6.1.1(24)（本机已随 DevEco 安装：`D:\DevEco Studio\sdk\default\openharmony`）
- 真机或 HarmonyOS 模拟器

> **SDK 不需要另外下载**。DevEco 安装目录下已经带了 HarmonyOS 6.1.1 / API 24 SDK。只需要在 DevEco 的 SDK 设置里确认路径是 `D:\DevEco Studio\sdk`。

## 重要：项目路径必须为纯英文

当前工程路径 `C:\Users\32962\Desktop\Software\CampusLostFound` 已是纯英文，可以直接构建。

如果换机器或移动目录，仍需保持路径只含 ASCII 字符；hvigor 拒绝含中文的路径，会报 `00306003 Invalid project path`。

## 打开与运行

1. 用 DevEco Studio 打开当前 `CampusLostFound` 目录，等待 Sync。
3. SDK 路径确认：`File > Project Structure > SDK`，选择 `D:\DevEco Studio\sdk`。
4. 配置自动签名：`File > Project Structure > Signing Configs`，勾选自动签名。
5. 连接真机或启动模拟器，选择 `entry` 模块，点击 Run。
6. 首次启动会自动建库并写入 20 条带照片种子数据（10 失物 + 10 招领，7 对匹配 + 6 条干扰项）。

如果 Sync 报 hvigor 插件版本不匹配，把根目录 `oh-package.json5` 中的 `@ohos/hvigor-ohos-plugin` 改成 DevEco 自带版本 `6.24.7`。

## 命令行构建（可选）

本机验证时使用的命令：

```powershell
$env:JAVA_HOME='D:\DevEco Studio\jbr'
$env:PATH='D:\DevEco Studio\jbr\bin;D:\DevEco Studio\tools\node;' + $env:PATH
$env:NODE_PATH='D:\DevEco Studio\tools\hvigor'
$env:DEVECO_SDK_HOME='D:\DevEco Studio\sdk'
cd C:\Users\32962\Desktop\Software\CampusLostFound
& 'D:\DevEco Studio\tools\hvigor\bin\hvigorw.bat' assembleHap --no-daemon
```

产物：

```text
entry/build/default/outputs/default/entry-default-unsigned.hap
```

未配置签名时只能得到 unsigned HAP；要装到真机，用 DevEco 自动签名重新 Build。

## 演示账号

应用内置三个账号（课程演示用，无密码认证），在“我的”页切换：

| 账号 | 角色 | 用途 |
|---|---|---|
| 林同学（u-lost） | 失主 | 发布失物、发起认领、确认归还 |
| 周同学（u-found） | 拾取者 | 发布招领、确认对方认领 |
| 管理员（u-admin） | 管理员 | 预留管理角色（FR-15 未实现） |

演示流程：

1. 以“林同学”进入首页，查看 20 条带照片种子（7 对匹配 + 6 条干扰项）。
2. 打开“丢了一把黑色雨伞”，点“查看匹配结果”，能看到与“捡到一把黑色雨伞”的匹配分数（89%；时间 97 / 地点 100 / 品类 100 / 描述 74 / 图片 63）。
3. 点“发起认领”，进入认领详情；在“我的”切换到“周同学”。
4. 打开“我的匹配”中的同一条记录，点“确认匹配”；双方确认后状态变为“认领中”，生成 4 位取件码。
5. 任一方点“确认已归还”，再点“关闭认领”，状态依次变为“已归还”“已关闭”。
6. 也可以发布一条新失物，系统会自动匹配并生成站内通知。

## 已实现功能

- 首页：失物/招领 Tab、关键词搜索、品类筛选、帖子列表
- 发布：类型、标题、品类、时间、地点、描述、图片、pHash
- 地图：静态校园图选点、经纬度映射、地点名
- 详情：图片/占位图、描述、时间、地点、状态、匹配入口
- 匹配：候选过滤、五因子评分、分数条、匹配结果页
- 认领：双方确认、取件码、状态时间线、归还/关闭
- 通知：匹配、确认、归还、超时等站内消息
- 我的：账号切换、我的发布、我的匹配、未读通知

## 目录结构

```text
CampusLostFound/
├─ AppScope/                         应用级配置与图标
├─ entry/src/main/
│  ├─ ets/
│  │  ├─ entryability/EntryAbility.ets
│  │  ├─ pages/
│  │  │  ├─ Index.ets                底部 Tab：首页/发布/我的
│  │  │  ├─ HomePage.ets
│  │  │  ├─ PublishPage.ets
│  │  │  ├─ DetailPage.ets
│  │  │  ├─ MapPickerPage.ets
│  │  │  ├─ MatchPage.ets
│  │  │  ├─ ClaimPage.ets
│  │  │  ├─ MyPage.ets
│  │  │  └─ NotificationsPage.ets
│  │  ├─ components/                 PostCard、ScoreBar、EmptyState
│  │  ├─ model/Models.ets            数据模型与枚举
│  │  ├─ data/                       RDB、Repository、种子数据
│  │  ├─ match/                      MatchEngine、TextUtil、GeoUtil、PhashUtil
│  │  ├─ claim/                      ClaimStateMachine
│  │  ├─ services/                   AppState、MatchService
│  │  └─ utils/                      Date/Id/Image/Format
│  ├─ resources/base/                 字符串、颜色、图标、页面清单
│  └─ resources/rawfile/               campus_map.png、photo/seed-lost-*.jpg、photo/seed-found-*.jpg
├─ tests/core.test.mjs               核心算法 Node 测试
├─ tests/seed_match_check.mjs        种子数据匹配与 pHash 校验
├─ docs/                             设计映射与验证记录
└─ README.md
```

## 核心算法口径

- 时间：`exp(-|Δt| / 72h)`，14 天硬窗口
- 地点：Haversine 距离，`exp(-d / 500m)`，3 km 硬窗口
- 品类：完全一致 1.0，同父类 0.6，否则 0
- 文本：字符二元组 + TF-IDF 余弦
- 图片：32×32 灰度 + DCT + 8×8 低频 + 中位数二值化，64 位 pHash，汉明距离
- 总分：加权平均；图片缺失时重新归一化权重
- 阈值：0.60（课程版参数）；Top-5

## 已知限制

- 课程版没有后端，三个账号在同一台设备切换；多设备同步需要联网版。
- 静态校园地图是示意图，经纬度由点击位置线性映射，适合演示，不追求真实地图精度。
- 图片 pHash 依赖设备 Image Kit；如果某台设备解码失败，图片因子会自动跳过并重新归一化，不影响发布和文本/地点匹配。
- 归还流程在课程版简化为“任一方确认已归还”，真实上线应改为双方各自确认并留痕。
- 未接入 Push Kit，通知为站内消息。
- 未接入真实校园认证、内容审核、举报后台。

## 测试

在项目根目录执行：

```bash
node tests/core.test.mjs
node tests/seed_match_check.mjs
```

测试覆盖 Haversine、字符二元组、TF-IDF、时间/品类分数、pHash、状态机、种子匹配阈值（7 对 + 6 条干扰项）。
设备端自动化测试、日志与报告在仓库外的 `../测试记录/` 与 `../报告/`（44 条用例全部通过；BUG-001/002/003 已修复并回归）。

## 说明

本工程是课程设计参考实现，优先保证“主链路能跑、逻辑可解释、演示稳定”。如用于真实校园上线，需要补充后端、认证、内容审核、隐私合规和运维监控。
