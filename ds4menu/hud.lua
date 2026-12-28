-- Things drawn or driven outside the menu: wheel, input display, lightbar effects, diagnostics.
local D = require("ds4menu.data")
local Style = require("ds4menu.style")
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

-- actions: the eight slots; labels: their names
function H.wheel(w, actions, labels, led, fade)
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
      centred(D.label(action.b), x, y + 30 * unit, font, 120 * unit, shade)
    else
      centred(action and labels[i] or "+", x, y, font, 126 * unit, shade)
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
-- laid out on a 520 x 360 drawing; every position is the centre of its control
function H.input(cfg, s, led, upSign)
  local sw, sh = overlay.size()
  local k = max(0.6, sh / 1080) * cfg.size / 100 * 0.85
  local w, h = 520 * k, 360 * k
  local ox = max(0, min(sw - w, cfg.x))
  local oy = max(0, min(sh - h, sh - h - cfg.y))
  local fade = cfg.opacity / 255
  local ar, ag, ab = Style.accent(led)
  local b = s.buttons
  local function X(v) return ox + v * k end
  local function Y(v) return oy + v * k end
  local function color(on, idle)
    if on then return ar, ag, ab, floor(255 * fade) end
    local c = idle or {48, 54, 72}
    return c[1], c[2], c[3], floor(255 * fade)
  end
  local function pill(cx, cy, pw, ph, radius, on, idle)
    local r, g, bb, a = color(on, idle)
    Style.round(X(cx - pw/2), Y(cy - ph/2), pw * k, ph * k, radius * k, r, g, bb, a)
  end
  local function disc(cx, cy, d, on, idle)
    overlay.color(color(on, idle))
    local px = max(1, floor(d * k + 0.5))
    overlay.fillEllipse(floor(X(cx) - px/2 + 0.5), floor(Y(cy) - px/2 + 0.5), px, px)
  end
  local function label(text, cx, cy, size, width)
    centred(text, X(cx), Y(cy), max(7, floor(size * k + 0.5)), (width or 80) * k, floor(255 * fade))
  end
  local function icon(name, cx, cy, size) picture(D.icon(name), X(cx), Y(cy), size * k, fade) end

  overlay.image("ds4menu/assets/pad.svg", floor(ox), floor(oy), floor(w), floor(h), fade)

  for _, side in ipairs({{"l2", "l1", 108}, {"r2", "r1", 412}}) do
    local trigger, bumper, cx = side[1], side[2], side[3]
    pill(cx, 20, 96, 28, 9, false, {30, 34, 47})
    local v = (s.triggers[trigger] or 0) / 255
    if v > 0.02 then -- fills from the left with the pull
      overlay.pushClip(floor(X(cx - 48)), floor(Y(6)), max(1, floor(96 * k * v)), floor(28 * k + 1))
      pill(cx, 20, 96, 28, 9, true)
      overlay.popClip()
    end
    label(D.label(trigger), cx, 20, 15)
    pill(cx, 52, 108, 20, 8, b[bumper])
    label(D.label(bumper), cx, 52, 13)
  end

  -- d-pad
  for _, d in ipairs({{"dpadUp", 105, 113, 28, 34}, {"dpadDown", 105, 161, 28, 34},
      {"dpadLeft", 81, 137, 34, 28}, {"dpadRight", 129, 137, 34, 28}}) do
    pill(d[2], d[3], d[4], d[5], 7, b[d[1]])
  end
  pill(105, 137, 28, 28, 0, false)

  for _, f in ipairs({{"triangle", 415, 101}, {"circle", 451, 137}, {"cross", 415, 173}, {"square", 379, 137}}) do
    if b[f[1]] then disc(f[2], f[3], 46, true) end
    icon(f[1], f[2], f[3], 36)
  end

  -- touchpad with the finger position
  pill(260, 112, 164, 84, 14, b.touchpad, {33, 38, 52})
  local tp = s.touchpad
  if tp and tp.active and tp.x then
    disc(186 + 148 * max(0, min(1, tp.x / 1920)), 78 + 68 * max(0, min(1, (tp.y or 0) / 1080)), 14, false, {244, 245, 248})
  end
  pill(158, 92, 18, 34, 9, b.share)
  pill(362, 92, 18, 34, 9, b.options)

  for _, stick in ipairs({{186, "lx", "ly", "l3"}, {334, "rx", "ry", "r3"}}) do
    local cx, cy = stick[1], 201
    disc(cx, cy, 72, false, {14, 16, 23})
    local dx = (s.axes[stick[2]] or 0) / 32767
    local dy = (s.axes[stick[3]] or 0) * upSign / 32767
    disc(cx + dx * 16, cy - dy * 16, 46, b[stick[4]], {62, 70, 94})
    disc(cx + dx * 16, cy - dy * 16, 16, true)
  end

  if b.ps then disc(260, 188, 38, true) end
  icon("ps", 260, 188, 28)
  pill(260, 222, 36, 12, 6, b.mute)

  if cfg.edge then -- DualSense Edge
    for _, e in ipairs({{"fnl", 186, "FN"}, {"fnr", 334, "FN"}}) do
      pill(e[2], 249, 46, 17, 8, b[e[1]])
      label(e[3], e[2], 249, 11)
    end
    for _, e in ipairs({{"blp", 62, "BACK L"}, {"brp", 458, "BACK R"}}) do
      pill(e[2], 276, 64, 26, 12, b[e[1]])
      label(e[3], e[2], 276, 12, 62)
    end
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
