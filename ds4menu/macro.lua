-- Macros as a list of steps: conversion, playback and the timeline preview.
local D = require("ds4menu.data")
local M = {}
local max, min, floor = math.max, math.min, math.floor
local GAP = 0.02     -- a change is held this long at least, so games can see it

M.types = {"press","down","up","wait","stick","trigger","move","wheel","text","waitfor","loop","endloop","action"}
M.names = {press="Press", down="Hold down", up="Release", wait="Wait", stick="Move stick", trigger="Pull trigger",
  move="Move mouse", wheel="Scroll wheel", text="Type text", waitfor="Wait for button", loop="Repeat from here",
  endloop="End of repeat", action="Menu action"}
M.help = {press="Press buttons or keys, then release them.", down="Press and keep holding until released.",
  up="Release what is held.", wait="Do nothing for a while.", stick="Push a stick in a direction.",
  trigger="Pull L2 or R2 part of the way.", move="Move the mouse pointer.", wheel="Turn the mouse wheel.",
  text="Type a line of text.", waitfor="Pause until you press or release a button.",
  loop="Runs the steps up to End of repeat several times.", endloop="Closes a repeat block.",
  action="Keyboard, crosshair, overlays or profile switch."}

function M.new(kind)
  local s = {type=kind}
  if kind == "press" or kind == "down" or kind == "up" then s.pads, s.keys, s.mouse = {}, {}, {} end
  if kind == "press" or kind == "wait" or kind == "stick" or kind == "trigger" or kind == "move" then s.time = 0.1 end
  if kind == "stick" then s.side, s.angle, s.strength = "ls", 0, 100 end
  if kind == "trigger" then s.side, s.value = "r2", 100 end
  if kind == "move" then s.x, s.y = 100, 0 end
  if kind == "wheel" then s.dir, s.ticks = 1, 1 end
  if kind == "text" then s.text, s.chat, s.send = "gg", true, true end
  if kind == "waitfor" then s.button, s.state, s.time = "cross", "released", 0 end
  if kind == "loop" then s.times = 3 end
  if kind == "action" then s.action = "keyboard" end
  return s
end

local function press(pads, keys, time)
  return {type="press", pads=pads, keys=keys or {}, mouse={}, time=max(0.01, floor(time * 100 + 0.5) / 100)}
end

