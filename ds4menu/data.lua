-- Names, key codes and default settings.
local D = {}

D.inputs = {
  "cross","circle","square","triangle","dpadUp","dpadDown","dpadLeft","dpadRight",
  "l1","r1","l2","r2","l3","r3","options","share","ps","touchpad","mute",
  "fnl","fnr","blp","brp",
  "lsUp","lsDown","lsLeft","lsRight","rsUp","rsDown","rsLeft","rsRight",
  "tpLeft","tpRight","swipeUp","swipeDown","swipeLeft","swipeRight",
}

-- label, icon file
local info = {
  cross={"Cross","cross"}, circle={"Circle","circle"}, square={"Square","square"}, triangle={"Triangle","triangle"},
  dpadUp={"D-pad up","dpad-up"}, dpadDown={"D-pad down","dpad-down"}, dpadLeft={"D-pad left","dpad-left"}, dpadRight={"D-pad right","dpad-right"},
  l1={"L1","l1"}, r1={"R1","r1"}, l2={"L2","l2"}, r2={"R2","r2"}, l3={"L3","l-stick-press"}, r3={"R3","r-stick-press"},
  options={"Options","options"}, share={"Create / Share","create"}, ps={"PS","ps"}, touchpad={"Touchpad click","touchpad"}, mute={"Mute","mute"},
  fnl={"Left Fn","fn-left"}, fnr={"Right Fn","fn-right"}, blp={"Left back button","paddle-left"}, brp={"Right back button","paddle-right"},
  lsUp={"Left stick up","l-stick-up"}, lsDown={"Left stick down","l-stick-down"}, lsLeft={"Left stick left","l-stick-left"}, lsRight={"Left stick right","l-stick-right"},
  rsUp={"Right stick up","r-stick-up"}, rsDown={"Right stick down","r-stick-down"}, rsLeft={"Right stick left","r-stick-left"}, rsRight={"Right stick right","r-stick-right"},
  tpLeft={"Touchpad left click","touchpad"}, tpRight={"Touchpad right click","touchpad"},
  swipeUp={"Swipe up","touchpad"}, swipeDown={"Swipe down","touchpad"}, swipeLeft={"Swipe left","touchpad"}, swipeRight={"Swipe right","touchpad"},
}

