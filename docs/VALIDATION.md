# 验证记录

> 最近更新：2026-12-26 晚（20 条带实拍照片的种子数据；修复 BUG-001/002/003 后完成第 2 轮回归）。

## 1. Node 核心测试

执行：

```bash
node tests/core.test.mjs
node tests/seed_match_check.mjs
```

结果：

- `core.test.mjs`：8 项通过（Haversine、字符二元组、TF-IDF、时间/品类分数、pHash、五态状态机、种子匹配阈值）。
- `seed_match_check.mjs`：20 条带照片种子（10 失物 + 10 招领）——7 对全部命中、3 条寻物干扰项与 3 条招领干扰项均无匹配、反向检查 0 异常；演示对 89.1%。

## 2. 种子数据匹配模拟

用与 `MatchEngine` 相同的口径（时间 0.25、地点 0.25、品类 0.15、文本 0.25、图片 0.10；图片缺失时重新归一化）对 20 条种子（7 对 + 6 条干扰项）进行离线模拟，7 对结果如下：

| 失物 | 对应招领 | 总分 |
|---|---|---:|
| 丢了一个白色充电器 | 捡到一个白色充电器 | 0.797 |
| 丢了黑色皮带手表 | 捡到黑色皮带手表 | 0.810 |
| 丢了米白色保温杯 | 捡到米白色保温杯 | 0.824 |
| 丢了一个银色耳机盒 | 捡到一个银色耳机盒 | 0.810 |
| 丢了一支青色签字笔 | 捡到一支青色签字笔 | 0.807 |
| 丢了一把黑色雨伞 | 捡到一把黑色雨伞 | 0.891 |
| 丢了一个黑色小铁盒 | 捡到一个黑色铁盒 | 0.839 |

其余 6 条干扰项（寻物：狼人玩偶、黑色头戴耳机、黑色鼠标；招领：白色无线鼠标、黑色长柄雨伞、青色印花雨伞）最高分 0.558，均未达 0.60，未产生误配。

结论：7 对种子数据全部超过 0.60 阈值（0.797–0.891），课程演示可以稳定看到匹配结果。

## 3. HarmonyOS 编译验证

环境：

- DevEco Studio 6.1.1.460
- HarmonyOS SDK 6.1.1(24)
- hvigor 6.24.7 / Node.js 18.20.1 / JDK JBR
- 工程路径 `C:\Users\32962\Desktop\Software\CampusLostFound`（纯英文）

执行（在工程目录）：

```powershell
$env:JAVA_HOME='D:\DevEco Studio\jbr'
$env:PATH='D:\DevEco Studio\jbr\bin;D:\DevEco Studio\tools\node;' + $env:PATH
$env:NODE_PATH='D:\DevEco Studio\tools\hvigor'
$env:DEVECO_SDK_HOME='D:\DevEco Studio\sdk'
& 'D:\DevEco Studio\tools\hvigor\bin\hvigorw.bat' assembleHap --no-daemon
```

结果：

- `CompileArkTS`、`PackageHap` 成功，`BUILD SUCCESSFUL in 2 s 835 ms`（增量构建）
- 产物：`dist/entry-default-unsigned.hap`，2 375 057 字节（约 2.27 MB，含 20 张种子照片）
- 仅有若干 ArkTS 提示级警告（API 24 下 `router.back` / `promptAction.showToast` deprecated、RDB 方法可能抛异常）
- 没有签名配置，因此产物为 unsigned；模拟器可直接安装

## 4. 模拟器设备端测试

- 环境：HarmonyOS 6.1.1(24) 手机模拟器 campus（x86_64），hdc 装卸应用，uitest 驱动界面与布局断言，sqlite3 直接核对应用数据库
- 用例：设备端 40 条（TC-003～TC-030、EC-001～EC-012）+ 外部 4 条（TC-001/TC-002 构建/包体、UT-001/UT-002 单元测试），共 44 条
- 结果：**44 条全部通过（100%）**，含匹配演示对 89%、发布后自动匹配 0.7166、30 条持久化/重启与 12 条边界异常
- 缺陷：第 1 轮发现 BUG-001（重复“发现潜在匹配”通知）、BUG-002（账号切换后角色说明/按钮高亮不刷新）、BUG-003（匹配只回写一端状态）；均已修复并回归通过（EC-009、EC-010、TC-014），当前无未关闭缺陷
- 记录：`../测试记录/device_e2e.py`、`device_results.json`、`run_e2e.log`、`screenshots/`；报告：`../报告/校园失物招领智能匹配平台_软件测试报告.docx`

## 5. 尚未完成验证

- 未配置签名证书，真机安装与主链路验证待做（模拟器可直接安装 unsigned HAP）。
- 未走真实相册选图路径（pHash 在设备端由 Image Kit 计算）；种子照片为随包 rawfile 图片。
- 未做性能 / 压力、30 分钟稳定性与多机型 / 多分辨率兼容性测试。
