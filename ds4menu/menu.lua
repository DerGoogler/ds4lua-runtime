-- The overlay menu. Every screen is a list of rows.
local D = require("ds4menu.data")
local S = require("ds4menu.store")
local Style = require("ds4menu.style")
local Keyboard = require("ds4menu.keyboard")
local Crosshair = require("ds4menu.crosshair")
local Learn = require("ds4menu.learn")
local Lang = require("ds4menu.lang")
local H = require("ds4menu.hud")
local buildPages = require("ds4menu.pages")
local buildMacros = require("ds4menu.macroui")
local Macro = require("ds4menu.macro")
local extra

local M = {}
local A, E
local tabs = {"Profiles","Buttons","Hold actions","Combos","Macros","Sticks","Stick assist","Triggers","Touchpad","Gyro","Aim & motion","Radial wheel","Lights & rumble","Crosshair",
  "Global combos","Messages","Keyboard","Tools","Settings","Controller test"}
local headers = {["Buttons"]="THIS PROFILE", ["Global combos"]="ALL PROFILES"}
local shared = {["Global combos"]=true, ["Messages"]=true, ["Tools"]=true, ["Keyboard"]=true, ["Settings"]=true, ["Controller test"]=true}
local tween = {}
local tab, stack, cursor, scroll = 1, {}, {}, {}
local preview = 0
local focus, testing, leave = "side", false, 0
local was, repeatT, lastState, status = {}, 0, nil, nil