-- old recordings stored the full state at points in time
function M.fromEvents(events, length)
  local steps, held = {}, {pads={}, keys={}}
  local function has(list, v) for _, x in ipairs(list) do if x == v then return true end end return false end
  local function minus(a, b)
    local out = {}
    for _, x in ipairs(a) do if not has(b, x) then out[#out+1] = x end end
    return out
  end
  local function empty(e) return not e or (#e.pads == 0 and #e.keys == 0) end
  local i = 1
  while events[i] do
    local e, nxt = events[i], events[i+1]
    local time = max(0.01, floor(((nxt and nxt.at or length) - e.at) * 100 + 0.5) / 100)
    if #held.pads == 0 and #held.keys == 0 and not empty(e) and empty(nxt) then
      steps[#steps+1] = press(e.pads, e.keys, time)
      i = i + 1 -- the release belongs to the press; keep its pause
      if nxt then
        local after = events[i+1] and events[i+1].at or length
        if events[i+1] and after - nxt.at > 0.005 then
          steps[#steps+1] = {type="wait", time=floor((after - nxt.at) * 100 + 0.5) / 100}
        end
        i = i + 1
      end
    else
      local upP, upK = minus(held.pads, e.pads), minus(held.keys, e.keys)
      local dnP, dnK = minus(e.pads, held.pads), minus(e.keys, held.keys)
      if #upP + #upK > 0 then steps[#steps+1] = {type="up", pads=upP, keys=upK, mouse={}} end
      if #dnP + #dnK > 0 then steps[#steps+1] = {type="down", pads=dnP, keys=dnK, mouse={}} end
      held = {pads=e.pads, keys=e.keys}
      if nxt then steps[#steps+1] = {type="wait", time=time} end
      i = i + 1
    end
  end
  return steps
end

function M.upgrade(m)
  if not m.steps then m.steps = M.fromEvents(m.events or {}, m.length or 0) end
  m.events, m.length = nil, nil
  m.mode, m.repeats, m.speed = m.mode or "once", m.repeats or 1, m.speed or 1
  m.random, m.stopOn = m.random or 0, m.stopOn or "none"
end

---------------------------------------------------------------- playback
local function fresh(run)
  run.pc, run.t, run.d, run.loops, run.ran = 1, 0, nil, {}, false
  run.held = {pads={}, keys={}, mouse={}}
end

function M.start(m, src)
  local run = {m=m, src=src, left=m.repeats or 1}
  fresh(run)
  return run
end

local function emit(out, set)
  for n in pairs(set.pads) do out.btn[n] = true end
  for n in pairs(set.keys) do out.keys[n] = true end
  for n in pairs(set.mouse) do out.mouse[n] = true end
end

local function mark(set, s, value)
  for _, n in ipairs(s.pads or {}) do set.pads[n] = value end
  for _, n in ipairs(s.keys or {}) do set.keys[n] = value end
  for _, n in ipairs(s.mouse or {}) do set.mouse[n] = value end
end

local timed = {press=true, down=true, up=true, wait=true, stick=true, trigger=true, move=true, text=true, waitfor=true,
  wheel=true, action=true}

-- advances one frame. io: held(button), say(step), typing(), scroll(n), action(name)
-- returns false once the macro is finished
function M.advance(run, out, dt, io)
  local m = run.m
  local mode = m.mode or "once"
  if m.stopOn and m.stopOn ~= "none" and io.held(m.stopOn) then return false end
  emit(out, run.held)
  for _ = 1, 60 do
    local s = m.steps[run.pc]
    if not s then
      local again = mode == "toggle" or (mode == "hold" and run.src and io.held(run.src))
      if mode == "once" then run.left = run.left - 1; again = run.left > 0 end
      if not again or not run.ran then return false end
      fresh(run)
      return true -- one frame with everything released
    end
    if s.type == "loop" then
      run.loops[#run.loops+1] = {start=run.pc + 1, left=s.times or 1}
      run.pc = run.pc + 1
    elseif s.type == "endloop" then
      local top = run.loops[#run.loops]
      if top and top.left > 1 then
        top.left, run.pc = top.left - 1, top.start
        return true
      end
      run.loops[#run.loops] = nil
      run.pc = run.pc + 1
    elseif not timed[s.type] then
      run.pc = run.pc + 1
    else
      local first = run.d == nil
      if first then
        local d = s.time or GAP
        if s.type == "down" or s.type == "up" or s.type == "wheel" or s.type == "action" then d = GAP end
        d = d / (m.speed or 1)
        if (m.random or 0) > 0 then d = d * (1 + (math.random() * 2 - 1) * m.random / 100) end
        run.d, run.t, run.ran = max(d, 0.001), 0, true
        if s.type == "down" then mark(run.held, s, true)
        elseif s.type == "up" then
          if #(s.pads or {}) + #(s.keys or {}) + #(s.mouse or {}) == 0 then run.held = {pads={}, keys={}, mouse={}}
          else mark(run.held, s, nil) end
        elseif s.type == "wheel" then io.scroll((s.dir or 1) * (s.ticks or 1))
        elseif s.type == "action" then io.action(s.action)
        elseif s.type == "text" then io.say(s)
        end
      end
      local done
      if s.type == "down" then emit(out, run.held) end
      if s.type == "press" then
        if run.t < run.d then
          local set = {pads={}, keys={}, mouse={}}
          mark(set, s, true)
          emit(out, set)
        end
        done = run.t >= run.d + GAP
      elseif s.type == "stick" then
        local a, v = math.rad(s.angle or 0), (s.strength or 100) / 100
        out.stick[s.side] = {math.sin(a) * v, math.cos(a) * v}
      elseif s.type == "trigger" then out.trig[s.side] = floor((s.value or 100) * 2.55 + 0.5)
      elseif s.type == "move" then
        local share = max(0, min(dt, run.d - run.t)) / run.d
        out.mx, out.my = out.mx + (s.x or 0) * share, out.my + (s.y or 0) * share
      elseif s.type == "text" then done = not first and not io.typing()
      elseif s.type == "waitfor" then
        local want = s.state ~= "released"
        done = (not first and (io.held(s.button) == want)) or ((s.time or 0) > 0 and run.t >= run.d)
      end
      run.t = run.t + dt
      if done == nil then done = run.t >= run.d - 1e-9 end
      if done then run.pc, run.d, run.t = run.pc + 1, nil, 0 end
      return true
    end
  end
  return true
end

---------------------------------------------------------------- preview
local cache = setmetatable({}, {__mode="k"})

local function signature(m)
  local out = {tostring(m.speed)}
  for _, s in ipairs(m.steps) do
    out[#out+1] = s.type .. "," .. tostring(s.time) .. "," .. tostring(s.times) .. "," .. tostring(s.angle) .. "," ..
      tostring(s.side) .. "," .. table.concat(s.pads or {}, "+") .. "," .. table.concat(s.keys or {}, "+") .. "," ..
      table.concat(s.mouse or {}, "+") .. "," .. tostring(s.text) .. "," .. tostring(s.action) .. "," .. tostring(s.x)
  end
  return table.concat(out, ";")
end

-- one pass through the macro: which inputs are active when. Returns lanes and the total length.
function M.timeline(m)
  local sig = signature(m)
  local c = cache[m]
  if c and c.sig == sig then return c.lanes, c.length end
  local copy = {steps=m.steps, speed=m.speed, mode="once", repeats=1, random=0}
  local run, now, typing = M.start(copy), 0, 0
  local lanes, byName = {}, {}
  local function add(name)
    local lane = byName[name]
    if not lane then lane = {name=name}; byName[name] = lane; lanes[#lanes+1] = lane end
    local last = lane[#lane]
    if last and now - last[2] < 0.015 then last[2] = now + 0.02 else lane[#lane+1] = {now, now + 0.02} end
  end
  local io = {held=function() return false end, typing=function() typing = typing - 0.02 return typing > 0 end,
    say=function(s) typing = #s.text * 0.06 end, scroll=function() add("Wheel") end, action=function() add("Action") end}
  local alive = true
  while alive and now < 30 do
    local out = {btn={}, keys={}, mouse={}, stick={}, trig={}, mx=0, my=0}
    -- a wait for a button can't happen here, so show it as a short pause
    local s = copy.steps[run.pc]
    if s and s.type == "waitfor" then
      run.t = run.t + 0.02
      add("Wait")
      if run.t >= 0.3 then run.pc, run.t, run.d = run.pc + 1, 0, nil end
    else
      alive = M.advance(run, out, 0.02, io)
      for n in pairs(out.btn) do add(D.label(n)) end
      for k in pairs(out.keys) do add(D.keyName(k)) end
      for b in pairs(out.mouse) do add("Mouse " .. b) end
      for side in pairs(out.stick) do add(side == "ls" and "Left stick" or "Right stick") end
      for side in pairs(out.trig) do add(D.label(side)) end
      if out.mx ~= 0 or out.my ~= 0 then add("Mouse") end
      if s and s.type == "text" then add("Text") end
    end
    if alive then now = now + 0.02 end
  end
  cache[m] = {sig=sig, lanes=lanes, length=now}
  return lanes, now
end
return M