-- button prompt styles. Positions match: Cross = A, Circle = B, Square = X, Triangle = Y.
-- Glyphs are Steam's; anything a style has no picture for uses the PlayStation 5 one.
D.style, D.colored, D.accent = "ps5", true, "steam"
local glyphs = {
  ps5 = {["circle"]="ps_button_circle", ["create"]="ps5_button_create", ["cross"]="ps_button_x", ["dpad"]="ps_dpad", ["dpad-down"]="ps_dpad_down", ["dpad-left"]="ps_dpad_left", ["dpad-right"]="ps_dpad_right", ["dpad-up"]="ps_dpad_up", ["fn-left"]="ps_lfn", ["fn-right"]="ps_rfn", ["l-stick"]="shared_lstick", ["l-stick-down"]="shared_lstick_down", ["l-stick-left"]="shared_lstick_left", ["l-stick-press"]="shared_lstick_click", ["l-stick-right"]="shared_lstick_right", ["l-stick-up"]="shared_lstick_up", ["l1"]="ps5_l1", ["l2"]="ps5_l2", ["mute"]="ps_button_mute", ["options"]="ps5_button_options", ["paddle-left"]="ps_lb", ["paddle-right"]="ps_rb", ["ps"]="ps4_button_logo", ["r-stick"]="shared_rstick", ["r-stick-down"]="shared_rstick_down", ["r-stick-left"]="shared_rstick_left", ["r-stick-press"]="shared_rstick_click", ["r-stick-right"]="shared_rstick_right", ["r-stick-up"]="shared_rstick_up", ["r1"]="ps5_r1", ["r2"]="ps5_r2", ["square"]="ps_button_square", ["touchpad"]="ps5_trackpad", ["triangle"]="ps_button_triangle"},
  ps4 = {["create"]="ps4_button_share", ["l1"]="ps4_l1", ["l2"]="ps4_l2", ["options"]="ps4_button_options", ["r1"]="ps4_r1", ["r2"]="ps4_r2", ["touchpad"]="ps4_trackpad"},
  xbox = {["circle"]="shared_button_b", ["create"]="xbox_button_select", ["cross"]="shared_button_a", ["dpad"]="shared_dpad", ["dpad-down"]="shared_dpad_down", ["dpad-left"]="shared_dpad_left", ["dpad-right"]="shared_dpad_right", ["dpad-up"]="shared_dpad_up", ["l-stick"]="shared_lstick", ["l-stick-down"]="shared_lstick_down", ["l-stick-left"]="shared_lstick_left", ["l-stick-press"]="shared_lstick_click", ["l-stick-right"]="shared_lstick_right", ["l-stick-up"]="shared_lstick_up", ["l1"]="xbox_lb", ["l2"]="xbox_lt", ["mute"]="xbox_button_share", ["options"]="xbox_button_start", ["paddle-left"]="xbox_p1", ["paddle-right"]="xbox_p2", ["ps"]="xbox_button_logo", ["r-stick"]="shared_rstick", ["r-stick-down"]="shared_rstick_down", ["r-stick-left"]="shared_rstick_left", ["r-stick-press"]="shared_rstick_click", ["r-stick-right"]="shared_rstick_right", ["r-stick-up"]="shared_rstick_up", ["r1"]="xbox_rb", ["r2"]="xbox_rt", ["square"]="shared_button_x", ["triangle"]="shared_button_y"},
  xbox360 = {["circle"]="shared_button_b", ["create"]="xbox360_button_select", ["cross"]="shared_button_a", ["dpad"]="shared_dpad", ["dpad-down"]="shared_dpad_down", ["dpad-left"]="shared_dpad_left", ["dpad-right"]="shared_dpad_right", ["dpad-up"]="shared_dpad_up", ["l-stick"]="shared_lstick", ["l-stick-down"]="shared_lstick_down", ["l-stick-left"]="shared_lstick_left", ["l-stick-press"]="shared_lstick_click", ["l-stick-right"]="shared_lstick_right", ["l-stick-up"]="shared_lstick_up", ["l1"]="xbox_lb", ["l2"]="xbox_lt", ["mute"]="xbox_button_share", ["options"]="xbox360_button_start", ["paddle-left"]="xbox_p1", ["paddle-right"]="xbox_p2", ["ps"]="xbox_button_logo", ["r-stick"]="shared_rstick", ["r-stick-down"]="shared_rstick_down", ["r-stick-left"]="shared_rstick_left", ["r-stick-press"]="shared_rstick_click", ["r-stick-right"]="shared_rstick_right", ["r-stick-up"]="shared_rstick_up", ["r1"]="xbox_rb", ["r2"]="xbox_rt", ["square"]="shared_button_x", ["triangle"]="shared_button_y"},
  switch = {["circle"]="shared_button_a", ["create"]="switchpro_button_minus", ["cross"]="shared_button_b", ["dpad"]="switchpro_dpad", ["dpad-down"]="switchpro_dpad_down", ["dpad-left"]="switchpro_dpad_left", ["dpad-right"]="switchpro_dpad_right", ["dpad-up"]="switchpro_dpad_up", ["l-stick"]="switchpro_lstick", ["l-stick-down"]="switchpro_lstick_down", ["l-stick-left"]="switchpro_lstick_left", ["l-stick-press"]="switchpro_lstick_click", ["l-stick-right"]="switchpro_lstick_right", ["l-stick-up"]="switchpro_lstick_up", ["l1"]="switchpro_l", ["l2"]="switchpro_l2", ["mute"]="switchpro_button_capture", ["options"]="switchpro_button_plus", ["paddle-left"]="switchpro_gl", ["paddle-right"]="switchpro_gr", ["ps"]="switchpro_button_home", ["r-stick"]="switchpro_rstick", ["r-stick-down"]="switchpro_rstick_down", ["r-stick-left"]="switchpro_rstick_left", ["r-stick-press"]="switchpro_rstick_click", ["r-stick-right"]="switchpro_rstick_right", ["r-stick-up"]="switchpro_rstick_up", ["r1"]="switchpro_r", ["r2"]="switchpro_r2", ["square"]="shared_button_y", ["triangle"]="shared_button_x"},
  deck = {["circle"]="shared_button_b", ["create"]="sd_button_view", ["cross"]="shared_button_a", ["dpad"]="shared_dpad", ["dpad-down"]="shared_dpad_down", ["dpad-left"]="shared_dpad_left", ["dpad-right"]="shared_dpad_right", ["dpad-up"]="shared_dpad_up", ["fn-left"]="sd_l5", ["fn-right"]="sd_r5", ["l-stick"]="shared_lstick", ["l-stick-down"]="shared_lstick_down", ["l-stick-left"]="shared_lstick_left", ["l-stick-press"]="shared_lstick_click", ["l-stick-right"]="shared_lstick_right", ["l-stick-up"]="shared_lstick_up", ["l1"]="sd_l1", ["l2"]="sd_l2", ["options"]="sd_button_menu", ["paddle-left"]="sd_l4", ["paddle-right"]="sd_r4", ["ps"]="sd_button_steam", ["r-stick"]="shared_rstick", ["r-stick-down"]="shared_rstick_down", ["r-stick-left"]="shared_rstick_left", ["r-stick-press"]="shared_rstick_click", ["r-stick-right"]="shared_rstick_right", ["r-stick-up"]="shared_rstick_up", ["r1"]="sd_r1", ["r2"]="sd_r2", ["square"]="shared_button_x", ["triangle"]="shared_button_y"},
  steamc = {["circle"]="shared_button_b", ["create"]="sc_button_l_arrow", ["cross"]="shared_button_a", ["dpad"]="sc_dpad", ["dpad-down"]="sc_dpad_down", ["dpad-left"]="sc_dpad_left", ["dpad-right"]="sc_dpad_right", ["dpad-up"]="sc_dpad_up", ["l-stick"]="shared_lstick", ["l-stick-down"]="shared_lstick_down", ["l-stick-left"]="shared_lstick_left", ["l-stick-press"]="shared_lstick_click", ["l-stick-right"]="shared_lstick_right", ["l-stick-up"]="shared_lstick_up", ["l1"]="sc_lb", ["l2"]="sc_lt", ["options"]="sc_button_r_arrow", ["paddle-left"]="sc_lg", ["paddle-right"]="sc_rg", ["ps"]="sc_button_steam", ["r-stick"]="shared_rstick", ["r-stick-down"]="shared_rstick_down", ["r-stick-left"]="shared_rstick_left", ["r-stick-press"]="shared_rstick_click", ["r-stick-right"]="shared_rstick_right", ["r-stick-up"]="shared_rstick_up", ["r1"]="sc_rb", ["r2"]="sc_rt", ["square"]="shared_button_x", ["touchpad"]="sc_touchpad", ["triangle"]="shared_button_y"},
}
D.styles = {"ps5","ps4","xbox","xbox360","switch","deck","steamc","generic","classic"}
D.styleNames = {ps5="PlayStation 5", ps4="PlayStation 4", xbox="Xbox Series / One", xbox360="Xbox 360",
  switch="Switch Pro", deck="Steam Deck", steamc="Steam Controller", generic="Generic", classic="Classic"}

