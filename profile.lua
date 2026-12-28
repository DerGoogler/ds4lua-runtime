-- DS4Lua controller menu.  Open it with FnR + PS.
-- Standard DualSense / DS4 pads have no Fn buttons: change OPEN_COMBO, e.g. { "ps", "options" }.
local OPEN_COMBO = { "ps" }

local app = require("ds4menu.app")
app.init(OPEN_COMBO)

function update(dt) app.update(dt) end
function draw() app.draw() end
function destroy() app.destroy() end
