"""Mostly default config — default_config 的可排除替代。

实现方式与官方早期版本一致：读取 default_config 的 manifest 依赖，
用 hass.async_create_task 逐个加载，不阻塞自身的 async_setup。
这样既能让 HA 启动流程统一等待依赖，又不会触发
"Setup of mostly_default_config is taking over 10 seconds" 警告。
"""

import logging

import voluptuous as vol

from homeassistant import core
from homeassistant.helpers import config_validation as cv
from homeassistant.loader import async_get_integration
from homeassistant.setup import async_setup_component

from .const import DEFAULT_CONFIG, DOMAIN, EXCLUDE

_LOGGER = logging.getLogger(__name__)

CONFIG_SCHEMA = vol.Schema(
    {
        DOMAIN: vol.Schema(
            {
                vol.Optional(EXCLUDE, default=[]): vol.All(
                    cv.ensure_list, [cv.string]
                ),
            }
        )
    },
    extra=vol.ALLOW_EXTRA,
)


async def async_setup(hass: core.HomeAssistant, config: dict) -> bool:
    """按 default_config 的依赖加载组件，跳过 exclude 中的项."""
    conf = config.get(DOMAIN) or {}
    exclude = set(conf.get(EXCLUDE) or [])

    integration = await async_get_integration(hass, DEFAULT_CONFIG)
    dependencies = set(integration.dependencies)

    unknown = exclude - dependencies
    if unknown:
        _LOGGER.warning(
            "mostly_default_config: exclude 里的组件不在 default_config 依赖中: %s",
            ", ".join(sorted(unknown)),
        )

    loaded = []
    for domain in sorted(dependencies - exclude):
        hass.async_create_task(async_setup_component(hass, domain, config))
        loaded.append(domain)

    _LOGGER.debug(
        "mostly_default_config: 已调度 %d 个组件，排除 %d 个（%s）",
        len(loaded),
        len(exclude),
        ", ".join(sorted(exclude)) or "无",
    )
    return True
