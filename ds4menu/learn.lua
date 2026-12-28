-- Learns how each stick behaves and filters it accordingly.
-- Everything learned lives in ds4menu-learned.lua, separate from the profiles.
local L = {data = {}, dirty = false}
local FILE = "ds4menu-learned.lua"
local floor, sqrt, abs, min, max = math.floor, math.sqrt, math.abs, math.min, math.max
-- Lua-CSharp ignores the second argument of math.atan, so prefer atan2
local atan2 = math.atan2 or math.atan
local live = {}     -- short-term state per stick, never saved
local sinceSave = 0

local function clamp(v, a, b) return v < a and a or v > b and b or v end

---------------------------------------------------------------- storage
local function ser(v)
  if type(v) == "number" then return v % 1 == 0 and string.format("%d", v) or string.format("%.6f", v) end
  if type(v) ~= "table" then return string.format("%q", v) end
  local out = {}
  for k, x in pairs(v) do out[#out+1] = "[" .. ser(k) .. "]=" .. ser(x) end
  return "{" .. table.concat(out, ",") .. "}"
end

function L.load()
  local text = runtime.readFile(FILE)
  local f = text and load(text, "learned", "t", {})
  local ok, data = false, nil
  if f then ok, data = pcall(f) end
  L.data = (ok and type(data) == "table") and data or {}
  if text and not ok then runtime.writeFile("ds4menu-learned.damaged.lua", text) end
  L.dirty, live = false, {}
end

function L.save()
  if not L.dirty then return end
  local ok, err = runtime.writeFile(FILE, "return " .. ser(L.data))
  if ok then L.dirty = false else runtime.log("ds4menu: could not save learned data: " .. tostring(err)) end
end

local function blank()
  return {active=0, rests=0, cx=0, cy=0, noise={}, reach={}, releases=0, snaps=0, jitter=0, fine=0, flicks=0}
end

function L.get(profile, side)
  local p = L.data[profile]
  if not p then p = {}; L.data[profile] = p end
  if not p[side] then p[side] = blank() end
  return p[side]
end

function L.reset(profile, side) if L.data[profile] then L.data[profile][side] = nil; L.dirty = true end end
function L.rename(old, new)
  L.data[new], L.data[old] = L.data[old], nil
  L.dirty = true
end
function L.forget(profile) L.data[profile] = nil; L.dirty = true end

---------------------------------------------------------------- learning
local function sector(x, y) return floor((atan2(y, x) + math.pi) / (2 * math.pi) * 16) % 16 + 1 end

local function state_(side)
  local s = live[side]
  if not s then
    s = {x=0, y=0, ax=0, ay=0, still=0, tick=0, out=0, peak=nil, since=9, low=0, mx=0, my=0, block=0, fx=0, fy=0,
         hx=0, hy=0}
    live[side] = s
  end
  return s
end

-- x, y: raw position, -1..1, up positive
local function observe(d, s, x, y, dt)
  local r = sqrt(x*x + y*y)
  -- at rest: drift of the centre and how much it wobbles
  if abs(x - s.ax) < 0.03 and abs(y - s.ay) < 0.03 then s.still = s.still + dt
  else s.ax, s.ay, s.still = x, y, 0 end
  if s.still > 0.4 and r < 0.25 then
    s.tick = s.tick + dt
    if s.tick >= 0.2 then
      s.tick = 0
      d.rests = min(d.rests + 1, 500)
      d.cx, d.cy = d.cx + (x - d.cx) / d.rests, d.cy + (y - d.cy) / d.rests
      local bin = min(60, floor(sqrt((x - d.cx)^2 + (y - d.cy)^2) / 0.005) + 1)
      d.noise[bin] = (d.noise[bin] or 0) + 1
      if d.noise[bin] > 400 then for k, n in pairs(d.noise) do d.noise[k] = floor(n / 2) end end
      L.dirty = true
    end
    return
  end
  if r < 0.12 then
    -- arriving back at the centre counts as a release
    if s.peak and s.since < 0.15 and not s.counted then d.releases = d.releases + 1; s.counted = true end
  else
    d.active = d.active + dt
    if r < 0.45 then d.fine = d.fine + dt end
  end
  -- how far the stick reaches in 16 directions
  if r > 0.7 then
    local k = sector(x, y)
    if r > (d.reach[k] or 0) then d.reach[k] = min(r, 1.1); L.dirty = true end
  end
  -- snapback: shortly after a full push the stick overshoots to the other side
  if r > 0.7 then
    s.peak, s.since, s.counted, s.snapped = {x / r, y / r}, 0, false, false
  else
    s.since = s.since + dt
    if s.peak and s.since < 0.12 and not s.snapped and x*s.peak[1] + y*s.peak[2] < -0.1 and r < 0.6 then
      d.snaps, s.snapped = d.snaps + 1, true
      if not s.counted then d.releases = d.releases + 1; s.counted = true end
      L.dirty = true
    end
  end
  -- flicks: from the centre to the edge very quickly
  if r < 0.2 then s.low = 0.08
  else
    s.low = s.low - dt
    if r > 0.85 and s.low > 0 then d.flicks = d.flicks + 1; s.low = 0 end
  end
  -- tremor while holding a position: distance from a short running average
  local a = 1 - math.exp(-dt / 0.05)
  s.mx, s.my = s.mx + (x - s.mx) * a, s.my + (y - s.my) * a
  local off = sqrt((x - s.mx)^2 + (y - s.my)^2)
  if r > 0.15 and off < 0.06 then d.jitter = d.jitter + (off - d.jitter) * min(1, dt / 2); L.dirty = true end
end

-- what the data says, plus how much there is of it (0..1)
function L.summary(d)
  local total, seen = 0, 0
  for _, n in pairs(d.noise) do total = total + n end
  local noise = 0.02
  if total > 0 then
    for bin = 1, 60 do
      seen = seen + (d.noise[bin] or 0)
      if seen >= total * 0.98 then noise = bin * 0.005 break end
    end
  end
  local sectors, lowest = 0, 1
  for k = 1, 16 do
    if d.reach[k] then sectors = sectors + 1; lowest = min(lowest, d.reach[k]) end
  end
  return {
    drift = sqrt(d.cx^2 + d.cy^2), noise = noise,
    deadzone = clamp(noise + 0.02, 0.02, 0.25),
    maxzone = sectors >= 8 and clamp(lowest - 0.01, 0.8, 1) or 1, sectors = sectors,
    snapRate = d.releases >= 10 and min(1, d.snaps / d.releases) or 0,
    jitter = d.jitter, fine = d.active > 5 and d.fine / d.active or 0,
    confidence = min(1, d.rests / 100) * 0.4 + min(1, d.active / 300) * 0.6,
  }
end

---------------------------------------------------------------- presets
local function preset(t)
  local base = {center=false, reach=false, snapback=0, smooth=0, precision=0, axisLock=0, jitter=0, boost=0}
  for k, v in pairs(t) do base[k] = v end
  return base
end
L.order = {"off","adaptive","precision","sniper","shooter","antiflick","antislip","driftfix","racing","cinematic","fighting","custom"}
L.presets = {
  off = preset({}),
  adaptive = preset({center=true, reach=true}),
  precision = preset({center=true, precision=0.5, smooth=0.25, jitter=0.01}),
  sniper = preset({center=true, precision=0.8, smooth=0.45, jitter=0.015, axisLock=4}),
  shooter = preset({center=true, reach=true, snapback=70, precision=0.3, boost=0.1}),
  antiflick = preset({snapback=110, smooth=0.1}),
  antislip = preset({center=true, axisLock=12, jitter=0.02}),
  driftfix = preset({center=true, jitter=0.02}),
  racing = preset({center=true, smooth=0.5, precision=0.35}),
  cinematic = preset({center=true, smooth=0.85, precision=0.3}),
  fighting = preset({reach=true, axisLock=20, snapback=80, boost=0.25}),
}
L.info = {
  off = {"Off", "The stick is not changed."},
  adaptive = {"Adaptive (learned)", "Sets dead zone, drift fix, reach and filters from how you play."},
  precision = {"Precision aiming", "Slower and steadier around the centre."},
  sniper = {"Sniper", "Very slow and steady for tiny corrections."},
  shooter = {"Shooter", "Stops overshoot and keeps fast turns fast."},
  antiflick = {"Anti-flick", "Ignores the bounce to the other side when you let go."},
  antislip = {"Anti-slip", "Keeps a straight direction when your thumb slips sideways."},
  driftfix = {"Drift fix", "Removes centre drift and wobble."},
  racing = {"Racing", "Smooth steering with a gentle centre."},
  cinematic = {"Cinematic camera", "Very smooth camera movement."},
  fighting = {"Fighting and platform", "Snappy, with easy straight directions."},
  custom = {"Custom", "Your own values."},
}

-- the values in effect for a stick (adaptive ones come from the learned data)
function L.params(cfg, d)
  if cfg.preset == "custom" then return cfg end
  local base = L.presets[cfg.preset] or L.presets.off
  if cfg.preset ~= "adaptive" then return base end
  local s = L.summary(d)
  local out = preset({center=true, reach=true})
  if s.confidence < 0.2 then out.center, out.reach = d.rests >= 20, false return out end
  if s.snapRate > 0.08 then out.snapback = floor(60 + 80 * min(1, s.snapRate * 2)) end
  out.smooth = clamp((s.jitter - 0.006) * 25, 0, 0.5)
  out.precision = clamp((s.fine - 0.3) * 1.2, 0, 0.5)
  out.deadzone = s.deadzone
  return out
end

---------------------------------------------------------------- filtering
local function filter(f, d, s, x, y, dt)
  if f.center and d.rests >= 20 and d.cx^2 + d.cy^2 < 0.04 then
    x, y = x - d.cx, y - d.cy
  end
  local r = sqrt(x*x + y*y)
  if f.reach and r > 0.3 then
    local max_ = d.reach[sector(x, y)]
    if max_ and max_ > 0.75 and max_ < 1 then
      x, y = x / max_, y / max_
      r = r / max_
    end
  end
  if f.snapback > 0 then
    if r > 0.7 then s.hx, s.hy, s.block = x / r, y / r, f.snapback / 1000
    elseif s.block > 0 then
      s.block = s.block - dt
      local back = x*s.hx + y*s.hy
      if back < 0 and r < 0.7 then x, y = x - s.hx * back, y - s.hy * back end
    end
  end
  if f.jitter > 0 then
    -- ignore movement smaller than the jitter size
    local dx, dy = x - s.fx, y - s.fy
    local m = sqrt(dx*dx + dy*dy)
    if m > f.jitter then s.fx, s.fy = x - dx / m * f.jitter, y - dy / m * f.jitter end
    if sqrt(x*x + y*y) < f.jitter * 2 then s.fx, s.fy = x, y end
    x, y = s.fx, s.fy
  end
  local speed = sqrt((x - s.x)^2 + (y - s.y)^2) / max(dt, 0.001)
  if f.smooth > 0 and dt > 0 then
    -- smooth slow movement, let fast movement through
    local tau = f.smooth * 0.12 * (1 - min(1, speed / 9))
    local a = tau > 0 and 1 - math.exp(-dt / tau) or 1
    x, y = s.x + (x - s.x) * a, s.y + (y - s.y) * a
  end
  s.x, s.y = x, y
  r = sqrt(x*x + y*y)
  if r == 0 then return 0, 0 end
  if f.axisLock > 0 then
    local angle = math.deg(atan2(y, x))
    local near = floor(angle / 90 + 0.5) * 90
    if abs(angle - near) <= f.axisLock then
      x, y = r * math.cos(math.rad(near)), r * math.sin(math.rad(near))
    end
  end
  local out = r
  if f.precision > 0 and r < 0.6 then out = r * (1 - f.precision * 0.6 * (1 - r / 0.6)) end
  if f.boost > 0 and r > 0.5 and speed > 6 then out = r * (1 + f.boost) end
  out = min(out, 1)
  return x / r * out, y / r * out
end

-- returns the filtered position and, for adaptive sticks, the learned dead zone
function L.process(profile, side, cfg, rawX, rawY, dt, learning)
  local d, s = L.get(profile, side), state_(side)
  if learning then observe(d, s, rawX, rawY, dt) end
  if not cfg or cfg.preset == "off" then s.x, s.y, s.fx, s.fy = rawX, rawY, rawX, rawY return rawX, rawY end
  s.age = (s.age or 1) + dt
  if not s.params or s.cfg ~= cfg or s.name ~= cfg.preset or cfg.preset == "custom" or s.age > 1 then
    s.params, s.cfg, s.name, s.age = L.params(cfg, d), cfg, cfg.preset, 0
  end
  local x, y = filter(s.params, d, s, rawX, rawY, dt)
  return x, y, s.params.deadzone
end

-- called every frame; writes the file once a minute at most
function L.tick(dt)
  sinceSave = sinceSave + dt
  if sinceSave >= 60 then sinceSave = 0; L.save() end
end

return L
