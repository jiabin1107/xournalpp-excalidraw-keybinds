-- ExcalidrawKeys for Xournal++ 1.3.x
-- Excalidraw-style keyboard shortcuts, built on the registerUi/uiAction API
-- from AdityaDotEnv/xournalpp-excalidraw-keybinds (MIT).

local M = {}
local handReturn = nil -- snapshot saved before entering Hand, used by H / Space logic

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

local function chooseTool(actionName)
    handReturn = nil
    doAction(actionName)
end

local function choosePenShape(shapeAction)
    handReturn = nil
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

-- H: toggle Hand. Entering Hand remembers the previous tool; pressing H again
-- restores it (including rectangle / ellipse / arrow pen shapes).
function toolHand()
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

-- Space: Excalidraw-like "press Space for Hand". Xournal++ plugins cannot see
-- key-release events, so this enters Hand one way; release does not restore.
-- Press H (or V / any tool key) to come back.
function spaceHand()
    if isHandTool() then
        return
    end
    handReturn = snapshotTool()
    doAction("ACTION_TOOL_HAND")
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

function excalidrawKeysHelp()
    local lines = {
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
        "  Space    进入抓手（Xournal++ 无法监听松开，按 H/V 等返回）",
        "  K        激光笔",
        "",
        "编辑与视图:",
        "  Ctrl+A        全选",
        "  Delete / BackSpace   删除选中对象",
        "  Ctrl+0        缩放 100%",
        "  Ctrl+Z / Ctrl+Shift+Z / Ctrl+Y   撤销 / 重做（原生）",
        "  Ctrl+加号 / Ctrl+减号            放大 / 缩小（原生）",
        "  Ctrl+S        保存（原生）",
        "",
        "Ctrl+Alt+K 再次打开本说明。",
    }
    local message = table.concat(lines, "\n")
    if app and type(app.openDialog) == "function" then
        local ok, err = pcall(app.openDialog, message, { "好的" }, "excalidrawKeysNoop", false)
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

function initUi()
    -- Tool shortcuts (letters)
    registerKey("v", "ExcalidrawKeys: 选择 Select (V)", "toolSelect")
    registerKey("r", "ExcalidrawKeys: 矩形 Rectangle (R)", "toolRect")
    registerKey("d", "ExcalidrawKeys: 图形识别 Shape Recognizer (D，替代菱形)", "toolRecognizer")
    registerKey("o", "ExcalidrawKeys: 椭圆 Ellipse (O)", "toolEllipse")
    registerKey("a", "ExcalidrawKeys: 箭头 Arrow (A)", "toolArrow")
    registerKey("l", "ExcalidrawKeys: 直线 Line (L)", "toolLine")
    registerKey("p", "ExcalidrawKeys: 画笔 Freedraw (P)", "toolPen")
    registerKey("t", "ExcalidrawKeys: 文字 Text (T)", "toolText")
    registerKey("e", "ExcalidrawKeys: 橡皮擦 Eraser (E)", "toolEraser")
    registerKey("h", "ExcalidrawKeys: 抓手 Hand (H，再按返回)", "toolHand")
    registerKey("k", "ExcalidrawKeys: 激光笔 Laser (K)", "toolLaser")
    registerKey("space", "ExcalidrawKeys: 抓手 Hand (Space)", "spaceHand")

    -- Number row aliases
    registerKey("1", "ExcalidrawKeys: 选择 Select (1)", "toolSelect")
    registerKey("2", "ExcalidrawKeys: 矩形 Rectangle (2)", "toolRect")
    registerKey("3", "ExcalidrawKeys: 图形识别 Shape Recognizer (3)", "toolRecognizer")
    registerKey("4", "ExcalidrawKeys: 椭圆 Ellipse (4)", "toolEllipse")
    registerKey("5", "ExcalidrawKeys: 箭头 Arrow (5)", "toolArrow")
    registerKey("6", "ExcalidrawKeys: 直线 Line (6)", "toolLine")
    registerKey("7", "ExcalidrawKeys: 画笔 Freedraw (7)", "toolPen")
    registerKey("8", "ExcalidrawKeys: 文字 Text (8)", "toolText")
    registerKey("9", "ExcalidrawKeys: 插入图片 Image (9)", "toolImage")
    registerKey("0", "ExcalidrawKeys: 橡皮擦 Eraser (0)", "toolEraser")

    -- Edit / zoom
    registerKey("<Ctrl>a", "ExcalidrawKeys: 全选 Select All (Ctrl+A)", "editSelectAll")
    registerKey("Delete", "ExcalidrawKeys: 删除 Delete (Delete)", "editDelete")
    registerKey("BackSpace", "ExcalidrawKeys: 删除 Delete (BackSpace)", "editDelete")
    registerKey("<Ctrl>0", "ExcalidrawKeys: 缩放 100% (Ctrl+0)", "zoomReset")

    -- Help
    registerKey("<Ctrl><Alt>k", "ExcalidrawKeys: 快捷键说明 / Help (Ctrl+Alt+K)", "excalidrawKeysHelp")
end
