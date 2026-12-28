-- Look of the old OverlayMenu: dark panel, tinted header, white highlight. Accent = lightbar colour.
local D = require("ds4menu.data")
local Lang = require("ds4menu.lang")
local M = {}
M.font = "Segoe UI"

local function px(v) return math.floor(v + 0.5) end

-- very dark lightbar colours would vanish on the panel
function M.accent(led)
  if D.accent == "steam" then return 26, 159, 255 end
  local m = math.max(led.r, led.g, led.b)
  if m >= 90 then return led.r, led.g, led.b end
  return led.r + 90 - m, led.g + 90 - m, led.b + 90 - m
end

function M.fill(x, y, w, h)
  if w >= 0.5 and h >= 0.5 then overlay.fillRect(px(x), px(y), math.max(1, px(w)), math.max(1, px(h))) end
end

function M.text(x, y, s, size)
  if s ~= "" then overlay.text(px(x), px(y), Lang.tr(s), size, M.font) end
end

function M.width(s, size) return (overlay.measureText(Lang.tr(s), size, M.font)) end

function M.fit(s, size, max)
  s = Lang.tr(s)
  if M.width(s, size) <= max then return s end
  while #s > 0 and M.width(s .. "...", size) > max do
    s = s:sub(1, -2)
  end
  return s .. "..."
end

-- rounded rectangle built from parts that never overlap, so it can be translucent
function M.round(x, y, w, h, r, cr, cg, cb, ca)
  x, y, w, h = px(x), px(y), px(w), px(h)
  if w < 1 or h < 1 then return end
  r = math.max(0, math.min(px(r), math.floor(w / 2), math.floor(h / 2)))
  overlay.color(cr, cg, cb, ca or 255)
  if r < 1 then overlay.fillRect(x, y, w, h) return end
  M.fill(x + r, y, w - 2*r, h)
  M.fill(x, y + r, r, h - 2*r)
  M.fill(x + w - r, y + r, r, h - 2*r)
  for _, c in ipairs({{x, y, x, y}, {x + w - r, y, x + w - 2*r, y},
      {x, y + h - r, x, y + h - 2*r}, {x + w - r, y + h - r, x + w - 2*r, y + h - 2*r}}) do
    overlay.pushClip(c[1], c[2], r, r)
    overlay.fillEllipse(c[3], c[4], 2*r, 2*r)
    overlay.popClip()
  end
end

function M.panel(x, y, w, h, opacity)
  overlay.color(15, 15, 20, opacity)
  M.fill(x, y, w, h)
end

function M.header(x, y, w, h, title, size, led)
  local r, g, b = M.accent(led)
  overlay.color(12 + math.floor(r * 0.18), 18 + math.floor(g * 0.18), 25 + math.floor(b * 0.18))
  M.fill(x, y, w, h)
  overlay.color(r, g, b)
  M.fill(x, y + h - 3, w, 3)
  overlay.color(255, 255, 255)
  M.text(x + 16, y + (h - size) / 2 - 3, M.fit(title, size, w - 32), size)
end

function M.section(x, y, w, h, title, counter, size)
  overlay.color(0, 0, 0, 210)
  M.fill(x, y, w, h)
  overlay.color(230, 230, 230)
  local ty = y + (h - size) / 2 - 2
  local cw = counter ~= "" and M.width(counter, size) or 0
  M.text(x + 16, ty, M.fit(title, size, w - cw - 48), size)
  M.text(x + w - 16 - cw, ty, counter, size)
end

function M.row(x, y, w, h, selected)
  if selected then overlay.color(245, 245, 245) else overlay.color(0, 0, 0, 35) end
  M.fill(x, y, w, h)
end

function M.rowText(selected, muted)
  if selected then overlay.color(15, 15, 18)
  elseif muted then overlay.color(200, 200, 205)
  else overlay.color(255, 255, 255) end
end

-- hold indicator: progress ring with the button prompt in the middle
function M.ring(button, progress, x, y, cfg, led, menuBg, scale)
  local radius = math.max(8, px(cfg.size * scale))
  local alpha = cfg.opacity
  local bg = cfg.bg < 0 and menuBg or cfg.bg
  local r, g, b = M.accent(led)
  if cfg.color > 1 then
    local c = D.colors[cfg.color - 1]
    r, g, b = c[2], c[3], c[4]
  end
  if bg > 0 then
    overlay.color(15, 15, 20, math.floor(bg * alpha / 255))
    overlay.fillEllipse(x - radius, y - radius, radius * 2, radius * 2)
  end
  overlay.lineWidth(math.max(1, px(cfg.width * scale)))
  overlay.color(150, 150, 160, math.floor(alpha * 0.7))
  overlay.ellipse(x - radius, y - radius, radius * 2, radius * 2)
  overlay.color(r, g, b, alpha)
  local segments = 48
  local steps = math.max(0, math.min(1, progress)) * segments
  for s = 1, math.ceil(steps) do
    local a1 = -math.pi / 2 + (s - 1) * 2 * math.pi / segments
    local a2 = -math.pi / 2 + math.min(s, steps) * 2 * math.pi / segments
    overlay.line(px(x + radius * math.cos(a1)), px(y + radius * math.sin(a1)),
      px(x + radius * math.cos(a2)), px(y + radius * math.sin(a2)))
  end
  overlay.lineWidth(1)
  local size = math.max(8, px(radius * 1.3))
  overlay.image(D.icon(button), px(x - size / 2), px(y - size / 2), size, size, alpha / 255)
end

-- rings centred around the configured position, kept on screen
function M.rings(list, cfg, led, menuBg)
  if #list == 0 then return end
  local w, h = overlay.size()
  local scale = math.max(0.6, h / 1080)
  local radius = cfg.size * scale
  local margin, spacing = radius + cfg.width + 8, radius * 2 + 20 * scale
  local span = (#list - 1) * spacing
  local x = math.max(margin, math.min(w - margin - span, w / 2 + cfg.x * scale - span / 2))
  local y = math.max(margin, math.min(h - margin, h / 2 + cfg.y * scale))
  for i, it in ipairs(list) do
    M.ring(it.button, it.progress, px(x + (i - 1) * spacing), px(y), cfg, led, menuBg, scale)
  end
end
return M
