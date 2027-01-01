-- On-screen keyboard, ported from OverlayKeyboard.lua and drawn in the menu's style.
local Style = require("ds4menu.style")
local D = require("ds4menu.data")
local Lang = require("ds4menu.lang")

local keys = {VK_SPACE=32, VK_BACK=8, VK_RETURN=13, VK_LEFT=37, VK_RIGHT=39, VK_LSHIFT=160,
    VK_OEM_1=186, VK_OEM_PLUS=187, VK_OEM_COMMA=188, VK_OEM_MINUS=189, VK_OEM_PERIOD=190,
    VK_OEM_2=191, VK_OEM_3=192, VK_OEM_4=219, VK_OEM_5=220, VK_OEM_6=221, VK_OEM_7=222}
for i = 65, 90 do keys["VK_" .. string.char(i)] = i end
for i = 0, 9 do keys["VK_" .. i] = 48 + i end

local KeyOutput = {set = function(_, vk, down) if down then keyboard.press(vk) else keyboard.release(vk) end end}

local Icons = {}
local iconFiles = {rightStick = "r-stick", r3 = "r-stick-press"}
function Icons.draw(name, x, y, size, opacity)
    overlay.image(D.file(iconFiles[name] or name),
        math.floor(x), math.floor(y), math.floor(size), math.floor(size), opacity or 1)
end
local function layoutPrompts(list, width, size, draw, x, y, opacity)
    local icon, cx, line = size * 1.7, 0, 0
    for _, p in ipairs(list) do
        local w = #p[1] * (icon + 2) + Style.width(p[2], size) + 4
        if cx > 0 and cx + w > width then cx, line = 0, line + 1 end
        if draw then
            local px = x + cx
            for _, name in ipairs(p[1]) do
                Icons.draw(name, px, y + line * (icon + 4), icon, opacity)
                px = px + icon + 2
            end
            overlay.color(143, 152, 160, math.floor(255 * (opacity or 1)))
            Style.text(px + 2, y + line * (icon + 4) + 2, p[2], size)
        end
        cx = cx + w + 14
    end
    return math.ceil((line + 1) * (icon + 4))
end
function Icons.promptsHeight(list, width, size) return layoutPrompts(list, width, size, false) end
function Icons.drawPrompts(list, x, y, width, size, opacity) layoutPrompts(list, width, size, true, x, y, opacity) end

local M = {}
local layouts = {
    QWERTY = { "qwertyuiop", "asdfghjkl", "zxcvbnm" },
    QWERTZ = { "qwertzuiop", "asdfghjkl", "yxcvbnm" },
    AZERTY = { "azertyuiop", "qsdfghjklm", "wxcvbn" },
}
local words = {
    "about", "after", "again", "all", "and", "are", "because", "before", "can", "could",
    "did", "do", "down", "for", "from", "game", "get", "good", "great", "have", "hello",
    "help", "here", "how", "just", "later", "like", "look", "more", "need", "nice", "not",
    "okay", "one", "play", "please", "ready", "right", "sorry", "thanks", "that", "the",
    "there", "they", "this", "time", "today", "want", "was", "what", "when", "where",
    "will", "with", "world", "would", "yes", "you", "your",
}
local function key(label, id, shifted)
    return { label = label, id = id, shifted = shifted }
end
local function action(label, name, width, icon)
    return { label = label, action = name, width = width, icon = icon }
