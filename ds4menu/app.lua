-- Glue: opening the menu, profile switching, saving.
local D = require("ds4menu.data")
local S = require("ds4menu.store")
local Learn = require("ds4menu.learn")
local Lang = require("ds4menu.lang")
local E = require("ds4menu.engine")
local M = require("ds4menu.menu")
local Style = require("ds4menu.style")
local Keyboard = require("ds4menu.keyboard")
local Crosshair = require("ds4menu.crosshair")
local F = require("ds4menu.features")
local H = require("ds4menu.hud")

local A = {open=false, renamed={}, deleted={}}
local combo, started, comboWas, toast, toastT = nil, false, false, nil, 0
local toastAge, wheelAge, wasLow = 0, 0, false
local temporaryProfile, temporaryButton

function A.profile() return A.data.profiles[A.data.active] end

function A.switch(to)
  local n = #A.data.profiles
  local i
  if to == "next" then i = A.data.active % n + 1
  elseif to == "prev" then i = (A.data.active - 2) % n + 1
  else for k, p in ipairs(A.data.profiles) do if p.name == to then i = k end end end
  if not i then return end
  E.block(E.lastDown or {})
  A.data.active = i
  if not A.open then E.apply(A.profile()) end
  toastAge = 0
  toast, toastT = A.profile().name, A.data.global.popup and A.data.global.popupTime or 0
  H.reset()
  if A.data.global.switchBuzz then H.buzz(E.pad) end
  A.dirty = true
end

function A.save()
  Learn.save()
  local ok = S.save(A.data)
  if ok then A.dirty = false end
end

function A.close()
  for _, name in ipairs(A.deleted) do Learn.forget(name) end
  A.renamed, A.deleted = {}, {}
  A.open = false
  temporaryProfile, temporaryButton = nil, nil
  E.upSign = A.data.upSign or -1
  E.apply(A.profile())
  H.reset()
  E.block(E.lastDown or {})
  A.save()
end

-- true when anything differs from what was there when the menu opened.
-- Which profile is loaded and the stick calibration are not edits.
local function same(a, b, top)
  if type(a) ~= "table" or type(b) ~= "table" then return a == b end
  for k, v in pairs(a) do
    if not (top and (k == "active" or k == "upSign")) and not same(v, b[k]) then return false end
  end
  for k in pairs(b) do
    if a[k] == nil and not (top and (k == "active" or k == "upSign")) then return false end
  end
  return true
end

function A.changed() return A.snapshot ~= nil and not same(A.data, A.snapshot, true) end

function A.discard()
  for i = #A.renamed, 1, -1 do Learn.rename(A.renamed[i][2], A.renamed[i][1]) end
  A.renamed, A.deleted = {}, {}
  local name, upSign = A.profile().name, A.data.upSign
  A.data = S.copy(A.snapshot)
  A.data.upSign = upSign
  -- stay on the loaded profile if it existed before
  for i, p in ipairs(A.data.profiles) do if p.name == name then A.data.active = i end end
end

function A.keyboardSettings()
  local s = {}
  for k, v in pairs(A.data.kb) do s[k] = v end
  s.accent = {Style.accent(A.profile().led)}
  s.font = Style.font
  s.bg, s.anim = A.data.ui.bg, A.data.ui.anim
  return s
end

-- the wizard saves right away, so closing afterwards doesn't ask about it
function A.finishSetup()
  A.save()
  A.snapshot = S.copy(A.data)
end

function A.say(text, chat, send)
  F.say(text, chat, send, A.data.kb.layout == "QWERTZ")
end

function A.init(openCombo)
  combo = openCombo
  A.combo = openCombo
  A.data = S.load()
  E.say = A.say
  Learn.load()
  E.upSign = A.data.upSign or -1
  M.init(A, E)
end

function A.update(dt)
  local started_ = runtime.now()
  A.step(dt)
  H.countUpdate(runtime.now() - started_)
  H.tick(dt)
end

