-- Turns the physical input state into virtual pad, keyboard and mouse output.
local D = require("ds4menu.data")
local Learn = require("ds4menu.learn")
local F = require("ds4menu.features")
local E = {pad=nil, padType=nil, upSign=-1, error=nil}

local heldKeys, heldMouse = {}, {}
local latched, toggled, prev, blocked = {}, {}, {}, {}
local pulses = {}
local comboLatch = {}
local holds, taps = {}, {}
local holdOn, holdLive = {}, {}   -- toggled hold actions, turbo wheel edges
local lasting = {key=true, mouse=true, pad=true, wheel=true}
local shots = {}       -- actions from the radial wheel, held for a moment
local clock, remX, remY, scrollAcc = 0, 0, 0, 0
local tpLast, tpStart, tpSide = nil, nil, nil
local gyroOn = false

local function clamp(v, a, b) return v < a and a or v > b and b or v end
local function int(v) return math.floor(v + 0.5) end

function E.block(down) for n, v in pairs(down) do if v then blocked[n] = true end end end

local function syncHeld(want, held, press, release)
  for k in pairs(held) do if not want[k] then release(k); held[k] = nil end end
  for k in pairs(want) do if not held[k] then press(k); held[k] = true end end
end
local function syncKeys(want) syncHeld(want, heldKeys, keyboard.press, keyboard.release) end
local function syncMouse(want)
  syncHeld(want, heldMouse, function(b) mouse[b .. "Down"]() end, function(b) mouse[b .. "Up"]() end)
end

local function writePad(btn, trig, axes)
  local pad = E.pad
  if not pad then return end
  local xbox = E.padType == "xbox"
  for _, n in ipairs(D.padButtons) do
    if n ~= "l2" and n ~= "r2" then
      if xbox then
        if D.xbox[n] then pad.setButton(D.xbox[n], btn[n] == true) end
      elseif not n:match("^dpad") then
        pad.setButton(n, btn[n] == true)
      end
    end
  end
  if xbox then
    pad.setTrigger("lt", trig.l2 or 0); pad.setTrigger("rt", trig.r2 or 0)
  else
    pad.setDPad({up=btn.dpadUp == true, down=btn.dpadDown == true, left=btn.dpadLeft == true, right=btn.dpadRight == true})
    pad.setButton("l2", (trig.l2 or 0) > 0); pad.setButton("r2", (trig.r2 or 0) > 0)
    pad.setTrigger("l2", trig.l2 or 0); pad.setTrigger("r2", trig.r2 or 0)
  end
  for _, n in ipairs({"lx","ly","rx","ry"}) do pad.setAxis(n, axes[n] or 0) end
end

-- release everything (menu open, profile switch, shutdown)
function E.neutral()
  syncKeys({}); syncMouse({})
  latched, toggled, pulses, comboLatch = {}, {}, {}, {}
  F.reset(); shots = {}
  holds, taps, holdOn, holdLive = {}, {}, {}, {}
  tpLast, tpStart, tpSide = nil, nil, nil
  writePad({}, {}, {})
  if E.pad then
    if E.padType ~= "xbox" then
      pcall(E.pad.setGyroscope, 0, 0, 0)
    end
    E.pad.update()
  end
end

local makers = {
  dualsense="createDualSense5Controller", edge="createDualSense5EdgeController",
  ds4="createDualShock4Controller", xbox="createXbox360Controller",
}

local function effect(side, c)
  local p = E.pad
  if c.effect == "feedback" then p.setTriggerEffect(side, "feedback", c.start, c.strength)
  elseif c.effect == "weapon" then
    local s = clamp(c.start, 2, 7)
    p.setTriggerEffect(side, "weapon", s, clamp(c.stop, s + 1, 8), c.strength)
  elseif c.effect == "vibration" then p.setTriggerEffect(side, "vibration", c.start, c.strength, c.freq)
  else p.setTriggerEffect(side, "off") end
end

