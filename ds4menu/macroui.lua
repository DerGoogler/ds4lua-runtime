-- The macro list and editor screens. menu.lua passes in its row helpers as "ui".
local D = require("ds4menu.data")
local S = require("ds4menu.store")
local Macro = require("ds4menu.macro")
local Lang = require("ds4menu.lang")
local T = Lang.tr

return function(ui)
  local row, choice, number, flag = ui.row, ui.choice, ui.number, ui.flag
  local push, pop, popup, dirty = ui.push, ui.pop, ui.popup, ui.dirty
  local P = ui.P
  local MAX = 200
  local undo = setmetatable({}, {__mode="k"})

  local function seconds(v) return string.format("%.2f s", v) end

  local function targets(s)
    local n = {}
    for _, b in ipairs(s.pads or {}) do n[#n+1] = T(D.label(b)) end
    for _, k in ipairs(s.keys or {}) do n[#n+1] = T(D.keyName(k)) end
    for _, b in ipairs(s.mouse or {}) do n[#n+1] = "Mouse " .. b end
    return table.concat(n, " + ")
  end

  local actions = {keyboard="On-screen keyboard", crosshair="Show / hide crosshair", display="Show / hide input display",
    battery="Show / hide battery", next="Next profile", prev="Previous profile"}

  -- label and value shown for a step (translated here, because the parts are joined)
  local function describeStep(s)
    local t = s.type
    local name = T(Macro.names[t])
    local what = targets(s)
    if t == "press" or t == "down" then
      return name .. "  " .. (what ~= "" and what or T("(nothing yet)")), t == "press" and seconds(s.time) or ""
    elseif t == "up" then return name .. "  " .. (what ~= "" and what or T("everything")), ""
    elseif t == "wait" then return name, seconds(s.time)
    elseif t == "stick" then
      return T(s.side == "ls" and "Left stick" or "Right stick") .. "  " .. s.angle .. "°  " .. s.strength .. "%", seconds(s.time)
    elseif t == "trigger" then return D.label(s.side) .. "  " .. s.value .. "%", seconds(s.time)
    elseif t == "move" then return name .. "  " .. s.x .. ", " .. s.y, seconds(s.time)
    elseif t == "wheel" then return T(s.dir > 0 and "Wheel up" or "Wheel down") .. "  x" .. s.ticks, ""
    elseif t == "text" then return name .. "  \"" .. s.text .. "\"", ""
    elseif t == "waitfor" then
      return T("Wait until " .. D.label(s.button) .. (s.state == "released" and " is released" or " is pressed")), ""
    elseif t == "loop" then return name, s.times .. "x"
    elseif t == "action" then return T(actions[s.action] or s.action), ""
    end
    return name, ""
  end

  -- call before every change, so it can be taken back
  local function snapshot(m)
    local stack = undo[m] or {}
    undo[m] = stack
    stack[#stack+1] = S.copy(m.steps)
    if #stack > 40 then table.remove(stack, 1) end
  end
  local function change(m, fn) snapshot(m); fn(m.steps); dirty() end

  ------------------------------------------------------------ one step
  local function stepScreen(m, step)
    local function index()
      for i, s in ipairs(m.steps) do if s == step then return i end end
    end
    -- sliders and choices edit the step directly; remember the state before the first change
    local saved = false
    local function remember() if not saved then snapshot(m); saved = true end end
    local function watched(r)
      for _, key in ipairs({"left", "right", "select"}) do
        local fn = r[key]
        if fn then r[key] = function() remember(); fn() end end
      end
      return r
    end
    push({title="Edit step", rows=function()
      local i = index()
      if not i then return {row("Step removed", "", nil, {select=pop})} end
      local t = step.type
      local r = {}
      -- changing the type starts the step over
      r[1] = ui.dropdownRow("Step type", Macro.names[t], Macro.help[t], (function()
        local n = {} for k, v in ipairs(Macro.types) do n[k] = Macro.names[v] end return n end)(),
        (function() for k, v in ipairs(Macro.types) do if v == t then return k end end end)(),
        function(k)
          if Macro.types[k] == step.type then return end
          snapshot(m); saved = true
          local new = Macro.new(Macro.types[k])
          m.steps[index()] = new; step = new; dirty()
        end)
      local function add(x) r[#r+1] = watched(x) end
      if t == "press" or t == "down" or t == "up" then
        local what = targets(step)
        r[#r+1] = row("Buttons and keys", what ~= "" and what or (t == "up" and "Everything" or "None"), "What this step uses.")
        local function put(list, v)
          change(m, function() end)
          step[list] = step[list] or {}
          step[list][#step[list]+1] = v
          saved = true
        end
        r[#r+1] = row("Add controller button", "", nil, {select=function()
          local items = {}
          for _, n in ipairs(D.padButtons) do items[#items+1] = {name=D.label(n), value=n, icon=D.icon(n)} end
          ui.listScreen("Controller button", items, function(v) put("pads", v) end)
        end})
        r[#r+1] = row("Add keyboard key", "", nil, {select=function() ui.pickKey(function(k) put("keys", k) end) end})
        add(ui.dropdownRow("Add mouse button", "", nil, {"Left","Right","Middle","Button 4","Button 5"}, 1,
          function(k) put("mouse", ({"left","right","middle","b4","b5"})[k]) end))
        add(row("Clear buttons", "", nil, {select=function() step.pads, step.keys, step.mouse = {}, {}, {}; dirty() end}))
      elseif t == "stick" then
        add(choice("Stick", step, "side", {"ls","rs"}, {ls="Left stick", rs="Right stick"}))
        add(number("Direction", step, "angle", 0, 345, 15, "0 is up, 90 is right.", "°"))
        add(number("Strength", step, "strength", 5, 100, 5, nil, " %"))
      elseif t == "trigger" then
        add(choice("Trigger", step, "side", {"l2","r2"}, {l2=D.label("l2"), r2=D.label("r2")}))
        add(number("Pull", step, "value", 5, 100, 5, nil, " %"))
      elseif t == "move" then
        add(number("Horizontal", step, "x", -2000, 2000, 10, "Pixels, positive is right."))
        add(number("Vertical", step, "y", -2000, 2000, 10, "Pixels, positive is down."))
      elseif t == "wheel" then
        add(choice("Direction", step, "dir", {1,-1}, {[1]="Wheel up", [-1]="Wheel down"}))
        add(number("Ticks", step, "ticks", 1, 20, 1))
      elseif t == "text" then
        add(row("Text", step.text, "Typed one key at a time.", {select=function()
          ui.textEntry(step.text, function(v) if v ~= "" then step.text = v; dirty() end end, ui.titleChars, 60)
        end}))
        add(flag("Press Enter first", step, "chat", "Opens the chat in many games."))
        add(flag("Press Enter after", step, "send"))
      elseif t == "waitfor" then
        local list, names = {}, {}
        for _, n in ipairs(D.padButtons) do list[#list+1] = n; names[n] = D.label(n) end
        add(choice("Button", step, "button", list, names))
        add(choice("Until it is", step, "state", {"pressed","released"}, {pressed="Pressed", released="Released"}))
        add(number("Give up after", step, "time", 0, 30, 0.5, "0 waits forever.", " s"))
      elseif t == "loop" then
        add(number("Times", step, "times", 2, 100, 1, "The steps up to End of repeat run this often.", "x"))
      elseif t == "action" then
        add(choice("Action", step, "action", {"keyboard","crosshair","display","battery","next","prev"}, actions))
      end
      if t == "press" or t == "wait" or t == "stick" or t == "trigger" or t == "move" then
        add(number("Duration", step, "time", 0.01, 10, 0.01, "How long this step lasts.", " s"))
      end
      r[#r+1] = row("Done", "", nil, {select=pop})
      return r
    end})
  end

  -- pick a type, insert it after position "at", and open it
  local function addStep(m, at)
    if #m.steps >= MAX then ui.status("A macro holds at most 200 steps.") return end
    local items = {}
    for _, t in ipairs(Macro.types) do items[#items+1] = {name=Macro.names[t], value=t, help=Macro.help[t]} end
    ui.listScreen("Add a step", items, function(t)
      local step = Macro.new(t)
      change(m, function(steps)
        table.insert(steps, math.min(at, #steps) + 1, step)
        -- a repeat needs an end
        if t == "loop" then table.insert(steps, math.min(at, #steps) + 1, Macro.new("endloop")) end
      end)
      if t ~= "endloop" then stepScreen(m, step) end
    end)
  end

  local function move(m, i, d)
    local j = i + d
    if j < 1 or j > #m.steps then return false end
    change(m, function(s) s[i], s[j] = s[j], s[i] end)
    return true
  end

  local function stepMenu(m, i)
    popup("Step " .. i, function()
      local function item(label, fn) return row(label, "", nil, {select=function() pop(); fn() end}) end
      return {
        item("Move up", function() move(m, i, -1) end),
        item("Move down", function() move(m, i, 1) end),
        item("Duplicate", function() change(m, function(s) table.insert(s, i + 1, S.copy(s[i])) end) end),
        item("Insert step before", function() addStep(m, i - 1) end),
        item("Insert step after", function() addStep(m, i) end),
        item("Delete", function() change(m, function(s) table.remove(s, i) end) end),
      }
    end)
  end

  local function settingsScreen(m)
    push({title="Playback settings", rows=function()
      local list, names = {"none"}, {none="None"}
      for _, n in ipairs(D.padButtons) do list[#list+1] = n; names[n] = D.label(n) end
      return {
        choice("Playback", m, "mode", {"once","toggle","hold"},
          {once="Play", toggle="Loop until pressed again", hold="Loop while held"}, "Loop while held needs a button or hold action."),
        number("Repeat", m, "repeats", 1, 100, 1, "Only for Play.", "x"),
        number("Speed", m, "speed", 0.25, 4, 0.25, "2 plays twice as fast.", "x"),
        number("Random timing", m, "random", 0, 50, 5, "Varies every duration by up to this much.", " %"),
        choice("Stop button", m, "stopOn", list, names, "Pressing it ends the macro at once."),
      }
    end})
  end

  ------------------------------------------------------------ editor
  local function editor(m)
    Macro.upgrade(m)
    local screen
    local function selectedStep()
      local i = ui.cursorOf(screen) - 1
      if i >= 1 and i <= #m.steps then return i end
    end
    screen = {title=m.name, viz={kind="macro", m=m}, previewAt=nil, optionsLabel="Preview",
      options=function() screen.previewAt = 0 end,
      l1Label="Move step",
      l1=function() local i = selectedStep() if i and move(m, i, -1) then ui.setCursor(screen, i) end end,
      r1=function() local i = selectedStep() if i and move(m, i, 1) then ui.setCursor(screen, i + 2) end end,
    }
    screen.rows = function()
      screen.title = m.name
      local r = {row("+  Add step", "", "Buttons, waits, sticks, mouse, text, repeats and more.",
        {select=function() addStep(m, #m.steps) end})}
      local depth = 0
      for i, s in ipairs(m.steps) do
        if s.type == "endloop" then depth = math.max(0, depth - 1) end
        local label, value = describeStep(s)
        r[#r+1] = row(i .. ".  " .. string.rep("      ", depth) .. label, value, nil,
          {stepIndex=i, squareLabel="Options", select=function() if s.type ~= "endloop" then stepScreen(m, s) else stepMenu(m, i) end end,
           square=function() stepMenu(m, i) end})
        if s.type == "loop" then depth = depth + 1 end
      end
      local function extraRow(label, help, fn) r[#r+1] = row(label, "", help, {arrow=true, select=fn}) end
      extraRow("Record steps", "Adds what you play on the controller or keyboard.", function()
        ui.record(function(events, length)
          change(m, function(steps)
            for _, s in ipairs(Macro.fromEvents(events, length)) do
              if #steps < MAX then steps[#steps+1] = s end
            end
          end)
        end)
      end)
      extraRow("Playback settings", "Mode, repeats, speed, random timing and stop button.", function() settingsScreen(m) end)
      extraRow("Preview", "Runs the timeline above without pressing anything.", function() screen.previewAt = 0 end)
      extraRow("Undo", "Takes back the last change to the steps.", function()
        local stack = undo[m]
        if stack and #stack > 0 then m.steps = table.remove(stack); dirty()
        else ui.status("Nothing to undo.") end
      end)
      extraRow("Rename", nil, function()
        ui.textEntry(m.name, function(n) if n ~= "" then m.name = n; dirty() end end, ui.titleChars, 24)
      end)
      return r
    end
    push(screen)
  end

  ------------------------------------------------------------ list
  local function press(pads, time) local s = Macro.new("press"); s.pads, s.time = pads, time; return s end
  local function wait(time) local s = Macro.new("wait"); s.time = time; return s end
  local templates = {
    {"Empty macro", "Start with no steps.", function() return {} end},
    {"Press a button", "One short press.", function() return {press({"cross"}, 0.1)} end},
    {"Double tap", "Two quick presses.", function() return {press({"cross"}, 0.05), wait(0.08), press({"cross"}, 0.05)} end},
    {"Long press", "Holds a button for a second.", function() return {press({"square"}, 1)} end},
    {"Rapid fire", "Presses R2 again and again.", function()
      local loop = Macro.new("loop"); loop.times = 10
      return {loop, press({"r2"}, 0.05), wait(0.04), Macro.new("endloop")} end},
    {"Button combo", "Two buttons together.", function() return {press({"l1", "r1"}, 0.15)} end},
    {"Sprint", "Pushes the left stick up and clicks it.", function()
      local s = Macro.new("stick"); s.time = 0.2
      local d = Macro.new("down"); d.pads = {"l3"}
      return {d, s, Macro.new("up")} end},
    {"Chat message", "Types a line in the game chat.", function() return {Macro.new("text")} end},
  }

  local function newMacro()
    local items = {}
    for i, t in ipairs(templates) do items[i] = {name=t[1], help=t[2], value=i} end
    ui.listScreen("New macro", items, function(i)
      local list = P().macros
      local m = {name="Macro " .. (#list + 1), steps=templates[i][3](), mode="once", repeats=1, speed=1,
        random=0, stopOn="none"}
      list[#list+1] = m; dirty()
      editor(m)
    end)
  end

  local function remove(i)
    local p = P()
    table.remove(p.macros, i)
    S.eachAction(p, nil, function(a)
      if a.t == "macro" then
        if a.i == i then a.t, a.i = "none", nil elseif a.i > i then a.i = a.i - 1 end
      end
    end)
    dirty()
  end

  local function macroMenu(i)
    local p = P()
    local m = p.macros[i]
    popup(m.name, function()
      return {
        row("Edit", "", nil, {select=function() pop(); editor(m) end}),
        row("Rename", "", nil, {select=function()
          pop()
          ui.textEntry(m.name, function(n) if n ~= "" then m.name = n; dirty() end end, ui.titleChars, 24)
        end}),
        row("Duplicate", "", nil, {select=function()
          pop()
          local c = S.copy(m); c.name = m.name .. " copy"
          p.macros[#p.macros+1] = c; dirty()
        end}),
        row("Delete", "", nil, {select=function()
          pop()
          popup("Delete " .. m.name .. "?", function()
            return {row("Cancel", "", nil, {select=pop}), row("Delete", "", nil, {select=function() pop(); remove(i) end})}
          end)
        end}),
      }
    end)
  end

  local function page()
    local r = {row("+  New macro", "", "Build it step by step, or start from a template.", {select=newMacro})}
    for i, m in ipairs(P().macros) do
      Macro.upgrade(m)
      local _, length = Macro.timeline(m)
      r[#r+1] = row(m.name, string.format("%d steps  -  %.1f s", #m.steps, length), "Cross: edit. Square: more options.",
        {squareLabel="Options", select=function() editor(m) end, square=function() macroMenu(i) end})
    end
    return r
  end

  return page, editor
end
