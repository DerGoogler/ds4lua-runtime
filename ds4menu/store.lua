-- Saves everything to %LOCALAPPDATA%\DS4Lua\ds4menu-profiles.lua
local D = require("ds4menu.data")
local Macro = require("ds4menu.macro")
local S = {}
local FILE, BACKUP = "ds4menu-profiles.lua", "ds4menu-profiles.bak.lua"

local function ser(v)
  local t = type(v)
  if t == "string" then return (string.format("%q", v):gsub("\\\n", "\\n")) end
  if t == "number" then return v % 1 == 0 and string.format("%d", v) or string.format("%.10g", v) end
  if t == "boolean" then return tostring(v) end
  local out = {}
  for k, x in pairs(v) do out[#out+1] = "[" .. ser(k) .. "]=" .. ser(x) end
  return "{" .. table.concat(out, ",") .. "}"
end

local function fill(target, defaults)
  for k, v in pairs(defaults) do
    if target[k] == nil then target[k] = v
    elseif type(v) == "table" and type(target[k]) == "table" then fill(target[k], v) end
  end
  return target
end

local function parse(text)
  local f = text and load(text, "ds4menu", "t", {})
  if not f then return nil end
  local ok, data = pcall(f)
  if ok and type(data) == "table" and type(data.profiles) == "table" and data.profiles[1] then return data end
end

local function newDesktopProfile()
  local p = D.newProfile("Desktop")

  p.name = "Desktop"
  p.output = "dualsense"

  p.bindings = {
    cross = {main = {t = "key", keys = {13}}},
    triangle = {main = {t = "key", keys = {164, 9}}},
    options = {main = {t = "key", keys = {27}}},
    r1 = {main = {t = "mouse", b = "left"}},
    dpadUp = {main = {t = "key", keys = {38}}},
    dpadDown = {main = {t = "key", keys = {40}}},
    dpadLeft = {main = {t = "key", keys = {37}}},
    dpadRight = {main = {t = "key", keys = {39}}},
    l1 = {main = {t = "mouse", b = "right"}},
    r3 = {main = {t = "mouse", b = "middle"}},
    share = {main = {t = "key", keys = {91}}}
  }

  p.holds = {}
  p.shiftButton = "none"
  p.macros = {}
  p.combos = {}

  p.ls.mode = "mouse"
  p.rs.mode = "scroll"

  p.ls.deadzone = 0.05
  p.rs.deadzone = 0.05

  p.mouse = {
    speed = 2900,
    curve = 1,
    scroll = 40,
    wheel = 1
  }

  p.touch = {
    mouse = false,
    sens = 1,
    swipe = 300
  }

  p.gyro = {
    mode = "off",
    activation = "always",
    button = "l2",
    sens = 12,
    fullDps = 250,
    invertX = false,
    invertY = false
  }

  p.led = {r = 255, g = 140, b = 0}
  p.player = 1
  p.rumble = true
  p.turboMs = 60

  return p
end

local function prepare(data)
  if data.ui and data.ui.prompts == "playstation" then data.ui.prompts = "ps5" end
  for _, p in ipairs(data.profiles) do
    for _, h in ipairs(p.holds or {}) do
      h.output, h.turbo, h.toggle = h.output or "held", h.turbo or false, h.toggle or false
    end
    for _, m in ipairs(p.macros or {}) do Macro.upgrade(m) end
    local w = p.wheel
    if w and w.slots and not w.pages then w.pages = {{name="", slots=w.slots, titles={}}} end
    if w then w.slots = nil end
  end
  for _, p in ipairs(data.profiles) do fill(p, D.newProfile(p.name or "Profile")) end
  data.ui = fill(data.ui or {}, D.newUi())
  data.global = fill(data.global or {}, D.newGlobal())
  data.kb = fill(data.kb or {}, D.newKeyboard())
  data.ind = fill(data.ind or {}, D.newIndicator())
  data.battery = fill(data.battery or {}, D.newBattery())
  data.display = fill(data.display or {}, D.newDisplay())
  -- not part of the defaults: deleted messages must stay deleted
  data.global.messages = data.global.messages or {"gg", "good luck", "one moment please"}
  data.active = math.max(1, math.min(data.active or 1, #data.profiles))
  return data
end

function S.load()
  local text = runtime.readFile(FILE)
  local data = parse(text)
  if not data then
    if text then
      runtime.log("ds4menu: profile file is damaged, trying the backup")
      runtime.writeFile("ds4menu-profiles.damaged.lua", text)
    end
    data = parse((runtime.readFile(BACKUP)))
  end
  if not data then
    data = {active=1, profiles={D.newProfile("Game"), newDesktopProfile()}}
  end
  prepare(data)
  return data
end

function S.save(data)
  local old = runtime.readFile(FILE)
  if parse(old) then runtime.writeFile(BACKUP, old) end
  local ok, err = runtime.writeFile(FILE, "return " .. ser(data))
  if not ok then runtime.log("ds4menu: could not save: " .. tostring(err)) end
  return ok, err
end

-- backup slots, stored next to the profiles
local function slot(n) return "ds4menu-backup-" .. n .. ".lua" end

function S.backup(n, data) return runtime.writeFile(slot(n), "return " .. ser(data)) end

function S.restore(n)
  local data = parse((runtime.readFile(slot(n))))
  if data then return prepare(data) end
end

-- every action stored in a profile (and the global combos, when given)
function S.eachAction(p, globalCombos, fn)
  for _, e in pairs(p.bindings) do for _, a in pairs(e) do fn(a) end end
  for _, c in ipairs(p.combos) do fn(c.action) end
  for _, h in ipairs(p.holds) do fn(h.action) end
  for _, page in ipairs(p.wheel.pages) do
    for i = 1, 8 do if page.slots[i] then fn(page.slots[i]) end end
  end
  for _, c in ipairs(globalCombos or {}) do fn(c.action) end
end

function S.copy(v)
  if type(v) ~= "table" then return v end
  local t = {}
  for k, x in pairs(v) do t[k] = S.copy(x) end
  return t
end
return S
