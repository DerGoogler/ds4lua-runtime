-- The newer menu pages. menu.lua passes in its row helpers as "ui".
local D = require("ds4menu.data")
local S = require("ds4menu.store")
local F = require("ds4menu.features")
local H = require("ds4menu.hud")

return function(ui)
  local row, choice, number, flag = ui.row, ui.choice, ui.number, ui.flag
  local push, pop, popup, dirty = ui.push, ui.pop, ui.popup, ui.dirty
  local P, describe = ui.P, ui.describe
  local function A() return ui.app() end
  local pages, extra = {}, {}

  local function buttonChoice(label, tbl, key, help)
    local list, names = {"none"}, {none="None"}
    for _, n in ipairs(D.padButtons) do list[#list+1] = n; names[n] = D.label(n) end
    return choice(label, tbl, key, list, names, help)
  end

  ------------------------------------------------------------ radial wheel
  local directions = {"Up","Up right","Right","Down right","Down","Down left","Left","Up left"}

  pages["Radial wheel"] = function()
    local w = P().wheel
    local r = {
      buttonChoice("Wheel button", w, "button", "Hold it, aim with a stick, let go. A short tap still sends the button."),
      choice("Aim with", w, "stick", {"rs","ls"}, {rs="Right stick", ls="Left stick"}),
    }
    for i = 1, 8 do
      local a = w.slots[i]
      r[#r+1] = row(directions[i], a and describe(a) or "Empty", "Cross: choose. Square: clear.",
        {select=function() ui.pickAction(function(v)
          if v.t == "default" or v.t == "none" then w.slots[i] = nil else w.slots[i] = v end; dirty()
        end, true) end,
         square=function() w.slots[i] = nil; dirty() end})
    end
    return r
  end

  ------------------------------------------------------------ aim and motion
  local function sniperScreen()
    push({title="Sniper button", rows=function()
      local s = P().sniper
      return {
        buttonChoice("Button", s, "button", "Lowers mouse, gyro and right stick speed."),
        choice("Mode", s, "mode", {"hold","toggle"}, {hold="While held", toggle="Press to toggle"}),
        number("Speed while active", s, "factor", 0.05, 1, 0.05, "1 is unchanged."),
        flag("Slow the left stick too", s, "left"),
        flag("Also send the button", s, "send", "The game still receives the button."),
      }
    end})
  end

  local function flickScreen()
    push({title="Flick stick", rows=function()
      local p, f = P(), P().flick
      return {
        choice("Right stick", p.rs, "mode", {"stick","flick","mouse"},
          {stick="Controller stick", flick="Flick stick", mouse="Mouse"}, "Flick stick needs a game that aims with the mouse."),
        number("Pixels for a full turn", f, "pixels", 500, 30000, 100, "Raise it until one flick backwards turns exactly around."),
        number("Flick time", f, "time", 0.02, 0.4, 0.01, "How long the turn takes.", " s"),
        number("Flick threshold", f, "threshold", 0.5, 0.98, 0.01, "How far the stick must be pushed."),
      }
    end})
  end

  local function tiltScreen()
    push({title="Tilt steering", rows=function()
      local t = P().tilt
      local angle = ui.state() and F.tiltAngle(ui.state())
      return {
        flag("Steer by tilting", t, "on", "Adds to the left stick. Needs a controller with motion sensors."),
        number("Full lock angle", t, "range", 10, 90, 5, "Tilt that gives a full turn.", "°"),
        number("Tilt dead zone", t, "deadzone", 0, 15, 1, nil, "°"),
        flag("Invert steering", t, "invert"),
        buttonChoice("Recentre button", t, "recentre", "Makes the current angle straight ahead."),
        row("Current tilt", angle and string.format("%d°", math.floor(angle + 0.5)) or "No sensor data", "Live value."),
      }
    end})
  end

  pages["Aim & motion"] = function()
    local p = P()
    return {
      row("Sniper button", p.sniper.button == "none" and "Off" or D.label(p.sniper.button), "Slower aim while you want it.", {select=sniperScreen}),
      row("Flick stick", p.rs.mode == "flick" and "On" or "Off", "Flick the right stick to turn that way.", {select=flickScreen}),
      row("Tilt steering", p.tilt.on and "On" or "Off", "Turn the controller like a wheel.", {select=tiltScreen}),
    }
  end

  ------------------------------------------------------------ quick messages
  local chars = "abcdefghijklmnopqrstuvwxyz0123456789.,!?- "

  pages["Messages"] = function()
    local g = A().data.global
    local r = {
      row("New message", "", "Assign it to a button, combo, hold action or the wheel.", {select=function()
        ui.textEntry("", function(t) if t ~= "" then g.messages[#g.messages+1] = t; dirty() end end, chars, 60)
      end}),
      flag("Press Enter to open chat", g, "openChat"),
      flag("Press Enter to send", g, "sendChat"),
    }
    for i, m in ipairs(g.messages) do
      r[#r+1] = row(m, "", "Cross: edit. Square: delete.", {select=function()
        ui.textEntry(m, function(t) if t ~= "" then g.messages[i] = t; dirty() end end, chars, 60)
      end, square=function()
        table.remove(g.messages, i)
        -- keep shortcuts pointing at the same texts
        local function fix(a)
          if a and a.t == "message" then
            if a.i == i then a.t, a.i = "none", nil elseif a.i > i then a.i = a.i - 1 end
          end
        end
        for _, p in ipairs(A().data.profiles) do
          for _, e in pairs(p.bindings) do for _, b in pairs(e) do fix(b) end end
          for _, c in ipairs(p.combos) do fix(c.action) end
          for _, h in ipairs(p.holds) do fix(h.action) end
          for _, a in pairs(p.wheel.slots) do fix(a) end
        end
        for _, c in ipairs(g.combos) do fix(c.action) end
        dirty()
      end})
    end
    return r
  end

  ------------------------------------------------------------ tools
  local function describeSlot(n)
    local data = S.restore(n)
    if not data then return "Empty" end
    return string.format("%d profiles", #data.profiles)
  end

  local function backupScreen()
    local info = {}
    for n = 1, 3 do info[n] = describeSlot(n) end
    push({title="Backup and restore", shared=true, rows=function()
      local r = {}
      for n = 1, 3 do
        r[#r+1] = row("Slot " .. n, info[n], "Cross: save or restore. Stick learning data is not included.", {select=function()
          popup("Slot " .. n, function()
            local items = {row("Save here", "", nil, {select=function()
              pop()
              local ok = S.backup(n, A().data)
              info[n] = describeSlot(n)
              ui.status(ok and "Backup saved." or "Could not save the backup.")
            end})}
            if info[n] ~= "Empty" then
              items[#items+1] = row("Restore", "", nil, {select=function()
                pop()
                local data = S.restore(n)
                if not data then ui.status("That backup is damaged.") return end
                data.upSign = A().data.upSign
                data.global.setupDone = true
                A().data = data
                dirty(); ui.status("Restored. Close the menu to keep it, or discard.")
              end})
            end
            items[#items+1] = row("Cancel", "", nil, {select=pop})
            return items
          end)
        end})
      end
      return r
    end})
  end

  local function displayScreen()
    push({title="Input display", shared=true, viz={kind="pad"}, rows=function()
      local c = A().data.display
      return {
        flag("Show input display", c, "on", "Draws your controller on screen while you play."),
        number("Size", c, "size", 50, 200, 5, nil, " %"),
        number("Opacity", c, "opacity", 60, 255, 5),
        choice("Controller", c, "type", H.padTypes, H.padNames, "Which controller is drawn."),
        flag("Background panel", c, "background"),
        flag("Show values", c, "values", "Trigger pull and stick positions under the controller."),
        row("Position on screen", c.x .. ", " .. c.y, "Move it with the D-pad.", {select=function()
          push({kind="preview", of="display", title="Input display"}) end}),
        row("Add shortcut", "", "Shows or hides it. Works in every profile.", {select=function()
          ui.captureCombo(function(buttons)
            local g = A().data.global
            g.combos[#g.combos+1] = {buttons=buttons, action={t="display"}}; dirty()
          end)
        end}),
      }
    end})
  end

  local function diagnosticsScreen()
    push({title="Diagnostics", shared=true, rows=function()
      local st = H.stats
      local mem = H.memory()
      local function info(label, value, help) return row(label, value, help) end
      return {
        info("Input updates per second", tostring(st.inputs), "How often your controller reports."),
        info("Script time per input", string.format("%.2f ms", st.updateMs), "Should stay well under 4 ms."),
        info("Overlay frames per second", tostring(st.frames), "DS4Lua draws at up to 30."),
        info("Draw time per frame", string.format("%.1f ms", st.drawMs), "Long frames delay input. Turn animations off if high."),
        info("Slowest frame", string.format("%d ms", st.maxDraw)),
        info("Lua memory", mem and string.format("%.1f MB", mem) or "Not available"),
      }
    end})
  end

  pages["Tools"] = function()
    return {
      row("Backup and restore", "", "Three slots for all your settings.", {arrow=true, select=backupScreen}),
      row("Input display", A().data.display.on and "On" or "Off", "An on-screen controller for recordings.", {select=displayScreen}),
      row("Diagnostics", "", "Input rate and draw time.", {arrow=true, select=diagnosticsScreen}),
    }
  end

  ------------------------------------------------------------ copy settings between profiles
  local categories = {
    {"Buttons", {"bindings", "shiftButton", "shiftOrder", "turboMs"}},
    {"Hold actions", {"holds"}}, {"Combos", {"combos"}}, {"Macros", {"macros"}},
    {"Sticks", {"ls", "rs", "swapSticks", "mouse"}}, {"Stick assist", {"assist"}},
    {"Triggers", {"l2", "r2"}}, {"Touchpad", {"touch"}}, {"Gyro", {"gyro"}},
    {"Aim & motion", {"sniper", "flick", "tilt"}}, {"Radial wheel", {"wheel"}},
    {"Lights & rumble", {"led", "player", "rumble", "effects"}}, {"Crosshair", {"crosshair"}},
    {"Emulated controller", {"output"}},
  }

  -- every action in a profile that can point at a macro
  local function actions(p)
    local list = {}
    for _, e in pairs(p.bindings) do for _, a in pairs(e) do list[#list+1] = a end end
    for _, c in ipairs(p.combos) do list[#list+1] = c.action end
    for _, h in ipairs(p.holds) do list[#list+1] = h.action end
    for _, a in pairs(p.wheel.slots) do list[#list+1] = a end
    return list
  end

  function extra.copySettings(source, target, chosen)
    -- remember which macro each action means, because positions change
    local meant = {}
    local function note(p)
      for _, a in ipairs(actions(p)) do if a.t == "macro" then meant[a] = p.macros[a.i] end end
    end
    note(target)
    local from = S.copy(source)
    note(from)
    for _, c in ipairs(categories) do
      if chosen[c[1]] then
        for _, key in ipairs(c[2]) do target[key] = from[key] end
      end
    end
    local function same(a, b)
      if type(a) ~= "table" or type(b) ~= "table" then return a == b end
      for k, v in pairs(a) do if not same(v, b[k]) then return false end end
      for k in pairs(b) do if a[k] == nil then return false end end
      return true
    end
    for _, a in ipairs(actions(target)) do
      if a.t == "macro" and meant[a] then
        local at
        for i, m in ipairs(target.macros) do if same(m, meant[a]) then at = i break end end
        if not at then target.macros[#target.macros+1] = S.copy(meant[a]); at = #target.macros end
        a.i = at
      end
    end
    dirty()
  end

  local function chooseParts(source, target)
    local chosen = {}
    for _, c in ipairs(categories) do chosen[c[1]] = false end
    push({title="Choose what to copy", shared=true, rows=function()
      local count = 0
      for _, c in ipairs(categories) do if chosen[c[1]] then count = count + 1 end end
      local r = {
        row("Copy now", string.format("%d selected", count), "From " .. source.name .. " into " .. target.name .. ".",
          {arrow=true, select=function()
            if count == 0 then ui.status("Turn on at least one part first.") return end
            popup("Copy settings?", function()
              return {
                row("Cancel", "", nil, {select=pop}),
                row("Copy", "", nil, {select=function()
                  pop(); pop()
                  extra.copySettings(source, target, chosen)
                  ui.status("Settings copied.")
                end}),
              }
            end, "The chosen parts of " .. target.name .. " are replaced.")
          end}),
        row(count == #categories and "Select none" or "Select all", "", nil, {select=function()
          local on = count < #categories
          for _, c in ipairs(categories) do chosen[c[1]] = on end
        end}),
      }
      for _, c in ipairs(categories) do r[#r+1] = flag(c[1], chosen, c[1]) end
      return r
    end})
  end

  function extra.copyFrom(target)
    local items = {}
    for _, p in ipairs(A().data.profiles) do
      if p ~= target then items[#items+1] = {name=p.name, value=p} end
    end
    if #items == 0 then ui.status("There is no other profile to copy from.") return end
    ui.listScreen("Copy from which profile?", items, function(source) chooseParts(source, target) end)
  end

  ------------------------------------------------------------ macro editor
  local modes = {once="Play", toggle="Loop until pressed again", hold="Loop while held"}

  -- stored as start times; edited as a list of steps with durations
  local function toSteps(m)
    local steps = {}
    for i, e in ipairs(m.events) do
      local after = m.events[i+1] and m.events[i+1].at or m.length
      steps[i] = {pads=e.pads, keys=e.keys, time=math.max(0.01, math.floor((after - e.at) * 100 + 0.5) / 100)}
    end
    return steps
  end
  local function store(m, steps)
    local at, events = 0, {}
    for i, s in ipairs(steps) do
      events[i] = {at=at, pads=s.pads, keys=s.keys}
      at = at + s.time
    end
    m.events, m.length = events, at
    dirty()
  end
  local function stepName(s)
    local n = {}
    for _, b in ipairs(s.pads) do n[#n+1] = D.label(b) end
    for _, k in ipairs(s.keys) do n[#n+1] = D.keyName(k) end
    return #n > 0 and table.concat(n, " + ") or "Pause"
  end

  local function stepScreen(m, index)
    push({title="Macro step", rows=function()
      local steps = toSteps(m)
      local s = steps[index]
      if not s then return {row("Step removed", "", nil, {select=pop})} end
      local function save() store(m, steps) end
      local duration = number("Duration", s, "time", 0.01, 5, 0.01, nil, " s")
      local left, right = duration.left, duration.right
      duration.bar.owner = m
      duration.left = function() left(); save() end
      duration.right = function() right(); save() end
      return {
        row("Pressed", stepName(s), "What this step holds down."),
        duration,
        row("Add controller button", "", nil, {select=function()
          local items = {}
          for _, n in ipairs(D.padButtons) do items[#items+1] = {name=D.label(n), value=n, icon=D.icon(n)} end
          ui.listScreen("Controller button", items, function(v)
            local pads = S.copy(s.pads); pads[#pads+1] = v; s.pads = pads; save() end)
        end}),
        row("Add keyboard key", "", nil, {select=function()
          ui.pickKey(function(k) local keys = S.copy(s.keys); keys[#keys+1] = k; s.keys = keys; save() end)
        end}),
        row("Clear this step", "", "Makes it a pause.", {select=function() s.pads, s.keys = {}, {}; save() end}),
        row("Insert a pause after", "", nil, {select=function()
          table.insert(steps, index + 1, {pads={}, keys={}, time=0.1}); save() end}),
        row("Duplicate step", "", nil, {select=function() table.insert(steps, index + 1, S.copy(s)); save() end}),
        row("Delete step", "", nil, {select=function()
          if #steps == 1 then ui.status("A macro needs at least one step.") return end
          table.remove(steps, index); save(); pop()
        end}),
      }
    end})
  end

  function extra.macroEditor(m)
    m.mode, m.repeats, m.speed = m.mode or "once", m.repeats or 1, m.speed or 1
    push({title="Macro editor", rows=function()
      local r = {
        row("Name", m.name, nil, {select=function()
          ui.textEntry(m.name, function(n) if n ~= "" then m.name = n; dirty() end end) end}),
        choice("Playback", m, "mode", {"once","toggle","hold"}, modes, "While held needs a button or hold action."),
        number("Repeat", m, "repeats", 1, 20, 1, "Only for Play.", "x"),
        number("Speed", m, "speed", 0.25, 4, 0.25, "2 plays twice as fast.", "x"),
      }
      local steps = toSteps(m)
      for i, s in ipairs(steps) do
        r[#r+1] = row("Step " .. i, stepName(s) .. string.format("  %.2f s", s.time), "Cross: edit. Square: delete.",
          {select=function() stepScreen(m, i) end, square=function()
            if #steps == 1 then ui.status("A macro needs at least one step.") return end
            table.remove(steps, i); store(m, steps)
          end})
      end
      return r
    end})
  end

  ------------------------------------------------------------ setup wizard
  local titles = {"Choose your language", "Choose button prompts", "How to open this menu", "Teach it your sticks"}

  function extra.wizard()
    local screen
    local function finish()
      A().data.global.setupDone = true
      pop()
      A().finishSetup()
    end
    local function go(n)
      screen.step = n
      screen.title = titles[n]
      ui.resetCursor(screen)
    end
    screen = {title=titles[1], step=1, shared=true, wizard=true, back=function()
      if screen.step > 1 then go(screen.step - 1) else finish() end
    end}
    screen.rows = function()
      local d = A().data
      local n = screen.step
      local r = {}
      if n == 1 then r[1] = ui.languageRow()
      elseif n == 2 then r[1] = ui.promptRow()
      elseif n == 3 then r[1] = ui.openRow()
      else r[1] = row("Calibrate stick direction", d.upSign and "Done" or "Not done", "Push the left stick up when asked.", {select=ui.calibrate}) end
      r[#r+1] = row(n < 4 and "Next" or "Finish", "", "Step " .. n .. " of 4. Circle goes back.",
        {arrow=true, select=function() if n < 4 then go(n + 1) else finish() end end})
      return r
    end
    push(screen)
  end

  return pages, extra
end
