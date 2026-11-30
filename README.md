# Mostly Default Config

`default_config` 的可排除替代：保留官方默认加载的全部组件，只跳过你指定的几个。

本仓库 fork 自 [abjugard/homeassistant-mostly_default_config](https://github.com/abjugard/homeassistant-mostly_default_config)，
针对新版 Home Assistant 做了三处改造：

| 改动 | 原因 |
|---|---|
| 组件加载改用 `hass.async_create_task`，`async_setup` 不等待 | 原版 `await asyncio.gather` 会把 recorder 等组件的初始化时间全部计入，触发 `Setup of mostly_default_config is taking over 10 seconds` 警告 |
| 依赖读取改用 `integration.dependencies` | 现代 API，不再直接解析 `manifest["dependencies"]` |
| `manifest.json` 补 `version` / `iot_class` / `issue_tracker` | 符合 HACS 与 hassfest 要求 |

## 安装

1. 把 `custom_components/mostly_default_config` 复制到 HA 的 `custom_components/` 下
2. `configuration.yaml` 里**不要**再写 `default_config:`，改为：

```yaml
mostly_default_config:
  exclude:
    - cloud
```

3. 重启 Home Assistant

`exclude` 列表中的组件不会被加载。例如排除 `cloud` 后，设置菜单里不再出现「Home Assistant Cloud」。

## 说明

- 排除项的准确名称见 [default_config 的 manifest](https://github.com/home-assistant/core/blob/dev/homeassistant/components/default_config/manifest.json)
- 如果排除的组件被其他集成作为依赖引用，它仍会被加载（HA 的依赖解析优先）
- HA 升级后 `default_config` 依赖列表若有变化，本组件会自动跟随，无需手动维护

## License

MIT（继承上游）
