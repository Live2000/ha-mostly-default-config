# Mostly Default Config

[![GitHub release](https://img.shields.io/github/v/release/Live2000/ha-mostly-default-config)](https://github.com/Live2000/ha-mostly-default-config/releases)
[![hassfest](https://github.com/Live2000/ha-mostly-default-config/actions/workflows/hassfest.yaml/badge.svg)](https://github.com/Live2000/ha-mostly-default-config/actions/workflows/hassfest.yaml)

Home Assistant 的 `default_config` 可排除替代 —— 保留官方默认加载的全部组件，只跳过你指定的那几个。

## 为什么需要它

官方 `default_config` 不支持排除单个组件。比如你不想在设置菜单里看到「Home Assistant Cloud」，唯一的官方办法是不写 `default_config`，然后手动列出所有需要的组件——组件列表会随 HA 版本变化，维护成本高。

本项目保留 `default_config` 的默认行为，只在加载时跳过 `exclude` 里的项。HA 升级后 `default_config` 的依赖列表若有变化，本组件会自动跟随，不需要手动同步。

## 安装

### HACS（推荐）

1. HACS → 集成 → 右上角 ⋮ → 自定义存储库
2. 填入 `https://github.com/Live2000/ha-mostly-default-config`，类别选「集成」
3. 搜索 **Mostly Default Config** 安装
4. 重启 Home Assistant

### 手动

把 `custom_components/mostly_default_config` 整个目录复制到 HA 的 `custom_components/` 下，重启。

## 配置

```yaml
# configuration.yaml
# 注意：不要再写 default_config:，两者互斥

mostly_default_config:
  exclude:
    - cloud
    - map
```

`exclude` 也支持单个字符串：

```yaml
mostly_default_config:
  exclude: cloud
```

## 效果

以排除 `cloud` 为例：

| 变化 | 说明 |
|---|---|
| 设置菜单 | 不再出现「Home Assistant Cloud」 |
| 组件 | `cloud` 不加载，无 Nabu Casa 连接 |
| 其他 | `frontend`、`recorder`、`history`、`automation` 等照常加载 |

排除项只影响组件加载，不影响已有实体和自动化。

## 可用组件名

`exclude` 里填的是 `default_config` 的依赖名。准确列表见官方：

```
https://github.com/home-assistant/core/blob/dev/homeassistant/components/default_config/manifest.json
```

常见的几个：

```
cloud          Home Assistant Cloud（设置菜单项）
map            地图
logbook        日志
history        历史
energy         能源
mobile_app     手机 App
assist_pipeline 语音助手
```

## 与官方 default_config 的对比

| 项 | 官方 `default_config` | 本项目 |
|---|---|---|
| 是否可排除组件 | ❌ | ✅ |
| 组件来源 | manifest 依赖，由框架加载 | 读取同一份依赖，自行调度 |
| 启动耗时 | 不计入自身 | 不阻塞（`async_create_task`） |
| 启动警告 | 无 | 无 |
| HA 升级后跟随新组件 | 自动 | 自动 |

## 常见问题

**排除了 `cloud`，设置菜单里还在？**

1. 确认 `configuration.yaml` 里**没有** `default_config:` 这一行
2. 确认改完重启过 HA（不是只重载 YAML）
3. 强刷浏览器缓存（Ctrl+F5）

**排除了某个组件，但它还在运行？**

有其他集成把它声明为依赖，HA 会强制加载。看启动日志里的 `Dependencies:` 行，能查到是谁拉起来的。

**升级 HA 后新加的默认组件没生效？**

本组件启动时读取 `default_config` 的 manifest 依赖，正常会自动跟随。如果 HA 改了 manifest 结构导致读取失败，日志里会有警告，届时需要更新本组件。

**会影响性能吗？**

不会。本组件只做一次依赖列表读取，然后调度官方组件的加载，逻辑与官方一致的量级。

## 与上游的关系

fork 自 [abjugard/homeassistant-mostly_default_config](https://github.com/abjugard/homeassistant-mostly_default_config)，针对新版 HA 的改动：

| 改动 | 原因 |
|---|---|
| `async_setup` 改用 `hass.async_create_task`，不再 `await` 全部组件 | 原版会把 recorder 等组件的初始化时间全部计入自身，触发 `Setup of mostly_default_config is taking over 10 seconds` 警告 |
| 依赖读取改用 `integration.dependencies` | 现代 API，不再直接解析 `manifest["dependencies"]` |
| 补充 `CONFIG_SCHEMA` | 有 `async_setup` 的集成的规范要求 |
| manifest 补齐 `version` / `iot_class` / `issue_tracker`，键按字母序 | 通过 hassfest 校验 |
| 自带 `brand/` 图标 | HA 2026.3+ 集成内图标机制 |

## 卸载

1. HACS 卸载（或删除 `custom_components/mostly_default_config`）
2. `configuration.yaml` 里把 `mostly_default_config:` 换回 `default_config:`
3. 重启 HA

## 发版

仓库自带 `release.ps1`（Windows / PowerShell）：

```powershell
.\release.ps1 -Version 1.1.4 -Notes "本次改动说明"
```

依次完成：改版本号 → commit → push → 打 tag → 创建 GitHub Release。

## License

MIT，继承上游。
