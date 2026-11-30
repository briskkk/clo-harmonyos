# 复利生活 · HarmonyOS

Compound Life 的 HarmonyOS NEXT 客户端。界面为简体中文，涨红跌绿。账本、登录和行情都来自 [CLO WEB](https://github.com/briskkk/compounding-life-os)，默认连接 [https://www.huayanpei.com](https://www.huayanpei.com)。

应用显示名是「复利生活」。网页默认品牌名是 Compound Life。

这一版在登录之外覆盖总览、持仓详情、看盘和记一笔。数字都来自 CLO WEB 已经算好的接口，客户端不重算净资产、收益或份额，也不编造持仓。生产环境只用服务器返回的真实行情；如果来源标成模拟，界面会标明。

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

仓库里的 `node --test scripts/*.spec.mjs scripts/check-project.mjs` 只检查金额格式、记账请求体、曲线采样、地址规则和工程文件是否齐全，不能代替 DevEco 编译。

## 数据从哪里来

登录态是现有移动端通道，不是新接口。`POST /api/auth/login` 返回的 token 放在 `Authorization: Bearer` 里，和服务端 Session 表里的网页 cookie 是同一套会话。token 存在应用私有首选项 `clo_prefs`，日志不记录 token 或密码。

| 用途 | 接口 |
| --- | --- |
| 登录 | `POST /api/auth/login` |
| 退出 | `POST /api/auth/logout` |
| 总览 | `GET /api/mobile/summary` |
| 财富轨迹 | `GET /api/assets` 的快照曲线；没有快照时才看 `GET /api/monthly-trend?months=12` 里非 0 的月份 |
| 持仓列表 | `GET /api/positions`；失败时暂时沿用总览里的持仓 |
| 资产详情 | `GET /api/positions/[assetId]`，再加 `GET /api/prices` 与 `GET /api/intraday` |
| 看盘 | `GET /api/prices`、`GET /api/intraday?symbols=all`、`GET /api/performance`、`GET /api/mobile/returns-calendar` |
| 流水 | `GET /api/transactions?limit=50&cursor=` |
| 记一笔 | `POST /api/transactions`，请求头 `Idempotency-Key` |

总览里的 `dayPct` 和 `delta30Pct` 已经是百分数。持仓 `dayPnlPct`、报价 `changePct`、收益曲线和收益日历的涨跌幅是比值，界面显示前会乘 100。流水金额沿用接口原值。分时点是行情源价格，不在手机上换汇。

未登录时只显示登录页。账本没有持仓、流水、报价或快照时显示空状态，不填示例数据。请求失败时显示服务器返回的错误和重试，不用 0 假装没有资产。缺名称或市值的记录会被隐藏，并说明隐藏了多少条。

记一笔和网页共用交易服务。应用生成 UUID 作为幂等键；同一次提交（请求体相同）在成功前一直复用，成功或收到 409 后才换新键。内容改了就是另一笔，使用新键。买入或卖出的金额可以留空，这时按数量 × 单价四舍五入到分，和网页录入同一条规则。待确认的基金申购只提交金额和用户填写的净值日，不在手机上估算份额。

行情以服务端返回的 `source` 为准。置信度低于 50 时标注「低置信估算」。

## 这一版还不包括

相对 `docs/mobile-app/APP_PLAN.md`，这些还没做：

- 改密码、家庭切换、偏好和邀请。
- 服务端没有「全部资产」列表接口。记一笔只能选持仓和已加载流水里出现过的资产，选不到从未入账的标的，也选不到没出现过的现金资产。
- 总览不返回资金账户名称。现金联动只提交开关，由服务器按账户配置处理。
- 基金 15:00 净值日、预计确认日、参考份额、费率和赎回到账日仍由服务器或用户自己填，手机不重算。
- 卖出不在手机上按账户拦截可卖份额。详情里的可用数量是合并持仓。
- `/api/performance` 只提供全区间，没有周、月、季预设。
- FIRE、复盘、对账、基金净值确认和公司行为。

也不做下单、投资建议，以及任何对 CLO WEB、Mac、iOS 仓库的修改。
