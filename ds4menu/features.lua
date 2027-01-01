-- In-game logic: radial wheel, sniper button, flick stick, tilt steering, macros and typing.
local F = {}
local Macro = require("ds4menu.macro")
local atan2 = math.atan2 or math.atan
local sqrt, floor, abs, min, max = math.sqrt, math.floor, math.abs, math.min, math.max
local function clamp(v, a, b) return v < a and a or v > b and b or v end

local wheel, sniperOn, sniperWas, flicks, tilt, queue, typed, typeT
F.macros = {}

function F.reset()
  wheel = {open=false, sel=0, t=0}
  sniperOn, sniperWas, flicks, queue, typed, typeT = false, false, {}, {}, nil, 0
  tilt = tilt or {zero=0, value=0, was=false}
  F.macros = {}
end
F.reset()

---------------------------------------------------------------- radial wheel
local pageOf = setmetatable({}, {__mode="k"}) -- the page each wheel was left on

-- returns the chosen action when the button is let go, and whether to send a normal tap.
-- While open, L1 / R1 turn the pages; those buttons are reported so they stay out of the game.
function F.wheel(p, down, rawX, rawY, dt)
  local w = p.wheel
  if w.button == "none" then wheel.open = false return end
  local pages = w.pages
  local page = math.max(1, math.min(pageOf[w] or 1, #pages))
  if down[w.button] then
    if not wheel.open then wheel.open, wheel.sel, wheel.t, wheel.l1, wheel.r1 = true, 0, 0, down.l1, down.r1 end
    wheel.t = wheel.t + dt
    if sqrt(rawX*rawX + rawY*rawY) > 0.55 then
      -- slot 1 is up, then clockwise
      wheel.sel = floor(atan2(rawX, rawY) / (math.pi / 4) + 0.5) % 8 + 1
    end
    local used = {}
    if #pages > 1 then
      for _, turn in ipairs({{"l1", -1}, {"r1", 1}}) do
        local n, step = turn[1], turn[2]
        if n ~= w.button then
          if down[n] and not wheel[n] then
            page = (page - 1 + step) % #pages + 1
            wheel.turned = true
          end
          wheel[n] = down[n]
          if down[n] then used[n], down[n] = true, false end
        end
      end
    end
    pageOf[w], wheel.page, wheel.pages = page, page, pages
    down[w.button] = false
    return nil, false, used
  end
  if not wheel.open then return end
  local turned = wheel.turned
  wheel.open, wheel.turned = false, false
  if wheel.sel > 0 then return pages[page].slots[wheel.sel], false end
  return nil, wheel.t < 0.25 and not turned
end

function F.wheelState() return wheel.open and wheel or nil end

---------------------------------------------------------------- sniper button
function F.sniper(p, down)
  local s = p.sniper
  if s.button == "none" then sniperOn = false return false end
  local held = down[s.button] == true
  if s.mode == "toggle" then
    if held and not sniperWas then sniperOn = not sniperOn end
  else sniperOn = held end
  sniperWas = held
  if not s.send then down[s.button] = false end
  return sniperOn
end

---------------------------------------------------------------- flick stick
-- x, y: stick after dead zone, up positive. Returns horizontal mouse movement.
function F.flick(side, x, y, dt, cfg)
  local f = flicks[side]
  if not f then f = {active=false, left=0, angle=0, time=0}; flicks[side] = f end
  local move = 0
  local m = sqrt(x*x + y*y)
  if m >= cfg.threshold then
    local angle = atan2(x, y) -- 0 is up, right is positive
    if not f.active then
      f.active, f.left = true, angle / (2 * math.pi) * cfg.pixels
      f.time = max(cfg.time, 0.001)
    else
      local turn = angle - f.angle
      if turn > math.pi then turn = turn - 2 * math.pi elseif turn < -math.pi then turn = turn + 2 * math.pi end
      move = turn / (2 * math.pi) * cfg.pixels
    end
    f.angle = angle
  elseif m < cfg.threshold * 0.8 then
    f.active = false
  end
  if f.left ~= 0 then
    local step = f.time > dt and f.left * dt / f.time or f.left
    f.left, f.time = f.left - step, max(f.time - dt, 0.001)
    if abs(f.left) < 0.5 then step, f.left = step + f.left, 0 end
    move = move + step
  end
  return move
end

---------------------------------------------------------------- tilt steering
function F.tiltAngle(state)
  local a = (state.motion and state.motion.accel) or state.accel
  if not a then return nil end
  local x, y, z = a.x or 0, a.y or 0, a.z or 0
  if x == 0 and y == 0 and z == 0 then return nil end
  return math.deg(atan2(x, sqrt(y*y + z*z)))
end

-- returns the steering value -1..1, or nil when off / no motion sensor
function F.tilt(p, state, down, dt)
  local c = p.tilt
  if not c.on then return nil end
  local angle = F.tiltAngle(state)
  if not angle then return nil end
  local press = c.recentre ~= "none" and down[c.recentre] == true
  if press and not tilt.was then tilt.zero = angle end
  tilt.was = press
  -- the accelerometer is noisy, so smooth it a little
  tilt.value = tilt.value + ((angle - tilt.zero) - tilt.value) * min(1, dt / 0.04)
  local v = tilt.value
  if abs(v) <= c.deadzone then v = 0 else v = v - (v > 0 and c.deadzone or -c.deadzone) end
  v = clamp(v / max(c.range - c.deadzone, 1), -1, 1)
  return c.invert and -v or v
end

---------------------------------------------------------------- macros
-- src: the input that started it, for "while held"
function F.startMacro(m, src)
  if not m then return end
  if (m.mode or "once") == "toggle" then
    for i, run in ipairs(F.macros) do
      if run.m == m then table.remove(F.macros, i) return end
    end
  end
  F.macros[#F.macros+1] = Macro.start(m, src)
end

function F.playMacros(out, io, dt)
  for i = #F.macros, 1, -1 do
    if not Macro.advance(F.macros[i], out, dt, io) then table.remove(F.macros, i) end
  end
end

---------------------------------------------------------------- typing quick messages
-- returns a list of {keys} strokes for a text
local function strokes(text, german)
  local list = {}
  for ch in text:gmatch(".") do
    local b = ch:byte()
    local k
    if b >= 97 and b <= 122 then k = {b - 32}
    elseif b >= 65 and b <= 90 then k = {160, b}
    elseif b >= 48 and b <= 57 then k = {b}
    elseif ch == " " then k = {32}
    elseif ch == "." then k = {190}
    elseif ch == "," then k = {188}
    elseif ch == "-" then k = {189}
    elseif ch == "!" then k = {160, 49}
    elseif ch == "?" then k = {160, german and 219 or 191}
    end
    if k then list[#list+1] = k end
  end
  return list
end

function F.say(text, openChat, send, german)
  local list = strokes(text, german)
  if openChat then table.insert(list, 1, {13}) end
  if send then list[#list+1] = {13} end
  queue, typeT = list, 0
end

function F.typing() return queue[1] ~= nil end

-- each key is held 30 ms with a 30 ms gap; the first Enter waits longer for the chat box
function F.type(out, dt)
  local k = queue[1]
  if not k then return end
  typeT = typeT + dt
  if typeT <= 0.03 then
    for _, vk in ipairs(k) do out.keys[vk] = true end
  end
  if typeT >= ((k[1] == 13 and #queue > 1) and 0.15 or 0.06) then table.remove(queue, 1); typeT = 0 end
end

return F
