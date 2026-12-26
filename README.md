# Xournal++ Excalidraw Keybindings (Enhanced)

基于 [AdityaDotEnv/xournalpp-excalidraw-keybinds](https://github.com/AdityaDotEnv/xournalpp-excalidraw-keybinds)（原作者 **Aditya K**，MIT 协议）的增强版：在保留原有快捷键的基础上扩展更多 Excalidraw 风格的工具快捷键，让 Xournal++ 手写和白板记录更顺手。

## 致谢

- 原项目：[AdityaDotEnv/xournalpp-excalidraw-keybinds](https://github.com/AdityaDotEnv/xournalpp-excalidraw-keybinds)
- 原 LICENSE（MIT）完整保留在本仓库根目录的 [LICENSE](./LICENSE) 文件中。

## 快捷键

### 原项目自带

| 按键 | 功能 |
| :---: | --- |
| `P` | 画笔 Pen |
| `E` | 橡皮擦 Eraser |
| `Ctrl + H` | 抓手 / 平移画布 Hand |
| `Ctrl + T` | 文字 Text |

### 本仓库新增（可自行增删）

> 修改 `ExcalidrawKeys/main.lua` 中的 `initUi()` 即可自定义快捷键与动作。
> 新增后记得同步更新本表。

## 安装

1. 将 `ExcalidrawKeys` 文件夹复制到 Xournal++ 插件目录，二选一：
   - 用户级（推荐）：`%LOCALAPPDATA%\xournalpp\plugins\`（Windows）或 `~/.config/xournalpp/plugins/`（Linux）；
   - 安装级：`C:\Program Files\Xournal++\share\xournalpp\plugins\`（需要管理员权限）。
2. 完全关闭并重新启动 Xournal++。
3. 在「插件 → 插件管理器」中勾选启用 `ExcalidrawKeys`，重启后生效。
4. 确认「插件」菜单里出现 `Excalidraw Keys: Pen` 等菜单项即可使用快捷键。

## 自定义

编辑 `ExcalidrawKeys/main.lua`：通过 `app.registerUi` 注册新的快捷键，通过 `app.uiAction` 调用 Xournal++ 动作。修改后重启 Xournal++ 生效。

## License

[MIT](./LICENSE)。基于 MIT 许可的原项目修改分发，请保留原作者版权声明与许可文本。

