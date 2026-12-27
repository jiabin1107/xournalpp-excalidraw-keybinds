-- Optional configuration for PdfTranslate.
-- 1. Copy this file to `config.lua` in the same folder (PdfTranslate/config.lua).
-- 2. Uncomment / edit the values you want.
-- The plugin reloads config.lua when Xournal++ restarts.
-- (config.lua is ignored by git, so you can keep personal settings there.)

return {
    -- Translation service. Currently only "mymemory" (free, no API key) exists.
    provider = "mymemory",

    -- Target language for the translation. Default: Simplified Chinese.
    -- For English output set targetLang = "en".
    targetLang = "zh-CN",

    -- Language pair. "auto" = English->targetLang, or targetLang->English
    -- (or targetLang->en) when the selected text already contains Chinese.
    -- Set an explicit pair to override, e.g. "en|ja".
    langpair = "auto",

    -- Font of the inserted translation. "" = automatic: the text tool's font,
    -- or Microsoft YaHei / SimHei / SimSun for Chinese output.
    fontName = "",
    -- Font size. 0 = use the current text tool font size.
    fontSize = 0,
    -- Text color of the translation. nil = use the text tool's color.
    color = nil,

    -- Distance (page units, ~points) between the selected text and the translation.
    gap = 10,
    -- Free space kept on the right edge of the page when wrapping lines.
    rightMargin = 28,
    -- Line spacing factor (1.35 = 135% of the font size).
    lineHeightFactor = 1.35,

    -- Network request timeout (seconds) and the max bytes sent per request.
    -- The free MyMemory API accepts at most 500 bytes per request; longer
    -- selections are split into sentence chunks automatically.
    timeoutSec = 10,
    maxChunkBytes = 450,

    -- curl executable used for the HTTPS request (bundled with Windows 10/11).
    curlPath = "C:\\Windows\\System32\\curl.exe",
}
