-- Xbox One / Xbox Wireless Controller parser
-- DS4Lua controller.registerDevice API.
--
-- Supported transports:
--   * XInput report tables (from XInputDeviceManager): transport == "xinput"
--   * Xbox One GIP input reports (USB / Xbox Wireless Adapter): 0x20
--   * Xbox One Bluetooth HID reports (Xbox One S / Series): 0x01
--   * Separate Xbox Guide / virtual-key report: 0x07
--
-- Microsoft VID: 0x045E
-- Common PIDs:
--   0x02D1 Xbox One wired controller
--   0x02DD Xbox One wireless adapter controller
--   0x02E0 Xbox One S Bluetooth controller
--   0x02FD Xbox One S Bluetooth controller (alternate firmware)
--   0x02E3 Xbox One Elite
--   0x02EA Xbox One S controller (additional firmware / USB identity)
--   0x02FF Xbox controller (USB HID identity reported by this device)
--   0x0B05 Elite Series 2
--   0x0B12 Xbox Wireless Controller (Series, USB)
--   0x0B13 Xbox Wireless Controller (Series, Bluetooth)

local bit = bit32

local VENDOR_ID = 0x045E

-- Adjust to match your profile / virtual controller expectations:
--   255  = 8-bit DS4/DualSense trigger range (most common cause of "over pulling")
--   1023 = 10-bit BT range
local TRIGGER_MAX = 255
local INVERT_Y = true

local PRODUCT_IDS = {
    [721] = true,
    [733] = true,
    [736] = true,
    [765] = true,
    [739] = true,
    [746] = true,
    [767] = true, -- 0x02FF
    [2821] = true,
    [2834] = true,
    [2835] = true,
}

local function u8(value)
    return bit.band(value or 0, 0xFF)
end

local function readByte(report, index)
    return u8(report.getByte(index))
end

local function readUInt16(report, index)
    if report.getUInt16 then
        return bit.band(report.getUInt16(index) or 0, 0xFFFF)
    end

    local lo = readByte(report, index)
    local hi = readByte(report, index + 1)
    return lo + hi * 256
end

local function readInt16(report, index)
    if report.getInt16 then
        return report.getInt16(index) or 0
    end

    local value = readUInt16(report, index)
    if value >= 0x8000 then
        value = value - 0x10000
    end
    return value
end

local function isBluetoothDevice(device)
    if not device then
        return false
    end

    if device.isBluetooth == true then
        return true
    end

    local transport = string.lower(tostring(device.transport or ""))
    if transport == "bt"
        or transport == "bluetooth"
        or transport == "hid-bt"
    then
        return true
    end

    local path = string.lower(tostring(device.devicePath or ""))
    return path:find("bthenum", 1, true) ~= nil
        or path:find("00001124", 1, true) ~= nil
        or device.inputReportId == 0x01
end

local function createState()
    return {
        buttons = {},
        axes = {},
        triggers = {},
    }
end

local function setXboxButtons(state, a, b, x, y, lb, rb, view, menu, ls, rs, guide, share)
    local buttons = state.buttons

    buttons.a = a == true
    buttons.b = b == true
    buttons.x = x == true
    buttons.y = y == true

    -- Aliases used by the existing DS4-oriented profiles.
    buttons.cross = buttons.a
    buttons.circle = buttons.b
    buttons.square = buttons.x
    buttons.triangle = buttons.y

    buttons.l1 = lb == true
    buttons.r1 = rb == true
    --buttons.view = view == true
    buttons.share = view == true
    buttons.options = menu == true
    buttons.menu = buttons.options
    buttons.l3 = ls == true
    buttons.r3 = rs == true

    -- Bind Xbox Share to Mute (and mirror to share alias).
    buttons.mute = share == true
    --buttons.share = buttons.mute

    buttons.guide = guide == true
    buttons.ps = buttons.guide
end

local function parseHat(hat, buttons)
    -- HID hat values: 0=N, 1=NE, 2=E, 3=SE,
    -- 4=S, 5=SW, 6=W, 7=NW, 8 (or 15)=neutral.
    hat = bit.band(hat or 0x0F, 0x0F)

    buttons.dpadUp = hat == 0 or hat == 1 or hat == 7
    buttons.dpadRight = hat == 1 or hat == 2 or hat == 3
    buttons.dpadDown = hat == 3 or hat == 4 or hat == 5
    buttons.dpadLeft = hat == 5 or hat == 6 or hat == 7
end

local function scaleTrigger(value, sourceMax)
    if sourceMax <= 0 then
        return 0
    end
    if value < 0 then
        value = 0
    elseif value > sourceMax then
        value = sourceMax
    end
    if sourceMax == TRIGGER_MAX then
        return value
    end
    return math.floor((value * TRIGGER_MAX) / sourceMax + 0.5)
end

local function normalizeStick(value, isY)
    -- Keep signed 16-bit range, optionally inverting Y axis to match profile.
    if isY and INVERT_Y then
        if value == -32768 then
            return 32767
        end
        return -value
    end
    return value
end