end
local digits = {
    key("1", "VK_1"), key("2", "VK_2"), key("3", "VK_3"), key("4", "VK_4"), key("5", "VK_5"),
    key("6", "VK_6"), key("7", "VK_7"), key("8", "VK_8"), key("9", "VK_9"), key("0", "VK_0"),
}
local symbolRows = {
    { key("!", "VK_1", true), key("?", "VK_OEM_2", true), key("\"", "VK_OEM_7", true),
      key("'", "VK_OEM_7"), key("#", "VK_3", true), key("%", "VK_5", true),
      key("(", "VK_9", true), key(")", "VK_0", true), action("()", "pairParens"), key("/", "VK_OEM_2") },
    { key("-", "VK_OEM_MINUS"), key("_", "VK_OEM_MINUS", true), key(",", "VK_OEM_COMMA"),
      key(".", "VK_OEM_PERIOD"), key(":", "VK_OEM_1", true), key(";", "VK_OEM_1"),
      key("*", "VK_8", true), key("+", "VK_OEM_PLUS", true), key("=", "VK_OEM_PLUS"), key("&", "VK_7", true) },
    { key("<", "VK_OEM_COMMA", true), key(">", "VK_OEM_PERIOD", true), key("@", "VK_2", true),
      key("[", "VK_OEM_4"), key("]", "VK_OEM_6"), action("[]", "pairBrackets"),
      key("{", "VK_OEM_4", true), key("}", "VK_OEM_6", true), action("{}", "pairBraces"), key("\\", "VK_OEM_5") },
    { key("|", "VK_OEM_5", true), key("^", "VK_6", true), key("`", "VK_OEM_3"),
      key("~", "VK_OEM_3", true), key("$", "VK_4", true) },
}
local accents = {
    { { "á", "Á", "VK_OEM_7", false, "VK_A" }, { "é", "É", "VK_OEM_7", false, "VK_E" },
      { "í", "Í", "VK_OEM_7", false, "VK_I" }, { "ó", "Ó", "VK_OEM_7", false, "VK_O" },
      { "ú", "Ú", "VK_OEM_7", false, "VK_U" }, { "ç", "Ç", "VK_OEM_7", false, "VK_C" } },
    { { "à", "À", "VK_OEM_3", false, "VK_A" }, { "è", "È", "VK_OEM_3", false, "VK_E" },
      { "ì", "Ì", "VK_OEM_3", false, "VK_I" }, { "ò", "Ò", "VK_OEM_3", false, "VK_O" },
      { "ù", "Ù", "VK_OEM_3", false, "VK_U" } },
    { { "â", "Â", "VK_6", true, "VK_A" }, { "ê", "Ê", "VK_6", true, "VK_E" },
      { "î", "Î", "VK_6", true, "VK_I" }, { "ô", "Ô", "VK_6", true, "VK_O" },
      { "û", "Û", "VK_6", true, "VK_U" } },
    { { "ä", "Ä", "VK_OEM_7", true, "VK_A" }, { "ë", "Ë", "VK_OEM_7", true, "VK_E" },
      { "ï", "Ï", "VK_OEM_7", true, "VK_I" }, { "ö", "Ö", "VK_OEM_7", true, "VK_O" },
      { "ü", "Ü", "VK_OEM_7", true, "VK_U" }, { "ñ", "Ñ", "VK_OEM_3", true, "VK_N" } },
}
local controls = { "dpadUp", "dpadDown", "dpadLeft", "dpadRight", "cross", "circle",
    "square", "triangle", "l1", "r1", "l2", "r2", "options", "touchpad" }
local prompts = {
    { { "dpad" }, "Move" }, { { "cross" }, "Select" }, { { "circle" }, "Close" },
    { { "rightStick" }, "Move window" },
}
local source = {}
local open, waiting, ready, uppercase, page = false, false, false, false, 1
local flash, flashAt, shownAt, closedAt, lastDraw = nil, 0, nil, nil, nil
local highlight = {}
local moveX, moveY = 0, 0
local row, column = 3, 5
local held, word = {}, ""

