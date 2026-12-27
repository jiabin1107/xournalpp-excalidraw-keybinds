-- ExcalidrawKeys for Xournal++ 1.3.x
-- Excalidraw-style keyboard shortcuts, built on the uiAction API
-- from AdityaDotEnv/xournalpp-excalidraw-keybinds (MIT).
--
-- The Plugin menu only shows one entry (the shortcut help). All other
-- shortcuts are registered as GtkApplication actions with accelerators, so
-- they stay out of the menu. If LuaGObject is unavailable, registration falls
-- back to app.registerUi so the shortcuts still work.

local M = {}
local handReturn = nil -- snapshot saved before entering Hand, used by H
local spaceHeld = false -- true while Space is physically held down
local spaceReturn = nil -- snapshot saved when Space temporarily switches to Hand
local textEditing = false -- true only while a text box is open for editing on the canvas

-- Drawing-type actions (legacy ACTION_* names are mapped by
-- ActionBackwardCompatibilityLayer in Xournal++ 1.3.8).
local SHAPE_PAIRS = {
    { state = "tool-draw-rectangle", action = "ACTION_TOOL_DRAW_RECT" },
    { state = "tool-draw-ellipse", action = "ACTION_TOOL_DRAW_ELLIPSE" },
    { state = "tool-draw-arrow", action = "ACTION_TOOL_DRAW_ARROW" },
    { state = "tool-draw-double-arrow", action = "ACTION_TOOL_DRAW_DOUBLE_ARROW" },
    { state = "tool-draw-line", action = "ACTION_RULER" },
    { state = "tool-draw-shape-recognizer", action = "ACTION_SHAPE_RECOGNIZER" },
    { state = "tool-draw-coordinate-system", action = "ACTION_TOOL_DRAW_COORDINATE_SYSTEM" },
    { state = "tool-draw-spline", action = "ACTION_TOOL_DRAW_SPLINE" },
}

local function doAction(actionName, enabled)
    if not app or type(app.uiAction) ~= "function" then
        return false
    end
    local opts = { ["action"] = actionName }
    if enabled ~= nil then
        opts["enabled"] = enabled
    end
    local ok, err = pcall(app.uiAction, opts)
    if not ok then
        M._lastError = tostring(err)
    end
    return ok
end

local function getState(actionName, default)
    if not app or type(app.getActionState) ~= "function" then
        return default
    end
    local ok, value = pcall(app.getActionState, actionName)
    if ok then
        return value
    end
    return default
end

local function isHandTool()
    local C = app and app.C
    if not C then
        return false
    end
    return getState("select-tool", nil) == C.Tool_hand
end