local face = {cross=true, circle=true, square=true, triangle=true}
local psColor = {cross="ps_color_button_x", circle="ps_color_button_circle", square="ps_color_button_square", triangle="ps_color_button_triangle"}
local abColor = {cross="shared_color_button_a", circle="shared_color_button_b", square="shared_color_button_x", triangle="shared_color_button_y"}
local coloured = {ps5=psColor, ps4=psColor, xbox=abColor, xbox360=abColor}

local generic = {cross="a", circle="b", square="x", triangle="y", l1="lb", r1="rb", l2="lt", r2="rt"}
for _, n in ipairs({"dpad","dpad-up","dpad-down","dpad-left","dpad-right","l-stick","r-stick","l-stick-up","l-stick-down",
    "l-stick-left","l-stick-right","r-stick-up","r-stick-down","r-stick-left","r-stick-right","l-stick-press","r-stick-press"}) do
  generic[n] = n
end

-- path of a prompt image
function D.file(name)
  local style = D.style
  if style == "classic" then return "ds4menu/icons/" .. name .. ".svg" end
  if style == "generic" and generic[name] then return "ds4menu/icons/generic/" .. generic[name] .. ".svg" end
  local file = D.colored and face[name] and coloured[style] and coloured[style][name]
  file = file or (glyphs[style] and glyphs[style][name]) or glyphs.ps5[name]
  if file then return "ds4menu/icons/steam/" .. file .. ".png" end
  return "ds4menu/icons/" .. name .. ".svg"
