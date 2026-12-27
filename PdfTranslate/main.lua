-- PdfTranslate for Xournal++ 1.3.x
--
-- Adds a "译" button to the PDF text selection floating toolbox (the small
-- popup with Copy / Highlight / Underline / Strikethrough / Toggle selection).
-- Clicking it:
--   1. copies the selected PDF text (by triggering the popup's own Copy button),
--   2. translates it with a free, key-less service (MyMemory),
--   3. inserts the translation as text annotations below the selected text.
--
-- Optional config: create `config.lua` next to this file, e.g. copied from
-- config.example.lua. No API key is needed for the default service; if a key
-- is ever added later, keep config.lua out of version control.

-- LuaGObject typelib tables, filled in initUi().
local Gio, Gtk, Gdk, GLib

local M = {
    _version = "0.1.0",
    _language = nil,
    _grid = nil,
    _translateButton = nil,
    _copyButton = nil,
    _canvas = nil,
    _selectionRect = nil, -- last dragged selection in canvas coordinates
    _pendingPress = nil,
    _busy = false,
    _lastError = nil,
    _configPath = nil,
    _injected = false,
    _started = false,
}

-- ===== Default configuration =====

local DEFAULT_CONFIG = {
    provider = "mymemory",
    langpair = "auto", -- "auto" or e.g. "en|zh-CN"
    targetLang = "zh-CN",
    fontName = "", -- "" = automatic (text-tool font, or a CJK font for Chinese output)
    fontSize = 0,  -- 0 = use the text tool font size
    color = nil,   -- nil = use the text tool color
    gap = 10,      -- page units between the selected text and the translation
    rightMargin = 28, -- page units kept free on the right when wrapping
    lineHeightFactor = 1.35,
    timeoutSec = 10,
    maxChunkBytes = 450,
    curlPath = "C:\\Windows\\System32\\curl.exe",
}

local function shallowCopy(src)
    local out = {}
    for k, v in pairs(src) do
        out[k] = v
    end
    return out
end

local CONFIG = shallowCopy(DEFAULT_CONFIG)

local function pluginDir()
    local info = debug and debug.getinfo and debug.getinfo(1, "S")
    local source = info and info.source or ""
    if type(source) ~= "string" or source:sub(1, 1) ~= "@" then
        return nil
    end
    local path = source:sub(2)
    return path:match("^(.*)[/\\][^/\\]*$")
end

local function loadConfig()
    local dir = pluginDir()
    if not dir then
        return
    end
    local path = dir .. "/config.lua"
    M._configPath = path
    local file = io.open(path, "r")
    if not file then
        return
    end
    file:close()
    local chunk = loadfile(path)
    if not chunk then
        return
    end
    local ok, user = pcall(chunk)
    if ok and type(user) == "table" then
        for k, v in pairs(user) do
            CONFIG[k] = v
        end
    end
end

-- ===== Localization (follows Xournal++ UI language) =====
-- Chinese UI -> Chinese strings, everything else -> English strings.

local function isRealLocale(value)
    if type(value) ~= "string" then
        return false
    end
    local first = value:match("^([^:]+)") or ""
    first = first:gsub("^%s+", ""):gsub("%s+$", "")
    if first == "" or first == "C" or first == "POSIX" or first:match("^C%.") then
        return false
    end
    return first
end

local function settingsPathCandidates()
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
    return candidates
end

local function readFile(path)
    local file = io.open(path, "r")
    if not file then
        return nil
    end
    local content = file:read("*a")
    file:close()
    return content
end

local function detectLanguage()
    local locale = nil
    for _, path in ipairs(settingsPathCandidates()) do
        local content = readFile(path)
        if content then
            local value = content:match('<property%s+name="preferredLocale"[^>]-value="([^"]*)"')
            if value and value ~= "" then
                locale = value
                break
            end
        end
    end
    if not isRealLocale(locale) then
        for _, name in ipairs({ "LANGUAGE", "LC_ALL", "LC_MESSAGES", "LANG" }) do
            local value = os.getenv(name)
            if isRealLocale(value) then
                locale = value
                break
            end
        end
    end
    if not isRealLocale(locale) then
        local okLgi, lgi = pcall(require, "LuaGObject")
        if okLgi and type(lgi) == "table" then
            local okG, GLib = pcall(lgi.require, "GLib", "2.0")
            if okG and GLib and GLib.get_language_names ~= nil then
                local okN, names = pcall(GLib.get_language_names)
                if okN and type(names) == "table" then
                    for _, value in ipairs(names) do
                        if isRealLocale(value) then
                            locale = value
                            break
                        end
                    end
                end
            end
        end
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

local STRINGS = {
    zh = {
        menuHelp = "PdfTranslate：翻译 PDF 选中文本（说明）",
        buttonLabel = "译",
        buttonTooltip = "翻译选中文本并插入到下方（PdfTranslate）",
        ok = "好的",
        helpTitle = "PdfTranslate 使用说明",
        helpBody = table.concat({
            "PdfTranslate 使用说明",
            "",
            "1. 用「选择线性 PDF 文本」工具（装 ExcalidrawKeys 时按 W）在 PDF 背景上拖选文字，直到出现小浮窗。",
            "2. 点击小浮窗里新增的「译」按钮。",
            "3. 稍等片刻，译文会以文本注释形式插入到所选文字的下方（默认）。",
            "",
            "说明：",
            "· 翻译使用免费免 Key 的 MyMemory 接口（网页公开接口，非官方，可能限流或失效）。",
            "· 点击「译」会调用浮窗自带的复制按钮读取选中文字，因此小浮窗会关闭、选区会取消。",
            "· 译文按页面文字拆成多行文本框，可用 Ctrl+Z 一次撤销整段。",
            "· 配置文件（可选）：在插件目录放置 config.lua，参考 config.example.lua。",
            "· 不支持加密 PDF；仅在本页有 PDF 背景时有效。",
        }, "\n"),
        msgNoText = "没有读到选中的文字。\n请先用「选择线性 PDF 文本」工具拖选一段 PDF 文字，再点击小窗里的「译」。",
        msgNoRect = "无法确定选区在页面中的位置，已取消插入。\n（当前仅支持常规单栏/网格页面布局）",
        msgBusy = "正在翻译，请稍候…",
        msgErrPrefix = "翻译失败：",
        msgInsertPrefix = "插入译文失败：",
    },
    en = {
        menuHelp = "PdfTranslate: Translate selected PDF text (help)",
        buttonLabel = "译",
        buttonTooltip = "Translate selected text and insert below (PdfTranslate)",
        ok = "OK",
        helpTitle = "PdfTranslate Help",
        helpBody = table.concat({
            "PdfTranslate Help",
            "",
            "1. Use the Select Linear PDF Text tool (press W if ExcalidrawKeys is installed) to drag-select text on a PDF background until the small popup appears.",
            "2. Click the new \"译\" button in the popup.",
            "3. After a moment the translation is inserted as text annotations below the selected text (default).",
            "",
            "Notes:",
            "- Translation uses the free key-less MyMemory web API (unofficial, may be rate-limited or change).",
            "- Clicking \"译\" triggers the popup's own Copy button to read the selected text, so the popup closes and the selection is cleared.",
            "- The translation is split into one text annotation per line; Ctrl+Z undoes the whole block in one step.",
            "- Optional config: place config.lua in the plugin folder (see config.example.lua).",
            "- Encrypted PDFs are not supported; the page needs a PDF background.",
        }, "\n"),
        msgNoText = "No selected text was read.\nDrag-select some PDF text with Select Linear PDF Text first, then click \"译\" in the popup.",
        msgNoRect = "Could not locate the selection on the page; insertion cancelled.\n(Only regular single-column / grid page layouts are supported.)",
        msgBusy = "Translating, please wait...",
        msgErrPrefix = "Translation failed: ",
        msgInsertPrefix = "Inserting the translation failed: ",
    },
}

local function TEXT()
    return STRINGS[M._language] or STRINGS.en
end

function pdfTranslateNoop()
end

-- ===== Small utilities =====

local function trim(s)
    if type(s) ~= "string" then
        return ""
    end
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function utf8CharLenAt(s, i)
    local b = s:byte(i)
    if not b then
        return 0
    end
    if b < 0x80 then
        return 1
    elseif b < 0xE0 then
        return 2
    elseif b < 0xF0 then
        return 3
    else
        return 4
    end
end

local function utf8Encode(cp)
    if cp < 0x80 then
        return string.char(cp)
    elseif cp < 0x800 then
        return string.char(0xC0 + math.floor(cp / 0x40), 0x80 + cp % 0x40)
    elseif cp < 0x10000 then
        return string.char(0xE0 + math.floor(cp / 0x1000), 0x80 + math.floor(cp / 0x40) % 0x40, 0x80 + cp % 0x40)
    else
        return string.char(0xF0 + math.floor(cp / 0x40000), 0x80 + math.floor(cp / 0x1000) % 0x40,
            0x80 + math.floor(cp / 0x40) % 0x40, 0x80 + cp % 0x40)
    end
end

local function utf8SafeCut(s, maxBytes)
    local i = 1
    local n = #s
    local cut = 0
    while i <= n do
        local l = utf8CharLenAt(s, i)
        if cut + l > maxBytes then
            break
        end
        cut = cut + l
        i = i + l
    end
    if cut == 0 and n > 0 then
        cut = utf8CharLenAt(s, 1)
    end
    return cut
end

local function urlEncode(s)
    return (tostring(s):gsub("[^%w%-_%.~]", function(c)
        return string.format("%%%02X", c:byte())
    end))
end

local function htmlUnescape(s)
    s = s:gsub("&quot;", '"'):gsub("&#39;", "'"):gsub("&apos;", "'")
    s = s:gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&amp;", "&")
    return s
end

-- ===== Minimal JSON decoder (enough for translation API responses) =====

local function jsonDecode(str)
    local pos = 1
    local function fail(msg)
        error("JSON: " .. tostring(msg) .. " at " .. tostring(pos), 0)
    end
    local function skipWs()
        while true do
            local c = str:sub(pos, pos)
            if c == " " or c == "\t" or c == "\n" or c == "\r" then
                pos = pos + 1
            else
                break
            end
        end
    end
    local parseValue
    local function parseString()
        pos = pos + 1 -- skip opening quote
        local out = {}
        while true do
            local c = str:sub(pos, pos)
            if c == "" then
                fail("unterminated string")
            elseif c == '"' then
                pos = pos + 1
                break
            elseif c == "\\" then
                pos = pos + 1
                local e = str:sub(pos, pos)
                if e == '"' or e == "\\" or e == "/" then
                    out[#out + 1] = e
                    pos = pos + 1
                elseif e == "b" then
                    out[#out + 1] = "\b"
                    pos = pos + 1
                elseif e == "f" then
                    out[#out + 1] = "\f"
                    pos = pos + 1
                elseif e == "n" then
                    out[#out + 1] = "\n"
                    pos = pos + 1
                elseif e == "r" then
                    out[#out + 1] = "\r"
                    pos = pos + 1
                elseif e == "t" then
                    out[#out + 1] = "\t"
                    pos = pos + 1
                elseif e == "u" then
                    local hex = str:sub(pos + 1, pos + 4)
                    local cp = tonumber(hex, 16)
                    if not cp then
                        fail("bad \\u escape")
                    end
                    pos = pos + 5
                    if cp >= 0xD800 and cp <= 0xDBFF then
                        if str:sub(pos, pos + 1) == "\\u" then
                            local cp2 = tonumber(str:sub(pos + 2, pos + 5), 16)
                            if cp2 and cp2 >= 0xDC00 and cp2 <= 0xDFFF then
                                cp = 0x10000 + (cp - 0xD800) * 0x400 + (cp2 - 0xDC00)
                                pos = pos + 6
                            end
                        end
                    end
                    out[#out + 1] = utf8Encode(cp)
                else
                    fail("bad escape")
                end
            else
                local j = pos
                while j <= #str do
                    local ch = str:sub(j, j)
                    if ch == '"' or ch == "\\" then
                        break
                    end
                    j = j + 1
                end
                out[#out + 1] = str:sub(pos, j - 1)
                pos = j
            end
        end
        return table.concat(out)
    end
    local function parseNumber()
        local num = str:match("^-?%d+%.?%d*[eE]?[+-]?%d*", pos)
        if not num or num == "" then
            fail("bad number")
        end
        pos = pos + #num
        return tonumber(num)
    end
    local function parseArray()
        pos = pos + 1
        local arr = {}
        local count = 0
        skipWs()
        if str:sub(pos, pos) == "]" then
            pos = pos + 1
            return arr
        end
        while true do
            count = count + 1
            arr[count] = parseValue()
            skipWs()
            local c = str:sub(pos, pos)
            if c == "," then
                pos = pos + 1
                skipWs()
            elseif c == "]" then
                pos = pos + 1
                break
            else
                fail("expected , or ]")
            end
        end
        return arr
    end
    local function parseObject()
        pos = pos + 1
        local obj = {}
        skipWs()
        if str:sub(pos, pos) == "}" then
            pos = pos + 1
            return obj
        end
        while true do
            skipWs()
            if str:sub(pos, pos) ~= '"' then
                fail("expected key")
            end
            local key = parseString()
            skipWs()
            if str:sub(pos, pos) ~= ":" then
                fail("expected :")
            end
            pos = pos + 1
            obj[key] = parseValue()
            skipWs()
            local c = str:sub(pos, pos)
            if c == "," then
                pos = pos + 1
            elseif c == "}" then
                pos = pos + 1
                break
            else
                fail("expected , or }")
            end
        end
        return obj
    end
    function parseValue()
        skipWs()
        local c = str:sub(pos, pos)
        if c == '"' then
            return parseString()
        elseif c == "{" then
            return parseObject()
        elseif c == "[" then
            return parseArray()
        elseif c == "t" and str:sub(pos, pos + 3) == "true" then
            pos = pos + 4
            return true
        elseif c == "f" and str:sub(pos, pos + 4) == "false" then
            pos = pos + 5
            return false
        elseif c == "n" and str:sub(pos, pos + 3) == "null" then
            pos = pos + 4
            return nil
        else
            return parseNumber()
        end
    end
    local value = parseValue()
    skipWs()
    return value
end

-- ===== Text preparation =====

local function cleanSourceText(text)
    text = text:gsub("\r\n", "\n"):gsub("\r", "\n")
    -- join hyphenated words split across lines: "equiva-\nlent" -> "equivalent"
    text = text:gsub("(%a)%-%s*\n%s*(%a)", "%1%2")
    text = text:gsub("%s+", " ")
    return trim(text)
end

local function cleanTranslation(text)
    text = text:gsub("\r\n", "\n"):gsub("\r", "\n")
    text = text:gsub("[ \t]+", " ")
    text = text:gsub(" *\n+ *", "\n")
    return trim(text)
end

local function containsCJK(text)
    local total, cjk = 0, 0
    for _, cp in utf8.codes(text) do
        total = total + 1
        if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF)
            or (cp >= 0x3000 and cp <= 0x303F) or (cp >= 0xFF00 and cp <= 0xFFEF) then
            cjk = cjk + 1
        end
    end
    return cjk >= 1 and cjk * 4 >= total
end

local function chooseLangPair(text, cfg)
    if type(cfg.langpair) == "string" and cfg.langpair ~= "" and cfg.langpair ~= "auto" then
        return cfg.langpair
    end
    local target = cfg.targetLang or "zh-CN"
    if containsCJK(text) then
        if target:match("^zh") then
            return "zh-CN|en"
        end
        return "zh-CN|" .. target
    end
    return "en|" .. target
end

local function targetOfLangPair(langpair)
    return tostring(langpair):match("|([^|]+)$") or "zh-CN"
end

local function joinSeparator(langpair)
    local target = targetOfLangPair(langpair):lower()
    if target:sub(1, 2) == "zh" or target:sub(1, 2) == "ja" or target:sub(1, 2) == "ko" then
        return ""
    end
    return " "
end

local function splitSentences(text)
    local parts = {}
    local start = 1
    local n = #text
    for i = 1, n do
        local c = text:sub(i, i)
        if c == "." or c == "!" or c == "?" or c == ";" then
            local nxt = text:sub(i + 1, i + 1)
            if nxt == "" or nxt == " " or nxt == "\n" then
                parts[#parts + 1] = text:sub(start, i)
                start = i + 1
            end
        end
    end
    if start <= n then
        parts[#parts + 1] = text:sub(start)
    end
    return parts
end

local function splitToChunks(text, maxBytes)
    maxBytes = maxBytes or 450
    if #text <= maxBytes then
        return { text }
    end
    local chunks = {}
    local cur = ""
    local function flush()
        if cur ~= "" then
            chunks[#chunks + 1] = cur
            cur = ""
        end
    end
    for _, raw in ipairs(splitSentences(text)) do
        local part = trim(raw)
        if part ~= "" then
            if #part > maxBytes then
                flush()
                local piece = ""
                for word in part:gmatch("%S+") do
                    local cand = piece == "" and word or (piece .. " " .. word)
                    if #cand > maxBytes and piece ~= "" then
                        chunks[#chunks + 1] = piece
                        piece = word
                    else
                        piece = cand
                    end
                    while #piece > maxBytes do
                        local cut = utf8SafeCut(piece, maxBytes)
                        chunks[#chunks + 1] = piece:sub(1, cut)
                        piece = piece:sub(cut + 1)
                    end
                end
                if piece ~= "" then
                    chunks[#chunks + 1] = piece
                end
            else
                local cand = cur == "" and part or (cur .. " " .. part)
                if #cand > maxBytes and cur ~= "" then
                    chunks[#chunks + 1] = cur
                    cur = part
                else
                    cur = cand
                end
            end
        end
    end
    flush()
    return chunks
end

-- ===== Line wrapping for page text =====

local function charWidth(cp, size)
    if cp == 32 then
        return size * 0.30
    end
    if (cp >= 0x2E80 and cp <= 0x9FFF) or (cp >= 0xF900 and cp <= 0xFAFF)
        or (cp >= 0xFF00 and cp <= 0xFFEF) or (cp >= 0x3000 and cp <= 0x303F) then
        return size
    end
    if cp >= 65 and cp <= 90 then
        return size * 0.68
    elseif cp >= 97 and cp <= 122 then
        return size * 0.52
    elseif cp >= 48 and cp <= 57 then
        return size * 0.56
    end
    return size * 0.55
end

local function isClosingPunct(cp)
    if cp == 0x3001 or cp == 0x3002 or cp == 0xFF0C or cp == 0xFF01 or cp == 0xFF1F
        or cp == 0xFF1B or cp == 0xFF1A or cp == 0x300D or cp == 0x300F or cp == 0x300B
        or cp == 0x3009 or cp == 0x3001 or cp == 0x201D or cp == 0x2019 or cp == 0xFF09 then
        return true
    end
    local c = (cp >= 32 and cp <= 126) and string.char(cp) or ""
    return c == "," or c == "." or c == "!" or c == "?" or c == ";" or c == ":" or c == ")"
        or c == "]" or c == "}" or c == "%"
end

local function wrapText(text, size, maxWidth)
    local lines = {}
    if maxWidth < size * 2 then
        maxWidth = size * 2
    end
    for paragraph in text:gmatch("[^\n]+") do
        local cur = {}
        local curW = 0
        for _, cp in utf8.codes(paragraph) do
            local w = charWidth(cp, size)
            if #cur > 0 and curW + w > maxWidth and not isClosingPunct(cp) then
                lines[#lines + 1] = table.concat(cur)
                cur = {}
                curW = 0
                if cp == 32 then
                    cp = nil -- drop the leading space of a wrapped line
                end
                if cp then
                    cur[1] = utf8Encode(cp)
                    curW = w
                end
            else
                cur[#cur + 1] = utf8Encode(cp)
                curW = curW + w
            end
        end
        if #cur > 0 then
            lines[#lines + 1] = table.concat(cur)
        elseif #paragraph == 0 then
            lines[#lines + 1] = ""
        end
    end
    if #lines == 0 then
        lines[1] = ""
    end
    return lines
end

-- ===== Settings and page layout geometry =====
--
-- Xournal++'s PDF text selection lives in a custom widget (GtkXournal) whose
-- pages are not Gtk child widgets, so canvas -> page coordinates are computed
-- by reproducing Layout::layoutPages() from Xournal++ 1.3.8:
--   display size = page points * displayZoom
--   displayZoom   = app.getZoom() * dpi / 72  (calibrated with the canvas size)
-- Layout defaults (single page / single column / grid) come from settings.xml.

local LAYOUT_PADDING = 10
local LAYOUT_PADDING_BETWEEN = 15
local LAYOUT_ROOM_FOR_SHADOW = 3

local function readSettings()
    local values = {}
    for _, path in ipairs(settingsPathCandidates()) do
        local content = readFile(path)
        if content then
            for name, value in content:gmatch('<property%s+name="([^"]+)"%s+value="([^"]*)"') do
                values[name] = value
            end
            break
        end
    end
    return values
end

local function parseLayoutSettings(st)
    local function bool(name, default)
        local v = st[name]
        if v == nil then
            return default
        end
        return v == "true" or v == "1"
    end
    local function num(name, default)
        return tonumber(st[name]) or default
    end
    return {
        numColumns = math.max(1, num("numColumns", 1)),
        numRows = math.max(1, num("numRows", 1)),
        viewFixedRows = bool("viewFixedRows", false),
        showPairedPages = bool("showPairedPages", false),
        layoutVertical = bool("layoutVertical", false),
        rightToLeft = bool("layoutRightToLeft", false),
        bottomToTop = bool("layoutBottomToTop", false),
        pairsOffset = num("numPairsOffset", 1),
        addHSpace = bool("addHorizontalSpace", false),
        hLeft = num("addHorizontalSpaceAmountLeft", 150),
        hRight = num("addHorizontalSpaceAmountRight", 150),
        addVSpace = bool("addVerticalSpace", false),
        vAbove = num("addVerticalSpaceAmountAbove", 150),
        vBelow = num("addVerticalSpaceAmountBelow", 150),
        unlimited = bool("unlimitedScrolling", false),
        presentation = bool("presentationMode", false),
    }
end

local function getDocStructure()
    local ok, ds = pcall(function()
        return app.getDocumentStructure()
    end)
    if ok and type(ds) == "table" and type(ds.pages) == "table" and #ds.pages > 0 then
        return ds
    end
    return nil
end

local function computePageRects()
    local ds = getDocStructure()
    if not ds then
        return nil
    end
    local canvas = M._canvas
    if not canvas then
        return nil
    end
    local okAlloc, canvasAlloc = pcall(function()
        return canvas:get_allocation()
    end)
    if not okAlloc or not canvasAlloc then
        return nil
    end
    local canvasW = tonumber(canvasAlloc.width) or 0
    local canvasH = tonumber(canvasAlloc.height) or 0
    local viewportW, viewportH = canvasW, canvasH
    pcall(function()
        local vp = canvas:get_parent()
        local hadj = vp:get_hadjustment()
        local vadj = vp:get_vadjustment()
        if hadj then
            viewportW = tonumber(hadj:get_page_size()) or viewportW
        end
        if vadj then
            viewportH = tonumber(vadj:get_page_size()) or viewportH
        end
    end)

    local lay = parseLayoutSettings(readSettings())
    local pages = ds.pages
    local n = #pages
    local cols, rows, vertical
    if lay.presentation then
        cols, rows, vertical = 1, 1, true
    else
        local nCols = lay.numColumns
        local nRows = lay.numRows
        vertical = lay.layoutVertical
        if lay.viewFixedRows then
            rows = math.max(1, nRows)
            cols = math.max(1, math.ceil(n / rows))
        else
            cols = math.max(1, nCols)
            rows = math.max(1, math.ceil(n / cols))
        end
    end

    -- page index (0-based) -> grid position
    local function gridOf(i)
        local c, r
        if vertical then
            c = math.floor(i / rows)
            r = i % rows
        else
            c = i % cols
            r = math.floor(i / cols)
        end
        if lay.rightToLeft then
            c = cols - 1 - c
        end
        if lay.bottomToTop then
            r = rows - 1 - r
        end
        return c, r
    end

    local pageBaseW, pageBaseH = {}, {}
    for i = 1, n do
        pageBaseW[i] = tonumber(pages[i].pageWidth) or 595.28
        pageBaseH[i] = tonumber(pages[i].pageHeight) or 841.89
    end

    -- Display zoom: Xournal++ multiplies the zoom by the screen DPI scale.
    local okZ, zoom = pcall(function()
        return app.getZoom()
    end)
    zoom = okZ and tonumber(zoom) or 1
    local okDpi, dpi = pcall(function()
        return app.getDisplayDpi()
    end)
    dpi = okDpi and tonumber(dpi) or 96
    local z = zoom * dpi / 72

    local padL = LAYOUT_PADDING + ((lay.addHSpace and not lay.unlimited) and lay.hLeft or 0)
    local padR = LAYOUT_PADDING + ((lay.addHSpace and not lay.unlimited) and lay.hRight or 0)
    local padT = LAYOUT_PADDING + ((lay.addVSpace and not lay.unlimited) and lay.vAbove or 0)
    local padB = LAYOUT_PADDING + ((lay.addVSpace and not lay.unlimited) and lay.vBelow or 0)

    -- Base column widths / row heights (sum of max page sizes per grid cell).
    local colBase, rowBase = {}, {}
    for c = 1, cols do
        colBase[c] = 0
    end
    for r = 1, rows do
        rowBase[r] = 0
    end
    for i = 1, n do
        local c, r = gridOf(i - 1)
        c, r = c + 1, r + 1
        if pageBaseW[i] > (colBase[c] or 0) then
            colBase[c] = pageBaseW[i]
        end
        if pageBaseH[i] > (rowBase[r] or 0) then
            rowBase[r] = pageBaseH[i]
        end
    end
    local sumWBase, sumHBase = 0, 0
    for c = 1, cols do
        sumWBase = sumWBase + colBase[c]
    end
    for r = 1, rows do
        sumHBase = sumHBase + rowBase[r]
    end

    -- Calibrate the display zoom from the scrollable canvas size, which is
    -- max(viewport, layout content size) and therefore reveals the exact scale.
    if not lay.showPairedPages and not lay.unlimited then
        if canvasH > viewportH + 0.5 and sumHBase > 0 then
            local zc = (canvasH - padT - padB - (rows - 1) * LAYOUT_PADDING_BETWEEN) / sumHBase
            if zc > 0.01 and zc < 100 then
                z = zc
            end
        elseif canvasW > viewportW + 0.5 and sumWBase > 0 then
            local zc = (canvasW - padL - padR - (cols - 1) * LAYOUT_PADDING_BETWEEN) / sumWBase
            if zc > 0.01 and zc < 100 then
                z = zc
            end
        end
    end
    if z <= 0.01 or z > 100 then
        return nil
    end

    local colW, rowH = {}, {}
    for c = 1, cols do
        colW[c] = colBase[c] * z
    end
    for r = 1, rows do
        rowH[r] = rowBase[r] * z
    end
    local sumW, sumH = 0, 0
    for c = 1, cols do
        sumW = sumW + colW[c]
    end
    for r = 1, rows do
        sumH = sumH + rowH[r]
    end

    local minWidth = math.floor(padL + padR + sumW + (cols - 1) * LAYOUT_PADDING_BETWEEN)
    local minHeight = math.floor(padT + padB + sumH + (rows - 1) * LAYOUT_PADDING_BETWEEN)
    local widthArg = math.max(minWidth, math.floor(viewportW + 0.5))
    local heightArg = math.max(minHeight, math.floor(viewportH + 0.5))
    local borderX = math.max(padL, math.floor((widthArg - minWidth) / 2))
    local borderY = math.max(padT, math.floor((heightArg - minHeight) / 2))

    -- grid cell -> page index (0-based), nil when empty
    local cell = {}
    for i = 1, n do
        local c, r = gridOf(i - 1)
        cell[c * 1000 + r] = i
    end

    local rects = {}
    local x, y = borderX, borderY
    local paired = lay.showPairedPages
    for r = 0, rows - 1 do
        for c = 0, cols - 1 do
            local idx = cell[c * 1000 + r]
            if idx then
                local dw = pageBaseW[idx] * z
                local dh = pageBaseH[idx] * z
                local columnPadding = colW[c + 1] - dw
                local paddingLeft, paddingRight
                if paired then
                    if c % 2 == 0 then
                        paddingLeft = (LAYOUT_PADDING_BETWEEN - LAYOUT_ROOM_FOR_SHADOW) + columnPadding
                        paddingRight = LAYOUT_ROOM_FOR_SHADOW
                    else
                        paddingLeft = LAYOUT_ROOM_FOR_SHADOW
                        paddingRight = (LAYOUT_PADDING_BETWEEN - LAYOUT_ROOM_FOR_SHADOW) + columnPadding
                    end
                else
                    paddingLeft = LAYOUT_PADDING_BETWEEN / 2 + columnPadding / 2
                    paddingRight = LAYOUT_PADDING_BETWEEN - paddingLeft + columnPadding
                end
                local px = math.floor(x + paddingLeft)
                local py = math.floor(y)
                rects[idx] = { x = px, y = py, width = dw, height = dh }
                x = x + dw + paddingRight
            else
                x = x + colW[c + 1] + LAYOUT_PADDING_BETWEEN
            end
        end
        x = borderX
        y = y + rowH[r + 1] + LAYOUT_PADDING_BETWEEN
    end

    return {
        rects = rects,
        z = z,
        currentPage = tonumber(ds.currentPage) or 1,
        pageCount = n,
    }
end

local PDF_TOOL_FIELDS = { "Tool_selectPdfTextLinear", "Tool_selectPdfTextRect" }

local function currentToolIsPdfSelect()
    local C = app and app.C
    if not C then
        return false
    end
    local ok, value = pcall(function()
        return app.getActionState("select-tool")
    end)
    if not ok then
        return false
    end
    for _, field in ipairs(PDF_TOOL_FIELDS) do
        if C[field] ~= nil and value == C[field] then
            return true
        end
    end
    return false
end

-- Convert a point in GtkXournal widget coordinates to (page index 1-based, pageX, pageY).
local function canvasPointToPage(cx, cy, layout)
    layout = layout or computePageRects()
    if not layout then
        return nil
    end
    for i = 1, layout.pageCount do
        local r = layout.rects[i]
        if r and cx >= r.x and cx <= r.x + r.width and cy >= r.y and cy <= r.y + r.height then
            return i, (cx - r.x) / layout.z, (cy - r.y) / layout.z
        end
    end
    -- fall back to the current page if the point is slightly outside
    local i = layout.currentPage
    if i >= 1 and i <= layout.pageCount and layout.rects[i] then
        local r = layout.rects[i]
        return i, (cx - r.x) / layout.z, (cy - r.y) / layout.z
    end
    return nil
end

-- Compute the anchors (in page coordinates) for a translation inserted below
-- the current selection rectangle (canvas coordinates).
local function selectionAnchor()
    local sel = M._selectionRect
    if not sel then
        return nil
    end
    local layout = computePageRects()
    if not layout then
        return nil
    end
    local left = math.min(sel.x1, sel.x2)
    local right = math.max(sel.x1, sel.x2)
    local top = math.min(sel.y1, sel.y2)
    local bottom = math.max(sel.y1, sel.y2)
    local pageIndex, pxLeft, pyTop = canvasPointToPage(left, top, layout)
    if not pageIndex then
        return nil
    end
    local _, pxRight, pyBottom = canvasPointToPage(right, bottom, layout)
    if not pxRight then
        pxRight = pxLeft
    end
    if not pyBottom then
        pyBottom = pyTop
    end
    local page = getDocStructure()
    local pageWidth = (page and page.pages[pageIndex] and tonumber(page.pages[pageIndex].pageWidth)) or 595.28
    return {
        pageIndex = pageIndex,
        x = math.min(pxLeft, pxRight),
        y = math.max(pyTop, pyBottom),
        pageWidth = pageWidth,
    }
end

-- ===== Translation providers =====

local function readAndDelete(path)
    local data = readFile(path)
    os.remove(path)
    return data
end

-- Runs curl asynchronously and calls callback(ok, body, err) on the main loop.
local function curlGet(url, timeoutSec, callback)
    local tmpdir = os.getenv("TEMP") or os.getenv("TMP") or "."
    M._requestSeq = (M._requestSeq or 0) + 1
    local base = string.format("%s\\xpp_pdf_translate_%d_%d", tmpdir, M._requestSeq, os.time())
    local outPath = base .. ".out"
    local errPath = base .. ".err"
    os.remove(outPath)
    os.remove(errPath)
    local curl = (type(CONFIG.curlPath) == "string" and CONFIG.curlPath ~= "") and CONFIG.curlPath
        or "C:\\Windows\\System32\\curl.exe"
    local argv = {
        curl,
        "-sS",
        "--max-time",
        tostring(timeoutSec),
        "--stderr",
        errPath,
        "-o",
        outPath,
        url,
    }
    local okNew, proc = pcall(function()
        return Gio.Subprocess.new(argv, Gio.SubprocessFlags.NONE)
    end)
    if not okNew or not proc then
        callback(false, nil, "curl unavailable: " .. tostring(proc))
        return
    end
    local done = false
    local started = os.time()
    local limit = (tonumber(timeoutSec) or 10) + 5
    local okAsync, errAsync = pcall(function()
        proc:wait_async(nil, function(obj, res)
            if done then
                return
            end
            done = true
            pcall(function()
                obj:wait_finish(res)
            end)
            local status = -1
            pcall(function()
                status = obj:get_exit_status()
            end)
            local body = readAndDelete(outPath)
            local errText = readAndDelete(errPath) or ""
            if status == 0 and type(body) == "string" and body ~= "" then
                callback(true, body, nil)
            else
                local msg = trim(errText)
                if msg == "" then
                    msg = "curl exit status " .. tostring(status)
                end
                callback(false, nil, msg)
            end
        end)
    end)
    if not okAsync then
        os.remove(outPath)
        os.remove(errPath)
        callback(false, nil, "request failed: " .. tostring(errAsync))
        return
    end
    GLib.timeout_add(GLib.PRIORITY_DEFAULT, 500, function()
        if done then
            return false
        end
        if os.time() - started > limit then
            done = true
            pcall(function()
                proc:force_exit()
            end)
            os.remove(outPath)
            os.remove(errPath)
            callback(false, nil, "request timed out")
            return false
        end
        return true
    end)
end

local function parseMyMemory(body)
    local ok, data = pcall(jsonDecode, body)
    if not ok or type(data) ~= "table" then
        return nil, "invalid JSON response"
    end
    local rd = data.responseData
    local translated = type(rd) == "table" and rd.translatedText or nil
    if type(translated) ~= "string" or translated == "" then
        return nil, "unexpected response (status " .. tostring(data.responseStatus) .. ")"
    end
    local upper = translated:upper()
    if upper:find("MYMEMORY WARNING", 1, true) or upper:find("QUOTA", 1, true)
        or upper:find("USED ALL AVAILABLE FREE TRANSLATIONS", 1, true) then
        return nil, "free translation quota exceeded or blocked: " .. translated
    end
    translated = htmlUnescape(translated)
    translated = cleanTranslation(translated)
    if translated == "" then
        return nil, "empty translation"
    end
    return translated
end

local function translateText(text, callback)
    local cfg = CONFIG
    local langpair = chooseLangPair(text, cfg)
    local chunks = splitToChunks(text, tonumber(cfg.maxChunkBytes) or 450)
    local results = {}
    local idx = 0
    local function nextChunk()
        idx = idx + 1
        if idx > #chunks then
            callback(true, table.concat(results, joinSeparator(langpair)), langpair)
            return
        end
        local url = string.format(
            "https://api.mymemory.translated.net/get?q=%s&langpair=%s",
            urlEncode(chunks[idx]),
            urlEncode(langpair)
        )
        curlGet(url, tonumber(cfg.timeoutSec) or 10, function(ok, body, err)
            if not ok then
                callback(false, nil, err)
                return
            end
            local translated, perr = parseMyMemory(body)
            if not translated then
                callback(false, nil, perr)
                return
            end
            results[#results + 1] = translated
            nextChunk()
        end)
    end
    nextChunk()
end

-- ===== Font / insertion helpers =====

local function getAvailableFamilies()
    local ok, fonts = pcall(function()
        return app.getFonts()
    end)
    if ok and type(fonts) == "table" and type(fonts.families) == "table" then
        return fonts.families
    end
    return {}
end

local function findFamily(families, wanted)
    local target = wanted:lower()
    for _, name in ipairs(families) do
        if tostring(name):lower() == target then
            return tostring(name)
        end
    end
    return nil
end

local function pickCJKFont()
    local families = getAvailableFamilies()
    local preferred = {
        "Microsoft YaHei",
        "Microsoft YaHei UI",
        "Microsoft YaHei UI Light",
        "SimHei",
        "SimSun",
        "NSimSun",
        "Noto Sans CJK SC",
        "Source Han Sans SC",
        "WenQuanYi Micro Hei",
        "PingFang SC",
    }
    for _, name in ipairs(preferred) do
        local found = findFamily(families, name)
        if found then
            return found
        end
    end
    for _, name in ipairs(families) do
        local lower = tostring(name):lower()
        if lower:find("yahei", 1, true) or lower:find("simhei", 1, true) or lower:find("simsun", 1, true)
            or lower:find("cjk", 1, true) or lower:find("han sans", 1, true) then
            return tostring(name)
        end
    end
    return nil
end

local function resolveFont(langpair)
    local cfg = CONFIG
    local current = nil
    pcall(function()
        local f = app.getFont()
        if type(f) == "table" then
            current = f
        end
    end)
    local size = tonumber(cfg.fontSize)
    if not size or size <= 0 then
        size = (current and tonumber(current.size)) or 12
    end
    local name = cfg.fontName
    if type(name) ~= "string" or name == "" then
        local target = targetOfLangPair(langpair):lower()
        local needsCJK = target:sub(1, 2) == "zh" or target:sub(1, 2) == "ja" or target:sub(1, 2) == "ko"
        if needsCJK then
            name = pickCJKFont() or (current and current.name) or "Microsoft YaHei"
        else
            name = (current and current.name) or "Arial"
        end
    end
    return name, size
end

local function resolveColor()
    if CONFIG.color ~= nil then
        return CONFIG.color
    end
    local color = 0
    pcall(function()
        local info = app.getToolInfo("text")
        if type(info) == "table" and info.color ~= nil then
            color = info.color
        end
    end)
    return color
end

local function insertTranslation(translated, langpair, anchor, callback)
    local cfg = CONFIG
    local fontName, fontSize = resolveFont(langpair)
    local color = resolveColor()
    local avail = anchor.pageWidth - anchor.x - (tonumber(cfg.rightMargin) or 28)
    if avail < fontSize * 4 then
        avail = math.max(fontSize * 4, anchor.pageWidth - anchor.x - 8)
    end
    local lines = wrapText(translated, fontSize, avail)
    local lineHeight = fontSize * (tonumber(cfg.lineHeightFactor) or 1.35)
    local x = anchor.x
    local y0 = anchor.y + (tonumber(cfg.gap) or 10)
    local texts = {}
    for i, line in ipairs(lines) do
        if line ~= "" then
            texts[#texts + 1] = {
                text = line,
                x = x,
                y = y0 + (i - 1) * lineHeight,
                font = { name = fontName, size = fontSize },
                color = color,
            }
        end
    end
    if #texts == 0 then
        callback(false, "no lines to insert")
        return
    end
    local ok, err = pcall(function()
        app.addTexts({
            texts = texts,
            allowUndoRedoAction = "grouped",
        })
    end)
    if ok then
        pcall(function()
            app.refreshPage()
        end)
        callback(true, nil)
    else
        -- Fall back to one call per line (still grouped if supported).
        local inserted = 0
        for _, item in ipairs(texts) do
            local okLine = pcall(function()
                app.addTexts({
                    texts = { item },
                    allowUndoRedoAction = "individual",
                })
            end)
            if okLine then
                inserted = inserted + 1
            end
        end
        if inserted > 0 then
            pcall(function()
                app.refreshPage()
            end)
            callback(true, nil)
        else
            callback(false, tostring(err))
        end
    end
end

-- ===== Dialogs =====

local function showError(message)
    local ok = pcall(function()
        app.openDialog(message, { TEXT().ok }, "pdfTranslateNoop", true)
    end)
    if not ok then
        M._lastError = message
    end
end

function pdfTranslateHelp()
    local status
    if M._injected then
        status = M._language == "zh" and "状态：翻译按钮已注入到 PDF 文本选择小窗。"
            or "Status: translation button injected into the PDF text selection popup."
    else
        status = M._language == "zh"
            and ("状态：尚未找到 PDF 文本选择小窗。" .. (M._lastError and ("\n" .. M._lastError) or ""))
            or ("Status: PDF text selection popup not found yet." .. (M._lastError and ("\n" .. M._lastError) or ""))
    end
    local cfgLine = (M._language == "zh" and "配置文件：" or "Config file: ")
        .. tostring(M._configPath or "-")
    local message = TEXT().helpBody .. "\n\n" .. status .. "\n" .. cfgLine
    pcall(function()
        app.openDialog(message, { TEXT().ok }, "pdfTranslateNoop", false)
    end)
end

-- ===== Main click handler =====

local function handleTranslateClick()
    if M._busy then
        return
    end
    local text = nil
    -- 1. Geometry must be captured before the copy button clears the selection.
    local anchor = selectionAnchor()
    -- 2. Trigger the popup's own Copy button: copies the PDF selection to the
    --    clipboard and closes the popup / clears the selection.
    local copyBtn = M._copyButton
    if not copyBtn then
        showError(TEXT().msgNoText)
        return
    end
    local okCopy = pcall(function()
        copyBtn:clicked()
    end)
    if okCopy then
        local okClip, clipText = pcall(function()
            local display = Gdk.Display.get_default()
            local clip = Gtk.Clipboard.get_default(display)
            return clip:wait_for_text()
        end)
        if okClip and type(clipText) == "string" then
            text = trim(clipText)
        end
    end
    if not text or text == "" then
        showError(TEXT().msgNoText)
        return
    end
    if not anchor then
        showError(TEXT().msgNoRect)
        return
    end

    -- 3. Translate and insert asynchronously.
    M._busy = true
    local button = M._translateButton
    if button then
        pcall(function()
            button:set_sensitive(false)
            button:set_label("…")
        end)
    end
    local function finish()
        M._busy = false
        if button then
            pcall(function()
                button:set_label(TEXT().buttonLabel)
                button:set_sensitive(true)
            end)
        end
    end

    local source = cleanSourceText(text)
    translateText(source, function(ok, translated, langpair, err)
        if not ok then
            finish()
            showError(TEXT().msgErrPrefix .. tostring(err))
            return
        end
        insertTranslation(translated, langpair, anchor, function(okIns, errIns)
            finish()
            if not okIns then
                showError(TEXT().msgInsertPrefix .. tostring(errIns))
            end
        end)
    end)
end

-- ===== Widget tree helpers =====

local function findWidgetByName(widget, target, depth, hits)
    if not widget or depth > 40 then
        return
    end
    local okName, name = pcall(function()
        return widget:get_name()
    end)
    if okName and type(name) == "string" and name == target then
        hits[#hits + 1] = widget
    end
    local okChildren, children = pcall(function()
        return widget:get_children()
    end)
    if okChildren and type(children) == "table" then
        for _, child in ipairs(children) do
            findWidgetByName(child, target, depth + 1, hits)
        end
    end
end

local function findCanvasWidget(widget, depth)
    if not widget or depth > 40 then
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

local function looksLikeCopyTooltip(tip)
    if type(tip) ~= "string" then
        return false
    end
    local lower = tip:lower()
    return lower:find("copy", 1, true) ~= nil or tip:find("复制", 1, true) ~= nil
        or tip:find("拷贝", 1, true) ~= nil
end

local function findCopyButton(grid)
    local ok, children = pcall(function()
        return grid:get_children()
    end)
    if not ok or type(children) ~= "table" then
        return nil
    end
    local fallback = nil
    for i, child in ipairs(children) do
        if i == 1 or tostring(child):find("Gtk.Button", 1, true) then
            fallback = child
        end
        local okTip, tip = pcall(function()
            return child:get_tooltip_text()
        end)
        if okTip and looksLikeCopyTooltip(tip) then
            return child
        end
    end
    -- Tooltip order in the grid is not guaranteed; the Copy button is the
    -- last child in Xournal++ 1.3.8, so use it as a fallback.
    if type(children) == "table" and #children > 0 then
        local last = children[#children]
        if tostring(last):find("Gtk.Button", 1, true) then
            return last
        end
    end
    return fallback
end

local function injectButton(grid)
    local btn = Gtk.Button.new_with_label(TEXT().buttonLabel)
    btn:set_tooltip_text(TEXT().buttonTooltip)
    pcall(function()
        btn:set_hexpand(true)
    end)
    grid:attach(btn, 0, 3, 3, 1)
    btn:show_all()
    btn.on_clicked:connect(function()
        pcall(handleTranslateClick)
    end, nil, false)
    M._translateButton = btn
    M._copyButton = findCopyButton(grid)
    M._grid = grid
    M._injected = true
end

local function collectNumbers(...)
    local nums = {}
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        if type(v) == "number" then
            nums[#nums + 1] = v
        end
    end
    return nums
end

-- GtkGestureMultiPress::pressed(gesture, n_press, x, y)
local function onSelectionPressed(...)
    if not currentToolIsPdfSelect() then
        M._pendingPress = nil
        return
    end
    local nums = collectNumbers(...)
    local nPress, x, y
    if #nums >= 3 then
        nPress, x, y = nums[1], nums[2], nums[3]
    elseif #nums == 2 then
        nPress, x, y = 1, nums[1], nums[2]
    end
    if x and y then
        M._pendingPress = { nPress = nPress or 1, x = x, y = y }
    end
end

-- GtkGestureMultiPress::released(gesture, x, y)
local function onSelectionReleased(...)
    local press = M._pendingPress
    if not press or not currentToolIsPdfSelect() then
        M._pendingPress = nil
        return
    end
    local nums = collectNumbers(...)
    local x, y = nums[1], nums[2]
    M._pendingPress = nil
    if not x or not y then
        return
    end
    local dx = x - press.x
    local dy = y - press.y
    if dx * dx + dy * dy >= 9 then
        M._selectionRect = { x1 = press.x, y1 = press.y, x2 = x, y2 = y }
    elseif (press.nPress or 1) >= 2 then
        -- double/triple click selects a word/line at the clicked point
        M._selectionRect = { x1 = press.x, y1 = press.y, x2 = x, y2 = y }
    end
end

local function attachSelectionTracker(canvas)
    local gesture = Gtk.GestureMultiPress.new(canvas)
    gesture:set_propagation_phase(Gtk.PropagationPhase.CAPTURE)
    pcall(function()
        gesture:set_button(1)
    end)
    gesture.on_pressed:connect(onSelectionPressed, nil, false)
    gesture.on_released:connect(onSelectionReleased, nil, false)
    M._selectionGesture = gesture
end

-- ===== Initialization =====

function initUi()
    if M._started then
        return
    end
    M._started = true
    M._language = detectLanguage()
    loadConfig()

    -- Optional menu entry: usage help + injection status.
    if app and type(app.registerUi) == "function" then
        pcall(app.registerUi, {
            menu = TEXT().menuHelp,
            callback = "pdfTranslateHelp",
        })
    end

    local okLgi, lgi = pcall(require, "LuaGObject")
    if not okLgi or type(lgi) ~= "table" then
        M._lastError = "LuaGObject unavailable"
        return
    end
    local okGio, gioMod = pcall(lgi.require, "Gio", "2.0")
    local okGtk, gtkMod = pcall(lgi.require, "Gtk", "3.0")
    local okGdk, gdkMod = pcall(lgi.require, "Gdk", "3.0")
    local okGl, glibMod = pcall(lgi.require, "GLib", "2.0")
    if not (okGio and okGtk and okGdk and okGl and gioMod and gtkMod and gdkMod and glibMod) then
        M._lastError = "LuaGObject modules unavailable"
        return
    end
    -- Upvalues used by the rest of the handlers.
    Gio, Gtk, Gdk, GLib = gioMod, gtkMod, gdkMod, glibMod

    local okApp, gapp = pcall(function()
        return Gio.Application.get_default()
    end)
    if not okApp or not gapp then
        M._lastError = "GtkApplication not available"
        return
    end

    local attempts = 0
    local function poll()
        attempts = attempts + 1
        local okWins, wins = pcall(function()
            return gapp:get_windows()
        end)
        local win = okWins and type(wins) == "table" and wins[1] or nil
        if not win then
            return attempts < 100
        end

        -- 1. Inject the button into the PDF floating toolbox grid (once).
        if not M._injected then
            local hits = {}
            pcall(findWidgetByName, win, "pdfFloatingToolGrid", 0, hits)
            local grid = hits[1]
            if grid then
                local okInj, errInj = pcall(injectButton, grid)
                if not okInj then
                    M._lastError = "inject failed: " .. tostring(errInj)
                end
            end
        end

        -- 2. Track selection drags on the canvas (once).
        if not M._canvas then
            local okCanvas, canvas = pcall(findCanvasWidget, win, 0)
            if okCanvas and canvas then
                M._canvas = canvas
                local okTr, errTr = pcall(attachSelectionTracker, canvas)
                if not okTr then
                    M._lastError = "selection tracker failed: " .. tostring(errTr)
                end
            end
        end

        if M._injected and M._canvas then
            return false
        end
        return attempts < 100
    end

    GLib.timeout_add(GLib.PRIORITY_DEFAULT, 200, function()
        local ok, cont = pcall(poll)
        if not ok then
            M._lastError = "poll failed: " .. tostring(cont)
            return false
        end
        return cont == true
    end)
end