local function suggestions()
    local result, prefix = {}, word:lower()
    if #prefix < 2 then return result end
    for _, candidate in ipairs(Lang.current == "de" and Lang.words or words) do
        if #candidate > #prefix and candidate:sub(1, #prefix) == prefix then
            result[#result + 1] = candidate
            if #result == 3 then break end
        end
    end
    return result
end

local function rows(settings, preview)
    local result = {}
    local shownPage = preview and 1 or page
    local shownUppercase = not preview and uppercase
    if shownPage == 2 then
        for _, line in ipairs(symbolRows) do result[#result + 1] = line end
    elseif shownPage == 3 then
        for _, line in ipairs(accents) do
            local items = {}
            for _, item in ipairs(line) do
                items[#items + 1] = { label = shownUppercase and item[2] or item[1], action = "accent",
                    dead = item[3], shifted = item[4], base = item[5] }
            end
            result[#result + 1] = items
        end
    else
        result[1] = digits
        for y, line in ipairs(layouts[settings.layout]) do
            local items = {}
            for x = 1, #line do
                local letter = line:sub(x, x)
                items[#items + 1] = key(shownUppercase and letter:upper() or letter,
                    "VK_" .. letter:upper(), shownUppercase)
            end
            if y == 2 and #items < 10 then items[#items + 1] = key("'", "VK_OEM_7") end
            if y == 3 then
                for _, item in ipairs({ key("-", "VK_OEM_MINUS"), key(".", "VK_OEM_PERIOD"),
                    key("/", "VK_OEM_2"), key(",", "VK_OEM_COMMA") }) do
                    if #items < 10 then items[#items + 1] = item end
                end
            end
            result[#result + 1] = items
        end
    end
    result[#result + 1] = {
        action(shownUppercase and "ABC" or "abc", "shift", 1, "r2"),
        action(shownPage == 1 and "@#:" or shownPage == 2 and (settings.accents and "Accents" or "ABC") or "ABC",
            "symbols", 1, "touchpad"),
        action("Space", "space", 6, "triangle"), action("Delete", "back", 2, "square"),
    }
    result[#result + 1] = {
        action("<", "left", 2, "l1"), action(">", "right", 2, "r1"),
        action("Enter", "enter", 3, "options"), action("Done", "done", 3),
    }
    local available = preview and {} or suggestions()
    if #available > 0 then
        local items = {}
        for _, candidate in ipairs(available) do
            items[#items + 1] = { label = candidate, action = "suggestion", width = 10 / #available }
        end
        result[#result + 1] = items
    end
    return result
end

local function positionG(settings)
    for y, line in ipairs(layouts[settings.layout]) do
        local x = line:find("g", 1, true)
        if x then return y + 1, x end
    end
end

local function selectG(settings)
    row, column = positionG(settings)
end

local function tapKey(id, shifted)
    local vk = assert(keys[id], "missing virtual key " .. id)
    if shifted then KeyOutput.set(source, keys.VK_LSHIFT, true) end
    KeyOutput.set(source, vk, true)
    KeyOutput.set(source, vk, false)
    if shifted then KeyOutput.set(source, keys.VK_LSHIFT, false) end
end

local function allReleased(buttons)
    for _, name in ipairs(controls) do
        if buttons[name] then return false end
    end
    return true
end

local function pressed(buttons, name, dt, repeatable)
    if not buttons[name] then held[name] = nil return false end
    if held[name] == nil then held[name] = 0 return true end
    if repeatable then
        local elapsed = held[name] + math.max(dt or 0, 0)
        if elapsed >= 0.4 then held[name] = elapsed - 0.07 return true end
        held[name] = elapsed
    end
    return false
end

local function center(line, index)
    local total, before = 0, 0
    for i, item in ipairs(line) do
        local width = item.width or 1
        if i < index then before = before + width end
        total = total + width
    end
    return ((10 - total) / 2 + before + (line[index].width or 1) / 2) / 10
end

local function move(current, dx, dy)
    if dy ~= 0 then
        local nextRow = (row - 1 + dy) % #current + 1
        local target, best, distance = center(current[row], column), 1, math.huge
        for i in ipairs(current[nextRow]) do
            local d = math.abs(center(current[nextRow], i) - target)
            if d < distance then best, distance = i, d end
        end
        row, column = nextRow, best
    elseif dx ~= 0 then
        column = (column - 1 + dx) % #current[row] + 1
    end
end

local function emit(item, settings)
    local a = item.action
    if not a then
        tapKey(item.id, item.shifted)
        if settings.accents and (item.id == "VK_OEM_7" or item.id == "VK_OEM_3"
            or item.id == "VK_6" and item.shifted) then tapKey("VK_SPACE") end
        if item.label:match("^[a-zA-Z]$") then word = word .. item.label else word = "" end
    elseif a == "shift" then
        uppercase = not uppercase
    elseif a == "symbols" then
        page = page % (settings.accents and 3 or 2) + 1
        row, column = 1, 1
        if page == 1 then selectG(settings) end
    elseif a == "accent" then
        tapKey(item.dead, item.shifted)
        tapKey(item.base, uppercase)
        word = ""
    elseif a == "left" or a == "right" then
        tapKey(a == "left" and "VK_LEFT" or "VK_RIGHT")
        word = ""
    elseif a == "space" then
        tapKey("VK_SPACE")
        word = ""
    elseif a == "back" then
        tapKey("VK_BACK")
        word = word:sub(1, -2)
    elseif a == "enter" or a == "done" then
        tapKey("VK_RETURN")
        word = ""
        if a == "done" then open, waiting = false, true end
    elseif a == "suggestion" then
        for i = #word + 1, #item.label do
            local letter = item.label:sub(i, i)
            tapKey("VK_" .. letter:upper(), uppercase)
        end
        word = ""
        selectG(settings)
    else
        local pairs = {
            pairParens = { "VK_9", "VK_0", true }, pairBrackets = { "VK_OEM_4", "VK_OEM_6", false },
            pairBraces = { "VK_OEM_4", "VK_OEM_6", true },
        }
        local pair = assert(pairs[a], "unknown keyboard action " .. tostring(a))
        tapKey(pair[1], pair[3])
        tapKey(pair[2], pair[3])
        tapKey("VK_LEFT")
        word = ""
    end
end

local positions = {
    ["Center"] = { 0, 0 }, ["Top left"] = { -1, -1 }, ["Top center"] = { 0, -1 },
    ["Top right"] = { 1, -1 }, ["Middle left"] = { -1, 0 }, ["Middle right"] = { 1, 0 },
    ["Bottom left"] = { -1, 1 }, ["Bottom center"] = { 0, 1 }, ["Bottom right"] = { 1, 1 },
}

local function geometry(settings, preview)
    local w, h = overlay.size()
    local width = math.max(1, math.min(w - 20, math.max(280, math.floor(w * settings.size / 100))))
    local current = rows(settings, preview)
    local size = math.max(8, math.min(48, math.floor(width / 24), math.floor(h / 18)))
    local promptSize = math.max(7, math.min(18, math.floor(size * 0.6)))
    local activePrompts = prompts
    local promptHeight = Icons.promptsHeight(activePrompts, width - 20, promptSize, settings.font)
    local header = size + 22
    local cellHeight = math.max(10, math.min(math.floor(width / 16),
        math.floor((h - 30 - header - promptHeight) / #current)))
    local height = header + #current * cellHeight + promptHeight + 20
    local anchor = positions[settings.position or "Center"]
    local baseX = (w - width) * (anchor[1] + 1) / 2 + settings.x
    local baseY = (h - height) * (anchor[2] + 1) / 2 + settings.y
    return {
        w = w, h = h, width = width, height = height, baseX = baseX, baseY = baseY,
        size = size, promptSize = promptSize, promptHeight = promptHeight, prompts = activePrompts,
        header = header, cellHeight = cellHeight, current = current,
    }
end

local function axis(value)
    if type(value) ~= "number" then return 0 end
    local normalized = math.max(-1, math.min(1, value / 32767))
    local magnitude = math.abs(normalized)
    if magnitude <= 0.15 then return 0 end
    return (normalized < 0 and -1 or 1) * (magnitude - 0.15) / 0.85
end

local function stickDirection(state, settings)
        local axes = state.axes or {}
    return axis(axes.rx), axis(axes.ry)
end

local function movePanel(state, dt, settings)
    local dx, dy = stickDirection(state, settings)
    if dx == 0 and dy == 0 then return end
    local g = geometry(settings)
    local seconds = math.min(math.max(dt or 0, 0), 0.1)
    local x = math.max(0, math.min(g.w - g.width, g.baseX + moveX))
    local y = math.max(0, math.min(g.h - g.height, g.baseY + moveY))
    moveX = math.max(0, math.min(g.w - g.width, x + dx * 600 * seconds)) - g.baseX
    moveY = math.max(0, math.min(g.h - g.height, y + dy * 600 * seconds)) - g.baseY
end

function M.show(settings)
    open, ready, waiting, uppercase, page = true, false, false, false, 1
    word = ""
    shownAt, closedAt, flash = nil, nil, nil
    highlight = {}
    moveX, moveY = 0, 0
    held = {}
    selectG(settings)
end

function M.isActive() return open or waiting end
-- still on screen while it slides away
function M.isVisible() return open or (closedAt ~= nil and runtime.now() - closedAt < 160) end
-- how far the right stick has moved it since it opened
function M.offset() return moveX, moveY end

function M.run(state, dt, settings)
    local buttons = state.buttons
    if waiting then
        local dx, dy = stickDirection(state, settings)
        if allReleased(buttons) and dx == 0 and dy == 0 then waiting = false end
        return true
    end
    if not open then return false end
    if not ready then
        local dx, dy = stickDirection(state, settings)
        ready = allReleased(buttons) and dx == 0 and dy == 0
        return true
    end

    if pressed(buttons, "circle", dt) then open, waiting, closedAt = false, true, runtime.now() return true end
    movePanel(state, dt, settings)
    local current = rows(settings)
    local dy = (pressed(buttons, "dpadDown", dt, true) and 1 or 0)
        - (pressed(buttons, "dpadUp", dt, true) and 1 or 0)
    local dx = (pressed(buttons, "dpadRight", dt, true) and 1 or 0)
        - (pressed(buttons, "dpadLeft", dt, true) and 1 or 0)
    if dx ~= 0 or dy ~= 0 then move(current, dx, dy) end
    if pressed(buttons, "touchpad", dt) then emit(action("", "symbols"), settings) end
    local l2 = pressed(buttons, "l2", dt)
    local r2 = pressed(buttons, "r2", dt)
    if l2 or r2 then emit(action("", "shift"), settings) end
    current = rows(settings)
    if pressed(buttons, "cross", dt, true) then
        flash, flashAt = row .. ":" .. column, runtime.now()
        emit(current[row][column], settings)
    end
    if not open then return true end
    if pressed(buttons, "square", dt, true) then emit(action("", "back"), settings) end
    if pressed(buttons, "triangle", dt, true) then emit(action("", "space"), settings) end
    if pressed(buttons, "l1", dt, true) then emit(action("", "left"), settings) end
    if pressed(buttons, "r1", dt, true) then emit(action("", "right"), settings) end
    if pressed(buttons, "options", dt) then emit(action("", "enter"), settings) end
    current = rows(settings)
    row = math.min(row, #current)
    column = math.min(column, #current[row])
    return true
end

function M.cancel()
    open, waiting, ready, closedAt = false, false, false, nil
    held, word = {}, ""
end

local function draw(settings, preview)
    if not preview and not M.isVisible() then return end
    local g = geometry(settings, preview)
    local w, h, width, height = g.w, g.h, g.width, g.height
    local current, size, header, cellHeight = g.current, g.size, g.header, g.cellHeight
    local x = math.max(0, math.min(w - width, math.floor(g.baseX + (preview and 0 or moveX))))
    local y = math.max(0, math.min(h - height, math.floor(g.baseY + (preview and 0 or moveY))))
    local now = runtime.now()
    local frame = math.max(0, math.min(0.1, (now - (lastDraw or now)) / 1000))
    lastDraw = now
    -- rise and fade in, sink and fade out
    local t = 1
    if settings.anim and not preview then
        shownAt = shownAt or now
        t = math.min(1, (now - shownAt) / 180)
        if not open and closedAt then t = math.max(0, 1 - (now - closedAt) / 160) end
    end
    y = y + math.floor((1 - t) * (1 - t) * 90)
    local function alpha(a) return math.floor(a * t) end
    local selectedRow, selectedColumn = row, column
    if preview then selectedRow, selectedColumn = positionG(settings) end
    local ar, ag, ab = settings.accent[1], settings.accent[2], settings.accent[3]
    -- the same see-through window as the settings menu
    Style.round(x, y, width, height, 4, 23, 29, 37, alpha(settings.bg))
    overlay.color(ar, ag, ab, alpha(255))
    Style.fill(x, y, width, 2)
    local title = "Keyboard"
    if not preview and page == 2 then title = "Symbols" end
    if not preview and page == 3 then title = "Accents" end
    overlay.color(244, 245, 248, alpha(255))
    Style.text(x + 14, y + (header - size) / 2 - 2, title, size)
    local cells, target = {}, nil
    for iy, line in ipairs(current) do
        local total = 0
        for _, item in ipairs(line) do total = total + (item.width or 1) end
        local unit = (width - 20) / 10
        local left = x + (width - total * unit) / 2
        for ix, item in ipairs(line) do
            local itemWidth = unit * (item.width or 1)
            local c = {item=item, x=math.floor(left), y=y + header + (iy - 1) * cellHeight, full=itemWidth,
                w=math.max(1, math.floor(itemWidth) - 4), h=math.max(1, cellHeight - 4), id=iy .. ":" .. ix}
            cells[#cells+1] = c
            if iy == selectedRow and ix == selectedColumn then target = c end
            overlay.color(44, 49, 58, alpha(235))
            overlay.fillRect(c.x, c.y, c.w, c.h)
            left = left + itemWidth
        end
    end
    if target then
        -- the highlight glides from key to key (stored relative to the window, so moving it doesn't smear)
        local goal = {x=target.x - x, y=target.y - y, w=target.w, h=target.h}
        for k, v in pairs(goal) do
            local cur = highlight[k] or v
            if settings.anim then cur = cur + (v - cur) * (1 - math.exp(-frame * 24)) else cur = v end
            if math.abs(v - cur) < 0.7 then cur = v end
            highlight[k] = cur
        end
        Style.round(x + highlight.x, y + highlight.y, highlight.w, highlight.h, 3, ar, ag, ab, alpha(255))
    end
    for _, c in ipairs(cells) do
        if flash == c.id and settings.anim then
            local f = 1 - (now - flashAt) / 180
            if f > 0 then
                overlay.color(255, 255, 255, alpha(math.floor(150 * f)))
                overlay.fillRect(c.x, c.y, c.w, c.h)
            end
        end
        local item = c.item
        local textSize = math.min(size, math.floor(cellHeight * 0.55))
        while textSize > 6 and Style.width(item.label, textSize) > math.max(1, c.full - 8) do
            textSize = textSize - 1
        end
        local tw, th = overlay.measureText(item.label, textSize, Style.font)
        overlay.color(255, 255, 255, alpha(255))
        Style.text(c.x + (c.full - tw) / 2, c.y + (cellHeight - th) / 2, item.label, textSize)
        if item.icon then
            Icons.draw(item.icon, c.x + 2, c.y + 2, math.max(8, math.min(18, math.floor(cellHeight * 0.28))), t)
        end
    end
    Icons.drawPrompts(g.prompts, x + 10, y + height - g.promptHeight - 10, width - 20, g.promptSize, t)
end

function M.draw(settings) draw(settings, false) end
function M.drawPreview(settings) draw(settings, true) end

return M