end

local ab = {cross="A", circle="B", square="X", triangle="Y", l1="LB", r1="RB", l2="LT", r2="RT", l3="LS", r3="RS"}
local function names(over)
  local t = {}
  for k, v in pairs(ab) do t[k] = v end
  for k, v in pairs(over) do t[k] = v end
  return t
end
local labels = {
  xbox = names({options="Menu", share="View", ps="Guide"}),
  xbox360 = names({options="Start", share="Back", ps="Guide"}),
  switch = names({cross="B", circle="A", square="Y", triangle="X", l1="L", r1="R", l2="ZL", r2="ZR",
    options="+", share="-", ps="Home"}),
  deck = names({l1="L1", r1="R1", l2="L2", r2="R2", l3="L3", r3="R3", options="Menu", share="View", ps="Steam"}),
  steamc = names({ps="Steam"}),
  generic = names({}),
}
function D.label(n)
  local own = labels[D.style]
  if own and own[n] then return own[n] end
  return info[n] and info[n][1] or n
end
function D.icon(n) return info[n] and D.file(info[n][2]) end

-- virtual controller buttons that can be a remap target
D.padButtons = {"cross","circle","square","triangle","dpadUp","dpadDown","dpadLeft","dpadRight",
  "l1","r1","l2","r2","l3","r3","options","share","ps","touchpad","mute","fnl","fnr","blp","brp"}
D.xbox = {cross="a",circle="b",square="x",triangle="y",l1="lb",r1="rb",l3="ls",r3="rs",share="back",
  options="start",ps="guide",dpadUp="dup",dpadDown="ddown",dpadLeft="dleft",dpadRight="dright"}

