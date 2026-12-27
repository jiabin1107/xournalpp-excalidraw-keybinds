# Excalidraw Keybindings for Xournal++

[简体中文](./README.md) | **English**

Bring [Excalidraw](https://excalidraw.com/)-style keyboard shortcuts to [Xournal++](https://xournalpp.github.io/): letter and number tool keys, hold-`Space` temporary Hand, canvas-level key interception, and a clean plugin menu.

This plugin is an enhanced version of [AdityaDotEnv/xournalpp-excalidraw-keybinds](https://github.com/AdityaDotEnv/xournalpp-excalidraw-keybinds) (original author **Aditya K**, MIT License). The original license is preserved as-is.

This repository ships two **independent** Xournal++ plugins that can be installed separately:

| Plugin | What it does |
| --- | --- |
| **ExcalidrawKeys** (main part of this README) | Excalidraw-style shortcuts: letter/number tool keys, hold-`Space` temporary Hand, canvas-level key interception, etc. |
| **PdfTranslate** (see the PdfTranslate section below) | Adds a "译" button to the PDF text selection popup; MyMemory or LLM translation with preview, custom style and selectable placement |

| Item | Details |
| --- | --- |
| Plugin version | `2.7` |
| Tested with | Xournal++ `1.3.8` (uses bundled Lua 5.5 + LuaGObject) |
| Tested environment | **Windows 11 only**; Linux / macOS and other versions are untested |
| License | [MIT](./LICENSE) |

> **Testing note**: This plugin has only been verified on **Windows 11 + Xournal++ 1.3.8**. Other operating systems and versions have not been tested yet — feedback is welcome if you run into issues.

## Features

- **Full tool key set**: letter keys and number keys as aliases, matching Excalidraw (`V`/`1` Select, `R`/`2` Rectangle, `O`/`4` Ellipse, ...).
- **Hold `Space` for temporary Hand**: hold to pan, release to return to the previous tool (including shape sub-modes such as Rectangle/Ellipse); page scrolling is suppressed while held.
- **Canvas key interception**: `H`, `K`, `L` and digit keys are normally consumed by the canvas (panning / color switching). The plugin intercepts them in the capture phase so tool shortcuts work as expected.
- **No text input conflicts**: keys are passed to the text editor only while a text box is actually open and being edited; with just the Text tool selected, shortcuts still work.
- **Clean menu**: apart from the `Ctrl+Alt+K` shortcut reference, nothing is added to the Plugins menu.
- **Follows the UI language**: the plugin menu entry and shortcut reference dialog follow Xournal++'s UI language — Chinese for a Chinese UI, English otherwise.
- **Customizable**: all bindings live in the `SHORTCUTS` table in `main.lua` — changing a key is a one-line edit.

## Shortcuts

### Tools

> Rectangle, Ellipse, Arrow, Line and Shape Recognizer are implemented as "Pen + drawing type". `H` remembers the previous tool and shape sub-mode.

| Key | Action | Xournal++ equivalent |
| :---: | --- | --- |
| `V` / `1` | Select | Select Rectangle tool (click to select, drag to box-select) |
| `R` / `2` | Rectangle | Pen + Rectangle drawing type |
| `D` / `3` | Shape Recognizer (replaces Diamond) | Pen + Shape Recognizer (auto-snaps freehand strokes to rectangle / ellipse / line) |
| `O` / `4` | Ellipse | Pen + Ellipse drawing type |
| `A` / `5` | Arrow | Pen + Arrow drawing type |
| `L` / `6` | Line | Pen + Line drawing type |
| `P` / `7` | Pen (freehand) | Pen + default drawing type |
| `T` / `8` | Text | Text tool |
| `9` | Insert image | Image tool (click canvas, then choose an image) |
| `E` / `0` | Eraser (delete whole stroke) | Eraser tool + Delete Stroke mode |
| `H` | Hand (press again to restore previous tool) | Hand tool |
| `Space` (hold) | Temporarily switch to Hand; release restores the previous tool | Hand tool (temporary) |
| `K` | Laser pointer | Laser pointer (pen) |
| `W` | Select Linear PDF Text | Select Linear PDF Text (PDF background pages only; selects PDF text line by line to copy / highlight / underline / strike through) |

### Editing & View

| Key | Action |
| :---: | --- |
| `Ctrl+A` | Select all objects on the current page |
| `Delete` / `BackSpace` | Delete selected objects |
| `Ctrl+0` | Zoom 100% |
| `Ctrl+Z` / `Ctrl+Shift+Z` / `Ctrl+Y` | Undo / Redo (built into Xournal++) |
| `Ctrl+Plus` / `Ctrl+Minus` | Zoom in / out (built into Xournal++) |
| `Ctrl+X` / `Ctrl+C` / `Ctrl+V` | Cut / Copy / Paste (built into Xournal++) |
| `Ctrl+S` | Save (built into Xournal++) |
| `Ctrl+Alt+K` | Open the shortcut reference dialog (the only Plugins menu entry) |

## Installation

1. Download this repository (`git clone`, or **Code → Download ZIP** and extract).
2. Copy the whole `ExcalidrawKeys` folder into the Xournal++ plugins directory (pick one):
   - **Windows, user-level (recommended)**: `%LOCALAPPDATA%\xournalpp\plugins\ExcalidrawKeys\`
   - **Windows, system-level**: `C:\Program Files\Xournal++\share\xournalpp\plugins\ExcalidrawKeys\` (requires administrator rights)
   - **Linux, user-level**: `~/.config/xournalpp/plugins/ExcalidrawKeys/` (based on Xournal++'s default config directory; untested)

   The expected layout is `plugins/ExcalidrawKeys/plugin.ini` and `plugins/ExcalidrawKeys/main.lua` — **do not nest an extra folder**. PowerShell example:

   ```powershell
   New-Item -ItemType Directory -Force "$env:LOCALAPPDATA\xournalpp\plugins" | Out-Null
   Copy-Item -Recurse .\ExcalidrawKeys "$env:LOCALAPPDATA\xournalpp\plugins\"
   ```

3. **Fully quit and restart Xournal++.**
4. Open **Plugins → Plugin Manager** and make sure `ExcalidrawKeys` is enabled (enabled by default on first install).
5. Press `Ctrl+Alt+K`. If the shortcut reference dialog appears, the plugin is working — all other shortcuts are ready to use.

> After updating the plugin or editing `main.lua`, you must **fully quit** Xournal++ and start it again to reload it.

### Uninstall

Delete the `plugins/ExcalidrawKeys` folder and restart Xournal++. No other files are left behind.

## How It Works

### Hold `Space` for temporary Hand

Xournal++ uses `Space` to scroll pages by default. The plugin intercepts `Space` in the capture phase: on press it saves the current tool (including shape sub-modes such as Rectangle/Ellipse) and switches to Hand; on key release it restores the saved tool. Auto-repeat presses while held are consumed as well, so no page scrolling occurs. If the window loses focus before the release event arrives, press `H` or any tool key once to reset.

### `H` / `K` / `L` and digit keys

The Xournal++ canvas handles `h`/`j`/`k`/`l` (pan) and `0-9` (color switch) itself, so ordinary global accelerators never receive them. The plugin installs a `GtkEventControllerKey` in the CAPTURE phase on the main window: when the canvas has focus and no `Ctrl`/`Alt`/`Win` is held, it handles these keys before the canvas does, calls the tool callback directly, and stops the event. `Shift+H/K/L` also works.

### Text tool and typing

Xournal++ edits text inline on the canvas (keyboard focus stays on the canvas), so the plugin uses mouse-press events on the canvas to tell the two states apart:

- **Text tool selected, canvas not clicked yet**: all shortcuts keep working (digits, `H`/`K`/`L`, hold-`Space` panning, etc.).
- **Canvas clicked and a text cursor is visible (editing)**: digits, letters, `Space` and `h`/`k`/`l` are treated as text input and no longer switch tools or pan. Press `Esc` to finish editing (or click another tool) and shortcuts are restored immediately. The same applies when entering a text by double-clicking it with the Select tool.
- Keys typed into native input widgets such as search boxes and dialogs are still handled by those widgets first.

### Eraser and menu

- `E` / `0` switches the Eraser to "Delete Stroke" mode, closer to Excalidraw's whole-element erase.
- Except for the shortcut reference, all shortcuts are registered as GtkApplication actions with accelerators (`excalidraw-*`), so the Plugins menu doesn't get cluttered with entries.

### Differences from Excalidraw

| Difference | Notes |
| --- | --- |
| `D` / `3` Diamond | Xournal++ has no diamond tool, so this maps to the closest equivalent, Shape Recognizer |
| Frame (`F`), Lock (`Q`), Group (`Ctrl+G`), Duplicate (`Ctrl+D`), Flip horizontal/vertical, Zoom to fit (`Shift+1`), Link (`Ctrl+K`) | No corresponding action or plugin API in Xournal++, not implemented |

## FAQ

**A shortcut does nothing / falls back to native behavior?**
Make sure Xournal++ was fully restarted, `ExcalidrawKeys` is enabled in the Plugin Manager, and the canvas has focus with no `Ctrl` / `Alt` / `Win` held.

**Still in Hand mode after releasing `Space`?**
The window may have lost focus before the key-release event arrived. Press `H` or any tool key once to reset.

**Digit keys don't switch tools while the Text tool is active?**
A text box is open and the digits are being typed as text. Press `Esc` to finish editing, or click another tool in the toolbar, then use digit keys.

**No shortcut reference entry in the Plugins menu?**
Check that the path is `plugins/ExcalidrawKeys/plugin.ini` with no extra nested folder, and that `ExcalidrawKeys` shows up in the Plugin Manager.

**Plugins directory doesn't exist?**
`%LOCALAPPDATA%\xournalpp\plugins\` may not exist by default — create it manually (see the PowerShell example above).

**Why is the shortcut reference in English / Chinese?**
The dialog and menu entry follow Xournal++'s UI language: the `preferredLocale` value in `settings.xml` is used first; if it is empty, the system locale decides. Chinese UIs get Chinese, everything else defaults to English.

## Customization

Edit `ExcalidrawKeys/main.lua`:

- **Bindings**: all entries live in the `SHORTCUTS` table above `initUi()`, each defining the action name, callback name, accelerator and fallback menu label.
- **Captured keys**: keys consumed natively by the canvas (`H`/`K`/`L`/`0-9`) are mapped to the same tool callbacks in `VIEW_KEY_CALLBACKS` and triggered by the capture-phase controller.
- **Registration**: by default shortcuts are registered via LuaGObject as `Gtk.Application` actions + accelerators (no menu items); if LuaGObject is unavailable, the plugin falls back to `app.registerUi` menu entries so shortcuts still work.
- **Tool switching**: each callback (e.g. `toolRect`) calls `app.uiAction({action="ACTION_..."})` or the helpers `choosePenShape` / `chooseTool`.
- **UI strings**: the `TEXTS` table holds the menu labels and help text per language; `detectLanguage()` picks the language (`zh` / `en`).
- All `ACTION_*` names come from Xournal++ 1.3.8's `ActionBackwardCompatibilityLayer`.

## Repository Structure

```text
xournalpp-excalidraw-keybinds/
├── ExcalidrawKeys/
│   ├── main.lua          # Shortcut plugin (shortcuts, interceptor, callbacks)
│   └── plugin.ini        # Plugin metadata (name, version, entry file)
├── PdfTranslate/
│   ├── main.lua          # PDF text translation plugin (button injection, selection mapping, translation, insertion)
│   ├── plugin.ini        # Plugin metadata
│   └── config.example.lua# Optional config example (copy to config.lua to use)
├── .gitignore            # Ignores local config.lua
├── LICENSE               # MIT (original author Aditya K)
├── README.md             # 中文说明
└── README_EN.md          # English README
```

## PdfTranslate (PDF text translation)

Independent plugin in `PdfTranslate/` (version `0.2.3`), **not required to be used together with ExcalidrawKeys** (without ExcalidrawKeys it still works — just pick the PDF text selection tool from the toolbar instead of pressing `W`).

### Features

- Appends a full-width **"译"** (Translate) button to the bottom of Xournal++'s built-in **PDF text selection popup** (Copy / Highlight / Underline / Strikethrough / Toggle linear vs. rectangular selection);
- **Two translation engines**: free MyMemory (no key) or an **OpenAI-compatible LLM API** (DeepSeek, OpenAI, SiliconFlow, Qwen, ...), configured from the plugin menu (Base URL / model / API key);
- **Optional insertion**: by default the translation is inserted directly; with "auto insert" off a preview appears first and you choose **Insert into page / Copy / Close**;
- **Selectable position**: default **below the selected text** (left-aligned with the selection); optionally the **page left margin** (still vertically below the selection). **The left margin only applies in "Page left margin" mode**; in "Below selection" mode the position follows the selection's left edge and the right margin;
- **Full style customisation**: font (installed families), size and colour (`#RRGGBB`), or follow the Text tool style with one click;
- A single plugin menu entry, **"PdfTranslate: Settings & Help..."**: the settings dialog includes a **Help / Hide help** button that expands or collapses the built-in usage notes;
- Direction is detected automatically: English → target language (Simplified Chinese by default), or Chinese → English when the selected text already contains Chinese and the target is Chinese;
- The whole translation is one undo group (`Ctrl+Z` once).

### Usage

1. On a page with a PDF background, pick the **Select Linear PDF Text** tool (press `W` if ExcalidrawKeys is installed, or use the toolbar tool) and drag-select the text;
2. Click the **"译"** button at the bottom of the popup;
3. After a second or two the translation appears below the selected text. If auto insert is off, preview first and decide whether to insert.

### LLM settings (plugin menu)

1. Open **Plugins -> PdfTranslate: Settings & Help...** (the **Help** button at the bottom expands the built-in usage notes);
2. Choose **LLM (OpenAI-compatible)** as the engine and fill in:
   - **Base URL**: default `https://api.deepseek.com/v1` (the plugin appends `/chat/completions`; a full endpoint works too);
   - **Model**: default `deepseek-chat`;
   - **API key**: masked entry with a "Show" checkbox;
   - **Target language**: default `zh-CN`, e.g. `en`, `ja`;
3. Optionally click **Test connection** — the returned translation or the error is shown inside the dialog;
4. Adjust "auto insert", position and style as needed, then click **Save** — applied immediately, no restart required.

> **API key security**: the key is stored only in the local `PdfTranslate/preferences.lua` (plain text, ignored by `.gitignore`, never committed). Requests pass the key through a temporary curl config file, so it does not appear on the process command line, and the file is deleted when the request finishes. Its path is shown in the dialog and help.

### Installation

Copy the whole `PdfTranslate` folder into the plugins directory (next to `ExcalidrawKeys` if installed). Expected layout: `plugins/PdfTranslate/plugin.ini` and `plugins/PdfTranslate/main.lua`.

```powershell
New-Item -ItemType Directory -Force "$env:LOCALAPPDATA\xournalpp\plugins" | Out-Null
Copy-Item -Recurse .\PdfTranslate "$env:LOCALAPPDATA\xournalpp\plugins\"
```

Then **fully quit and restart Xournal++**, and make sure `PdfTranslate` is enabled in **Plugins -> Plugin Manager**.

### Configuration precedence

`defaults -> config.lua (hand-written, optional) -> preferences.lua (written by the settings dialog, highest priority)`.

- Prefer the settings dialog: it writes `preferences.lua` and never rewrites your `config.lua`;
- Both files are ignored by `.gitignore`;
- Field reference: `PdfTranslate/config.example.lua` (`provider`, `llmBaseUrl`, `llmModel`, `llmApiKey`, `autoInsert`, `positionMode`, `fontName`/`fontSize`/`color`, ...).

### Notes & limitations

- **MyMemory**: free key-less public API (unofficial), about 5000 characters/day anonymously, max ~500 bytes per request (chunked by sentences); quota errors or failures show a dialog and leave the document untouched;
- **LLM**: the whole selection is sent in one request; if it exceeds `llmMaxInputChars` (12000 by default) you are asked to select a shorter passage — it is never silently truncated. API errors (invalid key, insufficient balance, ...) are shown with the returned message;
- **How the selected text is obtained**: Xournal++ does not expose the PDF selection's text or bounds to plugins, so the plugin triggers the popup's own Copy button and reads the clipboard. Clicking "译" therefore **closes the popup and clears the selection** (expected side effect);
- **Layout**: text elements are single-line, so the translation is wrapped and inserted as several annotations; Xournal++ text has no bold/italic, and the dialog does not offer them;
- **Requires a page with a PDF background**; encrypted PDFs are not supported;
- **Position mapping**: selection-to-page conversion replicates `Layout::layoutPages()` of Xournal++ 1.3.8 and supports the default single-column / grid layouts; paired pages or unlimited scrolling may be off;
- **Version dependency**: relies on Xournal++ 1.3.8 widget names (`pdfFloatingToolGrid`, ...), `app.addTexts` and `Gtk.Dialog`; only **Windows 11 + Xournal++ 1.3.8** has been tested.

## Credits & License

- Original project: [AdityaDotEnv/xournalpp-excalidraw-keybinds](https://github.com/AdityaDotEnv/xournalpp-excalidraw-keybinds) by **Aditya K**
- Released under the [MIT License](./LICENSE); the original LICENSE is kept in the repository root.
- When redistributing with modifications under MIT, please keep the original copyright notice and license text. The modifications in this repository are also released under MIT.