function A.step(dt)
  E.learn = A.data.global.learn
  Learn.tick(dt)
  if not started then E.apply(A.profile()); started = true end
  local down = E.basic(state, A.profile())
  E.lastDown = down
  local combo = D.openCombos[A.data.global.openCombo] or combo
  local all = true
  for _, n in ipairs(combo) do all = all and down[n] == true end
  local pressed = all and not comboWas
  comboWas = all
  toastT = math.max(0, toastT - dt)
  toastAge = toastAge + dt

  if pressed then
    if not A.open then
      Keyboard.cancel()
      E.neutral(); A.open = true; A.snapshot = S.copy(A.data); M.open(down)
      E.block(down)
      return
    elseif not M.busy() then
      M.requestClose()
      E.block(down)
      return
    end
    -- recording or capturing: PS is for that screen, not for closing
  end

  if A.open then
    M.update(state, down, dt)
    return
  end

  if Keyboard.isActive() then
    -- the game gets nothing while typing; stick down counts as positive for the panel
    local view = {buttons=down,
      axes={rx=state.axes.rx or 0, ry=-(state.axes.ry or 0) * E.upSign}}
    Keyboard.run(view, dt, A.keyboardSettings())
    if not Keyboard.isActive() then
      E.block(down)
      -- it opens again where it was left
      local mx, my = Keyboard.offset()
      if mx ~= 0 or my ~= 0 then
        local kb = A.data.kb
        kb.x, kb.y = math.floor(kb.x + mx), math.floor(kb.y + my)
        A.dirty = true
      end
    end
    return
  end

  -- while the first combo button (Fn) is held, the others stay out of the game
  if down[combo[1]] and combo[1]:match("^fn") then
    for i = 2, #combo do if down[combo[i]] then E.block({[combo[i]]=true}) end end
  end
  local base = A.profile()
  local physical = E.basic(state, base)
  if temporaryProfile and not physical[temporaryButton] then
    temporaryProfile, temporaryButton = nil, nil
    E.apply(base)
  end
  local effective = temporaryProfile or base
  local request, tempRequest, tempButton = E.update(state, effective, dt,
    A.data.global.combos, A.data.global.comboPriority)
  H.effects(E.pad, effective, state, dt)
  -- one warning each time the controller reports a low battery
  local reading = H.battery_reading(state)
  local low = reading and reading.low == true and reading.charging ~= true
  if low and not wasLow and A.data.battery.warn then
    toast, toastT, toastAge = "Controller battery low (" .. math.floor(reading.percentage + 0.5) .. "%)", 4, 0
  end
  wasLow = low
  local act = E.signal
  E.signal = nil
  local signal = act and act.t
  if signal == "message" then
    local text = A.data.global.messages[act.i]
    if text then
      F.say(text, A.data.global.openChat, A.data.global.sendChat, A.data.kb.layout == "QWERTZ")
    end
  elseif signal == "display" then
    A.data.display.on = not A.data.display.on
    A.dirty = true
  elseif signal == "battery" then
    A.data.battery.on = not A.data.battery.on
    A.dirty = true
  elseif signal == "keyboard" then
    E.neutral()
    Keyboard.show(A.keyboardSettings())
  elseif signal == "crosshair" then
    local c = effective.crosshair
    c.on = not c.on
    A.dirty = true
  end
  if request then
    temporaryProfile, temporaryButton = nil, nil
    A.switch(request)
  elseif tempRequest then
    local target
    for _, candidate in ipairs(A.data.profiles) do
      if candidate.name == tempRequest then target = candidate end
    end
    if target and target ~= temporaryProfile then
      temporaryProfile, temporaryButton = target, tempButton
      E.apply(target)
      -- the button being held for the switch must not also act in the other profile
      E.block({[tempButton]=true})
    end
  end
end

local drawError
local function render()
  local ui = A.data.ui
  D.style, D.colored, D.accent = ui.prompts, ui.colored, ui.accent
  Lang.set(A.data.global.lang, D.style, D.label)
  if A.open then M.draw() return end
  local shown = temporaryProfile or A.profile()
  if A.data.display.on then H.input(A.data.display, state, shown.led, E.upSign) end
  local c = shown.crosshair
  if c.on then
    local w, h = overlay.size()
    Crosshair.draw(c, math.floor(w / 2) + c.x, math.floor(h / 2) + c.y)
  end
  if Keyboard.isVisible() then Keyboard.draw(A.keyboardSettings()) end
  local battery = A.data.battery
  local reading = H.battery_reading(state)
  if battery.on and reading then H.battery(battery, reading, shown.led, A.data.ui.anim, A.data.ui.bg) end
  local wheel = F.wheelState()
  if wheel then
    local page = shown.wheel.pages[wheel.page] or shown.wheel.pages[1]
    local labels = {}
    for i = 1, 8 do
      local a = page.slots[i]
      local title = page.titles[i]
      if a then labels[i] = (title and title ~= "") and title or M.describe(a) end
    end
    local now = runtime.now()
    if wheelAge == 0 then wheelAge = now end
    H.wheel(wheel, page, labels, shown.led, A.data.ui.anim and math.min(1, (now - wheelAge) / 140) or 1)
  else wheelAge = 0 end
  local ind, led = A.data.ind, A.profile().led
  if ind.show then Style.rings(E.indicators(temporaryProfile or A.profile(), ind.delay), ind, led, A.data.ui.bg) end
  if toastT > 0 then
    local w = overlay.size()
    local tw = math.floor(Style.width(toast, 22))
    local x = math.floor(w/2 - tw/2) - 34
    local t = 1
    if A.data.ui.anim then t = math.max(0, math.min(1, toastAge / 0.18, toastT / 0.18)) end
    local top = math.floor(36 - (1 - t) * (1 - t) * 90)
    Style.round(x, top, tw + 68, 52, 4, 37, 42, 51, 245)
    overlay.color(Style.accent(led)); overlay.fillEllipse(x + 20, top + 20, 12, 12)
    overlay.color(255, 255, 255); Style.text(x + 44, top + 12, toast, 22)
  end
end

-- an error inside draw() would stop the overlay until a reload, so log it instead
function A.draw()
  local started_ = runtime.now()
  local ok, err = pcall(render)
  H.countDraw(runtime.now() - started_)
  if not ok and tostring(err) ~= drawError then
    drawError = tostring(err)
    runtime.log("ds4menu draw: " .. drawError)
  end
end

function A.destroy()
  Learn.save()
  if A.dirty or A.open then A.save() end
  E.neutral()
  if E.pad then E.pad.disconnect(); E.pad = nil end
end
return A
