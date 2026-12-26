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
| `Space`（按住） | 按住临时进入抓手，松开回到原工具 | 同 Excalidraw；画布聚焦时生效，按住期间不会翻页 |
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
- **`Space` 按住平移**：画布原本会用 `Space` 翻页。本插件同样通过捕获阶段按键控制器在画布聚焦、无 `Ctrl`/`Alt`/`Win` 时先拦截 `Space`：按下进入抓手并记住当前工具（含矩形/椭圆等图形子模式），松开（键盘抬起事件）恢复原工具，按住期间自动重复的按键也会被消费，不会触发翻页。若松开时窗口已失去焦点导致未收到抬起事件，可按一次 `H`（结束这次临时抓手并回到原工具）或任意工具键复位；文字输入框/对话框内的空格不受影响。
- **`H` / `K` / `L` / 数字键的拦截**：Xournal++ 画布自带的按键处理会消费 `h`/`j`/`k`/`l`（平移画布）和 `0-9`（切换颜色），普通全局加速键抢不到。本插件在主窗口挂载捕获阶段（CAPTURE）的 `GtkEventControllerKey`：仅当画布获得焦点且没有按住 `Ctrl`/`Alt`/`Win` 时，先于画布处理这些键并直接调用工具回调，同时拦截事件，因此 `H` 抓手、`K` 激光笔、`L` 直线与 `0-9`/`1-9` 数字工具键都能正常工作（`Shift+H/K/L` 也可用）。
- **菜单精简**：除快捷键说明外，所有快捷键都注册为 GtkApplication 动作与加速键，不会在「插件」菜单里生成一长串条目；菜单中只保留一项「ExcalidrawKeys 快捷键说明 (Ctrl+Alt+K)」。
- **没有实现**：Excalidraw 的 Frame（`F`）、锁定（`Q`）、编组（`Ctrl+G`）、复制副本（`Ctrl+D`）、水平/垂直翻转、`Shift+1` 缩放适应窗口、链接（`Ctrl+K`）等——Xournal++ 没有对应动作或插件接口。
- **文字输入与文字工具**：Xournal++ 的文字是在画布上内联编辑的（焦点仍是画布）。插件用画布上的鼠标按下事件区分两种情况：
  - **仅选中文字工具、尚未点击画布**：所有快捷键（包括数字、`H`/`K`/`L`、`Space` 按住平移）照常可用；
  - **点击画布、出现文字光标（正在编辑文本）**：数字、字母、`Space`、`h`/`k`/`l` 都作为文字输入，不再触发工具切换或平移；按 `Esc` 结束文字编辑后（或点击其他工具），快捷键立即恢复。用选择工具双击已有文字进入编辑时同样如此。
  - 搜索框、对话框等原生输入焦点中的按键仍由输入控件优先处理。
- **橡皮擦**：`E` 会把橡皮擦切换为「整笔删除」模式，并选中橡皮擦工具，更接近 Excalidraw 的整元素擦除。

## 安装

1. 将 `ExcalidrawKeys` 文件夹复制到 Xournal++ 插件目录，二选一：
   - 用户级（推荐）：`%LOCALAPPDATA%\xournalpp\plugins\`（Windows）或 `~/.config/xournalpp/plugins/`（Linux）；
   - 安装级：`C:\Program Files\Xournal++\share\xournalpp\plugins\`（需要管理员权限）。
2. 完全关闭并重新启动 Xournal++。
3. 在「插件 → 插件管理器」中确认启用 `ExcalidrawKeys`。
4. 在「插件」菜单里只会看到一项 `ExcalidrawKeys 快捷键说明 (Ctrl+Alt+K)`，点击或按 `Ctrl+Alt+K` 打开快捷键说明；其他键直接按即可。

> 修改 `main.lua` 后需要**完全重启** Xournal++ 才会重新加载。

## 自定义

编辑 `ExcalidrawKeys/main.lua`：

- 键位集中在 `initUi()` 中的 `SHORTCUTS` 表里定义：每个条目的动作名、回调名、加速键与回退菜单标签；
- 会被画布原生消费的键（`H`/`K`/`L`/`0-9`）另在 `VIEW_KEY_CALLBACKS` 表中映射到同一个工具回调，由捕获阶段控制器触发；
- 默认通过 LuaGObject 把快捷键注册成 `Gtk.Application` 动作 + 加速键（`app.excalidraw-*`），不会生成菜单项；若当前环境无法使用 LuaGObject，则自动回退为 `app.registerUi` 菜单项注册，保证快捷键仍可用；
- 每个回调（如 `toolRect`）内部调用 `app.uiAction({action="ACTION_..."})` 或辅助函数 `choosePenShape` / `chooseTool` 切换工具；
- 所有 `ACTION_*` 名称均来自 Xournal++ 1.3.8 的 `ActionBackwardCompatibilityLayer`。

## License

[MIT](./LICENSE)。基于 MIT 许可的原项目修改分发，请保留原作者版权声明与许可文本。
