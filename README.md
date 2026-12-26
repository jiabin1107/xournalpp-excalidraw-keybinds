# Xournal++ Excalidraw Keybindings (Enhanced)

基于 [AdityaDotEnv/xournalpp-excalidraw-keybinds](https://github.com/AdityaDotEnv/xournalpp-excalidraw-keybinds)（原作者 **Aditya K**，MIT 协议）的增强版：在保留原有 4 个快捷键的基础上，把 Xournal++ 的工具切换改成尽量贴近 Excalidraw 的键位与操作逻辑。

## 致谢

- 原项目：[AdityaDotEnv/xournalpp-excalidraw-keybinds](https://github.com/AdityaDotEnv/xournalpp-excalidraw-keybinds)
- 原 LICENSE（MIT）完整保留在本仓库根目录的 [LICENSE](./LICENSE) 文件中。

## 快捷键

### 工具（字母键 / 数字键两套别名，同 Excalidraw）

| 按键 | 功能 | Xournal++ 对应 |
| :---: | --- | --- |
| `V` / `1` | 选择 | 选择矩形工具（点击可选中对象，拖拽框选多个） |
| `R` / `2` | 矩形 | 画笔 + 矩形绘图类型 |
| `D` / `3` | 图形识别（替代菱形） | 画笔 + Shape Recognizer（手绘自动规整成矩形 / 椭圆 / 直线） |
| `O` / `4` | 椭圆 | 画笔 + 椭圆绘图类型 |
| `A` / `5` | 箭头 | 画笔 + 箭头绘图类型 |
| `L` / `6` | 直线 | 画笔 + 直线绘图类型 |
| `P` / `7` | 画笔（自由绘制） | 画笔 + 默认绘图类型 |
| `T` / `8` | 文字 | 文字工具 |
| `9` | 插入图片 | 图片工具（点击画布后选择图片） |
| `E` / `0` | 橡皮擦（整笔删除） | 橡皮擦工具 + Delete Stroke 模式 |
| `H` | 抓手（再按一次回到原工具） | 手形工具，会记住进入前的工具及图形子模式 |
| `Space` | 进入抓手 | 手形工具（见下方「与 Excalidraw 的差异」） |
| `K` | 激光笔 | 激光笔（画笔） |

### 编辑与视图

| 按键 | 功能 |
| :---: | --- |
| `Ctrl+A` | 全选当前页对象 |
| `Delete` / `BackSpace` | 删除选中对象 |
| `Ctrl+0` | 缩放 100% |
| `Ctrl+Z` / `Ctrl+Shift+Z` / `Ctrl+Y` | 撤销 / 重做（Xournal++ 原生） |
| `Ctrl+加号` / `Ctrl+减号` | 放大 / 缩小（Xournal++ 原生） |
| `Ctrl+X` / `Ctrl+C` / `Ctrl+V` | 剪切 / 复制 / 粘贴（Xournal++ 原生） |
| `Ctrl+S` | 保存（Xournal++ 原生） |
| `Ctrl+Alt+K` | 打开快捷键说明弹窗 |

## 与 Excalidraw 的差异（受 Xournal++ 能力限制）

- **菱形 D / 3**：Xournal++ 没有菱形工具，这里映射为「图形识别 Shape Recognizer」，作为最接近的智能形状工具。
- **空格抓手**：插件 API 只能注册快捷键按下事件，拿不到键盘松开事件，所以无法做到「按住空格拖动、松开自动回到原工具」。当前行为：
  - 按一下 `Space` 进入抓手，松手后仍停在抓手；
  - 按 `H` 可回到进入抓手前的工具（例如之前在用矩形，会恢复成矩形）；
  - 也可以直接按 `V` / `R` / `P` 等目标工具键退出抓手。
- **没有实现**：Excalidraw 的 Frame（`F`）、锁定（`Q`）、编组（`Ctrl+G`）、复制副本（`Ctrl+D`）、水平/垂直翻转、`Shift+1` 缩放适应窗口、链接（`Ctrl+K`）等——Xournal++ 没有对应动作或插件接口。
- **文字输入**：在 Xournal++ 的文字编辑框、搜索框等输入焦点中，按键由输入控件优先处理，不会触发工具切换。
- **橡皮擦**：`E` 会把橡皮擦切换为「整笔删除」模式，并选中橡皮擦工具，更接近 Excalidraw 的整元素擦除。

## 安装

1. 将 `ExcalidrawKeys` 文件夹复制到 Xournal++ 插件目录，二选一：
   - 用户级（推荐）：`%LOCALAPPDATA%\xournalpp\plugins\`（Windows）或 `~/.config/xournalpp/plugins/`（Linux）；
   - 安装级：`C:\Program Files\Xournal++\share\xournalpp\plugins\`（需要管理员权限）。
2. 完全关闭并重新启动 Xournal++。
3. 在「插件 → 插件管理器」中确认启用 `ExcalidrawKeys`。
4. 在「插件」菜单里可以看到 `ExcalidrawKeys: ...` 菜单项，或直接按快捷键测试。

> 修改 `main.lua` 后需要**完全重启** Xournal++ 才会重新加载。

## 自定义

编辑 `ExcalidrawKeys/main.lua`：

- 键位与菜单项在 `initUi()` 中通过 `app.registerUi({menu=..., callback=..., accelerator=...})` 注册；
- 每个回调（如 `toolRect`）内部调用 `app.uiAction({action="ACTION_..."})` 或辅助函数 `choosePenShape` / `chooseTool` 切换工具；
- 所有 `ACTION_*` 名称均来自 Xournal++ 1.3.8 的 `ActionBackwardCompatibilityLayer`。

## License

[MIT](./LICENSE)。基于 MIT 许可的原项目修改分发，请保留原作者版权声明与许可文本。
