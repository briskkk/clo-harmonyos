# 家庭财富终端 · HarmonyOS

Compound Life 的 HarmonyOS NEXT 客户端。界面为简体中文，涨红跌绿。账本、登录和行情都来自 [CLO WEB](https://github.com/briskkk/compounding-life-os)，默认连接 [https://www.huayanpei.com](https://www.huayanpei.com)。

应用显示名「家庭财富终端」与 Mac 客户端 `productName` 相同。网页默认品牌名是 Compound Life。

这一版只做三件事：登录、查看持仓、查看流水。不在客户端计算资产，不编造持仓，也不提供下单或投资建议。

## 用 DevEco Studio 打开

1. 安装 [DevEco Studio](https://developer.huawei.com/consumer/cn/deveco-studio/) 5.0 或更高版本，并安装 HarmonyOS NEXT SDK，API 12（`5.0.0(12)`）或更高。
2. 选择 **File → Open**，打开本仓库根目录（包含 `build-profile.json5`、`hvigorfile.ts` 和 `entry` 的那一层）。
3. 等待工程同步和 ohpm 安装依赖。
4. 真机或模拟器运行前需要调试签名：**File → Project Structure → Signing Configs**，勾选 **Automatically generate signature**，然后 Apply。签名证书只留在本机，不要提交。
5. 选择 `entry` 模块和一台手机或模拟器，点击 **Run**。

命令行打包同样依赖本机的 DevEco Studio / HarmonyOS SDK。本仓库不内置 SDK，也不包含签名材料。

## 设置 API 基址

默认地址是 `https://www.huayanpei.com`，写在 `entry/src/main/ets/common/AppConfig.ets` 的 `DEFAULT_API_BASE_URL`。

登录页的「服务器」可以改成其他地址，例如本机开发服务 `http://<电脑局域网 IP>:3000`。改完后会保存在应用私有首选项里，不会写进仓库。留空并离开输入框会回到默认地址。地址必须以 `http://` 或 `https://` 开头，不能在地址里带账号或密码。

修改源码里的默认值之后，需要重新编译。

生产环境请使用 `https://www.huayanpei.com`。API 12 允许明文 HTTP，便于连接局域网开发服务；更新的系统可能会拦截明文 HTTP，那种情况请改用 HTTPS。

## 这个环境不能编译 HAP

编写本客户端的云端虚拟机没有 HarmonyOS SDK，也不能签名。这里无法编译、安装或运行 HAP。构建和真机/模拟器运行必须在你自己的 DevEco Studio 里完成。

仓库里的 `node --test scripts/format.spec.mjs scripts/check-project.mjs` 只检查金额格式、地址规则和工程文件是否齐全，不能代替 DevEco 编译。

## 数据从哪里来

登录态是现有移动端通道，不是新接口。`POST /api/auth/login` 返回的 token 放在 `Authorization: Bearer` 里，和服务端 Session 表里的网页 cookie 是同一套会话。token 存在应用私有首选项 `clo_prefs`，日志不记录 token 或密码。

| 用途 | 接口 |
| --- | --- |
| 登录 | `POST /api/auth/login` |
| 退出 | `POST /api/auth/logout` |
| 总览与持仓 | `GET /api/mobile/summary` |
| 流水 | `GET /api/transactions?limit=50&cursor=` |

持仓市值和当日盈亏使用接口已经算好的人民币数字。总览里的 `dayPct` 是百分数；持仓里的 `dayPnlPct` 是比值，界面显示前会乘 100。流水金额沿用接口原值，响应里没有币种时不标成人民币。

未登录时只显示登录页。登录后如果账本没有可展示的持仓或流水，界面显示空状态，不会填示例持仓。总览请求失败时显示错误和重试，不用 0 假装没有资产。缺名称或市值的记录会被隐藏，并说明隐藏了多少条。

行情以服务端返回的 `source` 为准。置信度低于 50 时标注「低置信估算」。

## 这一版不包括

下单、投资建议、内容或社交功能，以及任何对 CLO WEB、Mac、iOS 仓库的修改。