D.keys = {}
local function k(code, name) D.keys[#D.keys+1] = {code=code, name=name} end
for i = 65, 90 do k(i, string.char(i)) end
for i = 48, 57 do k(i, string.char(i)) end
for _, v in ipairs({{32,"Space"},{13,"Enter"},{27,"Esc"},{9,"Tab"},{8,"Backspace"},
  {160,"Left Shift"},{161,"Right Shift"},{162,"Left Ctrl"},{163,"Right Ctrl"},{164,"Left Alt"},{165,"Right Alt"},{91,"Windows"},{20,"Caps Lock"},
  {38,"Arrow Up"},{40,"Arrow Down"},{37,"Arrow Left"},{39,"Arrow Right"},
  {45,"Insert"},{46,"Delete"},{36,"Home"},{35,"End"},{33,"Page Up"},{34,"Page Down"},{44,"Print Screen"},
  {186,"; :"},{187,"= +"},{188,", <"},{189,"- _"},{190,". >"},{191,"/ ?"},{192,"` ~"},{219,"[ {"},{220,"\\ |"},{221,"] }"},{222,"' \""},
  {173,"Volume mute"},{174,"Volume down"},{175,"Volume up"},{176,"Next track"},{177,"Previous track"},{179,"Play / Pause"}}) do k(v[1], v[2]) end
for i = 1, 24 do k(111 + i, "F" .. i) end
for i = 0, 9 do k(96 + i, "Numpad " .. i) end
for _, v in ipairs({{106,"Numpad *"},{107,"Numpad +"},{109,"Numpad -"},{110,"Numpad ."},{111,"Numpad /"}}) do k(v[1], v[2]) end
local byCode = {}
for _, key in ipairs(D.keys) do byCode[key.code] = key.name end
function D.keyName(c) return byCode[c] or ("Key " .. tostring(c)) end

local function stick()
  return {mode="stick", deadzone=0.05, anti=0, maxzone=1, maxoutput=1, sens=1, curve=1,
          vscale=1, rotate=0, invertX=false, invertY=false, square=false, threshold=0.5}
end
local function trigger()
  return {deadzone=0, anti=0, maxzone=1, maxoutput=1, curve=1, hair=false, fireAt=0.3,
          effect="off", start=2, stop=7, strength=5, freq=40}
end

function D.newAssist()
  return {preset="off", center=false, reach=false, snapback=0, smooth=0, precision=0, axisLock=0, jitter=0, boost=0}
end

function D.newProfile(name)
  return {
    name=name, output="dualsense", bindings={}, holds={}, assist={ls=D.newAssist(), rs=D.newAssist()}, shiftButton="none", shiftOrder="first", macros={}, combos={},
    ls=stick(), rs=stick(), swapSticks=false, l2=trigger(), r2=trigger(),
    mouse={speed=1400, curve=1.8, scroll=12, wheel=120},
    touch={mouse=false, sens=1.0, swipe=300, zones=false},
    gyro={mode="passthrough", activation="always", button="l2", sens=12, fullDps=250, invertX=false, invertY=false},
    led={r=0, g=90, b=255}, player=1, rumble=true, turboMs=60,
    wheel={button="none", stick="rs", pages={{name="", slots={}, titles={}}}},
    sniper={button="none", factor=0.4, mode="hold", left=false, send=false},
    flick={pixels=6000, time=0.1, threshold=0.9},
    tilt={on=false, range=45, deadzone=3, invert=false, recentre="none"},
    effects={light="solid", speed=1},
    crosshair={on=false, shape="Cross", r=0, g=255, b=0, a=255, size=8, gap=4, thickness=2, outline=true,
               x=0, y=0, design=""},
  }
end
D.colors = {{"Blue",0,90,255},{"Red",255,20,20},{"Green",0,220,80},{"Orange",255,140,0},
  {"Purple",150,40,255},{"Pink",255,40,160},{"Cyan",0,210,230},{"White",255,255,255}}

-- settings shared by all profiles
function D.newBattery()
  return {on=false, when="always", corner="topright", x=30, y=30, size=100, percent=true, warn=true}
end
function D.newDisplay() return {on=false, type="edge", x=30, y=30, size=100, opacity=240, background=true, values=false} end
function D.newKeyboard()
  return {layout="QWERTY", position="Center", size=55, x=0, y=0, bg=235, accents=false, stickMove=false}
end
function D.newUi() return {zoom=100, bg=250, anim=true, prompts="ps5", colored=true, accent="steam"} end
function D.newGlobal()
  return {combos={}, comboPriority="profile", openCombo="file", popup=true, popupTime=2, learn=true, lang="en",
    switchBuzz=false, setupDone=false, openChat=true, sendChat=true}
end
D.openCombos = {file=false, ps={"ps"}, fnrps={"fnr","ps"}, fnlps={"fnl","ps"},
  psoptions={"ps","options"}, createoptions={"share","options"}}
function D.newIndicator()
  return {show=true, delay=0.2, size=25, width=3, color=1, opacity=255, bg=-1, x=0, y=75}
end
D.zones = {"tz1","tz2","tz3","tz4","tz5","tz6"}
D.zoneNames = {"Top left","Top middle","Top right","Bottom left","Bottom middle","Bottom right"}
for i, z in ipairs(D.zones) do
  D.inputs[#D.inputs+1] = z
  info[z] = {"Touchpad " .. D.zoneNames[i]:lower(), "touchpad"}
end
-- which of the 3 x 2 zones a finger position is in
function D.zoneAt(x, y)
  local col = math.max(0, math.min(2, math.floor(x * 3 / 1920)))
  return D.zones[col + ((y or 0) >= 540 and 3 or 0) + 1]
end
return D
