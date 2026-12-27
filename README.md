# Excalidraw Keybindings for Xournal++

**简体中文** | [English](./README_EN.md)

在 [Xournal++](https://xournalpp.github.io/) 里还原 [Excalidraw](https://excalidraw.com/) 风格的键盘操作：字母 / 数字两套工具键、按住 `Space` 临时抓手、画布级按键拦截、菜单精简等。

本插件基于 [AdityaDotEnv/xournalpp-excalidraw-keybinds](https://github.com/AdityaDotEnv/xournalpp-excalidraw-keybinds)（原作者 **Aditya K**，MIT 协议）增强而来，完整保留原许可。

本仓库包含两个**相互独立**的 Xournal++ 插件，可分别安装使用：

| 插件 | 功能 |
| --- | --- |
| **ExcalidrawKeys**（下文主体） | Excalidraw 风格快捷键：字母 / 数字工具键、按住 `Space` 临时抓手、画布级按键拦截等 |
| **PdfTranslate**（见下文 PdfTranslate 章节） | 在 PDF 文本选择小浮窗里增加「译」按钮；支持 MyMemory / 大模型翻译、预览后再插入、自定义样式与插入位置 |

| 项目 | 说明 |
| --- | --- |
| 插件版本 | `2.7` |
| 适配版本 | Xournal++ `1.3.8`（依赖内置 Lua 5.5 + LuaGObject） |
| 实测环境 | **仅 Windows 11**；Linux / macOS 及其他系统尚未测试 |
| 许可证 | [MIT](./LICENSE) |

> **测试说明**：本插件目前只在 **Windows 11 + Xournal++ 1.3.8** 上实际使用验证过，其他系统与版本尚未测试，如遇问题欢迎反馈。

## 特性

- **完整的工具键位**：字母键与数字键两套别名，与 Excalidraw 保持一致（`V`/`1` 选择、`R`/`2` 矩形、`O`/`4` 椭圆……）。
- **按住 `Space` 临时抓手**：与 Excalidraw 相同，按住进入抓手，松开回到原来的工具（含矩形 / 椭圆等图形子模式），按住期间不会触发翻页。
- **画布按键拦截**：`H`、`K`、`L` 和数字键原本会被画布抢走（平移 / 切换颜色），插件在捕获阶段先拦截，保证工具键生效。
- **文字输入不冲突**：只有在文字框真正打开、正在输入时，按键才交给文字编辑；仅选中文字工具时快捷键照常可用。
- **菜单干净**：除 `Ctrl+Alt+K` 快捷键说明外，不向「插件」菜单塞入任何条目。
- **中英文自适应**：插件菜单与快捷键说明弹窗跟随 Xournal++ 界面语言，中文界面显示中文，其他语言默认显示英文。
- **可自定义**：所有键位集中在 `main.lua` 的 `SHORTCUTS` 表，改键只需改一行。

## 快捷键

### 工具切换

> 矩形、椭圆、箭头、直线、图形识别均通过「画笔 + 对应绘图类型」实现，`H` 会记住进入前的工具及子模式。

| 按键 | 功能 | Xournal++ 对应 |
| :---: | --- | --- |
| `V` / `1` | 选择 | 选择矩形工具（点击选中对象，拖拽框选多个） |
| `R` / `2` | 矩形 | 画笔 + 矩形绘图类型 |
| `D` / `3` | 图形识别（替代菱形） | 画笔 + Shape Recognizer（手绘自动规整为矩形 / 椭圆 / 直线） |
| `O` / `4` | 椭圆 | 画笔 + 椭圆绘图类型 |
| `A` / `5` | 箭头 | 画笔 + 箭头绘图类型 |
| `L` / `6` | 直线 | 画笔 + 直线绘图类型 |
| `P` / `7` | 画笔（自由绘制） | 画笔 + 默认绘图类型 |
| `T` / `8` | 文字 | 文字工具 |
| `9` | 插入图片 | 图片工具（点击画布后选择图片） |
| `E` / `0` | 橡皮擦（整笔删除） | 橡皮擦工具 + Delete Stroke 模式 |
| `H` | 抓手（再按一次恢复原工具） | 手形工具 |
| `Space`（按住） | 按住临时进入抓手，松开恢复原工具 | 手形工具（临时） |
| `K` | 激光笔 | 激光笔（画笔） |
| `W` | 选择线性 PDF 文本 | 选择线性 PDF 文本（仅 PDF 背景页；按行选中 PDF 文字，可复制 / 高亮 / 下划线 / 删除线） |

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
| `Ctrl+Alt+K` | 打开快捷键说明弹窗（插件菜单唯一入口） |

## 安装

1. 下载本仓库（`git clone` 或页面右上角 **Code → Download ZIP** 并解压）。
2. 将 `ExcalidrawKeys` 整个文件夹复制到 Xournal++ 插件目录，任选其一：
   - **Windows 用户级（推荐）**：`%LOCALAPPDATA%\xournalpp\plugins\ExcalidrawKeys\`
   - **Windows 安装级**：`C:\Program Files\Xournal++\share\xournalpp\plugins\ExcalidrawKeys\`（需要管理员权限）
   - **Linux 用户级**：`~/.config/xournalpp/plugins/ExcalidrawKeys/`（路径按 Xournal++ 默认配置目录给出，未实测）

   正确结构为 `plugins/ExcalidrawKeys/plugin.ini` 与 `plugins/ExcalidrawKeys/main.lua`，**不要多套一层文件夹**。PowerShell 示例：

   ```powershell
   New-Item -ItemType Directory -Force "$env:LOCALAPPDATA\xournalpp\plugins" | Out-Null
   Copy-Item -Recurse .\ExcalidrawKeys "$env:LOCALAPPDATA\xournalpp\plugins\"
   ```

3. **完全退出并重新启动 Xournal++**。
4. 打开「插件 → 插件管理器」，确认 `ExcalidrawKeys` 已启用（首次安装默认启用）。
5. 按 `Ctrl+Alt+K`，能弹出快捷键说明即安装成功；之后所有快捷键直接按即可。

> 更新插件或修改 `main.lua` 后，必须**完全退出** Xournal++ 再启动才会重新加载。

### 卸载

删除 `plugins/ExcalidrawKeys` 文件夹并重启 Xournal++ 即可，不会留下其他文件。

## 使用细节

### 按住 `Space` 临时抓手

画布原本用 `Space` 翻页。插件在捕获阶段先拦截 `Space`：按下时记住当前工具（含矩形 / 椭圆等图形子模式）并切到抓手，松开（键盘抬起事件）后恢复；按住期间产生的自动重复按键也会被消费，不会触发翻页。若松开时窗口恰好失去焦点、没收到抬起事件，按一次 `H` 或任意工具键即可复位。

### `H` / `K` / `L` 与数字键

Xournal++ 画布自带的按键处理会消费 `h`/`j`/`k`/`l`（平移画布）和 `0-9`（切换颜色），普通全局加速键抢不到。插件在主窗口挂载捕获阶段（CAPTURE）的 `GtkEventControllerKey`，仅当焦点在画布且没有按住 `Ctrl`/`Alt`/`Win` 时，先于画布处理这些键并直接调用工具回调，同时拦截事件。`Shift+H/K/L` 同样可用。

### 文字工具与文字输入

Xournal++ 的文字是在画布上内联编辑的（焦点仍在画布），因此插件用画布上的鼠标按下事件来区分两种情况：

- **仅选中文字工具、尚未点击画布**：所有快捷键照常可用（包括数字、`H`/`K`/`L`、`Space` 按住平移）。
- **点击画布、出现文字光标（正在编辑文本）**：数字、字母、`Space`、`h`/`k`/`l` 都作为文字输入，不再触发工具切换或平移；按 `Esc` 结束编辑（或点击其他工具）后快捷键立即恢复。用选择工具双击已有文字进入编辑时同样如此。
- 搜索框、对话框等原生输入焦点中的按键，仍由输入控件优先处理。

### 橡皮擦与菜单

- `E` / `0` 会把橡皮擦切换为「整笔删除」模式，更接近 Excalidraw 的整元素擦除。
- 除快捷键说明外，所有快捷键都注册为 GtkApplication 动作与加速键（`excalidraw-*`），不会在「插件」菜单中生成一长串条目。

### 与 Excalidraw 的差异

| 差异项 | 说明 |
| --- | --- |
| `D` / `3` 菱形 | Xournal++ 没有菱形工具，映射为最接近的「图形识别 Shape Recognizer」 |
| Frame（`F`）、锁定（`Q`）、编组（`Ctrl+G`）、复制副本（`Ctrl+D`）、水平 / 垂直翻转、适应窗口（`Shift+1`）、链接（`Ctrl+K`） | Xournal++ 没有对应动作或插件接口，未实现 |

## 常见问题

**按了快捷键没反应，还是 Xournal++ 原生行为？**
确认已完全退出并重启 Xournal++；确认插件管理器中 `ExcalidrawKeys` 已启用；确认焦点在画布上且没有按住 `Ctrl` / `Alt` / `Win`。

**松开 `Space` 后还停在抓手？**
可能是松开时窗口失去焦点、没有收到键盘抬起事件。按一次 `H` 或任意工具键即可复位。

**文字工具激活时数字键不切工具？**
此时文字框已打开，数字属于输入内容。按 `Esc` 结束文字编辑，或点击工具栏其他工具后再使用数字键。

**插件菜单里没有快捷键说明项？**
检查目录层级是否为 `plugins/ExcalidrawKeys/plugin.ini`，不要多套一层文件夹；确认插件管理器中能看到 `ExcalidrawKeys`。

**找不到插件目录？**
`%LOCALAPPDATA%\xournalpp\plugins\` 默认可能不存在，手动创建即可（见上方 PowerShell 示例）。

**快捷键说明弹窗为什么是英文 / 中文？**
弹窗与菜单项跟随 Xournal++ 界面语言：优先读取 Xournal++ 设置中的语言（`settings.xml` 的 `preferredLocale`），未指定时跟随系统语言。界面为中文时显示中文，其余语言默认显示英文。

## 自定义

编辑 `ExcalidrawKeys/main.lua`：

- **键位**：集中在 `initUi()` 上方的 `SHORTCUTS` 表中，每个条目定义动作名、回调名、加速键与回退菜单标签；
- **画布拦截键**：会被画布原生消费的键（`H`/`K`/`L`/`0-9`）在 `VIEW_KEY_CALLBACKS` 表中映射到同一个工具回调，由捕获阶段控制器触发；
- **注册方式**：默认通过 LuaGObject 注册为 `Gtk.Application` 动作 + 加速键，不生成菜单项；若当前环境无法使用 LuaGObject，会自动回退为 `app.registerUi` 菜单项注册，快捷键仍可用；
- **工具切换**：每个回调（如 `toolRect`）内部调用 `app.uiAction({action="ACTION_..."})` 或辅助函数 `choosePenShape` / `chooseTool`；
- **界面文案**：`TEXTS` 表存放各语言的菜单标签与说明文本，`detectLanguage()` 负责选择语言（`zh` / `en`）；
- 所有 `ACTION_*` 名称均来自 Xournal++ 1.3.8 的 `ActionBackwardCompatibilityLayer`。

## 项目结构

```text
xournalpp-excalidraw-keybinds/
├── ExcalidrawKeys/
│   ├── main.lua          # 快捷键插件实现（快捷键、拦截器、回调）
│   └── plugin.ini        # 插件元信息（名称、版本、入口文件）
├── PdfTranslate/
│   ├── main.lua          # PDF 选词翻译插件（按钮注入、选区定位、翻译、插入）
│   ├── plugin.ini        # 插件元信息
│   └── config.example.lua# 可选配置示例（复制为 config.lua 生效）
├── .gitignore            # 忽略本地 config.lua
├── LICENSE               # MIT（原作者 Aditya K）
├── README.md             # 中文说明
└── README_EN.md          # English README
```

## PdfTranslate（PDF 选词翻译）

独立插件，位于 `PdfTranslate/`（版本 `0.2.3`），与 ExcalidrawKeys **互不依赖**——不装 ExcalidrawKeys 也能用（只是没有 `W` 键，需要从工具栏选 PDF 文本选择工具）。

### 功能

- 在 Xournal++ 自带的 **PDF 文本选择悬浮小窗**（复制 / 高亮 / 下划线 / 删除线 / 切换线性与矩形选区）底部，追加一个整行宽的 **「译」** 按钮；
- **两种翻译引擎**：免费的 MyMemory（免 Key）或 **OpenAI 兼容大模型接口**（DeepSeek、OpenAI、硅基流动、通义等），在插件菜单里切换并填写 Base URL / 模型 / API Key；
- **是否插入可选**：默认翻译后直接插入；关闭「自动插入」后先弹出预览，由你选择 **插入到页面 / 复制 / 关闭**；
- **插入位置可选**：默认在**所选文字正下方**（左对齐选区左边缘）；也可切换为「页面左边距」（纵向仍在选区下方）。**左边距只在「页面左边距」模式生效**；选区正下方模式的位置由选区左边缘和右边距决定；
- **完整自定义样式**：字体（已安装字体列表）、字号、颜色（`#RRGGBB`），也可一键跟随文字工具样式；
- 插件菜单只有一个入口 **「PdfTranslate：设置与说明…」**：设置窗口内同时提供 **「使用说明 / 收起说明」** 按钮，可展开或收起内置帮助；
- 自动判断方向：英文 → 目标语言（默认简体中文）；选中文字含中文且目标为中文时 → 英文；
- 整段译文为同一个撤销组，`Ctrl+Z` 一次撤销。

### 使用步骤

1. 打开带 PDF 背景的页面，选「选择线性 PDF 文本」工具（装了 ExcalidrawKeys 时按 `W`，或用工具栏里的工具），拖选要翻译的文字；
2. 出现小浮窗后点击底部 **「译」**；
3. 默认 1–2 秒后译文出现在所选文字正下方；若关闭了自动插入，会先弹出预览，再选择是否插入。

### 大模型设置（菜单）

1. 点菜单 **插件 → PdfTranslate：设置与说明…**（窗口底部「使用说明」可展开内置帮助）；
2. 「翻译引擎」选 **大模型（OpenAI 兼容）**，填写：
   - **Base URL**：默认 `https://api.deepseek.com/v1`（填到 `/v1` 即可，插件自动补 `/chat/completions`；直接填完整地址也可以）；
   - **模型**：默认 `deepseek-chat`；
   - **API Key**：密码框输入，可勾选「显示」核对；
   - **目标语言**：默认 `zh-CN`，可改 `en`、`ja` 等；
3. 可点 **测试连接** 验证，成功会在窗口内显示返回译文；
4. 按需设置「自动插入」「插入位置」「样式」，点 **保存** 立即生效，无需重启。

> **API Key 安全**：Key 只保存在本地 `PdfTranslate/preferences.lua`（明文，已加入 `.gitignore`，不会提交到仓库）；插件发送请求时把 Key 写入临时 curl 配置文件，不出现在进程命令行，请求结束即删除。设置窗口和帮助里也会显示该路径。

### 安装

把 `PdfTranslate` 文件夹整个复制到插件目录（与 `ExcalidrawKeys` 并列即可），正确结构为 `plugins/PdfTranslate/plugin.ini` 与 `plugins/PdfTranslate/main.lua`：

```powershell
New-Item -ItemType Directory -Force "$env:LOCALAPPDATA\xournalpp\plugins" | Out-Null
Copy-Item -Recurse .\PdfTranslate "$env:LOCALAPPDATA\xournalpp\plugins\"
```

然后**完全退出并重新启动 Xournal++**；在「插件 → 插件管理器」确认 `PdfTranslate` 已启用。

### 配置优先级

`默认值 → config.lua（手写，可选）→ preferences.lua（设置窗口生成，优先级最高）`。

- 推荐直接用设置窗口，它会写 `preferences.lua`，不会覆盖你手写的 `config.lua`；
- 两个文件都被 `.gitignore` 忽略；
- 字段说明见 `PdfTranslate/config.example.lua`（`provider`、`llmBaseUrl`、`llmModel`、`llmApiKey`、`autoInsert`、`positionMode`、`fontName`/`fontSize`/`color` 等）。

### 说明与限制

- **MyMemory**：免 Key 公开接口（非官方），匿名约 5000 字符/天，单次 ≤ 500 字节，插件按句切块；超量或异常会弹窗提示，不改文档；
- **大模型**：选中文本整段一次请求，超过 `llmMaxInputChars`（默认 12000 字符）会提示缩短选区，不静默截断；接口报错（如 Key 无效、余额不足）会显示返回的错误信息；
- **选区文字读取**：Xournal++ 未向插件开放 PDF 选区文本/坐标接口，插件通过触发浮窗自带的「复制」按钮读取剪贴板，因此点击「译」后**小浮窗会关闭、选区会取消**（预期副作用）；
- **译文排版**：Xournal++ 文本元素是单行的，译文按可用宽度折行成多个文本框；Xournal++ 文本不支持粗体和斜体，设置里也不提供这两项；
- **仅支持有 PDF 背景的页面**；不支持加密 PDF；
- **定位**：选区→页面坐标换算按 Xournal++ 1.3.8 的 `Layout::layoutPages()` 复算，支持默认单栏 / 网格布局；成对页、无限滚动等特殊布局可能偏差；
- **版本依赖**：依赖 1.3.8 的控件名（`pdfFloatingToolGrid` 等）、`app.addTexts` 与 `Gtk.Dialog`；仅 **Windows 11 + Xournal++ 1.3.8** 实测。

## 致谢与许可

- 原项目：[AdityaDotEnv/xournalpp-excalidraw-keybinds](https://github.com/AdityaDotEnv/xournalpp-excalidraw-keybinds)（作者 **Aditya K**）
- 本项目以 [MIT 许可证](./LICENSE) 发布，原 LICENSE 完整保留在仓库根目录。
- 基于 MIT 许可修改分发，请保留原作者版权声明与许可文本。本仓库的修改部分同样以 MIT 发布。
