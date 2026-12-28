-- Crosshair drawing (from the old overlay) and a controller-driven editor.
local D = require("ds4menu.data")
local Style = require("ds4menu.style")

local M = {}
local GRID, HALF, MAX_SHAPES = 21, 10, 32
local REACH = 8
local TYPES = { "Line", "Rectangle", "Ellipse", "Dot" }
M.shapes = {"Cross", "Cross + Dot", "T-shape", "Dot", "Circle", "Circle + Dot", "Square", "Chevron",
    "Three-arm up", "Three-arm down", "Horizontal line", "Vertical line", "Custom"}

local function pixelIndex(x, y) return (y + HALF) * GRID + x + HALF + 1 end

local function serialize(design)
    local pixels, shapes = {}, {}
    for i = 1, GRID * GRID do pixels[i] = design.pixels[i] and "1" or "0" end
    for _, shape in ipairs(design.shapes) do shapes[#shapes + 1] = table.concat(shape, ",") end
    return "1|" .. table.concat(pixels) .. "|" .. table.concat(shapes, ";")
end

local function deserialize(value)
    local pixels, shapes = value:match("^1|([01]+)|(.*)$")
    if not pixels or #pixels ~= GRID * GRID then return nil end
    local result = { shapes = {}, pixels = {} }
    for i = 1, #pixels do if pixels:sub(i, i) == "1" then result.pixels[i] = true end end
    if shapes ~= "" then
        if shapes:sub(-1) == ";" or shapes:find(";;", 1, true) then return nil end
        for item in (shapes .. ";"):gmatch("(.-);") do
            local kind, x1, y1, x2, y2 = item:match("^(%d+),(-?%d+),(-?%d+),(-?%d+),(-?%d+)$")
            kind, x1, y1, x2, y2 = tonumber(kind), tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2)
            if not kind or kind < 1 or kind > #TYPES or not x1 or not y1 or not x2 or not y2
                or math.abs(x1) > HALF or math.abs(y1) > HALF
                or math.abs(x2) > HALF or math.abs(y2) > HALF
                or #result.shapes >= MAX_SHAPES then return nil end
            result.shapes[#result.shapes + 1] = { kind, x1, y1, x2, y2 }
        end
    end
    return result
end

local cacheKey, cache
local function parsed(value)
    if value ~= cacheKey then
        cacheKey, cache = value, deserialize(value or "") or {shapes = {}, pixels = {}}
    end
    return cache
end

local function renderShape(shape, cx, cy, scale, thickness, border)
    local kind, x1, y1, x2, y2 = shape[1], shape[2], shape[3], shape[4], shape[5]
    x1, y1, x2, y2 = cx + x1 * scale, cy + y1 * scale, cx + x2 * scale, cy + y2 * scale
    if kind == 1 then
        overlay.line(x1, y1, x2, y2)
    elseif kind == 2 or kind == 3 then
        local x, y = math.min(x1, x2), math.min(y1, y2)
        local w, h = math.max(scale, math.abs(x2 - x1)), math.max(scale, math.abs(y2 - y1))
        if kind == 2 then overlay.rect(x, y, w, h) else overlay.ellipse(x, y, w, h) end
    else
        local size = math.max(2, thickness * 2) + (border and 2 or 0)
        overlay.fillEllipse(x1 - size / 2, y1 - size / 2, size, size)
    end
end

local function renderDesign(source, cx, cy, scale, thickness, r, g, b, alpha, outline)
    local function pass(border)
        if border then overlay.color(0, 0, 0, alpha) else overlay.color(r, g, b, alpha) end
        overlay.lineWidth(math.max(0.1, thickness + (border and 2 or 0)))
        for _, shape in ipairs(source.shapes) do renderShape(shape, cx, cy, scale, thickness, border) end
        local extra = border and 1 or 0
        for index in pairs(source.pixels) do
            local x = (index - 1) % GRID - HALF
            local y = math.floor((index - 1) / GRID) - HALF
            overlay.fillRect(cx + x * scale - scale / 2 - extra,
                cy + y * scale - scale / 2 - extra, scale + extra * 2, scale + extra * 2)
        end
    end
    if outline then pass(true) end
    pass(false)
    overlay.lineWidth(1)
end

local cfg
local function color()
    overlay.color(cfg.r, cfg.g, cfg.b, cfg.a)
end

local function black()
    overlay.color(0, 0, 0, cfg.a)
end

local function drawRects(rects)
    if cfg.outline then
        black()
        for _, r in ipairs(rects) do
            overlay.fillRect(r[1] - 1, r[2] - 1, r[3] + 2, r[4] + 2)
        end
    end
    color()
    for _, r in ipairs(rects) do overlay.fillRect(r[1], r[2], r[3], r[4]) end
end

local function stroke(draw)
    if cfg.outline then
        black()
        overlay.lineWidth(cfg.thickness + 2)
        draw()
    end
    color()
    overlay.lineWidth(cfg.thickness)
    draw()
    overlay.lineWidth(1)
end

local function dot(cx, cy)
    local d = math.max(2, cfg.thickness * 2)
    local x, y = cx - math.floor(d / 2), cy - math.floor(d / 2)
    if cfg.outline then
        black()
        overlay.fillEllipse(x - 1, y - 1, d + 2, d + 2)
    end
    color()
    overlay.fillEllipse(x, y, d, d)
end

local function drawCrosshair(cx, cy)
    local s, g, t = cfg.size, cfg.gap, cfg.thickness
    local half = math.floor(t / 2)
    local shape = cfg.shape

    if shape == "Cross" or shape == "Cross + Dot" or shape == "T-shape" then
        local rects = {
            { cx - g - s, cy - half, s, t },
            { cx + g,     cy - half, s, t },
            { cx - half,  cy + g,    t, s },
        }
        if shape ~= "T-shape" then
            rects[#rects + 1] = { cx - half, cy - g - s, t, s }
        end
        drawRects(rects)
    elseif shape == "Circle" or shape == "Circle + Dot" then
        local r = s + g
        stroke(function() overlay.ellipse(cx - r, cy - r, r * 2, r * 2) end)
    elseif shape == "Square" then
        local r = s + g
        stroke(function() overlay.rect(cx - r, cy - r, r * 2, r * 2) end)
    elseif shape == "Chevron" then
        stroke(function()
            overlay.line(cx - s, cy + s, cx, cy)
            overlay.line(cx, cy, cx + s, cy + s)
        end)
    elseif shape == "Three-arm up" or shape == "Three-arm down" then
        local direction = shape == "Three-arm up" and 1 or -1
        local diagonal = math.sqrt(3) / 2
        local function arm(dx, dy)
            overlay.line(cx + dx * g, cy + dy * g, cx + dx * (g + s), cy + dy * (g + s))
        end
        stroke(function()
            arm(0, -direction)
            arm(-diagonal, direction / 2)
            arm(diagonal, direction / 2)
        end)
    elseif shape == "Horizontal line" or shape == "Vertical line" then
        if shape == "Horizontal line" then
            drawRects({ { cx - g - s, cy - half, s, t }, { cx + g, cy - half, s, t } })
        else
            drawRects({ { cx - half, cy - g - s, t, s }, { cx - half, cy + g, t, s } })
        end
    elseif shape == "Custom" then
        -- 8 grid cells reach as far from the centre as the built-in styles do
        renderDesign(parsed(cfg.design), cx, cy, (s + g) / REACH, t, cfg.r, cfg.g, cfg.b, cfg.a, cfg.outline)
    end

    if shape == "Dot" or shape == "Cross + Dot" or shape == "Circle + Dot"
        or shape == "Three-arm up" or shape == "Three-arm down" then
        dot(cx, cy)
    end
end

function M.draw(settings, cx, cy)
    cfg = settings
    drawCrosshair(cx, cy)
end

----------------------------------------------------------------- editor
local tools = {"Pencil", "Eraser", "Line", "Rectangle", "Ellipse", "Dot", "Move"}
local mirrors = {"Off", "Left / right", "Up / down", "Both"}
local Editor = {}
Editor.__index = Editor

-- the built-in style as editable shapes, using its current size and gap
local function templates(name, size, gap)
    local s, p = {}, {}
    local function line(a, b, c, d) s[#s+1] = {1, a, b, c, d} end
    local unit = REACH / math.max(1, size + gap)
    local function cells(v) return math.floor(v * unit + 0.5) end
    local inner, len = cells(gap), cells(size)
    local far = REACH
    if name == "Cross" or name == "Cross + Dot" or name == "T-shape" then
        line(-far, 0, -inner, 0) line(inner, 0, far, 0) line(0, inner, 0, far)
        if name ~= "T-shape" then line(0, -far, 0, -inner) end
    elseif name == "Circle" or name == "Circle + Dot" then s[#s+1] = {3, -far, -far, far, far}
    elseif name == "Square" then s[#s+1] = {2, -far, -far, far, far}
    elseif name == "Chevron" then line(-len, len, 0, 0) line(0, 0, len, len)
    elseif name == "Three-arm up" or name == "Three-arm down" then
        local d = name == "Three-arm up" and 1 or -1
        local function arm(dx, dy)
            line(cells(dx * gap), cells(dy * gap), cells(dx * (gap + size)), cells(dy * (gap + size)))
        end
        arm(0, -d) arm(-math.sqrt(3) / 2, d / 2) arm(math.sqrt(3) / 2, d / 2)
    elseif name == "Horizontal line" then line(-far, 0, -inner, 0) line(inner, 0, far, 0)
    elseif name == "Vertical line" then line(0, -far, 0, -inner) line(0, inner, 0, far) end
    if name == "Dot" or name == "Cross + Dot" or name == "Circle + Dot" or name:find("Three") then
        s[#s+1] = {4, 0, 0, 0, 0} -- a dot shape, so it has the built-in dot's size
    end
    return {shapes = s, pixels = p}
end

-- fromStyle: start from a built-in style instead of the saved custom design
function M.editor(settings, fromStyle)
    local design = (fromStyle and settings.shape ~= "Custom") and templates(settings.shape, settings.size, settings.gap)
        or deserialize(settings.design or "") or {shapes = {}, pixels = {}}
    return setmetatable({settings = settings, design = design, saved = serialize(design), tool = 1, mirror = 1,
        x = 0, y = 0, undo = {}, redo = {}, anchor = nil, carry = nil, asking = nil, note = nil}, Editor)
end

function Editor:snapshot()
    self.undo[#self.undo+1] = serialize(self.design)
    if #self.undo > 60 then table.remove(self.undo, 1) end
    self.redo = {}
end

function Editor:step(from, to)
    local value = table.remove(from)
    if not value then return end
    to[#to+1] = serialize(self.design)
    self.design, self.anchor, self.carry = deserialize(value), nil, nil
end

-- every mirrored copy of a point pair
function Editor:copies(x1, y1, x2, y2)
    local out, seen = {}, {}
    local function add(sx, sy)
        local a, b, c, d = x1 * sx, y1 * sy, x2 * sx, y2 * sy
        local key = a .. "," .. b .. "," .. c .. "," .. d
        if not seen[key] then seen[key] = true out[#out+1] = {a, b, c, d} end
    end
    add(1, 1)
    if self.mirror == 2 or self.mirror == 4 then add(-1, 1) end
    if self.mirror == 3 or self.mirror == 4 then add(1, -1) end
    if self.mirror == 4 then add(-1, -1) end
    return out
end

function Editor:paint(value)
    for _, c in ipairs(self:copies(self.x, self.y, self.x, self.y)) do
        self.design.pixels[pixelIndex(c[1], c[2])] = value
    end
end

function Editor:place(kind, x1, y1)
    local list = self:copies(x1, y1, self.x, self.y)
    if #self.design.shapes + #list > MAX_SHAPES then self.note = "A design holds at most 32 shapes." return end
    self:snapshot()
    for _, c in ipairs(list) do self.design.shapes[#self.design.shapes+1] = {kind, c[1], c[2], c[3], c[4]} end
end

function Editor:nearest()
    local best, distance = nil, 3
    for i, s in ipairs(self.design.shapes) do
        for _, p in ipairs({{s[2], s[3]}, {s[4], s[5]}, {(s[2]+s[4])/2, (s[3]+s[5])/2},
                {s[2], (s[3]+s[5])/2}, {s[4], (s[3]+s[5])/2}, {(s[2]+s[4])/2, s[3]}, {(s[2]+s[4])/2, s[5]}}) do
            local d = math.max(math.abs(p[1] - self.x), math.abs(p[2] - self.y))
            if d < distance then best, distance = i, d end
        end
    end
    return best
end

-- moves the picked-up shape, or the whole design; stops at the edge
function Editor:shift(dx, dy)
    local d = self.design
    local function fits(x, y) return math.abs(x) <= HALF and math.abs(y) <= HALF end
    local list = self.carry == "all" and d.shapes or {d.shapes[self.carry]}
    for _, s in ipairs(list) do
        if not (fits(s[2]+dx, s[3]+dy) and fits(s[4]+dx, s[5]+dy)) then return false end
    end
    local pixels = {}
    if self.carry == "all" then
        for index in pairs(d.pixels) do
            local x, y = (index - 1) % GRID - HALF + dx, math.floor((index - 1) / GRID) - HALF + dy
            if not fits(x, y) then return false end
            pixels[pixelIndex(x, y)] = true
        end
        d.pixels = pixels
    end
    for _, s in ipairs(list) do s[2], s[3], s[4], s[5] = s[2]+dx, s[3]+dy, s[4]+dx, s[5]+dy end
    return true
end

function Editor:save()
    self.settings.design, self.settings.shape = serialize(self.design), "Custom"
end

-- returns "close" when the editor is finished
function Editor:update(hit, held)
    if self.asking then
        if hit.up then self.asking = (self.asking - 2) % 3 + 1 end
        if hit.down then self.asking = self.asking % 3 + 1 end
        if hit.circle then self.asking = nil
        elseif hit.cross then
            if self.asking == 1 then self:save() return "close" end
            if self.asking == 2 then return "close" end
            self.asking = nil
        end
        return
    end
    local dx = (hit.right and 1 or 0) - (hit.left and 1 or 0)
    local dy = (hit.down and 1 or 0) - (hit.up and 1 or 0)
    local nx, ny = math.max(-HALF, math.min(HALF, self.x + dx)), math.max(-HALF, math.min(HALF, self.y + dy))
    local moved = nx ~= self.x or ny ~= self.y
    if self.carry and moved then
        if self:shift(nx - self.x, ny - self.y) then self.x, self.y = nx, ny end
    else
        self.x, self.y = nx, ny
    end
    local tool = tools[self.tool]
    if hit.l1 or hit.r1 then
        self.tool = (self.tool - 1 + (hit.r1 and 1 or -1)) % #tools + 1
        self.anchor, self.carry, self.note = nil, nil, nil
        return
    end
    if hit.triangle then self:step(self.undo, self.redo) return end
    if hit.l2 then self:step(self.redo, self.undo) return end
    if hit.r2 then self.mirror = self.mirror % #mirrors + 1 end
    if hit.l3 then self:snapshot() self.design = {shapes = {}, pixels = {}} self.anchor, self.carry = nil, nil
        self.note = "Cleared. Triangle brings it back." end
    if hit.options then self:save() return "close" end
    if hit.circle or hit.ps then
        if hit.circle and (self.anchor or self.carry) then self.anchor, self.carry = nil, nil return end
        if serialize(self.design) == self.saved then return "close" end
        self.asking = 1
        return
    end
    -- holding Cross or Square keeps painting while the cursor moves
    if tool == "Pencil" or tool == "Eraser" then
        local value = tool == "Pencil" and not held.square and true or nil
        if hit.cross or hit.square then self:snapshot() self:paint(value)
        elseif moved and (held.cross or held.square) then self:paint(value) end
        return
    end
    if hit.square then
        local i = self.carry ~= "all" and self.carry or self:nearest()
        self:snapshot()
        if i then table.remove(self.design.shapes, i) self.carry = nil else self:paint(nil) end
        return
    end
    if not hit.cross then return end
    self.note = nil
    if tool == "Dot" then self:place(4, self.x, self.y)
    elseif tool == "Move" then
        if self.carry then self.carry = nil
        else self:snapshot() self.carry = self:nearest() or "all" end
    elseif self.anchor then
        self:place(self.tool - 2, self.anchor[1], self.anchor[2])
        self.anchor = nil
    else
        self.anchor = {self.x, self.y}
    end
end

-- ui: drawing helpers of the menu (logical 1180 x 720 window)
function Editor:draw(ui, accent)
    local gx, gy, step = 36, 92, 27
    ui.text(36, 26, "Crosshair editor", 28, nil, true)
    ui.round(gx - 8, gy - 8, step * GRID + 16, step * GRID + 16, 14, {17, 21, 27})
    local function cell(x, y, color, alpha, inset)
        overlay.color(color[1], color[2], color[3], alpha or 255)
        local i = inset or 1
        overlay.fillRect(ui.X(gx + (x + HALF) * step + i), ui.Y(gy + (y + HALF) * step + i),
            ui.S(step - 2 * i), ui.S(step - 2 * i))
    end
    for i = -HALF, HALF do cell(i, 0, {34, 39, 47}) cell(0, i, {34, 39, 47}) end
    overlay.color(44, 49, 58)
    for i = 0, GRID do
        overlay.line(ui.X(gx + i * step), ui.Y(gy), ui.X(gx + i * step), ui.Y(gy + GRID * step))
        overlay.line(ui.X(gx), ui.Y(gy + i * step), ui.X(gx + GRID * step), ui.Y(gy + i * step))
    end
    local cx, cy = ui.X(gx + (HALF + 0.5) * step), ui.Y(gy + (HALF + 0.5) * step)
    local scale = math.max(1, ui.S(step))
    local s = self.settings
    renderDesign(self.design, cx, cy, scale, ui.S(step) * 0.35, s.r, s.g, s.b, 255, false)
    if self.anchor then
        local preview = {shapes = {}, pixels = {}}
        for _, c in ipairs(self:copies(self.anchor[1], self.anchor[2], self.x, self.y)) do
            preview.shapes[#preview.shapes+1] = {self.tool - 2, c[1], c[2], c[3], c[4]}
        end
        renderDesign(preview, cx, cy, scale, ui.S(step) * 0.25, accent[1], accent[2], accent[3], 200, false)
    end
    for _, c in ipairs(self:copies(self.x, self.y, self.x, self.y)) do cell(c[1], c[2], accent, 70) end
    overlay.color(255, 255, 255)
    overlay.lineWidth(2)
    overlay.rect(ui.X(gx + (self.x + HALF) * step), ui.Y(gy + (self.y + HALF) * step), ui.S(step), ui.S(step))
    overlay.lineWidth(1)

    for i, name in ipairs(tools) do
        local y = 92 + (i - 1) * 44
        ui.round(628, y, 250, 38, 10, i == self.tool and accent or {34, 39, 47})
        ui.text(646, y + 8, name, 17)
    end
    ui.text(900, 92, "Actual size", 15, {143, 152, 160})
    ui.round(900, 116, 244, 150, 14, {17, 21, 27})
    -- same renderer and settings as in game, on screen pixels
    local shape = s.shape
    local design = s.design
    s.shape, s.design = "Custom", serialize(self.design)
    M.draw(s, ui.X(1022), ui.Y(191))
    s.shape, s.design = shape, design
    ui.text(900, 288, "Mirror: " .. mirrors[self.mirror], 16)
    ui.text(900, 316, "Cursor: " .. self.x .. ", " .. self.y, 16)
    ui.text(900, 344, "Shapes: " .. #self.design.shapes .. " / " .. MAX_SHAPES, 16)
    local hints = {Pencil = "Hold Cross and move to draw.", Eraser = "Hold Cross and move to erase.",
        Line = "Cross at the start, Cross at the end.", Rectangle = "Cross on two opposite corners.",
        Ellipse = "Cross on two opposite corners.", Dot = "Cross places a dot.",
        Move = "Cross picks up a shape, or everything."}
    ui.text(628, 414, self.note or hints[tools[self.tool]], 15, {143, 152, 160})
    local keysHelp = {{{"dpad"}, "Move"}, {{"cross"}, "Draw / place"}, {{"square"}, "Erase / delete"},
        {{"triangle"}, "Undo"}, {{"l2"}, "Redo"}, {{"l1", "r1"}, "Tool"}, {{"r2"}, "Mirror"},
        {{"l-stick-press"}, "Clear all"}, {{"options"}, "Save"}, {{"circle"}, "Back"}}
    for i, p in ipairs(keysHelp) do
        local x, y = 628 + ((i - 1) % 3) * 180, 456 + math.floor((i - 1) / 3) * 44
        for j, name in ipairs(p[1]) do ui.icon(D.file(name), x + (j - 1) * 30, y, 28) end
        ui.text(x + #p[1] * 30 + 6, y + 3, p[2], 15)
    end
    if self.asking then
        ui.round(0, 0, 1180, 720, 26, {0, 0, 0}, 170)
        ui.round(340, 220, 500, 270, 22, {37, 42, 51})
        ui.text(364, 244, "Save this crosshair?", 24, nil, true)
        for i, label in ipairs({"Save", "Discard", "Keep editing"}) do
            local y = 298 + (i - 1) * 57
            if i == self.asking then ui.round(356, y, 468, 52, 14, accent) ui.round(358, y + 2, 464, 48, 12, {61, 68, 80})
            else ui.round(356, y, 468, 52, 14, {34, 39, 47}) end
            ui.text(376, y + 13, label, 18)
        end
    end
end

return M