function E.apply(profile)
  E.neutral()
  if not E.pad or E.padType ~= profile.output then
    E.pad = vigem[makers[profile.output]]()
    E.padType = profile.output
    E.error = not E.pad and "Could not create the virtual controller. Check ViGEmBus / VIIPER." or nil
  end
  local p = E.pad
  if not p then return end
  local ok, err = pcall(function()
    p.setLed(profile.led.r, profile.led.g, profile.led.b)
    p.setPlayerLed(profile.player)
    if profile.rumble then p.enableVibration() else p.disableVibration(true) end
    if profile.l2.effect ~= "off" or profile.r2.effect ~= "off" then
      p.enableTriggerEffects(); effect("l2", profile.l2); effect("r2", profile.r2)
    else
      p.disableTriggerEffects()
    end
  end)
  if not ok then runtime.log("ds4menu: " .. tostring(err)) end
end

-- returns x, y with up positive, range -1..1
function E.stick(rawX, rawY, c)
  local x, y = rawX / 32767, rawY * E.upSign / 32767
  local m = math.sqrt(x*x + y*y)
  if m <= c.deadzone or m == 0 then return 0, 0 end
  local t = clamp((m - c.deadzone) / math.max(c.maxzone - c.deadzone, 0.01), 0, 1)
  t = t ^ c.curve
  t = math.min((c.anti + (1 - c.anti) * t) * c.sens, c.maxoutput)
  local ux, uy = x / m, y / m
  if c.square then
    local k = 1 / math.max(math.abs(ux), math.abs(uy))
    ux, uy = ux * k, uy * k
  end
  local a = math.rad(-c.rotate)
  x = (ux * math.cos(a) - uy * math.sin(a)) * t
  y = (ux * math.sin(a) + uy * math.cos(a)) * t * c.vscale
  if c.invertX then x = -x end
  if c.invertY then y = -y end
  return clamp(x, -1, 1), clamp(y, -1, 1)
end

function E.trigger(raw, c)
  local v = (raw or 0) / 255
  if v <= c.deadzone then return 0 end
  if c.hair then return 255 end
  local t = clamp((v - c.deadzone) / math.max(c.maxzone - c.deadzone, 0.01), 0, 1) ^ c.curve
  return int(clamp(math.min(c.anti + (1 - c.anti) * t, c.maxoutput), 0, 1) * 255)
end

local wasdKeys = {wasd={Up=87, Down=83, Left=65, Right=68}, arrows={Up=38, Down=40, Left=37, Right=39}}

-- every physical input (buttons, stick directions, touchpad zones and swipes) as booleans
function E.basic(s, p)
  local d = {}
  for n, v in pairs(s.buttons) do d[n] = v and true or false end
  local ax = s.axes
  for _, side in ipairs({{"ls", ax.lx, ax.ly, p.ls}, {"rs", ax.rx, ax.ry, p.rs}}) do
    local x, y = (side[2] or 0) / 32767, (side[3] or 0) * E.upSign / 32767
    local th = side[4].threshold
    d[side[1].."Up"], d[side[1].."Down"] = y > th, y < -th
    d[side[1].."Left"], d[side[1].."Right"] = x < -th, x > th
  end
  d.l2 = (s.triggers.l2 or 0) > p.l2.fireAt * 255
  d.r2 = (s.triggers.r2 or 0) > p.r2.fireAt * 255
  local tp = s.touchpad
  if p.touch.zones and d.touchpad and tp and tp.x then d[D.zoneAt(tp.x, tp.y)] = true end
  return d
end

