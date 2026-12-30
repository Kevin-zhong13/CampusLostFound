# 设计到代码映射

| 设计章节 | 代码位置 | 说明 |
|---|---|---|
| 4 数据设计 | `entry/src/main/ets/model/Models.ets`、`data/DatabaseHelper.ets` | 5 张表、枚举、字段 |
| 4.2 表结构 | `DatabaseHelper.ets` 的 `CREATE_*` | post/match_record/claim/notification/user |
| 5 核心算法 | `match/MatchEngine.ets`、`TextUtil.ets`、`GeoUtil.ets`、`PhashUtil.ets` | 候选过滤、五因子、TF-IDF、Haversine、pHash |
| 5.6 加权 | `MatchEngine.score` | 权重、缺失因子归一化、阈值 |
| 6 认领流程 | `claim/ClaimStateMachine.ets`、`services/MatchService.ets` | 五态、双方确认、取件码、关闭 |
| 7.1 Repository | `data/PostRepository.ets`、`MatchRepository.ets`、`ClaimRepository.ets`、`NotificationRepository.ets` | 页面只依赖 Repository |
| 7.3 页面路由 | `resources/base/profile/main_pages.json`、`pages/` | 首页/详情/发布/地图/匹配/认领/通知 |
| 7.4 关键交互 | `pages/` 下各页面 | 发布、筛选、匹配卡片、认领时间线 |
| 8.1 课程版部署 | `build-profile.json5`、`AppScope/app.json5`、`entry/src/main/module.json5` | 单机 HAP |
| 9 测试 | `tests/core.test.mjs`、`docs/VALIDATION.md` | 核心算法与状态机测试 |

## 关键类

- `DatabaseHelper`：建库、建表、种子数据。
- `postRepo` / `matchRepo` / `claimRepo` / `notificationRepo`：本地仓库单例。
- `MatchEngine`：候选过滤 + 五因子评分 + 缺失因子归一化。
- `MatchService`：发布后匹配、发起认领、双方确认、归还、关闭、通知。
- `ClaimStateMachine`：五态迁移规则。
- `ImageUtil`：选图复制沙箱、pHash 计算。
- `AppState`：演示账号切换与全局刷新信号。