local function parseXInput(report, len)
    -- Compact 13-byte payload produced by XInputDeviceManager.SerializeGamepadPayload:
    --   [0]     = 0x20 tag
    --   [1..2]  = wButtons (LE, includes 0x0400 Guide/PS bit, optional 0x0800 Share bit)
    --   [3]     = bLeftTrigger (0..255)
    --   [4]     = bRightTrigger (0..255)
    --   [5..6]  = sThumbLX (signed LE)
    --   [7..8]  = sThumbLY (signed LE)
    --   [9..10] = sThumbRX (signed LE)
    --   [11..12]= sThumbRY (signed LE)
    if len < 13 then
        return nil
    end

    local buttonsMask = readUInt16(report, 1)
    local state = createState()

    state.buttons.dpadUp = bit.band(buttonsMask, 0x0001) ~= 0
    state.buttons.dpadDown = bit.band(buttonsMask, 0x0002) ~= 0
    state.buttons.dpadLeft = bit.band(buttonsMask, 0x0004) ~= 0
    state.buttons.dpadRight = bit.band(buttonsMask, 0x0008) ~= 0

    setXboxButtons(
        state,
        bit.band(buttonsMask, 0x1000) ~= 0,               -- A
        bit.band(buttonsMask, 0x2000) ~= 0,               -- B
        bit.band(buttonsMask, 0x4000) ~= 0,               -- X
        bit.band(buttonsMask, 0x8000) ~= 0,               -- Y
        bit.band(buttonsMask, 0x0100) ~= 0,               -- LB
        bit.band(buttonsMask, 0x0200) ~= 0,               -- RB
        bit.band(buttonsMask, 0x0020) ~= 0,               -- View
        bit.band(buttonsMask, 0x0010) ~= 0,               -- Menu
        bit.band(buttonsMask, 0x0040) ~= 0,               -- LS
        bit.band(buttonsMask, 0x0080) ~= 0,               -- RS
        bit.band(buttonsMask, 0x0400) ~= 0,               -- Guide / PS
        bit.band(buttonsMask, 0x0800) ~= 0                -- Share -> Mute
    )

    state.triggers.l2 = scaleTrigger(readByte(report, 3), 255)
    state.triggers.r2 = scaleTrigger(readByte(report, 4), 255)

    state.axes.lx = normalizeStick(readInt16(report, 5), false)
    state.axes.ly = normalizeStick(readInt16(report, 7), true)
    state.axes.rx = normalizeStick(readInt16(report, 9), false)
    state.axes.ry = normalizeStick(readInt16(report, 11), true)

    state.minimal = false
    state.transport = "xinput"
    return state
end

local function parseBluetooth(report, len)
    -- Xbox One S / Series Bluetooth HID report:
    -- report ID 0x01 followed by 16 bytes of payload (some firmwares
    -- expose an extra byte at index 16 where Share may appear).
    if len < 16 then
        return nil
    end

    local state = createState()

    -- Byte zero is the HID report ID.
    state.axes.lx = normalizeStick(readInt16(report, 1), false)
    state.axes.ly = normalizeStick(readInt16(report, 3), true)
    state.axes.rx = normalizeStick(readInt16(report, 5), false)
    state.axes.ry = normalizeStick(readInt16(report, 7), true)

    -- 10-bit trigger values, 0..1023.
    state.triggers.l2 = scaleTrigger(bit.band(readUInt16(report, 9), 0x03FF), 1023)
    state.triggers.r2 = scaleTrigger(bit.band(readUInt16(report, 11), 0x03FF), 1023)

    -- The Xbox Bluetooth HID layout uses a hat switch followed by buttons.
    local hat = readByte(report, 13)
    parseHat(hat, state.buttons)

    local b0 = readByte(report, 14)
    local b1 = len > 15 and readByte(report, 15) or 0
    local b2 = len > 16 and readByte(report, 16) or 0
    local share = bit.band(b2, 0x01) ~= 0

    -- Button usages in the standard Xbox Bluetooth descriptor.
    setXboxButtons(
        state,
        bit.band(b0, 0x01) ~= 0, -- A
        bit.band(b0, 0x02) ~= 0, -- B
        bit.band(b0, 0x08) ~= 0, -- X
        bit.band(b0, 0x10) ~= 0, -- Y
        bit.band(b0, 0x20) ~= 0, -- LB
        bit.band(b0, 0x40) ~= 0, -- RB
        bit.band(b0, 0x80) ~= 0, -- View
        bit.band(b1, 0x01) ~= 0, -- Menu
        bit.band(b1, 0x02) ~= 0, -- Left stick click
        bit.band(b1, 0x04) ~= 0, -- Right stick click
        false,
        bit.band(b0, 0x01) ~= 0  -- Share / Mute
    )

    state.minimal = false
    state.transport = "bluetooth"
    return state
end

local function parseGuideReport(report, len, bluetooth)
    -- GIP virtual-key reports carry the key state at byte 4.
    -- Bluetooth HID report 0x02 is the separate Consumer/Guide report.
    local state = createState()
    local guide
    if bluetooth then
        if len < 2 then
            return nil
        end
        guide = bit.band(readByte(report, 1), 0x01) ~= 0
    else
        if len < 5 then
            return nil
        end
        guide = bit.band(readByte(report, 4), 0x03) ~= 0
    end
    setXboxButtons(
        state,
        false, false, false, false,
        false, false, false, false, false, false,
        guide,
        false
    )

    state.guideOnly = true
    return state