-- Xournal++ edits text inline on the canvas (its TextEditor uses the canvas
-- widget's IM context, focus stays on GtkXournal). The Text tool being selected
-- is NOT enough to know keys should be typed: a text box only becomes active
-- after clicking the canvas (or double-clicking an existing text). The mouse
-- press tracker below maintains `textEditing`, and keys are only passed to the
-- text editor while it is true. With the Text tool merely selected, all
-- shortcuts keep working.
local function isTextTool()
    local C = app and app.C
    if not C then
        return false
    end
    return getState("select-tool", nil) == C.Tool_text
end

local function toolActionFromType(toolType)
    local C = app and app.C
    if not C or toolType == nil then
        return nil
    end
    local map = {}
    local function put(key, value)
        if key ~= nil then
            map[key] = value
        end
    end
    put(C.Tool_pen, "ACTION_TOOL_PEN")
    put(C.Tool_eraser, "ACTION_TOOL_ERASER")
    put(C.Tool_highlighter, "ACTION_TOOL_HIGHLIGHTER")
    put(C.Tool_text, "ACTION_TOOL_TEXT")
    put(C.Tool_image, "ACTION_TOOL_IMAGE")
    put(C.Tool_selectRect, "ACTION_TOOL_SELECT_RECT")
    put(C.Tool_selectRegion, "ACTION_TOOL_SELECT_REGION")
    put(C.Tool_selectMultiLayerRect, "ACTION_TOOL_SELECT_MULTILAYER_RECT")
    put(C.Tool_selectMultiLayerRegion, "ACTION_TOOL_SELECT_MULTILAYER_REGION")
    put(C.Tool_selectObject, "ACTION_TOOL_SELECT_OBJECT")
    put(C.Tool_selectPdfTextLinear, "ACTION_TOOL_SELECT_PDF_TEXT_LINEAR")
    put(C.Tool_selectPdfTextRect, "ACTION_TOOL_SELECT_PDF_TEXT_RECT")
    put(C.Tool_hand, "ACTION_TOOL_HAND")
    put(C.Tool_verticalSpace, "ACTION_TOOL_VERTICAL_SPACE")
    put(C.Tool_laserPointerPen, "ACTION_TOOL_LASER_POINTER_PEN")
    put(C.Tool_laserPointerHighlighter, "ACTION_TOOL_LASER_POINTER_HIGHLIGHTER")
    return map[toolType]
end

-- Save the current tool and (for the pen) its active shape so that Hand can
-- temporarily borrow the canvas and then give it back exactly as it was.
local function snapshotTool()
    local snapshot = {}
    snapshot.tool = getState("select-tool", nil)
    for _, pair in ipairs(SHAPE_PAIRS) do
        if getState(pair.state, false) == true then
            snapshot.shapeAction = pair.action
            break
        end
    end
    return snapshot
end

local function restoreSnapshot(snapshot)
    if not snapshot then
        return
    end
    local action = toolActionFromType(snapshot.tool)
    if action then
        doAction(action)
    end
    local C = app and app.C
    if C and snapshot.tool == C.Tool_pen then
        -- Reset every shape flag to default first, then re-apply the saved one.
        doAction("ACTION_TOOL_DRAW_RECT", false)
        if snapshot.shapeAction then
            doAction(snapshot.shapeAction, true)
        end
    end
end

local function clearSpacePan()
    spaceHeld = false
    spaceReturn = nil
end

-- Excalidraw's Space: hold to pan (Hand), release to go back to what was active.
-- Returns true when the press was consumed.
local function beginSpacePan()
    if spaceHeld then
        return true -- auto-repeat while held: keep consuming so no page scroll
    end
    if isHandTool() then
        spaceHeld = true
        spaceReturn = nil -- was already Hand: releasing Space stays in Hand
        return true
    end
    spaceReturn = snapshotTool()
    spaceHeld = true
    doAction("ACTION_TOOL_HAND")
    return true
end

-- Returns true when a Space pan was active and has now been released.
local function endSpacePan()
    if not spaceHeld then
        return false
    end
    local snapshot = spaceReturn
    spaceHeld = false
    spaceReturn = nil
    if snapshot then
        restoreSnapshot(snapshot)
    end
    return true
end

local function chooseTool(actionName)
    handReturn = nil
    clearSpacePan()
    textEditing = false
    doAction(actionName)
end

local function choosePenShape(shapeAction)
    handReturn = nil
    clearSpacePan()
    textEditing = false
    doAction("ACTION_TOOL_PEN")
    -- Passing enabled=false clears all shape flags and resets drawing type to default.
    doAction("ACTION_TOOL_DRAW_RECT", false)
    if shapeAction then
        doAction(shapeAction, true)
    end
end

-- ===== Tool callbacks =====

function toolSelect()
    chooseTool("ACTION_TOOL_SELECT_RECT")
end

function toolPen()
    choosePenShape(nil)
end

function toolRect()
    choosePenShape("ACTION_TOOL_DRAW_RECT")
end

-- Xournal++ has no native diamond tool; D / 3 acts as the shape recognizer
-- (draw roughly and it snaps to a rectangle / ellipse / line).
function toolRecognizer()
    choosePenShape("ACTION_SHAPE_RECOGNIZER")
end

function toolEllipse()
    choosePenShape("ACTION_TOOL_DRAW_ELLIPSE")
end

function toolArrow()
    choosePenShape("ACTION_TOOL_DRAW_ARROW")
end

function toolLine()
    choosePenShape("ACTION_RULER")
end

function toolEraser()
    handReturn = nil
    clearSpacePan()
    textEditing = false
    doAction("ACTION_TOOL_ERASER")
    -- Excalidraw-style eraser removes whole elements on contact.
    doAction("ACTION_TOOL_ERASER_DELETE_STROKE")
end

function toolText()
    chooseTool("ACTION_TOOL_TEXT")
end

function toolImage()
    chooseTool("ACTION_TOOL_IMAGE")
end

function toolLaser()
    chooseTool("ACTION_TOOL_LASER_POINTER_PEN")
end

-- W: Xournal++'s "Select Linear PDF Text" tool. It selects text from the PDF
-- background (to copy, highlight, underline or strike through), so it only
-- does something on pages that have a PDF background.
function toolPdfTextLinear()
    chooseTool("ACTION_TOOL_SELECT_PDF_TEXT_LINEAR")
end

-- H: toggle Hand. Entering Hand remembers the previous tool; pressing H again
-- restores it (including rectangle / ellipse / arrow pen shapes).
function toolHand()
    if spaceHeld then
        -- Space hold is active (or a release was missed after focus loss):
        -- H ends the temporary Hand and restores the previous tool.
        endSpacePan()
        return
    end
    if isHandTool() then
        if handReturn then
            local snapshot = handReturn
            handReturn = nil
            restoreSnapshot(snapshot)
        else
            doAction("ACTION_TOOL_SELECT_RECT")
        end
    else
        handReturn = snapshotTool()
        doAction("ACTION_TOOL_HAND")
    end
end

-- ===== Edit / view callbacks =====

function editSelectAll()
    doAction("ACTION_SELECT_ALL")
end

function editDelete()
    doAction("ACTION_DELETE")
end

function zoomReset()
    doAction("ACTION_ZOOM_100")
end

function excalidrawKeysNoop()
end

-- ===== Localization =====
-- Menu labels and the shortcut help follow the Xournal++ UI language:
-- Chinese when Xournal++ runs in Chinese, English otherwise.
--
-- Xournal++ stores an explicitly chosen UI language in its settings.xml as
-- `preferredLocale` (empty = follow the system locale). The plugin reads that
-- value first; when it is empty, environment variables and GLib's language
-- names (which also resolve the system UI language on Windows) decide.

local function isRealLocale(value)
    if type(value) ~= "string" then
        return false
    end
    local first = value:match("^([^:]+)")
    if not first then
        return false
    end
    first = first:gsub("^%s+", ""):gsub("%s+$", "")
    if first == "" or first == "C" or first == "POSIX" or first:match("^C%.") then
        return false
    end
    return true
end

local function readPreferredLocale()
    local candidates = {}
    local function add(root, suffix)
        if type(root) == "string" and root ~= "" then
            candidates[#candidates + 1] = root .. suffix
        end
    end
    add(os.getenv("XDG_CONFIG_HOME"), "/xournalpp/settings.xml")
    add(os.getenv("LOCALAPPDATA"), "/xournalpp/settings.xml")
    add(os.getenv("APPDATA"), "/xournalpp/settings.xml")
    local home = os.getenv("HOME") or os.getenv("USERPROFILE")
    if type(home) == "string" and home ~= "" then
        candidates[#candidates + 1] = home .. "/.config/xournalpp/settings.xml"
    end
    for _, path in ipairs(candidates) do
        local file = io.open(path, "r")
        if file then
            local content = file:read("*a")
            file:close()
            if type(content) == "string" then
                local locale = content:match('<property%s+name="preferredLocale"[^>]-value="([^"]*)"')
                if locale and locale ~= "" then
                    return locale
                end
            end
        end
    end
    return nil
end

local function localeFromEnvironment()
    local names = { "LANGUAGE", "LC_ALL", "LC_MESSAGES", "LANG" }
    for _, name in ipairs(names) do
        local value = os.getenv(name)
        if isRealLocale(value) then
            return value
        end
    end
    return nil
end

local function localeFromGLib()
    local okLgi, lgi = pcall(require, "LuaGObject")
    if not okLgi or type(lgi) ~= "table" then
        return nil
    end
    local okGl, GLib = pcall(lgi.require, "GLib", "2.0")
    if not okGl or not GLib or GLib.get_language_names == nil then
        return nil
    end
    -- LuaGObject exposes GLib functions as callables whose Lua type is not
    -- necessarily "function", so call them through pcall instead of checking
    -- the type.
    local okNames, names = pcall(GLib.get_language_names)
    if not okNames or type(names) ~= "table" then
        return nil
    end
    for _, value in ipairs(names) do
        if isRealLocale(value) then
            return value
        end
    end
    return nil
end

local function detectLanguage()
    local locale = readPreferredLocale()
    if not isRealLocale(locale) then
        locale = localeFromEnvironment() or localeFromGLib()
    end
    if type(locale) == "string" then
        local first = locale:match("^([^:]+)") or locale
        first = first:gsub("^%s+", ""):gsub("%s+$", "")
        if first:lower():sub(1, 2) == "zh" then
            return "zh"
        end
    end
    return "en"
end

local LANG = detectLanguage()
M._language = LANG

local TEXTS = {
    zh = {
        menuHelp = "ExcalidrawKeys 快捷键说明 (Ctrl+Alt+K)",
        fallbackPrefix = "ExcalidrawKeys: ",
        helpButton = "好的",
        helpLines = {
            "ExcalidrawKeys 快捷键（Xournal++）",
            "",
            "工具:",
            "  V / 1    选择（矩形选择；点击可选中对象）",
            "  R / 2    矩形",
            "  D / 3    图形识别（替代：Xournal++ 无菱形）",
            "  O / 4    椭圆",
            "  A / 5    箭头",
            "  L / 6    直线",
            "  P / 7    画笔（自由绘制）",
            "  T / 8    文字",
            "  9        插入图片",
            "  E / 0    橡皮擦（整笔删除）",
            "  H        抓手（再按一次返回原工具）",
            "  Space    按住进入抓手，松开返回原工具（画布内）",
            "  K        激光笔",
            "  W        选择线性 PDF 文本（仅 PDF 背景页）",
            "",
            "编辑与视图:",
            "  Ctrl+A        全选",
            "  Delete / BackSpace   删除选中对象",
            "  Ctrl+0        缩放 100%",
            "  Ctrl+Z / Ctrl+Shift+Z / Ctrl+Y   撤销 / 重做（原生）",
            "  Ctrl+加号 / Ctrl+减号            放大 / 缩小（原生）",
            "  Ctrl+S        保存（原生）",
            "",
            "文字工具：仅选中工具时快捷键照常可用；点击画布出现文字光标后，按键用于输入文字，按 Esc 结束编辑后快捷键恢复。",
            "",
            "Ctrl+Alt+K 再次打开本说明。",
        },
    },
    en = {
        menuHelp = "ExcalidrawKeys Shortcuts (Ctrl+Alt+K)",
        fallbackPrefix = "ExcalidrawKeys: ",
        helpButton = "OK",
        helpLines = {
            "ExcalidrawKeys Shortcuts (Xournal++)",
            "",
            "Tools:",
            "  V / 1    Select (box select; click to select objects)",
            "  R / 2    Rectangle",
            "  D / 3    Shape Recognizer (Xournal++ has no Diamond)",
            "  O / 4    Ellipse",
            "  A / 5    Arrow",
            "  L / 6    Line",
            "  P / 7    Pen (freehand)",
            "  T / 8    Text",
            "  9        Insert image",
            "  E / 0    Eraser (delete whole stroke)",
            "  H        Hand (press again to return to previous tool)",
            "  Space    Hold for Hand, release to return to previous tool (on canvas)",
            "  K        Laser pointer",
            "  W        Select Linear PDF Text (PDF background pages only)",
            "",
            "Edit & View:",
            "  Ctrl+A        Select all",
            "  Delete / BackSpace   Delete selected objects",
            "  Ctrl+0        Zoom 100%",
            "  Ctrl+Z / Ctrl+Shift+Z / Ctrl+Y   Undo / Redo (built-in)",
            "  Ctrl+Plus / Ctrl+Minus           Zoom in / out (built-in)",
            "  Ctrl+S        Save (built-in)",
            "",
            "Text tool: shortcuts work normally while the tool is only selected; once you click the canvas and a text cursor appears, keys are typed as text. Press Esc to finish editing and shortcuts come back.",
            "",
            "Press Ctrl+Alt+K to open this help again.",
        },
    },
}
local TEXT = TEXTS[LANG] or TEXTS.en

function excalidrawKeysHelp()
    local message = table.concat(TEXT.helpLines, "\n")
    if app and type(app.openDialog) == "function" then
        local ok, err = pcall(app.openDialog, message, { TEXT.helpButton }, "excalidrawKeysNoop", false)
        if not ok then
            M._lastError = tostring(err)
        end
    end
end

-- ===== UI registration =====

local function registerKey(accelerator, menuLabel, callbackName)
    if not app or type(app.registerUi) ~= "function" then
        return
    end
    local ok, err = pcall(app.registerUi, {
        ["menu"] = menuLabel,
        ["callback"] = callbackName,
        ["accelerator"] = accelerator,
    })
    if not ok then
        M._lastError = tostring(err)
    end
end

-- Shortcuts registered as application actions (not menu items):
-- actionName, callback, accelerator(s), fallback menu label.
-- Space is also not listed here: it is handled by the canvas key interceptor
-- below (press = Hand, release = restore), because the canvas consumes it first.
local SHORTCUTS = {
    { "select", "toolSelect", { "v", "1" }, { zh = "选择 Select (V / 1)", en = "Select (V / 1)" } },
    { "rect", "toolRect", { "r", "2" }, { zh = "矩形 Rectangle (R / 2)", en = "Rectangle (R / 2)" } },
    { "recognizer", "toolRecognizer", { "d", "3" }, { zh = "图形识别 (D / 3)", en = "Shape Recognizer (D / 3)" } },
    { "ellipse", "toolEllipse", { "o", "4" }, { zh = "椭圆 Ellipse (O / 4)", en = "Ellipse (O / 4)" } },
    { "arrow", "toolArrow", { "a", "5" }, { zh = "箭头 Arrow (A / 5)", en = "Arrow (A / 5)" } },
    { "line", "toolLine", { "l", "6" }, { zh = "直线 Line (L / 6)", en = "Line (L / 6)" } },
    { "pen", "toolPen", { "p", "7" }, { zh = "画笔 Freedraw (P / 7)", en = "Pen / Freedraw (P / 7)" } },
    { "text", "toolText", { "t", "8" }, { zh = "文字 Text (T / 8)", en = "Text (T / 8)" } },
    { "image", "toolImage", { "9" }, { zh = "插入图片 Image (9)", en = "Insert Image (9)" } },
    { "eraser", "toolEraser", { "e", "0" }, { zh = "橡皮擦 Eraser (E / 0)", en = "Eraser (E / 0)" } },
    { "hand", "toolHand", { "h" }, { zh = "抓手 Hand (H，再按返回)", en = "Hand (H, press again to return)" } },
    { "laser", "toolLaser", { "k" }, { zh = "激光笔 Laser (K)", en = "Laser Pointer (K)" } },
    { "pdf-text-linear", "toolPdfTextLinear", { "w" }, { zh = "选择线性 PDF 文本 (W)", en = "Select Linear PDF Text (W)" } },
    { "select-all", "editSelectAll", { "<Ctrl>a" }, { zh = "全选 Select All (Ctrl+A)", en = "Select All (Ctrl+A)" } },
    { "delete", "editDelete", { "Delete", "BackSpace" }, { zh = "删除 Delete (Delete / BackSpace)", en = "Delete (Delete / BackSpace)" } },
    { "zoom-100", "zoomReset", { "<Ctrl>0" }, { zh = "缩放 100% (Ctrl+0)", en = "Zoom 100% (Ctrl+0)" } },
}

local function callCallback(callbackName)
    local fn = _G[callbackName]
    if type(fn) == "function" then
        local ok, err = pcall(fn)
        if not ok then
            M._lastError = tostring(err)
        end
    end
end

-- Register a shortcut with app.registerUi (adds a menu item; fallback path).
local function registerKeyFallback(accelerator, labels, callbackName)
    local label = type(labels) == "table" and (labels[LANG] or labels.en) or tostring(labels)
    registerKey(accelerator, TEXT.fallbackPrefix .. label, callbackName)
end

-- Try to register every shortcut as an application action with accelerators.
-- Returns true when all shortcuts were handled this way.
local function registerShortcutsWithoutMenu()
    local okLgi, lgi = pcall(require, "LuaGObject")
    if not okLgi or type(lgi) ~= "table" then
        M._lastError = "LuaGObject unavailable: " .. tostring(lgi)
        return false
    end
    local okGio, Gio = pcall(lgi.require, "Gio", "2.0")
    local okGtk, Gtk = pcall(lgi.require, "Gtk", "3.0")
    if not (okGio and okGtk and Gio and Gtk) then
        M._lastError = "LuaGObject typelibs unavailable"
        return false
    end
    local okApp, gapp = pcall(function()
        return Gio.Application.get_default()
    end)
    if not okApp or not gapp then
        M._lastError = "GtkApplication not available"
        return false
    end

    local added = {}
    for _, def in ipairs(SHORTCUTS) do
        local actionId = "excalidraw-" .. def[1]
        local callbackName = def[2]
        local accels = def[3]
        local ok = pcall(function()
            local action = Gio.SimpleAction.new(actionId, nil)
            action.on_activate:connect(function()
                callCallback(callbackName)
            end, nil, false)
            gapp:add_action(action)
            added[actionId] = action
            Gtk.Application.set_accels_for_action(gapp, "app." .. actionId, accels)
        end)
        if not ok then
            -- Roll back every action added in this attempt so the caller can
            -- use the regular registerUi fallback without duplicating keys.
            for id, _ in pairs(added) do
                pcall(function()
                    gapp:remove_action(id)
                    Gtk.Application.set_accels_for_action(gapp, "app." .. id, {})
                end)
            end
            M._lastError = "failed to register action: " .. actionId
            return false
        end
    end
    M._actions = added
    return true
end

-- ===== View key interceptor =====
--
-- XournalView::onKeyPressEvent() consumes plain h / j / k / l (panning),
-- digits 0-9 (color switching) and Space (page scroll) before GtkApplication
-- shortcuts ever see them. To make H (and K / L / 0-9) work on the canvas,
-- attach a capture-phase GtkEventControllerKey to the main window: it runs
-- before the canvas handler, invokes the plugin callback itself and stops
-- the event. Space is handled here as well: press enters Hand, release
-- (key-released signal) restores the previous tool, like Excalidraw.
-- Keys are only intercepted while the GtkXournal canvas is focused and no
-- Ctrl / Alt / Super modifier is held, so typing and native shortcuts stay
-- untouched.

local VIEW_KEY_CALLBACKS = {
    ["h"] = "toolHand", ["H"] = "toolHand",
    ["k"] = "toolLaser", ["K"] = "toolLaser",
    ["l"] = "toolLine", ["L"] = "toolLine",
    ["w"] = "toolPdfTextLinear", ["W"] = "toolPdfTextLinear",
    ["0"] = "toolEraser",
    ["1"] = "toolSelect",
    ["2"] = "toolRect",
    ["3"] = "toolRecognizer",
    ["4"] = "toolEllipse",
    ["5"] = "toolArrow",
    ["6"] = "toolLine",
    ["7"] = "toolPen",
    ["8"] = "toolText",
    ["9"] = "toolImage",
}

local function hasBlockingModifier(state)
    if state == nil then
        return false
    end
    if type(state) ~= "table" then
        -- Number bitmask fallback (GdkModifierType): allow only Shift (1).
        return (state & ~1) ~= 0
    end
    if state.CONTROL_MASK or state.ALT_MASK or state.MOD1_MASK or state.SUPER_MASK
        or state.MOD4_MASK or state.META_MASK or state[1] then
        return true
    end
    return false
end

local function isCanvasFocused(win)
    local ok, focus = pcall(function()
        return win:get_focus()
    end)
    if not ok or not focus then
        return false
    end
    return tostring(focus):find("GtkXournal", 1, true) ~= nil
end

-- A mouse press on the canvas starts a text editor whenever the Text tool is
-- active (XojPageView::startText). Double-clicking an existing text with the
-- Select tool also switches to the Text tool and starts editing; that click
-- is processed by Xournal++ after this capture handler runs, so verify it on
-- a short timer.
local function handleCanvasPress(nPress, GLib)
    if isTextTool() then
        textEditing = true
        return
    end
    if type(nPress) == "number" and nPress >= 2 and GLib then
        GLib.timeout_add(GLib.PRIORITY_DEFAULT, 20, function()
            if isTextTool() then
                textEditing = true
            end
            return false
        end)
    end
end

local function handleViewKeyPress(win, keyval, state)
    if type(keyval) ~= "number" then
        return false
    end
    -- Escape ends text editing inside Xournal++ itself; stop treating keys as
    -- text input from here on (the key itself is passed through).
    if keyval == 65307 then -- GDK_KEY_Escape
        textEditing = false
        return false
    end
    local char
    if keyval >= 32 and keyval <= 126 then
        char = string.char(keyval)
    end
    local isSpace = keyval == 32 or char == " "
    local callbackName = (not isSpace) and char and VIEW_KEY_CALLBACKS[char]
    if not isSpace and not callbackName then
        return false
    end
    if hasBlockingModifier(state) then
        return false
    end
    if not isCanvasFocused(win) then
        return false
    end
    if not isTextTool() then
        -- The tool was changed by clicking the toolbar or another shortcut.
        textEditing = false
    elseif textEditing then
        -- An actual text box is open: digits / Space / h,k,l belong to the
        -- text being typed, not to tool shortcuts or canvas panning.
        return false
    end
    if isSpace then
        return beginSpacePan()
    end
    callCallback(callbackName)
    return true
end

local function installViewKeyInterceptor()
    if M._interceptorStarted then
        return
    end
    M._interceptorStarted = true
    local okLgi, lgi = pcall(require, "LuaGObject")
    if not okLgi or type(lgi) ~= "table" then
        return
    end
    local okGio, Gio = pcall(lgi.require, "Gio", "2.0")
    local okGtk, Gtk = pcall(lgi.require, "Gtk", "3.0")
    local okGl, GLib = pcall(lgi.require, "GLib", "2.0")
    if not (okGio and okGtk and okGl and Gio and Gtk and GLib) then
        return
    end
    local okApp, gapp = pcall(function()
        return Gio.Application.get_default()
    end)
    if not okApp or not gapp then
        return
    end
    local okCtrlT, hasCtrl = pcall(function()
        return Gtk.EventControllerKey ~= nil and Gtk.PropagationPhase ~= nil
    end)
    if not okCtrlT or not hasCtrl then
        return
    end

    local function findCanvasWidget(widget, depth)
        if not widget or depth > 32 then
            return nil
        end
        local okName, name = pcall(tostring, widget)
        if okName and type(name) == "string" and name:find("GtkXournal", 1, true) then
            return widget
        end
        local okChildren, children = pcall(function()
            return widget:get_children()
        end)
        if okChildren and type(children) == "table" then
            for _, child in ipairs(children) do
                local found = findCanvasWidget(child, depth + 1)
                if found then
                    return found
                end
            end
        end
        return nil
    end

    local attempts = 0
    local function poll()
        attempts = attempts + 1
        local ok, wins = pcall(function()
            return gapp:get_windows()
        end)
        local win = ok and type(wins) == "table" and wins[1] or nil
        if not win then
            return attempts < 100 -- poll for up to ~20 s
        end
        local canvas = findCanvasWidget(win, 0)
        if not canvas then
            -- Widget tree not ready yet; keep polling.
            return attempts < 100
        end
        local okAttach, errAttach = pcall(function()
            local ctrl = Gtk.EventControllerKey.new(win)
            ctrl:set_propagation_phase(Gtk.PropagationPhase.CAPTURE)
            ctrl.on_key_pressed:connect(function(...)
                local a, b, c, d = ...
                local keyval, state
                if type(a) == "number" then
                    keyval, state = a, c
                else
                    keyval, state = b, d
                end
                return handleViewKeyPress(win, keyval, state)
            end, nil, false)
            -- Space release: restore the tool that was active before the hold.
            local okRel, errRel = pcall(function()
                ctrl.on_key_released:connect(function(...)
                    local a, b = ...
                    local keyval = type(a) == "number" and a or b
                    if keyval ~= 32 then
                        return false
                    end
                    return endSpacePan()
                end, nil, false)
            end)
            if not okRel then
                M._lastError = "key release hook: " .. tostring(errRel)
            end
            M._keyController = ctrl
            M._mainWindow = win
            M._canvasWidget = canvas

            -- Track left-button presses on the canvas so text editing can be
            -- told apart from "Text tool is merely selected".
            if Gtk.GestureMultiPress then
                local okMouse, errMouse = pcall(function()
                    local press = Gtk.GestureMultiPress.new(canvas)
                    press:set_propagation_phase(Gtk.PropagationPhase.CAPTURE)
                    pcall(function()
                        press:set_button(1)
                    end)
                    press.on_pressed:connect(function(...)
                        local nPress = 1
                        for i = 1, select("#", ...) do
                            local v = select(i, ...)
                            if type(v) == "number" then
                                nPress = v
                                break
                            end
                        end
                        handleCanvasPress(nPress, GLib)
                    end, nil, false)
                    M._pressGesture = press
                end)
                if not okMouse then
                    M._lastError = "mouse press hook: " .. tostring(errMouse)
                end
            end
        end)
        if not okAttach then
            M._lastError = "key interceptor: " .. tostring(errAttach)
        end
        return false
    end

    GLib.timeout_add(GLib.PRIORITY_DEFAULT, 200, function()
        local ok, cont = pcall(poll)
        if not ok then
            M._lastError = "key interceptor poll: " .. tostring(cont)
            return false
        end
        return cont == true
    end)
end

function initUi()
    -- Only visible menu entry: shortcut help.
    registerKey("<Ctrl><Alt>k", TEXT.menuHelp, "excalidrawKeysHelp")

    if not registerShortcutsWithoutMenu() then
        -- Fallback for older/incompatible environments: regular registerUi
        -- entries (works the same but adds one menu item per shortcut).
        M._usedFallback = true
        for _, def in ipairs(SHORTCUTS) do
            for _, accel in ipairs(def[3]) do
                registerKeyFallback(accel, def[4], def[2])
            end
        end
    end

    installViewKeyInterceptor()
end