function E.sources(s, p, dt)
  local d = E.basic(s, p)
  local tp = s.touchpad
  if p.touch.zones and tp and tp.x then
    -- the zone is fixed when the pad is pressed, sliding afterwards doesn't change it
    for _, z in ipairs(D.zones) do d[z] = nil end
    if d.touchpad then
      tpSide = tpSide or D.zoneAt(tp.x, tp.y)
      d[tpSide], d.touchpad = true, false
    else tpSide = nil end
  elseif d.touchpad then
    if not tpSide then tpSide = (tp and tp.x and tp.x < 960) and "tpLeft" or "tpRight" end
    local b = p.bindings[tpSide]
    if b and b.main then d[tpSide], d.touchpad = true, false end
  else tpSide = nil end

  local dx, dy = 0, 0
  if tp and tp.active then
    if tpLast then dx, dy = tp.x - tpLast[1], tp.y - tpLast[2] else tpStart = {tp.x, tp.y} end
    tpLast = {tp.x, tp.y}
  elseif tpLast then
    local sx, sy = tpLast[1] - tpStart[1], tpLast[2] - tpStart[2]
    if math.max(math.abs(sx), math.abs(sy)) >= p.touch.swipe then
      local n = math.abs(sx) > math.abs(sy) and (sx > 0 and "swipeRight" or "swipeLeft")
        or (sy > 0 and "swipeDown" or "swipeUp")
      pulses[n] = 0.08
    end
    tpLast = nil
  end
  for n, left in pairs(pulses) do
    d[n] = true
    pulses[n] = left - dt > 0 and left - dt or nil
  end
  return d, dx, dy
end

local function playBinding(b, out, name)
  if b.t == "pad" then out.btn[b.b] = true
  elseif b.t == "key" then for _, k in ipairs(b.keys or {}) do out.keys[k] = true end
  elseif b.t == "mouse" then out.mouse[b.b] = true end
end

