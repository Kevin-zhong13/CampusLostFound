# 在 DevEco Studio 中构建

## 1. 环境（本机已具备）

- DevEco Studio 6.1.1.460：`D:\DevEco Studio`
- HarmonyOS SDK 6.1.1(24)：`D:\DevEco Studio\sdk\default\openharmony`
- 内置 JDK：`D:\DevEco Studio\jbr`
- 内置 Node：`D:\DevEco Studio\tools\node`
- 内置 hvigor：`D:\DevEco Studio\tools\hvigor`

**不需要另外下载 Symbian/HarmonyOS SDK。** 如果 DevEco 的 SDK 列表为空，手动添加 `D:\DevEco Studio\sdk` 即可。

## 2. 路径要求

hvigor 不允许项目路径含中文。当前工程路径 `C:\Users\32962\Desktop\Software\CampusLostFound` 已是纯英文，可以直接构建；如果移动目录，仍需保持 ASCII 路径。

含中文的旧路径会报：

```text
00306003 Invalid project path
```

## 3. 打开工程

1. DevEco Studio 打开当前的 `CampusLostFound` 目录。
2. 等待 Sync。
3. SDK 选择 `D:\DevEco Studio\sdk`。
4. `File > Project Structure > Signing Configs` 勾选自动签名。
5. 选择 `entry`，连接真机/模拟器，Run。

## 4. 命令行构建（已验证）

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

## 5. 常见问题

### 00306003 Invalid project path

项目路径含中文。请使用 `C:\Users\32962\Desktop\Software\CampusLostFound`，或复制到其它纯英文路径再构建。

### spawn java ENOENT

把 `D:\DevEco Studio\jbr\bin` 加入 PATH，或设置 `JAVA_HOME=D:\DevEco Studio\jbr`。

### Sync 报 hvigor 版本

本机 DevEco 自带 `@ohos/hvigor-ohos-plugin` 6.24.7，根目录 `oh-package.json5` 已对应。若你们换 DevEco 版本，改成该版本自带插件版本。

### 启动白屏 / 数据库初始化失败

看 Logcat 中 `EntryAbility` 和 `DatabaseHelper` 日志；优先确认 SDK 路径和签名。

### 图片选择没有反应

模拟器相册可能不可用，建议真机；`PhotoViewPicker` 是系统选择器，正常不需要额外申请相册权限。

### pHash 为空

`ImageUtil.computePHash` 依赖 Image Kit 解码。失败时返回空字符串，匹配自动跳过图片因子并重新归一化，不影响发布和文本/地点匹配。