end

local function parseGip(report, len)
    -- GIP input packet (USB / Xbox Wireless Adapter).
    -- Byte 0 command 0x20, byte 1 sequence, byte 2 payload length,
    -- byte 3 packet flags; controller state begins at byte 4.
    if len < 18 then
        return nil
    end

    local state = createState()
    local b0 = readByte(report, 4)
    local b1 = readByte(report, 5)

    -- D-pad is a four-bit directional mask in GIP.
    state.buttons.dpadUp = bit.band(b1, 0x01) ~= 0
    state.buttons.dpadDown = bit.band(b1, 0x02) ~= 0
    state.buttons.dpadLeft = bit.band(b1, 0x04) ~= 0
    state.buttons.dpadRight = bit.band(b1, 0x08) ~= 0

    setXboxButtons(
        state,
        bit.band(b0, 0x10) ~= 0, -- A
        bit.band(b0, 0x20) ~= 0, -- B
        bit.band(b0, 0x40) ~= 0, -- X
        bit.band(b0, 0x80) ~= 0, -- Y
        bit.band(b1, 0x10) ~= 0, -- LB
        bit.band(b1, 0x20) ~= 0, -- RB
        bit.band(b0, 0x08) ~= 0, -- View
        bit.band(b0, 0x04) ~= 0, -- Menu
        bit.band(b1, 0x40) ~= 0, -- LS
        bit.band(b1, 0x80) ~= 0, -- RS
        false,
        false
    )

    -- GIP trigger values are unsigned 16-bit values.
    state.triggers.l2 = scaleTrigger(readUInt16(report, 6), 65535)
    state.triggers.r2 = scaleTrigger(readUInt16(report, 8), 65535)

    -- GIP stick values are signed little-endian 16-bit values.
    state.axes.lx = normalizeStick(readInt16(report, 10), false)
    state.axes.ly = normalizeStick(readInt16(report, 12), true)
    state.axes.rx = normalizeStick(readInt16(report, 14), false)
    state.axes.ry = normalizeStick(readInt16(report, 16), true)

    state.minimal = false
    state.transport = "gip"
    return state
end

local function parse(report)
    if not report then
        return nil
    end

    local len = report.getLength and report.getLength() or nil
    if not len or len < 2 then
        return nil
    end

    if report.transport == "xinput" then
        return parseXInput(report, len)
    end

    local reportId = readByte(report, 0)

    if reportId == 0x20 then
        return parseGip(report, len)
    end

    if reportId == 0x07 then
        return parseGuideReport(report, len, false)
    end

    if reportId == 0x02 then
        return parseGuideReport(report, len, true)
    end

    if reportId == 0x01 then
        return parseBluetooth(report, len)
    end

    return nil
end

local function createBluetoothOutput(data)
    -- Bluetooth HID output report 0x03.
    -- Motor magnitudes are kept as 8-bit values.
    local report = {}
    for i = 0, 8 do
        report[i] = 0
    end

    report[0] = 0x03
    report[1] = 0x03 -- enable low/high frequency motors
    report[2] = 0x00
    report[3] = 0x00
    report[4] = u8(data.rumbleLeft)
    report[5] = u8(data.rumbleRight)
    report[6] = 0x00 -- left trigger motor
    report[7] = 0x00 -- right trigger motor
    report[8] = 0x00

    return report
end

local gipSequence = 0

local function createGipOutput(data)
    -- GIP force-feedback command (0x09).
    local report = {}
    for i = 0, 11 do
        report[i] = 0
    end

    report[0] = 0x09
    report[1] = gipSequence
    gipSequence = (gipSequence + 1) % 16
    report[2] = 0x09
    report[3] = 0x00
    report[4] = 0x0F
    report[5] = 0x00 -- left trigger motor
    report[6] = 0x00 -- right trigger motor
    report[7] = u8(data.rumbleLeft)
    report[8] = u8(data.rumbleRight)
    report[9] = 0xFF -- duration
    report[10] = 0x00 -- delay
    report[11] = 0x00 -- repeat count

    return report
end

controller.registerDevice({
    name = "Xbox One Wireless Controller",

    vendorId = VENDOR_ID,

    match = function(device)
        if not device then
            return false
        end

        if device.vendorId ~= VENDOR_ID then
            return false
        end

        if not PRODUCT_IDS[device.productId] then
            return false
        end

        if device.transport == "ble" then
            return false
        end

        local transport = device.transport
        return transport == nil
            or transport == "hid"
            or transport == "bt"
            or transport == "bluetooth"
            or transport == "hid-bt"
            or transport == "usb"
            or transport == "xinput"
    end,

    parse = parse,

    output = function(device, data)
        data = data or {}

        if isBluetoothDevice(device) then
            return createBluetoothOutput(data)
        end

        return createGipOutput(data)
    end
})