-- rings to draw: only once a button has been down longer than the delay, so taps show nothing
function E.indicators(p, delay)
  local list = {}
  for _, h in ipairs(p.holds) do
    local st = holds[h.button]
    if st and st.t >= delay then
      list[#list+1] = {button=h.button, progress=st.fired and 1 or st.t / h.seconds}
    end
  end
  return list
end

-- returns "next", "prev" or a profile name when a binding asks for a switch
local screenActions = {battery=true, keyboard=true, crosshair=true, display=true, message=true}
local function signal(a)
  if screenActions[a.t] then E.signal = a end
end

function E.update(s, p, dt, globalCombos, comboPriority)
  clock = clock + dt
  local down, tdx, tdy = E.sources(s, p, dt)
  for n in pairs(blocked) do
    if down[n] then down[n] = false else blocked[n] = nil end
  end
  local out, mx, my = {btn={}, keys={}, mouse={}}, 0, 0
  local request, temporaryRequest, temporaryButton
  local physicalDown = {}
  for n, v in pairs(down) do physicalDown[n] = v end

  -- radial wheel and sniper button take their buttons first
  local raw = {ls={s.axes.lx or 0, s.axes.ly or 0}, rs={s.axes.rx or 0, s.axes.ry or 0}}
  local side_ = p.wheel.stick
  local chosen, tapWheel, paging = F.wheel(p, down, raw[side_][1] / 32767, raw[side_][2] * E.upSign / 32767, dt)
  local wheelOpen = F.wheelState() ~= nil
  if paging then for n in pairs(paging) do blocked[n] = true end end
  local sniping = F.sniper(p, down)
  if tapWheel then taps[p.wheel.button] = 0.06 end
  if chosen then
    signal(chosen)
    if chosen.t == "wheel" then mouse.scroll(chosen.d * p.mouse.wheel)
    elseif chosen.t == "macro" then F.startMacro(p.macros[chosen.i])
    elseif chosen.t == "profile" then request = chosen.to
    else shots[#shots+1] = {b=chosen, left=0.08} end
  end

  -- Profile and global combos share the same input stream. The selected priority
  -- determines which layer gets first refusal when combinations overlap.
  local used = {}
  local function runCombos(list, prefix)
    for i, c in ipairs(list or {}) do
      local all = #c.buttons > 0
      for _, n in ipairs(c.buttons) do all = all and down[n] and not used[n] end
      local id = prefix .. i
      if all then
        for _, n in ipairs(c.buttons) do used[n] = true end
        if not prev[id] then
          if c.action.t == "profile" and c.action.mode ~= "hold" then request = c.action.to
          elseif c.action.t == "macro" then F.startMacro(p.macros[c.action.i], c.buttons[1]) end
          if c.action.t == "wheel" then mouse.scroll(c.action.d * p.mouse.wheel) end
          signal(c.action)
        end
        if c.action.t == "key" or c.action.t == "mouse" or c.action.t == "pad" then playBinding(c.action, out) end
      end
      prev[id] = all
    end
  end
  if comboPriority == "global" then
    runCombos(globalCombos, "globalCombo")
    runCombos(p.combos, "profileCombo")
  else
    runCombos(p.combos, "profileCombo")
    runCombos(globalCombos, "globalCombo")
  end
  for n in pairs(used) do down[n] = false; latched[n] = nil; comboLatch[n] = true end
  -- buttons left over from a released combo stay silent until let go
  for n in pairs(comboLatch) do
    if not used[n] then
      if down[n] then down[n] = false; blocked[n] = true end
      comboLatch[n] = nil
    end
  end

  -- hold actions
  local owned, tapped = {}, {}
  for _, h in ipairs(p.holds) do
    local n, a = h.button, h.action
    local st = holds[n]
    if down[n] then
      if not st then st = {t=0}; holds[n] = st else st.t = st.t + dt end
      if not st.fired and st.t >= h.seconds then
        st.fired, st.since = true, clock
        if h.toggle and lasting[a.t] then holdOn[n] = not holdOn[n] and clock or nil end
        signal(a)
        if a.t == "wheel" then mouse.scroll(a.d * p.mouse.wheel)
        elseif a.t == "macro" then F.startMacro(p.macros[a.i], n)
        elseif a.t == "profile" then
          if a.mode == "hold" then temporaryRequest, temporaryButton = a.to, n else request = a.to end
        end
      end
      if st.fired or h.tap == "release" then down[n], owned[n] = false, true end
    elseif st then
      -- a short press is sent now that we know it wasn't a hold
      if not st.fired and h.tap == "release" then taps[n] = 0.06 end
      holds[n] = nil
    end
  end
  -- what each hold action keeps doing: until release, briefly, or until held again
  for _, h in ipairs(p.holds) do
    local n, a = h.button, h.action
    if lasting[a.t] then
      local st, since = holds[n], nil
      if h.toggle then since = holdOn[n]
      elseif st and st.fired and (h.output ~= "once" or clock - st.since < 0.08) then since = st.since end
      local live = false
      if since then
        local period = math.max(p.turboMs, 10) / 1000
        live = not h.turbo or ((clock - since) % period) < period / 2
      end
      if a.t == "wheel" then
        -- without turbo the wheel already moved once when the action fired
        if h.turbo and live and not holdLive[n] then mouse.scroll(a.d * p.mouse.wheel) end
        holdLive[n] = live
      elseif live then playBinding(a, out) end
    end
  end
  for n, left in pairs(taps) do
    down[n], owned[n], tapped[n] = true, nil, true
    taps[n] = left - dt > 0 and left - dt or nil
  end

  local shift = p.shiftButton ~= "none" and down[p.shiftButton]
  if p.shiftButton ~= "none" then down[p.shiftButton] = false end

  local default = {}
  for _, n in ipairs(D.inputs) do
    local on, was = down[n] == true, prev[n] == true
    local e = p.bindings[n]
    -- "any" order: pressing shift while the input is already held swaps to its shift action
    local late = on and was and shift and p.shiftOrder == "any" and e and e.shift
      and latched[n] and not latched[n].shifted
    if late then toggled[n] = nil end
    if (on and not was) or late then
      local b = e and ((shift and e.shift) or e.main) or {t="default"}
      latched[n] = {b=b, since=clock, shifted=(shift and e and e.shift) and true or false}
      signal(b)
      if b.toggle then toggled[n] = not toggled[n] and latched[n] or nil end
      if b.t == "wheel" and not b.turbo then mouse.scroll(b.d * p.mouse.wheel)
      elseif b.t == "macro" then F.startMacro(p.macros[b.i], n)
      elseif b.t == "profile" then
        if b.mode == "hold" then temporaryRequest, temporaryButton = b.to, n else request = b.to end
      end
    end
    local l = toggled[n] or (on and latched[n])
    if l then
      local b, live = l.b, true
      if b.turbo then
        local period = math.max(p.turboMs, 10) / 1000
        live = ((clock - l.since) % period) < period / 2
        if b.t == "wheel" then
          if live and not l.fired then mouse.scroll(b.d * p.mouse.wheel) end
          l.fired = live
        end
      end
      if b.t == "default" then default[n] = live elseif live then playBinding(b, out, n) end
    end
    prev[n] = on
  end

  -- macros, wheel actions and quick messages
  -- sticks, triggers and mouse movement a macro asks for
  out.stick, out.trig, out.mx, out.my = {}, {}, 0, 0
  F.playMacros(out, {
    held=function(n) return physicalDown[n] == true end,
    say=function(step) if E.say then E.say(step.text, step.chat, step.send) end end,
    typing=F.typing,
    scroll=function(n) mouse.scroll(n * p.mouse.wheel) end,
    action=function(name)
      if name == "next" or name == "prev" then request = name else E.signal = {t=name} end
    end,
  }, dt)
  for i = #shots, 1, -1 do
    local shot = shots[i]
    playBinding(shot.b, out)
    shot.left = shot.left - dt
    if shot.left <= 0 then table.remove(shots, i) end
  end
  F.type(out, dt)

  -- plain passthrough buttons (stick directions and touchpad zones have no pad button)
  for _, n in ipairs(D.padButtons) do
    if default[n] and n ~= "l2" and n ~= "r2" then out.btn[n] = true end
  end

  -- a zone without its own action is still a normal touchpad click
  for _, z in ipairs(D.zones) do if default[z] then out.btn.touchpad = true end end

  -- triggers
  local trig = {}
  for _, n in ipairs({"l2","r2"}) do
    local e = p.bindings[n]
    local remapped = (latched[n] and down[n] and latched[n].b.t ~= "default")
      or (e and e.main and e.main.t ~= "default") or p.shiftButton == n
    trig[n] = (not remapped and not blocked[n] and not used[n] and not owned[n]) and E.trigger(s.triggers[n], p[n]) or 0
    -- a tapped trigger has already been let go, so send a full pull
    if out.btn[n] or (tapped[n] and default[n]) then trig[n] = 255 end
  end

  -- sticks
  local axes = {lx=0, ly=0, rx=0, ry=0}
  local phys = raw
  if wheelOpen then phys[side_] = {0, 0} end
  for _, side in ipairs({"ls","rs"}) do
    local c = p[side]
    -- learning and assist filters work on the raw position, up positive
    local ax, ay, learned = Learn.process(p.name, side, p.assist[side], phys[side][1] / 32767,
      phys[side][2] * E.upSign / 32767, dt, E.learn)
    local cfg = c
    if learned then
      cfg = setmetatable({deadzone=learned}, {__index=c})
    end
    local x, y = E.stick(ax * 32767, ay * 32767 * E.upSign, cfg)
    -- a remapped direction is removed from the analog value
    local function bound(dir)
      local e = p.bindings[side .. dir]
      return (e and e.main and e.main.t ~= "default") or (shift and e and e.shift) or blocked[side .. dir]
    end
    if (x > 0 and bound("Right")) or (x < 0 and bound("Left")) then x = 0 end
    if (y > 0 and bound("Up")) or (y < 0 and bound("Down")) then y = 0 end
    if c.mode == "stick" then
      local target = side
      if p.swapSticks then target = side == "ls" and "rs" or "ls" end
      local px = target == "ls" and "l" or "r"
      axes[px.."x"], axes[px.."y"] = x, y
    elseif c.mode == "mouse" then
      local m = math.sqrt(x*x + y*y)
      if m > 0 then
        local k = (m ^ p.mouse.curve) / m * p.mouse.speed * dt
        mx, my = mx + x * k, my - y * k
      end
    elseif c.mode == "flick" then
      mx = mx + F.flick(side, x, y, dt, p.flick)
    elseif c.mode == "scroll" then
      scrollAcc = math.abs(y) > 0 and scrollAcc + y * p.mouse.scroll * dt or 0
      local n = scrollAcc >= 0 and math.floor(scrollAcc) or math.ceil(scrollAcc)
      if n ~= 0 then mouse.scroll(n * p.mouse.wheel); scrollAcc = scrollAcc - n end
    elseif wasdKeys[c.mode] then
      for dir, key in pairs(wasdKeys[c.mode]) do
        if default[side .. dir] then out.keys[key] = true end
      end
    end
  end

  for side, v in pairs(out.stick) do
    local px = side == "ls" and "l" or "r"
    axes[px .. "x"], axes[px .. "y"] = v[1], v[2]
  end
  for n, v in pairs(out.trig) do trig[n] = math.max(trig[n] or 0, v) end
  mx, my = mx + out.mx, my + out.my

  -- touchpad as mouse
  if p.touch.mouse then mx, my = mx + tdx * p.touch.sens, my + tdy * p.touch.sens end

  -- gyro
  local g, motion = p.gyro, s.motion
  local act = g.activation == "always"
  local held = s.buttons[g.button] or (g.button == "l2" and down.l2) or (g.button == "r2" and down.r2) or false
  if g.activation == "hold" then act = held
  elseif g.activation == "toggle" then
    if held and not prev.gyroButton then gyroOn = not gyroOn end
    act = gyroOn
  end
  prev.gyroButton = held
  local passG, passA
  if motion and g.mode == "passthrough" then
    passG, passA = act and motion.gyro, motion.accel
  elseif motion and motion.gyro and act then
    local v = motion.gyro
    local gx, gy = -(v.y or 0), v.x or 0 -- right positive, up positive
    if g.invertX then gx = -gx end
    if g.invertY then gy = -gy end
    if math.abs(gx) < 0.8 then gx = 0 end
    if math.abs(gy) < 0.8 then gy = 0 end
    if g.mode == "mouse" then mx, my = mx + gx * g.sens * dt, my - gy * g.sens * dt
    elseif g.mode == "stick" then
      axes.rx = clamp(axes.rx + gx / g.fullDps, -1, 1)
      axes.ry = clamp(axes.ry + gy / g.fullDps, -1, 1)
    end
  end

  local steer = F.tilt(p, s, physicalDown, dt)
  if steer then axes.lx = clamp(axes.lx + steer, -1, 1) end
  if sniping then
    local k = p.sniper.factor
    mx, my, axes.rx, axes.ry = mx * k, my * k, axes.rx * k, axes.ry * k
    if p.sniper.left then axes.lx, axes.ly = axes.lx * k, axes.ly * k end
  end
  E.sniping = sniping

  -- send
  for _, n in ipairs({"lx","rx"}) do axes[n] = int(clamp(axes[n] * 32767, -32768, 32767)) end
  for _, n in ipairs({"ly","ry"}) do axes[n] = int(clamp(axes[n] * 32767 * E.upSign, -32768, 32767)) end
  syncKeys(out.keys); syncMouse(out.mouse)
  remX, remY = remX + mx, remY + my
  local ix, iy = int(remX), int(remY)
  if ix ~= 0 or iy ~= 0 then mouse.move(ix, iy); remX, remY = remX - ix, remY - iy end
  if E.pad then
    writePad(out.btn, trig, axes)
    if E.padType ~= "xbox" then
      if passG then E.pad.setGyroscope(passG.x, passG.y, passG.z) else E.pad.setGyroscope(0, 0, 0) end
      if passA then E.pad.setAccelerometer(passA.x, passA.y, passA.z) end
    end
    E.pad.update()
  end
  return request, temporaryRequest, temporaryButton
end
return E