function M.init(app, engine) A, E = app, engine end
local function P() return A.profile() end
local function dirty() A.dirty = true end
local function push(screen) screen.cur, screen.top = 1, 1; stack[#stack+1] = screen end
local function pop() stack[#stack] = nil end

---------------------------------------------------------------- row helpers
local function row(label, value, help, t)
  t = t or {}; t.label, t.value, t.help = label, value, help; return t
end
local function segments(value, list, names)
  if #list < 2 or #list > 3 then return nil end
  local length = 0
  for _, v in ipairs(list) do length = length + #Lang.tr((names and names[v]) or tostring(v)) end
  if length > 44 then return nil end
  local out = {index=1}
  for i, v in ipairs(list) do
    out[i] = (names and names[v]) or tostring(v)
    if v == value then out.index = i end
  end
  return out
end
-- a list that opens under the row; Cross picks, Circle closes
local function openDropdown(items, index, set)
  local screen = {popup=true, dropdown=true, anchor=tween.anchor or 200}
  screen.rows = function()
    local r = {}
    for i, name in ipairs(items) do
      r[i] = row(name, "", nil, {current=i == index, select=function() pop(); set(i) end})
    end
    return r
  end
  push(screen)
  cursor[screen] = math.max(1, index)
end

local function dropdownRow(label, value, help, items, index, set)
  return row(label, value, help, {dropdown=true, select=function() openDropdown(items, index, set) end})
end

local function choice(label, tbl, key, list, names, help)
  local index, items = 1, {}
  for i, v in ipairs(list) do
    items[i] = (names and names[v]) or tostring(v)
    if v == tbl[key] then index = i end
  end
  local value = (names and names[tbl[key]]) or tostring(tbl[key])
  local function set(i) tbl[key] = list[i]; dirty() end
  local parts = segments(tbl[key], list, names)
  if not parts then
    local r = dropdownRow(label, value, help, items, index, set)
    r.field = key
    return r
  end
  -- few short options are all visible, so left and right switch between them
  local function step(d) set((index - 1 + d) % #list + 1) end
  return row(label, value, help, {left=function() step(-1) end, right=function() step(1) end,
    select=function() step(1) end, arrows=true, field=key, segments=parts})
end
local function number(label, tbl, key, lo, hi, step, help, unit)
  local function add(d)
    local v = tbl[key] + d * step
    v = math.max(lo, math.min(hi, math.floor(v / step + 0.5) * step))
    if step % 1 == 0 then v = math.floor(v) end
    tbl[key] = v; dirty()
  end
  local shown = step % 1 == 0 and tostring(math.floor(tbl[key])) or string.format("%.2f", tbl[key])
  local function fmt(v)
    return step % 1 == 0 and tostring(math.floor(v)) or string.format("%.2f", v)
  end
  return row(label, shown .. (unit or ""), help,
    {left=function() add(-1) end, right=function() add(1) end, arrows=true, field=key,
     bar={lo=lo, hi=hi, value=tbl[key], owner=tbl, key=key, min=fmt(lo), max=fmt(hi)}})
end
local function flag(label, tbl, key, help)
  local function f() tbl[key] = not tbl[key]; dirty() end
  -- left switches off, right switches on, cross flips
  local function to(v) if tbl[key] ~= v then f() end end
  return row(label, "", help, {switch=tbl[key] and true or false, owner=tbl, field=key,
    left=function() to(false) end, right=function() to(true) end, select=f, arrows=true})
end

local function describe(b)
  if not b or b.t == "default" then return "Unchanged" end
  local s
  if b.t == "pad" then s = "Pad: " .. D.label(b.b)
  elseif b.t == "key" then
    local n = {}
    for _, k in ipairs(b.keys or {}) do n[#n+1] = D.keyName(k) end
    s = #n > 0 and table.concat(n, " + ") or "No key yet"
  elseif b.t == "mouse" then s = "Mouse " .. b.b
  elseif b.t == "keyboard" then s = "On-screen keyboard"
  elseif b.t == "crosshair" then s = "Show / hide crosshair"
  elseif b.t == "display" then s = "Show / hide input display"
  elseif b.t == "battery" then s = "Show / hide battery"
  elseif b.t == "message" then s = "Say: " .. (A.data.global.messages[b.i] or "?")
  elseif b.t == "wheel" then s = b.d > 0 and "Wheel up" or "Wheel down"
  elseif b.t == "macro" then s = P().macros[b.i] and P().macros[b.i].name or "Missing macro"
  elseif b.t == "profile" then s = "Profile: " .. (b.to == "next" and "next" or b.to == "prev" and "previous" or b.to) .. (b.mode == "hold" and " (while held)" or "")
  else s = "Disabled" end
  if b.turbo then s = s .. ", turbo" end
  if b.toggle then s = s .. ", toggle" end
  return s
end

---------------------------------------------------------------- pickers
local function listScreen(title, items, onPick)
  push({title=title, rows=function()
    local r = {}
    for _, it in ipairs(items) do
      r[#r+1] = row(it.name, "", it.help, {icon=it.icon, select=function() pop(); onPick(it.value); dirty() end})
    end
    return r
  end})
end

local function captureKey(done)
  local ready = {}
  push({kind="capture", title="Press a key on the keyboard",
    hint="Waiting for the keyboard. Press Circle to cancel.",
    tick=function()
      for _, k in ipairs(D.keys) do
        local p = keyboard.isPressed(k.code)
        if not p then ready[k.code] = true
        elseif ready[k.code] then pop(); done(k.code); dirty(); return end
      end
    end})
end

local function pickKey(done)
  local items = {{name="Press it on the keyboard", value=false}}
  for _, k in ipairs(D.keys) do items[#items+1] = {name=k.name, value=k.code} end
  listScreen("Choose a key", items, function(v)
    if v then done(v) else captureKey(done) end
  end)
end

local kinds = {
  {name="Unchanged", value="default"}, {name="Controller button", value="pad"}, {name="Keyboard key or shortcut", value="key"},
  {name="Mouse button", value="mouse"}, {name="Mouse wheel", value="wheel"}, {name="Macro", value="macro"},
  {name="Switch profile", value="profile"}, {name="On-screen keyboard", value="keyboard"},
  {name="Show / hide crosshair", value="crosshair"}, {name="Quick message", value="message"},
  {name="Show / hide input display", value="display"}, {name="Show / hide battery", value="battery"}, {name="Disabled", value="none"},
}

-- choose what an action does; calls set(binding)
local function pickAction(set, noDefault, noMacro)
  local list = {}
  for _, k in ipairs(kinds) do if not (noDefault and k.value == "default") and not (noMacro and k.value == "macro") then list[#list+1] = k end end
  listScreen("What should it do?", list, function(t)
    if t == "default" or t == "none" or t == "keyboard" or t == "crosshair" or t == "display" or t == "battery" then set({t=t})
    elseif t == "message" then
      local items = {}
      for i, m in ipairs(A.data.global.messages) do items[#items+1] = {name=m, value=i} end
      if #items == 0 then status = "Write a message under Messages first." return end
      listScreen("Quick message", items, function(v) set({t="message", i=v}) end)
    elseif t == "pad" then
      local items = {}
      for _, n in ipairs(D.padButtons) do items[#items+1] = {name=D.label(n), value=n, icon=D.icon(n)} end
      listScreen("Controller button", items, function(v) set({t="pad", b=v}) end)
    elseif t == "key" then pickKey(function(k) set({t="key", keys={k}}) end)
    elseif t == "mouse" then
      local items = {}
      for _, v in ipairs({{"Left","left"},{"Right","right"},{"Middle","middle"},{"Button 4","b4"},{"Button 5","b5"}}) do
        items[#items+1] = {name=v[1], value=v[2]}
      end
      listScreen("Mouse button", items, function(v) set({t="mouse", b=v}) end)
    elseif t == "wheel" then
      listScreen("Mouse wheel", {{name="Wheel up", value=1},{name="Wheel down", value=-1}}, function(v) set({t="wheel", d=v}) end)
    elseif t == "macro" then
      local items = {}
      for i, m in ipairs(P().macros) do items[#items+1] = {name=m.name, value=i} end
      if #items == 0 then status = "Record a macro on the Macros tab first." return end
      listScreen("Macro", items, function(v) set({t="macro", i=v}) end)
    else
      local items = {{name="Next profile", value="next"}, {name="Previous profile", value="prev"}}
      for _, p in ipairs(A.data.profiles) do items[#items+1] = {name=p.name, value=p.name} end
      listScreen("Switch to", items, function(v)
        listScreen("Profile switch mode", {
          {name="Switch permanently", value="permanent", help="Change the active profile until another switch."},
          {name="Temporary (while held)", value="hold", help="Use the selected profile only while this button is held."},
        }, function(mode) set({t="profile", to=v, mode=mode}) end)
      end)
    end
  end)
end

local function bindingScreen(input, layer)
  push({title=D.label(input) .. (layer == "shift" and " (while shift is held)" or ""), icon=D.icon(input), rows=function()
    local p = P()
    local e = p.bindings[input] or {}
    local b = e[layer]
    local function set(v)
      p.bindings[input] = p.bindings[input] or {}
      if v and v.t == "default" and layer == "main" then v = nil end
      p.bindings[input][layer] = v; dirty()
    end
    local r = {row("Action", describe(b), "Choose what this input does.", {select=function() pickAction(set) end})}
    if b and b.t == "key" then
      r[#r+1] = row("Add another key", "", "Builds a shortcut such as Ctrl + Shift + Esc. Add modifiers first.", {select=function()
        pickKey(function(k) b.keys[#b.keys+1] = k end)
      end})
    end
    if b and (b.t == "pad" or b.t == "key" or b.t == "mouse" or b.t == "wheel") then
      r[#r+1] = flag("Turbo", b, "turbo", "Repeats while held. Speed is set under Lights & rumble.")
      if b.t ~= "wheel" then r[#r+1] = flag("Toggle", b, "toggle", "Press once to hold, press again to release.") end
    end
    if layer == "main" then
      r[#r+1] = row("Shift action", e.shift and describe(e.shift) or "None",
        "A second action used while the shift button is held. Pick the shift button on the Buttons tab.",
        {select=function() bindingScreen(input, "shift") end, square=function()
          if p.bindings[input] then p.bindings[input].shift = nil; dirty() end end})
    end
    r[#r+1] = row("Reset", "", "Restore the normal behaviour.", {select=function() set(nil); pop() end})
    return r
  end})
end

---------------------------------------------------------------- name entry
local letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_ "
local titleChars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 -.,!?+ÄÖÜäöüß"
local function nameEntry(initial, done, set, limit)
  push({kind="text", title="Name", text=initial, pos=1, done=done, letters=set or letters, limit=limit or 24})
end

local function unique(name, skip)
  local base, n = name, 2
  local function taken()
    for _, p in ipairs(A.data.profiles) do if p ~= skip and p.name == name then return true end end
    return name == "next" or name == "prev"
  end
  while taken() do name = base .. " " .. n; n = n + 1 end
  return name
end

-- keep "switch to profile" actions pointing at the right profile after a rename
local function renameRefs(old, new)
  for _, p in ipairs(A.data.profiles) do
    for _, e in pairs(p.bindings) do
      for _, b in pairs(e) do if b.to == old then b.to = new end end
    end
    for _, c in ipairs(p.combos) do if c.action.to == old then c.action.to = new end end
    for _, h in ipairs(p.holds) do if h.action.to == old then h.action.to = new end end
  end
  for _, c in ipairs(A.data.global.combos) do if c.action.to == old then c.action.to = new end end
end

---------------------------------------------------------------- recorders
local function recordMacro(done)
  local rec = {kind="record", title="Recording macro", hint="Play it on the controller or keyboard. Press PS to stop.",
    t=0, events={}, last="", armed=false}
  rec.tick = function(down, dt)
    local pads, keys = {}, {}
    for _, n in ipairs(D.padButtons) do if n ~= "ps" and down[n] then pads[#pads+1] = n end end
    for _, k in ipairs(D.keys) do if keyboard.isPressed(k.code) then keys[#keys+1] = k.code end end
    local sig = table.concat(pads, ",") .. "|" .. table.concat(keys, ",")
    if not rec.armed then -- wait for the button that started the recording
      rec.armed = sig == "|"
      if down.ps then pop() end
      return
    end
    if #rec.events > 0 then rec.t = rec.t + dt end
    if sig ~= rec.last and (#rec.events > 0 or sig ~= "|") then
      rec.events[#rec.events+1] = {at=rec.t, pads=pads, keys=keys}
    end
    rec.last = sig
    if down.ps or rec.t > 20 or #rec.events > 300 then
      pop()
      if #rec.events > 0 then
        local tail = rec.events[#rec.events]
        local idle = #tail.pads == 0 and #tail.keys == 0
        done(rec.events, (idle and tail.at or rec.t) + 0.03)
      else status = "Nothing was pressed, so nothing was added." end
    end
  end
  push(rec)
end

local function captureCombo(done)
  local c = {kind="capture", title="Hold the combo", hint="Hold two or more buttons, then let go.", best={}, armed=false}
  c.tick = function(down)
    local now = {}
    for _, z in ipairs(D.zones) do if down[z] then now[#now+1] = z end end
    local zone = #now > 0
    for _, n in ipairs(D.padButtons) do
      if down[n] and not (zone and n == "touchpad") then now[#now+1] = n end
    end
    if not c.armed then c.armed = #now == 0; return end
    if #now > #c.best then c.best = now end
    if #now == 0 and #c.best > 0 then
      pop()
      if #c.best > 1 then done(c.best) else status = "A combo needs at least two buttons." end
    end
  end
  push(c)
end

local function calibrate()
  local c = {kind="capture", title="Push the left stick all the way up",
    hint="This teaches the menu which way your controller reads up. Circle skips.", armed=false}
  c.tick = function()
    local y = (lastState.axes.ly or 0)
    if math.abs(y) < 8000 then c.armed = true
    elseif c.armed and math.abs(y) > 24000 then
      A.data.upSign = y > 0 and 1 or -1
      E.upSign = A.data.upSign; dirty(); pop()
      status = "Stick direction saved."
    end
  end
  push(c)
end

---------------------------------------------------------------- pages
local stickModes = {"stick","mouse","wasd","arrows","scroll","off"}
local modeNames = {stick="Controller stick", mouse="Mouse", wasd="W A S D", arrows="Arrow keys", scroll="Scroll wheel", off="Off"}
local outputs = {dualsense="DualSense", edge="DualSense Edge", ds4="DualShock 4", xbox="Xbox 360"}
local effects = {off="Off", feedback="Resistance", weapon="Weapon", vibration="Vibration"}
local colors = D.colors

local pages = {}
local P_shift -- defined with the Settings page

-- small window on top of the current page
local function popup(title, rows, note)
  push({title=title, popup=true, note=note, rows=rows})
end

local function deleteProfile(p)
  local list = A.data.profiles
  popup("Delete " .. p.name .. "?", function()
    return {
      row("Cancel", "", nil, {select=pop}),
      row("Delete", "", nil, {select=function()
        pop()
        local active = list[A.data.active]
        for i, x in ipairs(list) do if x == p then table.remove(list, i) break end end
        A.deleted[#A.deleted+1] = p.name
        A.data.active = math.max(1, math.min(A.data.active, #list))
        for i, x in ipairs(list) do if x == active then A.data.active = i end end
        dirty()
      end}),
    }
  end, "This removes its buttons, macros and combos.")
end

local function profileMenu(p)
  local list = A.data.profiles
  popup(p.name, function()
    return {
      row("Rename", "", nil, {select=function()
        pop()
        nameEntry(p.name, function(n)
          if n == "" then return end
          local new = unique(n, p); renameRefs(p.name, new); A.renamed[#A.renamed+1] = {p.name, new}; Learn.rename(p.name, new); p.name = new; dirty()
        end)
      end}),
      row("Duplicate", "", nil, {select=function()
        pop()
        local c = S.copy(p); c.name = unique(p.name .. " copy")
        for i, x in ipairs(list) do
          if x == p then
            table.insert(list, i + 1, c)
            if A.data.active > i then A.data.active = A.data.active + 1 end
            break
          end
        end
        dirty()
      end}),
      row("Copy settings from", "", nil, {select=function() pop(); extra.copyFrom(p) end}),
      choice("Controller", p, "output", {"dualsense","edge","ds4","xbox"}, outputs),
      row("Delete", "", nil, {select=function()
        pop()
        if #list == 1 then status = "Keep at least one profile." return end
        deleteProfile(p)
      end}),
    }
  end)
end

function pages.Profiles()
  local r, list = {}, A.data.profiles
  for i, p in ipairs(list) do
    r[#r+1] = row(p.name, i == A.data.active and "Loaded" or "", "Cross: load this profile. Square: more options.",
      {options=true,
       select=function() A.data.active = i; dirty(); status = p.name .. " loaded." end,
       square=function() profileMenu(p) end})
  end
  r[#r+1] = row("+  New profile", "", "Starts as a plain passthrough.", {select=function()
    nameEntry("", function(n)
      list[#list+1] = D.newProfile(unique(n ~= "" and n or "Profile")); A.data.active = #list; dirty()
    end)
  end})
  return r
end

function pages.Buttons()
  local p = P()
  local r = {}
  local button, order = P_shift(p)
  r[1], r[2] = button, order
  for _, n in ipairs(D.inputs) do
    local e = p.bindings[n]
    local v = describe(e and e.main)
    if e and e.shift then v = v .. "  /  shift: " .. describe(e.shift) end
    r[#r+1] = row(D.label(n), v, "Cross: change. Square: reset.",
      {icon=D.icon(n), select=function() bindingScreen(n, "main") end, square=function() p.bindings[n] = nil; dirty() end})
  end
  return r
end

local function stickRows(r, c, name, icon)
  r[#r+1] = row(name, "Open settings", "Mode, dead zones, curve and more.", {icon=icon, select=function()
    push({title=name, icon=icon, viz={kind="stick", cfg=c, side=name == "Left stick" and "ls" or "rs"}, rows=function()
      return {
        choice("Acts as", c, "mode", stickModes, modeNames, "What this stick controls."),
        number("Dead zone", c, "deadzone", 0, 0.9, 0.01, "Movement ignored around the centre."),
        number("Anti-dead zone", c, "anti", 0, 0.9, 0.01, "Skips the game's own dead zone."),
        number("Max zone", c, "maxzone", 0.1, 1, 0.01, "Stick travel that already counts as full."),
        number("Max output", c, "maxoutput", 0.1, 1, 0.01, "Upper limit of the output."),
        number("Sensitivity", c, "sens", 0.1, 3, 0.05, "Multiplies the output."),
        number("Curve", c, "curve", 0.5, 4, 0.1, "1 is linear. Higher gives finer aim near the centre."),
        number("Vertical scale", c, "vscale", 0.2, 2, 0.05, "Scales up and down only."),
        number("Rotation", c, "rotate", -180, 180, 1, "Rotates the stick, positive is clockwise.", "°"),
        number("Direction threshold", c, "threshold", 0.1, 0.95, 0.05, "When a direction counts as pressed."),
        flag("Invert X", c, "invertX"), flag("Invert Y", c, "invertY"),
        flag("Square stick", c, "square", "Full values in the corners."),
      }
    end})
  end})
end

function pages.Sticks()
  local p, r = P(), {}
  stickRows(r, p.ls, "Left stick", D.icon("l3"):gsub("%-press", ""))
  stickRows(r, p.rs, "Right stick", D.icon("r3"):gsub("%-press", ""))
  r[#r+1] = flag("Swap sticks", p, "swapSticks", "Applies when both act as controller sticks.")
  r[#r+1] = number("Mouse speed", p.mouse, "speed", 100, 6000, 100, "Pixels per second at full tilt.")
  r[#r+1] = number("Mouse curve", p.mouse, "curve", 1, 4, 0.1, "Higher is more precise for small movements.")
  r[#r+1] = number("Scroll speed", p.mouse, "scroll", 1, 40, 1, "Wheel ticks per second.")
  r[#r+1] = number("Wheel step", p.mouse, "wheel", 1, 120, 1, "Lower this if scrolling jumps too far.")
  return r
end

function pages.Triggers()
  local p, r = P(), {}
  for _, n in ipairs({"l2","r2"}) do
    local c = p[n]
    r[#r+1] = row(D.label(n), "Open settings", "Dead zone, curve, hair trigger and adaptive effect.", {icon=D.icon(n), select=function()
      push({title=D.label(n), icon=D.icon(n), viz={kind="trigger", cfg=c, side=n}, rows=function()
        return {
          number("Dead zone", c, "deadzone", 0, 0.9, 0.01), number("Anti-dead zone", c, "anti", 0, 0.9, 0.01),
          number("Max zone", c, "maxzone", 0.1, 1, 0.01), number("Max output", c, "maxoutput", 0.1, 1, 0.01),
          number("Curve", c, "curve", 0.5, 4, 0.1),
          flag("Hair trigger", c, "hair", "Any pull past the dead zone counts as full."),
          number("Press point", c, "fireAt", 0.05, 0.95, 0.05, "When a remapped trigger counts as pressed."),
          choice("Adaptive effect", c, "effect", {"off","feedback","weapon","vibration"}, effects, "DualSense only. Applied when you close the menu."),
          number("Effect start", c, "start", 0, 9, 1, "Weapon uses 2 to 7."),
          number("Weapon end", c, "stop", 3, 8, 1),
          number("Effect strength", c, "strength", 0, 8, 1),
          number("Vibration frequency", c, "freq", 0, 255, 5),
        }
      end})
    end})
  end
  return r
end

function pages.Touchpad()
  local t = P().touch
  local r = {
    flag("Use as mouse", t, "mouse", "Slide a finger to move the pointer."),
    number("Pointer speed", t, "sens", 0.1, 4, 0.1),
    number("Swipe distance", t, "swipe", 100, 1200, 50, "How far a finger travels to count as a swipe."),
  }
  table.insert(r, 1, flag("Six zones", t, "zones", "Each of the six areas becomes its own button when the pad is clicked."))
  local list = {"swipeUp","swipeDown","swipeLeft","swipeRight"}
  if t.zones then
    table.insert(r, 2, row("Edit zones", "", "Choose what each area does.", {arrow=true, select=function()
      push({kind="zones", title="Touchpad zones", sel=1}) end}))
  else
    table.insert(list, 1, "tpRight"); table.insert(list, 1, "tpLeft")
  end
  for _, n in ipairs(list) do
    local e = P().bindings[n]
    r[#r+1] = row(D.label(n), describe(e and e.main), "Cross: change. Square: reset.",
      {icon=D.icon(n), select=function() bindingScreen(n, "main") end, square=function() P().bindings[n] = nil; dirty() end})
  end
  return r
end

function pages.Gyro()
  local g = P().gyro
  local buttons, names = {}, {}
  for _, n in ipairs(D.padButtons) do buttons[#buttons+1] = n; names[n] = D.label(n) end
  return {
    choice("Gyro controls", g, "mode", {"passthrough","mouse","stick","off"},
      {passthrough="Game motion", mouse="Mouse", stick="Right stick", off="Off"}, "Game motion is not available with Xbox 360 output."),
    choice("Active", g, "activation", {"always","hold","toggle"}, {always="Always", hold="While held", toggle="Press to toggle"}),
    choice("Activation button", g, "button", buttons, names),
    number("Mouse sensitivity", g, "sens", 1, 60, 1, "Pixels per degree."),
    number("Stick range", g, "fullDps", 50, 800, 10, "Turn speed that gives a full stick. Lower is more sensitive."),
    flag("Invert X", g, "invertX"), flag("Invert Y", g, "invertY"),
  }
end


local function comboRows(r, list, scope)
  for i, c in ipairs(list) do
    local n = {}
    for _, b in ipairs(c.buttons) do n[#n+1] = D.label(b) end
    r[#r+1] = row(table.concat(n, " + "), describe(c.action), scope .. " Square: delete.",
      {icon=D.icon(c.buttons[1]), square=function() table.remove(list, i); dirty() end})
  end
end

local function newCombo(list, global)
  captureCombo(function(buttons)
    pickAction(function(a)
      if a.t ~= "default" then list[#list+1] = {buttons=buttons, action=a}; dirty() end
    end, false, global)
  end)
end

function pages.Combos()
  local p = P()
  local r = {row("New combo", "", "Only works while " .. p.name .. " is loaded.", {select=function() newCombo(p.combos) end})}
  comboRows(r, p.combos, "Only in this profile.")
  return r
end

pages["Global combos"] = function()
  local global = A.data.global
  local r = {
    row("New global combo", "", "Works in every profile.", {select=function() newCombo(global.combos, true) end}),
    choice("If both use the same buttons", global, "comboPriority", {"profile", "global"},
      {profile="Profile combo wins", global="Global combo wins"}),
  }
  comboRows(r, global.combos, "Works in every profile.")
  return r
end

local function lightRows()
  local p = P()
  local current = "Custom"
  for _, c in ipairs(colors) do
    if c[2] == p.led.r and c[3] == p.led.g and c[4] == p.led.b then current = c[1] end
  end
  local names, index = {}, 1
  for i, c in ipairs(colors) do
    names[i] = c[1]
    if c[1] == current then index = i end
  end
  local function pick(i)
    local c = colors[i]
    p.led = {r=c[2], g=c[3], b=c[4]}; dirty()
    if E.pad then E.pad.setLed(c[2], c[3], c[4]) end
  end
  return {
    dropdownRow("Lightbar colour", current, "Each profile has its own colour.", names, index, pick),
    number("Red", p.led, "r", 0, 255, 5), number("Green", p.led, "g", 0, 255, 5), number("Blue", p.led, "b", 0, 255, 5),
    number("Player light", p, "player", 1, 4, 1),
    flag("Rumble", p, "rumble", "Game vibration on or off."),
    row("Test rumble", "Hold Cross", "Vibrates while Cross is held.", {rumbleTest=true}),
    number("Turbo interval", p, "turboMs", 20, 500, 10, "One press and release cycle.", " ms"),
  }
end

pages["Lights & rumble"] = function()
  local p, r = P(), lightRows()
  r[#r+1] = choice("Light effect", p.effects, "light", {"solid","breathing","rainbow","trigger"},
    {solid="Solid", breathing="Breathing", rainbow="Colour cycle", trigger="Heats up with R2"}, "Runs while you play.")
  r[#r+1] = number("Effect speed", p.effects, "speed", 0.25, 4, 0.25, nil, "x")
  r[#r+1] = flag("Buzz on profile switch", A.data.global, "switchBuzz", "All profiles. A short rumble when the profile changes.")
  return r
end

local tapNames = {release="Sent on release", now="Sent immediately"}

local function indicatorScreen()
  local c = A.data.ind
  local colorList, names = {}, {"Lightbar"}
  for i = 1, #D.colors + 1 do colorList[i] = i end
  for _, col in ipairs(D.colors) do names[#names+1] = col[1] end
  push({title="Hold indicator", preview=true, shared=true, rows=function()
    return {
      flag("Show indicator", c, "show"),
      number("Show after", c, "delay", 0, 1, 0.05, "Presses shorter than this draw nothing.", " s"),
      number("Ring radius", c, "size", 16, 60, 1), number("Ring width", c, "width", 1, 10, 1),
      choice("Ring colour", c, "color", colorList, names),
      number("Opacity", c, "opacity", 25, 255, 5),
      row("Ring background", c.bg < 0 and "Same as menu" or tostring(c.bg), "", {arrows=true,
        bar={lo=-1, hi=255, value=c.bg, owner=c, key="bg", min="Menu", max="255"},
        left=function() c.bg = c.bg <= 0 and -1 or math.max(0, c.bg - 15); dirty() end,
        right=function() c.bg = c.bg < 0 and 0 or math.min(255, c.bg + 15); dirty() end}),
      number("Position X", c, "x", -900, 900, 5, "From the screen centre."),
      number("Position Y", c, "y", -500, 500, 5, "From the screen centre."),
      row("Reset indicator", "", "", {select=function()
        for key, v in pairs(D.newIndicator()) do c[key] = v end; dirty() end}),
    }
  end})
end

local outputNames = {held="Stays pressed while held", once="Released right away"}

local function holdText(h)
  local s = describe(h.action)
  local t = h.action.t
  if t == "key" or t == "mouse" or t == "pad" or t == "wheel" then
    if h.turbo then s = s .. ", turbo" end
    if h.toggle then s = s .. ", toggle" elseif h.output == "once" and t ~= "wheel" then s = s .. ", once" end
  end
  return s
end

local function holdScreen(h)
  push({title=D.label(h.button) .. " hold", icon=D.icon(h.button), rows=function()
    local t = h.action.t
    local lasting = t == "key" or t == "mouse" or t == "pad"
    local r = {
      row("Action", describe(h.action), "Runs when the button has been held long enough.", {select=function()
        pickAction(function(a) h.action = a end, true) end}),
      number("Hold time", h, "seconds", 0.3, 5, 0.1, "How long to hold.", " s"),
      choice("Short press", h, "tap", {"release","now"}, tapNames,
        "On release keeps the normal press away from the game while you hold."),
    }
    if lasting and not h.toggle then
      r[#r+1] = choice("After it runs", h, "output", {"held","once"}, outputNames,
        "Keep it pressed until you let go, or release it at once even while you keep holding.")
    end
    if t == "wheel" or (lasting and (h.toggle or h.output ~= "once")) then
      r[#r+1] = flag("Turbo", h, "turbo", "Repeats while active. Speed is set under Lights & rumble.")
    end
    if lasting or (t == "wheel" and h.turbo) then
      r[#r+1] = flag("Toggle", h, "toggle", "Hold once to switch it on, hold again to switch it off.")
    end
    r[#r+1] = row("Remove hold action", "", "", {select=function()
      for i, x in ipairs(P().holds) do if x == h then table.remove(P().holds, i) break end end
      dirty(); pop()
    end})
    return r
  end})
end

pages["Hold actions"] = function()
  local p = P()
  local r = {row("New hold action", "", "Hold a button to run a second action.", {select=function()
    local used, items = {}, {}
    for _, h in ipairs(p.holds) do used[h.button] = true end
    local all = {}
    for _, n in ipairs(D.padButtons) do
      if not (p.touch.zones and n == "touchpad") then all[#all+1] = n end
    end
    if p.touch.zones then for _, z in ipairs(D.zones) do all[#all+1] = z end end
    for _, n in ipairs(all) do
      if not used[n] then items[#items+1] = {name=D.label(n), value=n, icon=D.icon(n)} end
    end
    listScreen("Which button?", items, function(button)
      pickAction(function(a)
        local h = {button=button, seconds=1.0, tap="release", output="held", turbo=false, toggle=false, action=a}
        p.holds[#p.holds+1] = h; dirty(); holdScreen(h)
      end, true)
    end)
  end})}
  for i, h in ipairs(p.holds) do
    r[#r+1] = row(D.label(h.button), string.format("%.1f s ", h.seconds) .. holdText(h), "Cross: edit. Square: delete.",
      {icon=D.icon(h.button), select=function() holdScreen(h) end,
       square=function() table.remove(p.holds, i); dirty() end})
  end
  return r
end

local orderNames = {first="Shift first", any="Either order"}
local function shiftRows(p)
  local list, names = {"none"}, {none="None"}
  for _, n in ipairs(D.padButtons) do list[#list+1] = n; names[n] = D.label(n) end
  return choice("Shift button", p, "shiftButton", list, names, "Hold it to use an input's shift action."),
    choice("Shift order", p, "shiftOrder", {"first","any"}, orderNames,
      "Either order: Cross then the shift button also works. The normal action runs until shift is pressed.")
end

P_shift = shiftRows

local function languageRow()
  local ui, g = A.data.ui, A.data.global
  return choice("Language / Sprache", g, "lang", {"en","de"}, {en="English", de="Deutsch"})
end

local function promptRow()
  local ui = A.data.ui
  return choice("Button prompts", ui, "prompts", D.styles, D.styleNames, "Which button pictures and names the menu shows.")
end

local function openRow()
  local ui, g = A.data.ui, A.data.global
  return choice("Open menu with", g, "openCombo", {"file","ps","fnrps","fnlps","psoptions","createoptions"},
      {file="As set in profile.lua", ps="PS", fnrps="Right Fn + PS", fnlps="Left Fn + PS",
       psoptions="PS + " .. D.label("options"), createoptions=D.label("share") .. " + " .. D.label("options")}, "Fn buttons exist only on the DualSense Edge.")
end

function pages.Settings()
  local ui, g = A.data.ui, A.data.global
  return {
    openRow(),
    promptRow(),
    flag("Coloured face buttons", ui, "colored", "PlayStation and Xbox styles only."),
    choice("Accent colour", ui, "accent", {"steam","lightbar"}, {steam="Steam blue", lightbar="Lightbar colour of the profile"}),
    languageRow(),
    row("Run setup again", "", "Language, prompts, menu button and sticks.", {select=function() extra.wizard() end}),
    flag("Animations", ui, "anim", "Sliding highlights and page transitions."),
    row("Hold indicator", "", "The ring shown while a button is held.", {select=indicatorScreen, arrow=true}),
    row("Calibrate stick direction", A.data.upSign and "Done" or "Not done", "Run this if up and down are swapped.", {select=calibrate}),
    flag("Profile popup", g, "popup", "Show the profile name when you switch."),
    number("Popup time", g, "popupTime", 0.5, 6, 0.5, nil, " s"),
    number("Window size", ui, "zoom", 60, 100, 5, "Share of the screen the window may fill.", " %"),
    number("Background", ui, "bg", 80, 255, 5),
  }
end

pages["Controller test"] = function() return {} end

---------------------------------------------------------------- keyboard and crosshair pages
-- shortcuts that work in every profile
local function shortcutRows(r, kind, label, combos, note)
  r[#r+1] = row("Add shortcut", "", "Hold two or more buttons. " .. note,
    {select=function()
      captureCombo(function(buttons) combos[#combos+1] = {buttons=buttons, action={t=kind}}; dirty() end)
    end})
  for i, c in ipairs(combos) do
    if c.action.t == kind then
      local n = {}
      for _, b in ipairs(c.buttons) do n[#n+1] = D.label(b) end
      r[#r+1] = row(label, table.concat(n, " + "), "Square: remove this shortcut.",
        {icon=D.icon(c.buttons[1]), square=function() table.remove(combos, i); dirty() end})
    end
  end
end

pages["Keyboard"] = function()
  local kb = A.data.kb
  local r = {}
  shortcutRows(r, "keyboard", "Shortcut", A.data.global.combos, "Works in every profile.")
  local positions = {"Center","Top left","Top center","Top right","Middle left","Middle right",
    "Bottom left","Bottom center","Bottom right"}
  for _, x in ipairs({
    choice("Layout", kb, "layout", {"QWERTY","QWERTZ","AZERTY"}),
    choice("Open position", kb, "position", positions),
    number("Width", kb, "size", 30, 100, 5, "Share of the screen width.", " %"),
    number("Offset X", kb, "x", -2000, 2000, 10, "The right stick also moves the open keyboard."), number("Offset Y", kb, "y", -2000, 2000, 10),
    flag("Accent page (US International)", kb, "accents", "Needs the US International layout in Windows."),
    row("Preview on screen", "", "Hides the menu so you can see where it opens.", {select=function()
      push({kind="preview", of="keyboard", title="Keyboard preview"}) end}),
    row("Reset keyboard", "", "", {select=function()
      for key, v in pairs(D.newKeyboard()) do kb[key] = v end; dirty() end}),
  }) do r[#r+1] = x end
  return r
end

local crossColors = {{"Green",0,255,0},{"Red",255,40,40},{"Cyan",0,255,255},{"Yellow",255,235,0},
  {"Magenta",255,0,255},{"Orange",255,140,0},{"White",255,255,255},{"Sky",80,190,255}}

local function editCrosshair(fromStyle)
  push({kind="editor", title="Crosshair editor", ed=Crosshair.editor(P().crosshair, fromStyle)})
end

pages["Crosshair"] = function()
  local c = P().crosshair
  local index = 0
  for i, col in ipairs(crossColors) do
    if col[2] == c.r and col[3] == c.g and col[4] == c.b then index = i end
  end
  local colourNames = {}
  for i, col in ipairs(crossColors) do colourNames[i] = col[1] end
  local function pick(i)
    local col = crossColors[i]
    c.r, c.g, c.b = col[2], col[3], col[4]; dirty()
  end
  local r = {
    flag("Show crosshair", c, "on", "Saved per profile."),
    choice("Style", c, "shape", Crosshair.shapes),
    row("Edit custom design", "", "Draw your own with the editor.", {arrow=true, select=function() editCrosshair(false) end}),
    row("Customise this style", "", "Opens the editor starting from the style above. Saving replaces the custom design.",
      {arrow=true, select=function() editCrosshair(true) end}),
    dropdownRow("Colour", index > 0 and crossColors[index][1] or "Custom", "", colourNames, index, pick),
    number("Red", c, "r", 0, 255, 5), number("Green", c, "g", 0, 255, 5), number("Blue", c, "b", 0, 255, 5),
    number("Opacity", c, "a", 25, 255, 5), number("Size", c, "size", 1, 100, 1),
    number("Gap", c, "gap", 0, 60, 1), number("Thickness", c, "thickness", 1, 12, 1),
    flag("Outline", c, "outline"),
    row("Position on screen", c.x .. ", " .. c.y, "Move it with the D-pad over the game.", {select=function()
      push({kind="preview", of="crosshair", title="Crosshair position"}) end}),
  }
  shortcutRows(r, "crosshair", "Show / hide", P().combos, "For this profile only.")
  r[#r+1] = row("Reset crosshair", "", "Keeps your custom design.", {select=function()
    local design = c.design
    for key, v in pairs(D.newProfile("x").crosshair) do c[key] = v end
    c.design = design; dirty()
  end})
  return r
end

---------------------------------------------------------------- stick assist
local function assistScreen(side, label)
  push({title=label, rows=function()
    local p = P()
    local cfg = p.assist[side]
    local d = Learn.get(p.name, side)
    local f, sum = Learn.params(cfg, d), Learn.summary(d)
    local names = {}
    for _, k in ipairs(Learn.order) do names[k] = Learn.info[k][1] end
    local preset = choice("Preset", cfg, "preset", Learn.order, names, Learn.info[cfg.preset][2])
    -- changing one value by hand starts from what is in effect now
    local function custom()
      if cfg.preset == "custom" then return end
      for k, v in pairs(D.newAssist()) do
        if k ~= "preset" then if f[k] == nil then cfg[k] = v else cfg[k] = f[k] end end
      end
      cfg.preset = "custom"
    end
    local shown = {}
    for k, v in pairs(D.newAssist()) do if f[k] == nil then shown[k] = v else shown[k] = f[k] end end
    local function tune(r, key)
      local function wrapped(fn)
        if not fn then return nil end
        return function()
          custom()
          shown[key] = cfg[key]
          fn()
          cfg[key] = shown[key]; dirty()
        end
      end
      r.left, r.right, r.select = wrapped(r.left), wrapped(r.right), wrapped(r.select)
      if r.switch ~= nil then r.owner = cfg end
      if r.bar then r.bar.owner = cfg end
      return r
    end
    local function info(name, value) return row(name, value, "Learned from your own input. Read only.") end
    return {
      preset,
      tune(flag("Drift correction", shown, "center", "Uses the learned centre of the stick."), "center"),
      tune(flag("Full reach", shown, "reach", "Stretches directions that never reach the edge."), "reach"),
      tune(number("Anti-flick time", shown, "snapback", 0, 200, 10, "Blocks the bounce after letting go.", " ms"), "snapback"),
      tune(number("Anti-slip angle", shown, "axisLock", 0, 30, 1, "Snaps to straight up, down, left or right.", "°"), "axisLock"),
      tune(number("Precision", shown, "precision", 0, 1, 0.05, "Slows the stick near the centre."), "precision"),
      tune(number("Smoothing", shown, "smooth", 0, 1, 0.05, "Steadies slow movement. Adds a little delay."), "smooth"),
      tune(number("Jitter filter", shown, "jitter", 0, 0.08, 0.005, "Ignores tiny shakes."), "jitter"),
      tune(number("Flick boost", shown, "boost", 0, 0.5, 0.05, "Extra output during fast flicks."), "boost"),
      info("Data collected", string.format("%d%%", math.floor(sum.confidence * 100))),
      info("Centre drift", string.format("%.1f%%", sum.drift * 100)),
      info("Suggested dead zone", string.format("%.2f", sum.deadzone)),
      info("Suggested max zone", string.format("%.2f", sum.maxzone)),
      info("Bounces on release", string.format("%d%%", math.floor(sum.snapRate * 100))),
      info("Flicks seen", tostring(d.flicks)),
      row("Copy suggestions to stick settings", "", "Writes the dead zone and max zone to the Sticks page.", {select=function()
        if sum.confidence < 0.2 then status = "Not enough data yet. Play a while first." return end
        p[side].deadzone = math.floor(sum.deadzone * 100 + 0.5) / 100
        p[side].maxzone = math.floor(sum.maxzone * 100 + 0.5) / 100
        dirty(); status = "Suggestions copied."
      end}),
      row("Forget what was learned", "", "Deletes the data for this stick.", {select=function()
        popup("Forget learned data?", function()
          return {row("Cancel", "", nil, {select=pop}),
            row("Delete", "", nil, {select=function() pop(); Learn.reset(P().name, side); Learn.save() end})}
        end, "This cannot be undone.")
      end}),
    }
  end})
end

pages["Stick assist"] = function()
  local p = P()
  local r = {flag("Learn from my input", A.data.global, "learn",
    "All profiles. Watches the sticks while you play and saves to ds4menu-learned.lua.")}
  for _, v in ipairs({{"ls","Left stick",D.file("l-stick")}, {"rs","Right stick",D.file("r-stick")}}) do
    local info = Learn.info[p.assist[v[1]].preset]
    r[#r+1] = row(v[2], info[1], info[2], {icon=v[3], select=function() assistScreen(v[1], v[2]) end})
  end
  return r
end

---------------------------------------------------------------- input
do
  local newPages
  local ui = {
    row=row, choice=choice, number=number, flag=flag, push=push, pop=pop, popup=popup, dirty=dirty, P=P,
    describe=describe, pickAction=pickAction, pickKey=pickKey, listScreen=listScreen, captureCombo=captureCombo,
    textEntry=nameEntry, calibrate=calibrate, titleChars=titleChars, dropdownRow=dropdownRow, record=recordMacro,
    cursorOf=function(sc) return cursor[sc] or 1 end, setCursor=function(sc, i) cursor[sc] = i end, languageRow=languageRow, promptRow=promptRow, openRow=openRow,
    app=function() return A end, state=function() return lastState or state end,
    status=function(msg) status = msg end, resetCursor=function(sc) cursor[sc], scroll[sc] = 1, 1 end,
  }
  newPages, extra = buildPages(ui)
  newPages.Macros = buildMacros(ui)
  for name, fn in pairs(newPages) do pages[name] = fn end
end
M.describe = describe
-- jump to a section of the sidebar (used by tests and handy for shortcuts)
function M.goto_(name)
  for i, t in ipairs(tabs) do if t == name then tab, focus, stack = i, "side", {} end end
end

local function close()
  if M.rumble and M.rumble > 0 and E.pad then pcall(E.pad.setVibration, 0, 0) end
  M.rumble = 0
  stack, testing = {}, false
  A.close()
end

function M.requestClose()
  local top = stack[#stack]
  if top and top.confirm then return end
  if not A.changed() then close() return end
  push({title="Save your changes?", popup=true, confirm=true, note="You changed settings in this menu.", rows=function()
    return {
      row("Save and close", "", nil, {select=close}),
      row("Discard changes", "", nil, {select=function() A.discard(); close() end}),
      row("Keep editing", "", nil, {select=pop}),
    }
  end})
end

-- true while a screen needs the PS button for itself
function M.busy()
  local top = stack[#stack]
  local own = {record=true, capture=true, editor=true, preview=true}
  return testing or (top ~= nil and own[top.kind] == true)
end

function M.open(down)
  stack, status = {}, nil
  focus, testing = "side", false
  tween = {}
  was = {}
  for k, v in pairs(down) do was[k] = v end
  if not A.data.global.setupDone then extra.wizard()
  elseif not A.data.upSign then calibrate() end
end

local function current()
  local s = stack[#stack]
  if s then return s, s.rows and s.rows() end
  return nil, pages[tabs[tab]]()
end

function M.update(s, down, dt)
  lastState = s
  preview = (preview + dt) % 2
  local ly = (s.axes.ly or 0) * E.upSign
  local lx = s.axes.lx or 0
  local graph = stack[#stack] and stack[#stack].viz
  if graph then lx, ly = 0, 0 end
  local held = {
    up = down.dpadUp or ly > 20000, down = down.dpadDown or ly < -20000,
    left = down.dpadLeft or lx < -20000, right = down.dpadRight or lx > 20000,
    cross=down.cross, circle=down.circle, square=down.square, triangle=down.triangle,
    l1=down.l1, r1=down.r1, ps=down.ps, options=down.options,
  }
  local hit = {}
  for k, v in pairs(held) do if v and not was[k] then hit[k] = true end end
  local dirHeld = held.up or held.down or held.left or held.right
  if hit.up or hit.down or hit.left or hit.right then repeatT = 0.35
  elseif dirHeld then
    repeatT = repeatT - dt
    if repeatT <= 0 then
      repeatT = 0.08
      hit.up, hit.down, hit.left, hit.right = held.up, held.down, held.left, held.right
    end
  end
  was = held

  local screen = stack[#stack]
  if screen and screen.kind == "zones" then
    local col, line = (screen.sel - 1) % 3, math.floor((screen.sel - 1) / 3)
    if hit.left then col = (col - 1) % 3 end
    if hit.right then col = (col + 1) % 3 end
    if hit.up or hit.down then line = 1 - line end
    screen.sel = line * 3 + col + 1
    local zone = D.zones[screen.sel]
    if hit.cross then bindingScreen(zone, "main")
    elseif hit.square then P().bindings[zone] = nil; dirty()
    elseif hit.circle then pop()
    elseif hit.ps then M.requestClose() end
    return
  end
  if screen and screen.kind == "editor" then
    if screen.ed:update(hit, held) == "close" then pop(); dirty() end
    return
  end
  if screen and screen.kind == "preview" then
    if hit.circle or hit.cross or hit.ps then pop() return end
    if screen.of == "keyboard" then
      local kb = A.data.kb
      local rx, ry = (s.axes.rx or 0) / 32767, (s.axes.ry or 0) * E.upSign / 32767
      if math.abs(rx) < 0.25 then rx = (hit.right and 1 or 0) - (hit.left and 1 or 0) end
      if math.abs(ry) < 0.25 then ry = (hit.up and 1 or 0) - (hit.down and 1 or 0) end
      local step = math.max(0, dt) * 600
      if hit.up or hit.down or hit.left or hit.right then step = 20 end
      if rx ~= 0 or ry ~= 0 then
        kb.x, kb.y = math.floor(kb.x + rx * step + 0.5), math.floor(kb.y - ry * step + 0.5)
        dirty()
      end
    end
    if screen.of == "battery" then
      local c = A.data.battery
      local dx = (hit.right and 10 or 0) - (hit.left and 10 or 0)
      local dy = (hit.down and 10 or 0) - (hit.up and 10 or 0)
      if c.corner == "topright" or c.corner == "bottomright" then dx = -dx end
      if c.corner == "bottomleft" or c.corner == "bottomright" then dy = -dy end
      c.x, c.y = math.max(0, c.x + dx), math.max(0, c.y + dy)
      if hit.square then c.x, c.y = 30, 30 end
      if dx ~= 0 or dy ~= 0 or hit.square then dirty() end
    end
    if screen.of == "display" then
      local c = A.data.display
      c.x = math.max(0, c.x + ((hit.right and 1 or 0) - (hit.left and 1 or 0)) * 20)
      c.y = math.max(0, c.y + ((hit.up and 1 or 0) - (hit.down and 1 or 0)) * 20)
      if hit.square then c.x, c.y = 30, 30 end
      dirty()
    end
    if screen.of == "crosshair" then
      local c = P().crosshair
      c.x = c.x + (hit.right and 1 or 0) - (hit.left and 1 or 0)
      c.y = c.y + (hit.down and 1 or 0) - (hit.up and 1 or 0)
      if hit.square then c.x, c.y = 0, 0 end
      dirty()
    end
    return
  end
  if screen and screen.kind == "record" then screen.tick(down, dt); return end
  if screen and screen.kind == "capture" then
    if hit.circle and screen.title ~= "Hold the combo" then pop() return end
    if hit.ps then pop() return end
    screen.tick(down, dt); return
  end
  if screen and screen.kind == "text" then
    local letters = screen.letters
    local n = #letters
    if hit.left then screen.pos = (screen.pos - 2) % n + 1 end
    if hit.right then screen.pos = screen.pos % n + 1 end
    if hit.up then screen.pos = (screen.pos - 14) % n + 1 end
    if hit.down then screen.pos = (screen.pos + 12) % n + 1 end
    if hit.cross and #screen.text < screen.limit then screen.text = screen.text .. letters:sub(screen.pos, screen.pos) end
    if hit.square then screen.text = screen.text:sub(1, -2) end
    if hit.options then pop(); screen.done((screen.text:match("^%s*(.-)%s*$")))
    elseif hit.circle then pop() end
    return
  end

  if testing then
    -- every button is being tested, so leaving takes a held Circle
    leave = down.circle and leave + dt or 0
    if leave >= 0.8 then testing = false end
    return
  end
  if hit.ps then M.requestClose() return end
  if not screen then
    if hit.l1 then tab = (tab - 2) % #tabs + 1; status = nil end
    if hit.r1 then tab = tab % #tabs + 1; status = nil end
    if focus == "side" then
      if hit.up then tab = (tab - 2) % #tabs + 1; status = nil end
      if hit.down then tab = tab % #tabs + 1; status = nil end
      if hit.circle then M.requestClose()
      elseif hit.cross or hit.right then
        if tabs[tab] == "Controller test" then
          if hit.cross then testing, leave = true, 0 end
        else focus = "page" end
      end
      return
    end
    if tabs[tab] == "Controller test" then focus = "side" return end
  end
  local sc, rows = current()
  local key = sc or tabs[tab]
  local n = #rows
  local i = math.max(1, math.min(cursor[key] or 1, math.max(n, 1)))
  if n > 0 then
    if hit.up then i = (i - 2) % n + 1; status = nil end
    if hit.down then i = i % n + 1; status = nil end
    -- long lists: left / right jump a page
    if sc and not rows[i].arrows and not rows[i].dropdown and #rows > 10 then
      if hit.left then i = math.max(1, i - 10) end
      if hit.right then i = math.min(n, i + 10) end
    end
  end
  cursor[key] = i
  local r = rows[i]
  if sc and sc.l1 and (hit.l1 or hit.r1) then
    if hit.l1 then sc.l1() else sc.r1() end
    return
  end
  if sc and sc.options and hit.options then sc.options() return end
  if not sc and hit.left and not (r and r.arrows) then focus = "side" return end
  if r and r.rumbleTest and E.pad then
    local v = down.cross and 200 or 0
    if v ~= M.rumble then pcall(E.pad.setVibration, v, v); M.rumble = v end
  elseif M.rumble and M.rumble > 0 and E.pad then
    pcall(E.pad.setVibration, 0, 0); M.rumble = 0
  end
  if hit.circle then
    if sc and sc.back then sc.back() return end
    if sc then pop() else focus = "side" end
    return
  end
  if not r then return end
  if hit.cross and r.select then r.select()
  elseif hit.left and r.left and r.arrows then r.left()
  elseif hit.right and r.right and r.arrows then r.right()
  elseif hit.square and r.square then r.square()
  elseif hit.triangle and r.triangle then r.triangle() end
end

---------------------------------------------------------------- drawing
local k, ox, oy = 1, 0, 0
local white, muted = {244,245,248}, {143,152,160}
local card, cardOn, track = {34,39,47}, {61,68,80}, {68,74,83}
local bold = "Segoe UI Semibold"
local anim, lastDraw = setmetatable({}, {__mode="k"}), nil

local function C(c, a) overlay.color(c[1], c[2], c[3], a or 255) end
local function X(x) return math.floor(ox + x*k + 0.5) end
local function Y(y) return math.floor(oy + y*k + 0.5) end
local function S(v) return math.max(1, math.floor(v*k + 0.5)) end
local function round(x, y, w, h, r, c, a)
  if r < math.min(w, h) / 2 - 1 then r = math.min(r, 3) end -- cards are square, pills stay round
  Style.round(X(x), Y(y), S(w), S(h), S(r), c[1], c[2], c[3], a)
end
local function dot(x, y, d, c, a) C(c, a); overlay.fillEllipse(X(x), Y(y), S(d), S(d)) end
local function text(x, y, s, size, col, font)
  if s == "" then return end
  C(col or white)
  overlay.text(X(x), Y(y), Lang.tr(s), size*k, font or "Segoe UI")
end
local function width(s, size, font) return (overlay.measureText(Lang.tr(s), size*k, font or "Segoe UI")) / k end
local function fit(s, size, max) return Style.fit(s, size*k, max*k) end
local function icon(path, x, y, size)
  if path then overlay.image(path, X(x), Y(y), S(size), S(size)) end
end

-- on/off switch; the knob slides towards its new side
local function switch(x, y, r, accent, step)
  local goal = r.switch and 1 or 0
  local per = anim[r.owner]
  if not per then per = {}; anim[r.owner] = per end
  local t = per[r.field] or goal
  if t < goal then t = math.min(goal, t + step) else t = math.max(goal, t - step) end
  per[r.field] = t
  local col = {}
  for i = 1, 3 do col[i] = math.floor(track[i] + (accent[i] - track[i]) * t + 0.5) end
  round(x, y, 42, 22, 11, col)
  dot(x - 2 + 22*t, y - 1, 24, white)
end

-- eased value moving towards target; jumps straight there when animations are off
local frame = 0
local function ease(id, target, from, speed)
  local v = tween[id]
  if not A.data.ui.anim then v = target
  else
    if v == nil then v = from or target end
    v = v + (target - v) * (1 - math.exp(-frame * (speed or 18)))
    if math.abs(target - v) < 0.004 * math.max(1, math.abs(target)) then v = target end
  end
  tween[id] = v
  return v
end

local function drawZones(screen, accent)
  local x0, y0, cw, ch = 294, 110, 282, 232
  local tp = lastState and lastState.touchpad
  local under = tp and tp.active and tp.x and D.zoneAt(tp.x, tp.y)
  for i, z in ipairs(D.zones) do
    local x, y = x0 + ((i-1) % 3) * cw, y0 + math.floor((i-1) / 3) * ch
    round(x + 3, y + 3, cw - 6, ch - 6, 16, under == z and cardOn or card)
  end
  local col, line = (screen.sel - 1) % 3, math.floor((screen.sel - 1) / 3)
  local hx = ease("zx", x0 + col * cw, nil, 22)
  local hy = ease("zy", y0 + line * ch, nil, 22)
  round(hx + 3, hy + 3, cw - 6, ch - 6, 16, accent)
  round(hx + 6, hy + 6, cw - 12, ch - 12, 13, cardOn)
  for i, z in ipairs(D.zones) do
    local x, y = x0 + ((i-1) % 3) * cw, y0 + math.floor((i-1) / 3) * ch
    local e = P().bindings[z]
    local action = describe(e and e.main)
    if not (e and e.main) then action = "Normal click" end
    text(x + 24, y + 26, D.zoneNames[i], 15, muted)
    text(x + 24, y + ch/2 - 8, fit(action, 19, cw - 46), 19)
    if e and e.shift then text(x + 24, y + ch/2 + 24, fit("Shift: " .. describe(e.shift), 14, cw - 46), 14, muted) end
  end
  if under then dot(x0 + tp.x / 1920 * cw * 3 - 9, y0 + tp.y / 1080 * ch * 2 - 9, 18, white) end
end

-- slider with the lowest value in front, the highest behind, gliding to new values
local function slider(y, r, on, accent)
  local b = r.bar
  local per = anim[b.owner]
  if not per then per = {}; anim[b.owner] = per end
  local id = "bar:" .. b.key
  local v = per[id] or b.value
  if A.data.ui.anim then v = v + (b.value - v) * (1 - math.exp(-frame * 16)) else v = b.value end
  if math.abs(b.value - v) < (b.hi - b.lo) * 0.002 then v = b.value end
  per[id] = v
  local x, w = 816, 230
  local function at(value) return x + w * math.max(0, math.min(1, (value - b.lo) / (b.hi - b.lo))) end
  text(x - 14 - width(b.min, 13), y + 21, b.min, 13, muted)
  text(x + w + 14, y + 21, b.max, 13, muted)
  round(x, y + 27, w, 6, 3, track)
  -- ranges around zero fill outwards from the middle
  local from = at(b.lo < -1 and 0 or b.lo)
  local to = at(v)
  local left, size = math.min(from, to), math.abs(to - from)
  if size >= 4 then round(left, y + 27, size, 6, 3, accent) end
  dot(to - 11, y + 19, 22, white)
  local value = r.value
  if value == "Same as menu" then value = "Menu" end
  local room = x - 30 - width(b.min, 13)
  text(room - width(value, 16), y + 19, value, 16, on and white or muted)
  return room - width(value, 16)
end

local function line(x1, y1, x2, y2, color, alpha, w)
  C(color, alpha)
  overlay.lineWidth(S(w or 2))
  overlay.line(X(x1), Y(y1), X(x2), Y(y2))
  overlay.lineWidth(1)
end

local function circle(cx, cy, radius, color, alpha, w)
  if radius < 1 then return end
  C(color, alpha)
  overlay.lineWidth(S(w or 2))
  overlay.ellipse(X(cx - radius), Y(cy - radius), S(radius * 2), S(radius * 2))
  overlay.lineWidth(1)
end

local function area(x, y, w, h, color, alpha)
  if w < 1 or h < 1 then return end
  C(color, alpha)
  overlay.fillRect(X(x), Y(y), S(w), S(h))
end

-- input to output plot; fn maps 0..1 to 0..1
local function curve(x, y, w, h, fn, accent)
  area(x, y, w, h, {17,21,27})
  for i = 1, 3 do
    line(x + w*i/4, y, x + w*i/4, y + h, {40,44,56}, 255, 1)
    line(x, y + h*i/4, x + w, y + h*i/4, {40,44,56}, 255, 1)
  end
  line(x, y + h, x + w, y, {90,96,112}, 160, 1)   -- 1 : 1 for comparison
  local px, py
  for i = 0, 48 do
    local nx, ny = x + w * i / 48, y + h - h * fn(i / 48)
    if px then line(px, py, nx, ny, accent, 255, 3) end
    px, py = nx, ny
  end
end

local yellow = {255, 205, 60}

local function drawStickViz(viz, key, accent)
  local c, s = viz.cfg, lastState or state
  local rawX = s.axes[viz.side == "ls" and "lx" or "rx"] or 0
  local rawY = s.axes[viz.side == "ls" and "ly" or "ry"] or 0
  local x, y = rawX / 32767, rawY * E.upSign / 32767
  local m = math.min(1, math.sqrt(x*x + y*y))
  -- the radial response on its own, without rotation, inversion or shape
  local plain = setmetatable({rotate=0, invertX=false, invertY=false, square=false, vscale=1}, {__index=c})
  local function response(v) return (E.stick(v * 32767, 0, plain)) end
  local function on(name) return key == name end

  round(294, 96, 846, 232, 16, card)
  -- 1: response curve
  local gx, gy, gw, gh = 312, 130, 250, 168
  text(gx, 104, "Input → Output", 14, muted)
  curve(gx, gy, gw, gh, response, accent)
  area(gx, gy, gw * c.deadzone, gh, {255,80,80}, on("deadzone") and 130 or 45)
  area(gx + gw * c.maxzone, gy, gw * (1 - c.maxzone), gh, {80,220,140}, on("maxzone") and 130 or 45)
  if on("anti") or c.anti > 0 then line(gx, gy + gh - gh*c.anti, gx + gw, gy + gh - gh*c.anti, yellow, on("anti") and 255 or 120, on("anti") and 3 or 1) end
  if on("maxoutput") or c.maxoutput < 1 then line(gx, gy + gh - gh*c.maxoutput, gx + gw, gy + gh - gh*c.maxoutput, white, on("maxoutput") and 255 or 110, on("maxoutput") and 3 or 1) end
  dot(gx + gw*m - 6, gy + gh - gh*math.min(1, response(m)) - 6, 12, white)
  text(gx, 302, "Red: dead zone   Green: max zone", 12, muted)

  -- 2: where the thumb is, with the zones drawn on the stick's travel
  local cx, cy, R = 668, 214, 84
  text(cx - R, 104, "Stick travel", 14, muted)
  dot(cx - R, cy - R, R*2, {17,21,27})
  circle(cx, cy, R * c.maxzone, {80,220,140}, on("maxzone") and 255 or 130, on("maxzone") and 4 or 2)
  if c.deadzone > 0 then dot(cx - R*c.deadzone, cy - R*c.deadzone, R*2*c.deadzone, {255,80,80}, on("deadzone") and 190 or 80) end
  if on("threshold") then circle(cx, cy, R * c.threshold, yellow, 255, 3) end
  line(cx - R, cy, cx + R, cy, {60,66,80}, 180, 1)
  line(cx, cy - R, cx, cy + R, {60,66,80}, 180, 1)
  dot(cx + x*R - 7, cy - y*R - 7, 14, white)
  text(cx - R, 302, "White: your stick", 12, muted)

  -- 3: what the game gets when the stick is rolled around its edge
  local ox2 = 908
  text(ox2 - R, 104, "Output shape", 14, muted)
  dot(ox2 - R, cy - R, R*2, {17,21,27})
  circle(ox2, cy, R, {70,76,92}, 255, 1)
  local shapeOn = on("square") or on("vscale") or on("rotate") or on("sens")
  local px, py
  for i = 0, 40 do
    local a = i / 40 * 2 * math.pi
    local ax, ay = E.stick(math.cos(a) * 32767, math.sin(a) * E.upSign * 32767, c)
    local nx, ny = ox2 + ax*R, cy - ay*R
    if px then line(px, py, nx, ny, accent, 255, shapeOn and 4 or 2) end
    px, py = nx, ny
  end
  -- where "push up" ends up
  local ux, uy = E.stick(0, E.upSign * 32767, c)
  line(ox2, cy, ox2 + ux*R, cy - uy*R, yellow, (on("rotate") or on("invertY")) and 255 or 150, 2)
  local outX, outY = E.stick(rawX, rawY, c)
  dot(ox2 + outX*R - 7, cy - outY*R - 7, 14, accent)
  text(ox2 - R, 302, "Yellow: pushing up", 12, muted)
  text(1016, 130, "Output", 13, muted)
  text(1016, 150, string.format("X %+.2f", outX), 17)
  text(1016, 174, string.format("Y %+.2f", outY), 17)
end

-- live preview of the chosen controller
local function drawPadViz()
  local c = A.data.display
  round(294, 96, 850, 232, 3, card)
  local kind = H.padType(c)
  H.pad(kind, X(554), Y(104), 330*k, lastState or state, P().led, E.upSign, 1)
  text(312, 108, H.padNames[kind], 17)
  text(312, 134, "Press anything to test it.", 13, muted)
end

-- the macro as bars over time, one line per button it uses
local function drawMacroViz(sc, selected, accent)
  local lanes, length = Macro.timeline(sc.viz.m)
  round(294, 90, 850, 176, 3, card)
  text(312, 98, "Timeline", 14, muted)
  local total = string.format("%.2f s", length)
  text(1126 - width(total, 14), 98, total, 14, muted)
  local x0, w = 446, 680
  local span = math.max(length, 0.2)
  local shown = math.min(#lanes, 6)
  for i = 1, shown do
    local lane, y = lanes[i], 120 + (i - 1) * 23
    text(312, y, fit(lane.name, 13, 126), 13)
    round(x0, y + 4, w, 10, 2, {23,29,37})
    for _, bar in ipairs(lane) do
      local a, b = math.min(bar[1], span), math.min(bar[2], span)
      round(x0 + w * a / span, y + 2, math.max(3, w * (b - a) / span), 14, 2, accent)
    end
  end
  if #lanes == 0 then text(x0, 160, "Add a step to see it here.", 15, muted) end
  if #lanes > shown then text(312, 250, "+" .. (#lanes - shown), 12, muted) end
  if sc.previewAt then
    sc.previewAt = sc.previewAt + frame
    if sc.previewAt > length then sc.previewAt = nil
    else
      C({244,245,248}); overlay.fillRect(X(x0 + w * sc.previewAt / span), Y(116), S(2), S(140))
    end
  end
end

local function drawTriggerViz(viz, key, accent)
  local c, s = viz.cfg, lastState or state
  local raw = s.triggers[viz.side] or 0
  local out = E.trigger(raw, c)
  local function on(name) return key == name end
  round(294, 96, 846, 232, 16, card)
  local gx, gy, gw, gh = 312, 130, 280, 168
  text(gx, 104, "Input → Output", 14, muted)
  curve(gx, gy, gw, gh, function(v) return E.trigger(v * 255, c) / 255 end, accent)
  area(gx, gy, gw * c.deadzone, gh, {255,80,80}, on("deadzone") and 130 or 45)
  area(gx + gw * c.maxzone, gy, gw * (1 - c.maxzone), gh, {80,220,140}, on("maxzone") and 130 or 45)
  if on("anti") or c.anti > 0 then line(gx, gy + gh - gh*c.anti, gx + gw, gy + gh - gh*c.anti, yellow, on("anti") and 255 or 120, on("anti") and 3 or 1) end
  if on("maxoutput") or c.maxoutput < 1 then line(gx, gy + gh - gh*c.maxoutput, gx + gw, gy + gh - gh*c.maxoutput, white, on("maxoutput") and 255 or 110, on("maxoutput") and 3 or 1) end
  line(gx + gw*c.fireAt, gy, gx + gw*c.fireAt, gy + gh, yellow, on("fireAt") and 255 or 90, on("fireAt") and 3 or 1)
  dot(gx + gw*raw/255 - 6, gy + gh - gh*out/255 - 6, 12, white)
  text(gx, 302, "Red: dead zone   Green: max zone", 12, muted)

  local function meter(x, label, value, color)
    text(x, 104, label, 14, muted)
    area(x, 130, 44, 168, {17,21,27})
    area(x, 298 - 168*value, 44, 168*value, color)
    text(x, 302, string.format("%d%%", math.floor(value * 100 + 0.5)), 13)
  end
  meter(624, "Pull", raw / 255, muted)
  meter(696, "Output", out / 255, accent)
  line(624, 298 - 168*c.fireAt, 668, 298 - 168*c.fireAt, yellow, on("fireAt") and 255 or 140, 2)

  -- adaptive effect: the ten positions of the trigger's travel
  text(776, 104, "Adaptive effect", 14, muted)
  local first, last = c.start, 9
  if c.effect == "weapon" then
    first = math.max(2, math.min(7, c.start))
    last = math.max(first + 1, math.min(8, c.stop))
  end
  local active = c.effect ~= "off" and c.strength > 0 and (c.effect ~= "vibration" or c.freq > 0)
  for i = 0, 9 do
    local x = 776 + i * 34
    local h = 120 * c.strength / 8
    area(x, 150, 30, 120, {17,21,27})
    if active and i >= first and i <= last then
      area(x, 270 - h, 30, h, accent, (on("start") or on("stop") or on("strength")) and 255 or 180)
    end
    text(x + 10, 276, tostring(i), 12, muted)
  end
  local pos = 776 + math.min(9.99, raw / 255 * 10) * 34
  line(pos, 140, pos, 272, white, 200, 2)
  local names = {off="Off", feedback="Resistance", weapon="Weapon", vibration="Vibration"}
  text(776, 302, names[c.effect], 13, muted)
end

-- control hints ("Cross: ...") stay in the footer; rows only carry real descriptions
local function described(r)
  local h = r.help
  return h ~= nil and h ~= "" and not h:find("^Cross:") and not h:find("^Square:") and not h:find("^Step ")
end

local function chevron(x, y, color)
  C(color)
  overlay.lineWidth(S(2))
  overlay.line(X(x - 5), Y(y - 3), X(x), Y(y + 3))
  overlay.line(X(x), Y(y + 3), X(x + 5), Y(y - 3))
  overlay.lineWidth(1)
end

-- one settings row: name and description on the left, its control on the right
local function drawRow(r, y, on, accent, step)
  local x = 312
  if r.icon then icon(r.icon, x - 2, y + 13, 34); x = x + 46 end
  local right = 1126
  local labelRoom = right - x
  if r.bar then
    labelRoom = slider(y, r, on, accent) - x - 16
  elseif r.switch ~= nil then
    switch(1082, y + 19, r, accent, step)
    labelRoom = 1060 - x
  elseif r.options and on then
    local v = r.value or ""
    round(1006, y + 13, 120, 34, 3, {80,87,100})
    icon(D.icon("square"), 1016, y + 18, 24)
    text(1046, y + 20, "Options", 15)
    text(990 - width(v, 15), y + 20, v, 15, accent)
    labelRoom = 930 - x
  elseif r.arrow then
    round(right - 56, y + 13, 56, 34, 3, on and {80,87,100} or {52,58,68})
    text(right - 33, y + 16, "›", 22)
    labelRoom = right - 72 - x
  elseif r.segments then
    local total, sizes = 0, {}
    for i, name in ipairs(r.segments) do sizes[i] = width(name, 14) + 28; total = total + sizes[i] end
    if total > 500 then
      r.segments = nil
      return drawRow(r, y, on, accent, step)
    end
    local sx = right - total
    round(sx - 3, y + 12, total + 6, 36, 3, {30,34,41})
    for i, name in ipairs(r.segments) do
      local chosen = i == r.segments.index
      if chosen then round(sx, y + 15, sizes[i], 30, 2, accent) end
      text(sx + 14, y + 21, name, 14, chosen and white or {184,188,191})
      sx = sx + sizes[i]
    end
    labelRoom = right - total - 16 - x
  elseif (r.value or "") ~= "" then
    local v = fit(r.value, 16, 400)
    local w = width(v, 16)
    if r.arrows or r.dropdown then -- dropdown box
      local bw = w + 58
      round(right - bw, y + 13, bw, 34, 3, on and {80,87,100} or {58,63,73})
      text(right - bw + 14, y + 20, v, 16)
      chevron(right - 20, y + 30, accent)
      labelRoom = right - bw - 16 - x
    else
      text(right - w, y + 20, v, 16, on and white or muted)
      labelRoom = right - w - 16 - x
    end
  end
  if r.disabled then
    text(x, y + 9, fit(r.label, 17, labelRoom), 17, {104,110,120})
    text(x, y + 35, fit(r.help or "", 13, math.min(labelRoom, 520)), 13, {90,96,106})
  elseif described(r) then
    text(x, y + 9, fit(r.label, 17, labelRoom), 17)
    text(x, y + 35, fit(r.help, 13, math.min(labelRoom, 520)), 13, muted)
  else
    text(x, y + 19, fit(r.label, 17, labelRoom), 17)
  end
end

-- small line icons for the sidebar, drawn on an 18 x 18 grid
local function navIcon(name, x, y, color)
  C(color)
  overlay.lineWidth(S(1.6))
  local function l(a, b, c, d) overlay.line(X(x + a), Y(y + b), X(x + c), Y(y + d)) end
  local function f(a, b, w, h) overlay.fillRect(X(x + a), Y(y + b), S(w), S(h)) end
  local function box(a, b, w, h) overlay.rect(X(x + a), Y(y + b), S(w), S(h)) end
  local function o(cx, cy, r) overlay.ellipse(X(x + cx - r), Y(y + cy - r), S(r * 2), S(r * 2)) end
  local function d(cx, cy, r) overlay.fillEllipse(X(x + cx - r), Y(y + cy - r), S(r * 2), S(r * 2)) end
  if name == "Profiles" then d(9, 5, 4) f(3, 11, 12, 6)
  elseif name == "Buttons" then d(9, 3, 2.6) d(9, 15, 2.6) d(3, 9, 2.6) d(15, 9, 2.6)
  elseif name == "Hold actions" then o(9, 9, 8) l(9, 4, 9, 9) l(9, 9, 13, 11)
  elseif name == "Combos" then box(1, 1, 11, 11) box(6, 6, 11, 11)
  elseif name == "Macros" then box(1, 3, 16, 12) l(7, 6, 7, 12) l(7, 6, 12, 9) l(7, 12, 12, 9)
  elseif name == "Sticks" then o(9, 9, 8) d(9, 9, 4)
  elseif name == "Stick assist" then l(9, 1, 9, 17) l(1, 9, 17, 9) l(4, 4, 14, 14) l(14, 4, 4, 14) d(9, 9, 3.5)
  elseif name == "Triggers" then f(4, 2, 10, 9) d(9, 11, 5)
  elseif name == "Touchpad" then box(1, 3, 16, 12) l(1, 11, 17, 11) l(9, 11, 9, 15)
  elseif name == "Gyro" then overlay.ellipse(X(x), Y(y + 5), S(18), S(8)) overlay.ellipse(X(x + 5), Y(y), S(8), S(18)) d(9, 9, 2)
  elseif name == "Aim & motion" then o(9, 9, 6) l(9, 0, 9, 6) l(9, 12, 9, 18) l(0, 9, 6, 9) l(12, 9, 18, 9)
  elseif name == "Radial wheel" then o(9, 9, 8) o(9, 9, 3) l(9, 1, 9, 6) l(9, 12, 9, 17) l(1, 9, 6, 9) l(12, 9, 17, 9)
  elseif name == "Lights & rumble" then d(9, 9, 4) l(9, 0, 9, 3) l(9, 15, 9, 18) l(0, 9, 3, 9) l(15, 9, 18, 9) l(3, 3, 5, 5) l(13, 13, 15, 15) l(15, 3, 13, 5) l(5, 13, 3, 15)
  elseif name == "Crosshair" then f(8, 0, 2, 6) f(8, 12, 2, 6) f(0, 8, 6, 2) f(12, 8, 6, 2)
  elseif name == "Global combos" then o(9, 9, 8) overlay.ellipse(X(x + 5), Y(y + 1), S(8), S(16)) l(1, 9, 17, 9)
  elseif name == "Messages" then box(1, 2, 16, 11) l(4, 13, 4, 17) l(4, 17, 9, 13) l(4, 6, 14, 6) l(4, 9, 11, 9)
  elseif name == "Keyboard" then box(0, 3, 18, 12) f(3, 6, 2, 2) f(8, 6, 2, 2) f(13, 6, 2, 2) f(4, 11, 10, 2)
  elseif name == "Tools" then l(1, 4, 17, 4) l(1, 9, 17, 9) l(1, 14, 17, 14) d(12, 4, 2.6) d(6, 9, 2.6) d(11, 14, 2.6)
  elseif name == "Settings" then o(9, 9, 5) d(9, 9, 2)
    for i = 0, 7 do local a = i * math.pi / 4 l(9 + 5*math.cos(a), 9 + 5*math.sin(a), 9 + 8.5*math.cos(a), 9 + 8.5*math.sin(a)) end
  elseif name == "Controller test" then box(1, 4, 16, 10) d(5, 9, 2) d(13, 9, 2)
  end
  overlay.lineWidth(1)
end

local function prompts(list)
  local x = 296
  for _, p in ipairs(list) do
    for _, ic in ipairs(p[1]) do icon(D.file(ic), x, 672, 28); x = x + 32 end
    text(x + 2, 675, p[2], 15, muted); x = x + width(p[2], 15) + 24
  end
end

local function drawTest(accent)
  local s = lastState or state
  for i, n in ipairs(D.padButtons) do
    local x, y = 294 + ((i-1) % 4)*218, 112 + math.floor((i-1) / 4)*46
    round(x, y, 210, 40, 10, s.buttons[n] and accent or card)
    icon(D.icon(n), x + 8, y + 5, 30)
    text(x + 46, y + 9, fit(D.label(n), 15, 158), 15)
  end
  for j, side in ipairs({{"lx","ly","Left stick"},{"rx","ry","Right stick"}}) do
    local cx, cy = 370 + (j-1)*180, 472
    dot(cx - 62, cy - 62, 124, card)
    local x, y = (s.axes[side[1]] or 0)/32767, (s.axes[side[2]] or 0)*E.upSign/32767
    dot(cx + x*52 - 10, cy - y*52 - 10, 20, accent)
    text(cx - 62, 540, side[3], 14, muted)
    text(cx - 62, 560, string.format("%d, %d", math.floor(s.axes[side[1]] or 0), math.floor(s.axes[side[2]] or 0)), 14)
  end
  for j, n in ipairs({"l2","r2"}) do
    local y = 430 + (j-1)*56
    icon(D.icon(n), 672, y, 34)
    round(718, y + 11, 420, 12, 6, card)
    local v = 420 * (s.triggers[n] or 0) / 255
    if v >= 12 then round(718, y + 11, v, 12, 6, accent) end
  end
end

function M.draw()
  local w, h = overlay.size()
  local ui, p = A.data.ui, P()
  k = math.min(w / 1240, h / 760) * ui.zoom / 100
  ox, oy = (w - 1180*k) / 2, (h - 720*k) / 2
  local accent = {Style.accent(p.led)}
  local now = runtime.now()
  frame = math.max(0, math.min(0.1, (now - (lastDraw or now)) / 1000))
  lastDraw = now
  local step = ui.anim and frame / 0.14 or 1

  local top = stack[#stack]
  if top and top.kind == "preview" then
    if top.of == "battery" then
      local b = H.battery_reading(lastState or state) or {level=8, percentage=80}
      local c = {}
      for key, v in pairs(A.data.battery) do c[key] = v end
      c.when = "always"
      H.battery(c, b, p.led, ui.anim, ui.bg)
    elseif top.of == "display" then H.input(A.data.display, lastState or state, p.led, E.upSign)
    elseif top.of == "keyboard" then Keyboard.drawPreview(A.keyboardSettings())
    else Crosshair.draw(p.crosshair, math.floor(w / 2) + p.crosshair.x, math.floor(h / 2) + p.crosshair.y) end
    local hint = top.of == "keyboard" and "Right stick or D-pad: move   Circle: done"
      or (top.of == "display" or top.of == "battery") and "D-pad: move   Square: reset   Circle: done"
      or "D-pad: move   Square: center   Circle: done"
    local tw = math.floor(Style.width(hint, 18))
    Style.round(math.floor(w/2 - tw/2) - 20, 24, tw + 40, 44, 22, 23, 29, 37, 240)
    overlay.color(244, 245, 248)
    Style.text(w/2 - tw/2, 34, hint, 18)
    return
  end
  if top and top.kind == "editor" then
    round(0, 0, 1180, 720, 26, {23,29,37}, 250)
    top.ed:draw({round=round, X=X, Y=Y, S=S, icon=icon,
      text=function(x, y, s, size, col, strong) text(x, y, s, size, col, strong and bold or nil) end}, accent)
    return
  end

  -- the window rises into place when it opens
  oy = oy + (1 - ease("open", 1, 0, 14)) * 60 * k

  -- window and sidebar
  round(0, 0, 1180, 720, 4, {23,29,37}, ui.bg)
  round(0, 0, 270, 720, 3, {40,44,52})
  C(accent); overlay.fillRect(X(0), Y(0), S(1180), S(2))
  text(24, 18, "DS4LUA SETTINGS", 18, accent, bold)
  local led = {p.led.r, p.led.g, p.led.b}
  dot(25, 55, 10, led)
  local out = ({dualsense="DualSense", edge="DualSense Edge", ds4="DualShock 4", xbox="Xbox 360"})[p.output]
  text(42, 50, fit(p.name .. "  -  " .. out, 14, 215), 14, muted)
  C({74,79,89}); overlay.fillRect(X(20), Y(77), S(230), S(1))
  local inSide = not stack[1] and focus == "side"
  local ys, y = {}, 86
  for i, t in ipairs(tabs) do
    if headers[t] then y = y + 26 end
    ys[i] = y
    y = y + 35
  end
  local shift = ease("sidescroll", math.max(0, math.min(y - 708, ys[tab] - 360)), nil, 18)
  for i = 1, #ys do ys[i] = ys[i] - shift end
  overlay.pushClip(X(0), Y(84), S(270), S(628))
  local hy = ease("side", ys[tab] + shift, nil, 22) - shift
  -- light bar while the list has the focus, grey while you are inside a page
  C(inSide and {220,222,227} or {61,68,80}); overlay.fillRect(X(0), Y(hy), S(270), S(34))
  local under = inSide and {30,34,41} or white
  for i, t in ipairs(tabs) do
    if headers[t] then
      C({74,79,89}); overlay.fillRect(X(20), Y(ys[i] - 24), S(230), S(1))
      text(24, ys[i] - 18, headers[t], 11, muted, bold)
    end
    local col = i == tab and under or {184,188,191}
    navIcon(t, 24, ys[i] + 8, col)
    text(54, ys[i] + 7, t, 15, col)
  end
  overlay.popClip()
  -- page title, with the path when inside a sub page
  -- popups float above whatever page opened them
  local pop_ = stack[#stack] and stack[#stack].popup and stack[#stack] or nil
  local screen
  for i = #stack, 1, -1 do
    if not stack[i].popup then screen = stack[i] break end
  end
  local kind = screen and screen.kind
  local depth = 0
  for _, sc in ipairs(stack) do if not sc.popup then depth = depth + 1 end end
  local pageKey = screen or tabs[tab]
  if tween.page ~= pageKey then
    if tween.page ~= nil then
      local deeper = depth - (tween.depth or 0)
      tween.slideX = deeper > 0 and 34 or deeper < 0 and -34 or 0
      tween.slideY = deeper == 0 and (tab >= (tween.tab or tab) and 22 or -22) or 0
    end
    tween.page, tween.depth, tween.tab = pageKey, depth, tab
    tween.sel, tween.top = nil, nil
  end
  local baseX, baseY = ox, oy
  ox = ox + ease("slideX", 0, nil, 16) * k
  oy = oy + ease("slideY", 0, nil, 16) * k

  local function scopeTag(x, ty)
    if tabs[tab] == "Profiles" then return end
    local all = shared[tabs[tab]] or (screen and screen.shared)
    local label = all and "All profiles" or ("Profile: " .. p.name)
    label = fit(label, 14, 230)
    round(x, ty, width(label, 14) + (all and 24 or 40), 28, 14, card)
    if not all then dot(x + 12, ty + 9, 10, accent) end
    text(x + (all and 12 or 28), ty + 5, label, 14, muted)
  end

  if screen and kind ~= "capture" and kind ~= "record" then
    text(296, 20, tabs[tab], 14, muted)
    local x = 296
    if screen.icon then icon(screen.icon, x, 44, 32); x = x + 42 end
    local title = fit(screen.title, 26, 1000 - x)
    text(x, 43, title, 26, white, bold)
    if kind ~= "text" then scopeTag(x + width(title, 26, bold) + 18, 47) end
  elseif not screen then
    text(296, 26, tabs[tab], 30, white, bold)
    scopeTag(296 + width(tabs[tab], 30, bold) + 18, 34)
  end

  if tabs[tab] == "Crosshair" then
    round(1056, 12, 84, 76, 12, {8,9,12})
    local c = p.crosshair
    local size, gap = c.size, c.gap
    -- big crosshairs are shrunk to fit the box
    local reach = (size + gap) / 26
    if reach > 1 then c.size, c.gap = math.max(1, math.floor(size / reach)), math.floor(gap / reach) end
    Crosshair.draw(c, X(1098), Y(50))
    c.size, c.gap = size, gap
  end

  local help = status or E.error
  if kind == "capture" or kind == "record" then
    round(294, 180, 862, 220, 18, card)
    text(326, 214, screen.title, 26, white, bold)
    text(326, 270, fit(screen.hint, 18, 800), 18, muted)
    if kind == "record" then text(326, 326, string.format("%.1f s, %d changes", screen.t, #screen.events), 20) end
    prompts({{{"ps"}, kind == "record" and "Stop" or "Cancel"}})
  elseif kind == "text" then
    local letters = screen.letters
    round(294, 116, 862, 60, 12, cardOn)
    text(318, 129, fit(screen.text .. "_", 26, 820), 26)
    for i = 1, #letters do
      local x, y = 294 + ((i-1) % 13)*66.5, 200 + math.floor((i-1) / 13)*70
      local on = i == screen.pos
      round(x, y, 60, 60, 12, on and accent or card)
      local ch = letters:sub(i, i)
      if ch == " " then text(x + 9, y + 20, "space", 14) else text(x + 21, y + 13, ch, 24) end
    end
    prompts({{{"cross"},"Type"},{{"square"},"Delete"},{{"options"},"Done"},{{"circle"},"Cancel"}})
  elseif kind == "zones" then
    drawZones(screen, accent)
    help = help or "Touch the pad to see which zone your finger is in."
    if not pop_ then
      prompts({{{"dpad"},"Choose zone"},{{"cross"},"Change"},{{"square"},"Reset"},{{"circle"},"Back"}})
    end
  elseif not screen and tabs[tab] == "Controller test" then
    drawTest(accent)
    if testing then
      help = "Testing: press anything. Hold Circle to stop."
      if leave > 0 then round(294, 652, 862 * math.min(1, leave / 0.8), 6, 3, accent) end
      prompts({{{"circle"},"Hold to stop"}})
    elseif not pop_ then
      prompts({{{"dpad"},"Move"},{{"cross"},"Start testing"},{{"circle"},"Close"}})
    end
  else
    local sc, rows = screen, nil
    if sc then rows = sc.rows() else rows = pages[tabs[tab]]() end
    local key = sc or tabs[tab]
    local i = math.max(1, math.min(cursor[key] or 1, math.max(#rows, 1)))
    local previewing = sc and sc.preview
    local viz = sc and sc.viz
    local macro = viz and viz.kind == "macro"
    local visible = macro and 5 or viz and 4 or previewing and 6 or 8
    local listY = macro and 276 or viz and 338 or 90
    local top = scroll[key] or 1
    if i < top then top = i end
    if i >= top + visible then top = i - visible + 1 end
    top = math.max(1, math.min(top, math.max(1, #rows - visible + 1)))
    scroll[key] = top
    local at = ease("top", top, nil, 20)
    local first = math.floor(at)
    local last = math.min(#rows, math.ceil(at) + visible - 1)
    local function rowY(n) return listY + (n - at) * 64 end
    if viz then
      local selected = rows[i] and rows[i].field
      if viz.kind == "stick" then drawStickViz(viz, selected, accent)
      elseif viz.kind == "pad" then drawPadViz()
      elseif viz.kind == "macro" then drawMacroViz(sc, rows[i], accent)
      else drawTriggerViz(viz, selected, accent) end
    end
    overlay.pushClip(X(290), Y(listY), S(866), S(visible * 64 - 4))
    for n = first, last do round(294, rowY(n), 850, 60, 3, card) end
    if not inSide and rows[i] then round(294, rowY(ease("sel", i, nil, 24)), 850, 60, 3, cardOn) end
    for n = first, last do
      local r, y = rows[n], rowY(n)
      drawRow(r, y, n == i and not inSide, accent, step)
      if n == i then tween.anchor = y end
    end
    overlay.popClip()
    if #rows > visible then
      local span = visible * 64 - 4
      round(1156, listY, 6, span, 3, card)
      round(1156, listY + span*(top-1)/#rows, 6, math.max(12, span*visible/#rows), 3, {110,116,128})
    end
    if previewing then
      local c = A.data.ind
      Style.ring("cross", math.min(1, preview / 1.5), X(717), Y(560), c, p.led, ui.bg, k)
    end
    -- the row shows its own description; repeat it below only when it had to be cut
    local r_ = not inSide and rows[i] or nil
    local own = r_ and r_.help
    if not help and own and (not described(r_) or width(own, 13) > 520) then help = own end
    if not pop_ then
      local list
      if inSide then
        list = {{{"dpad"},"Choose section"},{{"cross"},"Open"},{{"circle"},"Close"}}
      else
        list = {{{"dpad"},"Move"},{{"cross"}, rows[i] and rows[i].options and "Load" or "Select"},{{"circle"}, sc and "Back" or "Sections"}}
        local r = rows[i]
        if r and r.square then list[#list+1] = {{"square"}, (r.options and "Options") or r.squareLabel or "Delete / reset"} end
      end
      if sc and sc.l1 then list[#list+1] = {{"l1","r1"}, sc.l1Label} end
    if sc and sc.options then list[#list+1] = {{"options"}, sc.optionsLabel} end
    list[#list+1] = {{"ps"}, "Close menu"}
      prompts(list)
    end
  end
  C({52,58,68}); overlay.fillRect(X(294), Y(660), S(850), S(1))
  if help then text(296, 632, fit(help, 15, 850), 15, muted) end
  ox, oy = baseX, baseY

  if not pop_ then tween.popup, tween.pop = nil, nil end
  if pop_ and pop_.dropdown then
    if tween.popup ~= pop_ then tween.popup, tween.pop, tween.popsel, tween.droptop = pop_, nil, nil, 1 end
    local grow = ease("pop", 1, 0, 24)
    local rows = pop_.rows()
    local i = math.max(1, math.min(cursor[pop_] or 1, #rows))
    local visible = math.min(9, #rows)
    local first = tween.droptop or 1
    if i < first then first = i end
    if i >= first + visible then first = i - visible + 1 end
    tween.droptop = first
    local boxW = 220
    for _, r in ipairs(rows) do boxW = math.max(boxW, width(r.label, 16) + 56) end
    boxW = math.min(boxW, 460)
    local boxH = visible * 40 + 8
    local x, y = 1126 - boxW, pop_.anchor + 50
    if y + boxH > 712 then y = math.max(8, pop_.anchor - boxH + 12) end
    round(0, 0, 1180, 720, 4, {0,0,0}, math.floor(80 * grow))
    overlay.pushClip(X(x - 2), Y(y - 2), S(boxW + 4), S((boxH + 4) * grow))
    round(x - 2, y - 2, boxW + 4, boxH + 4, 3, {12,15,20})
    round(x, y, boxW, boxH, 3, {52,58,69})
    local sel = ease("popsel", i - first, nil, 26)
    C({84,92,108}); overlay.fillRect(X(x + 4), Y(y + 4 + sel * 40), S(boxW - 8), S(40))
    for n = first, first + visible - 1 do
      local r, ry = rows[n], y + 4 + (n - first) * 40
      if r.current then C(accent); overlay.fillRect(X(x + 8), Y(ry + 10), S(4), S(20)) end
      text(x + 22, ry + 9, fit(r.label, 16, boxW - 40), 16, r.current and accent or white)
    end
    overlay.popClip()
    if #rows > visible then text(x + boxW - 60, y + boxH + 4, i .. " / " .. #rows, 12, muted) end
    round(294, 668, 850, 44, 3, {23,29,37})
    local px = 296
    for _, pr in ipairs({{"cross","Choose"},{"circle","Back"}}) do
      icon(D.file(pr[1]), px, 672, 28)
      text(px + 34, 675, pr[2], 15, muted)
      px = px + 58 + width(pr[2], 15)
    end
  elseif pop_ then
    if tween.popup ~= pop_ then tween.popup, tween.pop, tween.popsel = pop_, nil, nil end
    local grow = ease("pop", 1, 0, 20)
    local rows = pop_.rows()
    local i = math.max(1, math.min(cursor[pop_] or 1, #rows))
    local height = 96 + (pop_.note and 30 or 0) + #rows * 57 + 52
    local x, y = 340, math.floor((720 - height) / 2) + (1 - grow) * 36
    round(0, 0, 1180, 720, 26, {0,0,0}, math.floor(160 * grow))
    round(x, y, 500, height, 22, {37,42,51})
    round(x + 24, y + 20, 40, 5, 2, accent)
    text(x + 24, y + 38, fit(pop_.title, 24, 452), 24, white, bold)
    local top = y + 90
    if pop_.note then text(x + 24, y + 76, pop_.note, 15, muted); top = top + 24 end
    for n = 1, #rows do round(x + 16, top + (n-1)*57, 468, 52, 14, card) end
    round(x + 16, top + (ease("popsel", i, nil, 24) - 1) * 57, 468, 52, 3, cardOn)
    for n, r in ipairs(rows) do
      local ry, on = top + (n-1)*57, n == i
      text(x + 36, ry + 13, r.label, 18)
      if (r.value or "") ~= "" then
        local v = on and r.arrows and "‹  " .. r.value .. "  ›" or r.value
        text(x + 464 - width(v, 16), ry + 15, v, 16, on and white or muted)
      end
    end
    local by = y + height - 44
    local px = x + 24
    for _, pr in ipairs({{"cross","Choose"},{"circle", pop_.confirm and "Keep editing" or "Back"}}) do
      icon(D.file(pr[1]), px, by, 28)
      text(px + 34, by + 3, pr[2], 15, muted)
      px = px + 58 + width(pr[2], 15)
    end
  end
end
return M
