-- Things drawn or driven outside the menu: wheel, input display, lightbar effects, diagnostics.
local D = require("ds4menu.data")
local Style = require("ds4menu.style")
local Pads = require("ds4menu.pads")
local Lang = require("ds4menu.lang")
local H = {}
local floor, max, min = math.floor, math.max, math.min

---------------------------------------------------------------- radial wheel
-- text centred on a point, wrapped onto two lines at most
local function centred(text, cx, cy, size, width, alpha, r, g, b)
  if text == "" then return end
  text = Lang.tr(text)
  local lines, current = {}, ""
  for word in text:gmatch("%S+") do
    local try = current == "" and word or current .. " " .. word
    if current ~= "" and Style.width(try, size) > width and #lines == 0 then lines[1], current = current, word
    else current = try end
  end
  lines[#lines+1] = current
  local step = size * 1.3
  for i, line in ipairs(lines) do
    line = Style.fit(line, size, width)
    overlay.color(r or 244, g or 245, b or 248, alpha or 255)
    Style.text(cx - Style.width(line, size) / 2, cy - (#lines * step) / 2 + (i - 1) * step, line, size)
  end
end

local function picture(path, cx, cy, size, alpha)
  overlay.image(path, floor(cx - size / 2 + 0.5), floor(cy - size / 2 + 0.5), floor(size + 0.5), floor(size + 0.5), alpha)
end

-- page: the slots shown; labels: title or action name of each slot
function H.wheel(w, page, labels, led, fade)
  local actions = page.slots
  local sw, sh = overlay.size()
  local k = max(0.6, sh / 1080)
  local cx, cy = floor(sw / 2), floor(sh / 2)
  local size = floor(580 * k)
  local unit = size / 600
  local r, g, b = Style.accent(led)
  local alpha = floor(255 * fade)
  picture("ds4menu/assets/wheel.svg", cx, cy, size, fade)
  if w.sel > 0 then
    picture("ds4menu/assets/wheel-" .. w.sel .. ".svg", cx, cy, size, fade)
    -- coloured rim on the chosen slice
    overlay.color(r, g, b, alpha)
    overlay.lineWidth(max(1, floor(9 * unit)))
    local from = (w.sel - 1) * math.pi / 4 - math.pi / 8 + 0.03
    local to, radius, px, py = from + math.pi / 4 - 0.06, 286 * unit, nil, nil
    for n = 0, 14 do
      local a = from + (to - from) * n / 14
      local x, y = cx + math.sin(a) * radius, cy - math.cos(a) * radius
      if px then overlay.line(floor(px), floor(py), floor(x), floor(y)) end
      px, py = x, y
    end
    overlay.lineWidth(1)
  end
  for i = 1, 8 do
    local a = (i - 1) * math.pi / 4
    local x, y = cx + math.sin(a) * 206 * unit, cy - math.cos(a) * 206 * unit
    local action, on = actions[i], w.sel == i
    local font = max(9, floor(19 * unit))
    local shade = action and (on and alpha or floor(alpha * 0.82)) or floor(alpha * 0.3)
    if action and action.t == "pad" then
      picture(D.icon(action.b), x, y - 10 * unit, 46 * unit, fade)
      centred(labels[i] == "Pad: " .. D.label(action.b) and D.label(action.b) or labels[i], x, y + 30 * unit, font, 120 * unit, shade)
    else
      centred(action and labels[i] or "+", x, y, font, 126 * unit, shade)
    end
  end
  local count = #(w.pages or {})
  if count > 1 then -- which page, and how to turn it
    local font = max(9, floor(17 * unit))
    local y = cy + 306 * unit
    local name = page.name ~= "" and page.name or ("Page " .. w.page)
    local text = Style.fit(name, font, 220 * unit)
    local tw = Style.width(text, font)
    local half = max(tw / 2 + 56 * unit, 110 * unit)
    Style.round(cx - half, y - 6 * unit, half * 2, 52 * unit, 10 * unit, 23, 29, 37, floor(240 * fade))
    overlay.color(244, 245, 248, alpha)
    Style.text(cx - tw / 2, y - 2 * unit, text, font)
    picture(D.file("l1"), cx - half + 24 * unit, y + 14 * unit, 30 * unit, fade)
    picture(D.file("r1"), cx + half - 24 * unit, y + 14 * unit, 30 * unit, fade)
    for i = 1, count do
      if i == w.page then overlay.color(r, g, b, alpha) else overlay.color(90, 98, 112, alpha) end
      local d = max(2, floor(8 * unit))
      overlay.fillEllipse(floor(cx + (i - (count + 1) / 2) * 16 * unit - d / 2), floor(y + 30 * unit), d, d)
    end
  end
  local chosen = w.sel > 0 and labels[w.sel]
  if chosen then
    centred(chosen, cx, cy - 14 * unit, max(10, floor(23 * unit)), 180 * unit, alpha)
    centred("Release to run", cx, cy + 48 * unit, max(8, floor(15 * unit)), 190 * unit, alpha, r, g, b)
  else
    centred(w.sel > 0 and "Empty" or "Aim with the stick", cx, cy - 8 * unit, max(10, floor(19 * unit)), 180 * unit, alpha)
    centred("Release to cancel", cx, cy + 44 * unit, max(8, floor(14 * unit)), 190 * unit, floor(alpha * 0.6))
  end
end

---------------------------------------------------------------- input display
H.padTypes = {"auto","ps5","edge","ps4","xbox","elite","switch","steam","generic"}
H.padNames = {auto="Match button prompts", ps5="DualSense", edge="DualSense Edge", ps4="DualShock 4",
  xbox="Xbox", elite="Xbox Elite", switch="Switch Pro", steam="Steam Controller", generic="Generic"}
local byStyle = {ps5="ps5", ps4="ps4", xbox="xbox", xbox360="xbox", switch="switch", steamc="steam"}

function H.padType(cfg)
  if cfg.type == "auto" then return byStyle[D.style] or "generic" end
  return Pads[cfg.type] and cfg.type or "edge"
end

-- the pressed artwork is Steam blue; other accent colours get recoloured copies
local made = {}
local function artwork(kind, file, r, g, b)
  local original = "ds4menu/pads/" .. kind .. "/" .. file .. ".svg"
  if file == "base" or (r == 26 and g == 159 and b == 255) then return original end
  local hex = string.format("%02x%02x%02x", r, g, b)
  local tinted = "ds4menu/pads/tint/" .. hex .. "-" .. kind .. "-" .. file .. ".svg"
  if made[tinted] == nil then
    made[tinted] = false
    local text = runtime.readFile(original)
    if text then
      text = text:gsub("#1a9fff", "#" .. hex)
      -- a very light accent needs dark symbols on top
      if r * 0.3 + g * 0.6 + b * 0.1 > 170 then text = text:gsub("#ffffff", "#101318") end
      made[tinted] = runtime.writeFile(tinted, text) == true
    end
  end
  return made[tinted] and tinted or original
end

local function draw(path, x, y, w, h, fade)
  overlay.image(path, floor(x + 0.5), floor(y + 0.5), max(1, floor(w + 0.5)), max(1, floor(h + 0.5)), fade)
end

-- draws one controller with its top left corner at x, y
function H.pad(kind, x, y, width, s, led, upSign, fade)
  local pad = Pads[kind]
  local u = width / pad.w
  local r, g, b = Style.accent(led)
  local down = s.buttons
  local function place(file, part, dx, dy)
    draw(artwork(kind, file, r, g, b), x + (part.x + (dx or 0)) * u, y + (part.y + (dy or 0)) * u,
      part.w * u, part.h * u, fade)
  end
  draw(artwork(kind, "base"), x, y, width, pad.h * u, fade)
  for _, part in ipairs(pad.buttons) do
    local id = part.id
    if id == "l2" or id == "r2" then -- fills with the pull
      local v = (s.triggers[id] or 0) / 255
      if v == 0 and down[id] then v = 1 end
      if v > 0.02 then
        overlay.pushClip(floor(x + part.x * u), floor(y + part.y * u), max(1, floor(part.w * u * v + 0.5)), floor(part.h * u + 2))
        place(part.file, part)
        overlay.popClip()
      end
    elseif down[id] then place(part.file, part) end
  end
  local tp = s.touchpad
  if pad.touch and tp and tp.active and tp.x then
    local t = pad.touch
    local size = 26 * u
    overlay.color(244, 245, 248, floor(230 * fade))
    overlay.fillEllipse(floor(x + (t.x + t.w * max(0, min(1, tp.x / 1920))) * u - size / 2),
      floor(y + (t.y + t.h * max(0, min(1, (tp.y or 0) / 1080))) * u - size / 2), max(1, floor(size)), max(1, floor(size)))
  end
  for _, stick in ipairs({{"ls", "lx", "ly", "l3"}, {"rs", "rx", "ry", "r3"}}) do
    local cap = pad[stick[1]]
    if cap then
      local dx = (s.axes[stick[2]] or 0) / 32767 * cap.reach
      local dy = -(s.axes[stick[3]] or 0) * upSign / 32767 * cap.reach
      place(stick[1] .. (down[stick[4]] and "-cap-on" or "-cap"), cap, dx, dy)
    end
  end
  for _, label in ipairs(pad.labels) do
    local size = max(7, floor(label.size * u * 1.5 + 0.5))
    if label.id and down[label.id] then overlay.color(255, 255, 255, floor(255 * fade))
    else overlay.color(143, 152, 160, floor(255 * fade)) end
    Style.text(x + label.x * u - Style.width(label.text, size) / 2, y + label.y * u - size, label.text, size)
  end
  return pad.h * u
end

function H.input(cfg, s, led, upSign)
  local sw, sh = overlay.size()
  local k = max(0.6, sh / 1080) * cfg.size / 100
  local kind = H.padType(cfg)
  local pad = Pads[kind]
  local w = 480 * k
  local artH = pad.h / pad.w * w
  local m = cfg.background and 16 * k or 0
  local valueH = cfg.values and 34 * k or 0
  local boxW, boxH = w + 2 * m, artH + 2 * m + valueH
  local x = max(0, min(sw - boxW, cfg.x))
  local y = max(0, min(sh - boxH, sh - boxH - cfg.y))
  local fade = cfg.opacity / 255
  if cfg.background then
    Style.round(x, y, boxW, boxH, 4 * k, 23, 29, 37, floor(cfg.opacity * 0.92))
    overlay.color(Style.accent(led))
    Style.fill(x, y, boxW, max(1, 2 * k))
  end
  H.pad(kind, x + m, y + m, w, s, led, upSign, fade)
  if cfg.values then
    if not cfg.background then
      Style.round(x + m, y + m + artH, w, valueH, 4 * k, 23, 29, 37, floor(cfg.opacity * 0.85))
    end
    local function axis(name) return string.format("%+.2f", (s.axes[name] or 0) / 32767) end
    local cells = {
      {"L2", floor((s.triggers.l2 or 0) / 2.55 + 0.5) .. "%"},
      {"LS", axis("lx") .. " " .. axis("ly")},
      {"RS", axis("rx") .. " " .. axis("ry")},
      {"R2", floor((s.triggers.r2 or 0) / 2.55 + 0.5) .. "%"},
    }
    local size = max(8, floor(14 * k + 0.5))
    local cx = x + m
    for i, cell in ipairs(cells) do
      local cw = w * ((i == 2 or i == 3) and 0.33 or 0.17)
      overlay.color(143, 152, 160, floor(255 * fade))
      Style.text(cx + 6 * k, y + m + artH + 8 * k, cell[1], size)
      overlay.color(244, 245, 248, floor(255 * fade))
      Style.text(cx + 6 * k + Style.width(cell[1] .. "  ", size), y + m + artH + 8 * k, cell[2], size)
      cx = cx + cw
    end
  end
end

---------------------------------------------------------------- battery
-- nil when the controller reports no level
function H.battery_reading(s)
  local b = s and s.battery
  if b and b.level ~= nil and b.percentage ~= nil then return b end
end

function H.battery(cfg, b, led, anim, bg)
  if cfg.when == "low" and not b.low then return end
  if cfg.when == "charging" and not (b.low or b.charging) then return end
  local sw, sh = overlay.size()
  local k = max(0.6, sh / 1080) * cfg.size / 100
  local pct = max(0, min(100, b.percentage))
  local label = cfg.percent and (floor(pct + 0.5) .. "%") or ""
  local font = max(8, floor(18 * k + 0.5))
  local w = (cfg.percent and 126 or 66) * k
  local h = 38 * k
  local right = cfg.corner == "topright" or cfg.corner == "bottomright"
  local bottom = cfg.corner == "bottomleft" or cfg.corner == "bottomright"
  local x = max(0, min(sw - w, right and sw - w - cfg.x or cfg.x))
  local y = max(0, min(sh - h, bottom and sh - h - cfg.y or cfg.y))
  local now = runtime.now() / 1000
  Style.round(x, y, w, h, 4 * k, 23, 29, 37, bg)
  local r, g, bl = 244, 245, 248
  if b.charging or b.full then r, g, bl = 90, 210, 110
  elseif b.low then r, g, bl = 235, 80, 70
  elseif pct <= 30 then r, g, bl = 255, 170, 50 end
  local bx, by, bw, bh = x + 10 * k, y + 10 * k, 40 * k, 18 * k
  local alpha = 255
  if anim and b.low and not b.charging then alpha = floor(150 + 105 * (0.5 + 0.5 * math.cos(now * 4))) end
  -- outline and contact
  overlay.color(r, g, bl, alpha)
  Style.fill(bx, by, bw, 2 * k)
  Style.fill(bx, by + bh - 2 * k, bw, 2 * k)
  Style.fill(bx, by, 2 * k, bh)
  Style.fill(bx + bw - 2 * k, by, 2 * k, bh)
  Style.fill(bx + bw, by + 5 * k, 4 * k, bh - 10 * k)
  local level = pct / 100
  if anim and b.charging and not b.full then level = level + (1 - level) * ((now * 0.8) % 1) end
  Style.fill(bx + 4 * k, by + 4 * k, (bw - 8 * k) * level, bh - 8 * k)
  if b.charging then -- lightning bolt
    local cx, cy = bx + bw / 2, by + bh / 2
    overlay.color(255, 255, 255)
    overlay.lineWidth(max(1, floor(3 * k)))
    overlay.line(floor(cx + 3 * k), floor(cy - 11 * k), floor(cx - 4 * k), floor(cy + 2 * k))
    overlay.line(floor(cx - 4 * k), floor(cy + 2 * k), floor(cx + 3 * k), floor(cy - 1 * k))
    overlay.line(floor(cx + 3 * k), floor(cy - 1 * k), floor(cx - 4 * k), floor(cy + 11 * k))
    overlay.lineWidth(1)
  end
  if label ~= "" then
    overlay.color(244, 245, 248)
    Style.text(x + 62 * k, y + (h - font) / 2 - 3 * k, label, font)
  end
end

---------------------------------------------------------------- lightbar effects and buzz
local ledT, sent, animated, buzz = 0, nil, false, 0

local function hue(t)
  local function c(n)
    local k = (n + t * 6) % 6
    return floor(255 * (1 - max(0, min(1, k, 4 - k))))
  end
  return c(5), c(3), c(1)
end

function H.color(profile, s, clock)
  local led, fx = profile.led, profile.effects
  if fx.light == "breathing" then
    local v = 0.2 + 0.8 * (0.5 + 0.5 * math.cos(clock * fx.speed * 2))
    return floor(led.r * v), floor(led.g * v), floor(led.b * v)
  elseif fx.light == "rainbow" then
    return hue((clock * fx.speed / 8) % 1)
  elseif fx.light == "trigger" then
    -- the colour heats up towards white-red as R2 is pulled
    local v = (s.triggers.r2 or 0) / 255
    return floor(led.r + (255 - led.r) * v), floor(led.g * (1 - v)), floor(led.b * (1 - v))
  end
  return led.r, led.g, led.b
end

local clock = 0
function H.effects(pad, profile, s, dt)
  if not pad then return end
  clock = clock + dt
  ledT = ledT + dt
  if buzz > 0 then
    buzz = buzz - dt
    if buzz <= 0 then pcall(pad.setVibration, 0, 0) end
  end
  local on = profile.effects.light ~= "solid"
  if not on and not animated then return end
  if ledT < 0.05 then return end -- 20 updates a second is plenty
  ledT = 0
  local r, g, b = H.color(profile, s, clock)
  local key = r .. "," .. g .. "," .. b
  if key ~= sent then pcall(pad.setLed, r, g, b); sent = key end
  animated = on
end

function H.buzz(pad)
  if not pad then return end
  pcall(pad.setVibration, 170, 170)
  buzz = 0.14
end

function H.reset() sent, animated, buzz = nil, true, 0 end

---------------------------------------------------------------- diagnostics
H.stats = {inputs=0, updateMs=0, drawMs=0, frames=0, maxDraw=0}
local count = {inputs=0, frames=0, update=0, draw=0, max=0, since=0}

function H.countUpdate(ms) count.inputs, count.update = count.inputs + 1, count.update + ms end
function H.countDraw(ms) count.frames, count.draw, count.max = count.frames + 1, count.draw + ms, max(count.max, ms) end

function H.tick(dt)
  count.since = count.since + dt
  if count.since < 1 then return end
  local st = H.stats
  st.inputs = floor(count.inputs / count.since + 0.5)
  st.frames = floor(count.frames / count.since + 0.5)
  st.updateMs = count.inputs > 0 and count.update / count.inputs or 0
  st.drawMs = count.frames > 0 and count.draw / count.frames or 0
  st.maxDraw = count.max
  count = {inputs=0, frames=0, update=0, draw=0, max=0, since=0}
end

function H.memory()
  local ok, kb = pcall(collectgarbage, "count")
  if ok and type(kb) == "number" then return kb / 1024 end
end

return H
