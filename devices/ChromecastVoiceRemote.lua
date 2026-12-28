-- Chromecast Voice Remote (VID: 0x18D1, PID: 0x9450 / "A3")
-- Parses HID/GATT reports using getByte() and bit32 masks/shifts (DualSense5.lua style).

local VENDOR_ID  = 0x18D1
local PRODUCT_ID = 0x9450

local MIC_CTRL = {
    STOP  = 0x00,
    START = 0x04,
    OPEN  = 0x08,
    SYNC  = 0x0A,
    CAPS  = 0x0B,
}

local BLE = {
    addressType = 0,
    service = "AB5E0001-5A21-4F05-BC7D-AF01F617B664",
    characteristics = {
        voiceTx   = "AB5E0002-5A21-4F05-BC7D-AF01F617B664",
        voiceRx   = "AB5E0003-5A21-4F05-BC7D-AF01F617B664",
        voiceCtrl = "AB5E0004-5A21-4F05-BC7D-AF01F617B664",
    },
    handles = {
        consumerKey = 50,
        voiceFrameA = 58,
        voiceFrameB = 69,
        voiceCtrl   = 72,
    },
}

local function normalizeAddress(address)
    if not address then return nil end
    return (string.upper(string.gsub(address, "[:%-]", "")))
end

local function isSupportedTransport(device)
    if not device or device.transport == nil then
        return true
    end

    local t = string.lower(tostring(device.transport))
    return t == "ble"
        or t == "bluetooth-le"
        or t == "bluetooth_le"
        or t == "bluetooth"
        or t == "gatt"
        or t == "hid"
end

local function isConsumerControlNode(device)
    local usagePage = device.usagePage or device.up
    local usage = device.usage or device.u
    if usagePage == 0x0C and (usage == nil or usage == 0 or usage == 0x01) then
        return true
    end

    local path = string.lower(tostring(device.devicePath or device.path or ""))
    return string.find(path, "up:000c", 1, true) ~= nil
end

local function isChromecastRemote(device)
    if not device then
        return false
    end

    if not isSupportedTransport(device) then
        return false
    end

    local vid = device.vendorId or device.vid
    local pid = device.productId or device.pid
    if vid == VENDOR_ID then
        if pid == PRODUCT_ID or pid == nil or pid == 0 or isConsumerControlNode(device) then
            return true
        end
    end

    local name = string.lower(device.name or "")
    local matchesName =
        name == "a3"
        or string.find(name, "chromecast", 1, true) ~= nil
        or string.find(name, "g10", 1, true) ~= nil

    local matchesAddress =
        normalizeAddress(device.address) == "19D000193930"

    return matchesName or matchesAddress
end

local function buildMicCommand(cmd)
    if cmd == MIC_CTRL.OPEN then
        return { 0x0C, 0x00 }
    elseif cmd == MIC_CTRL.CAPS then
        return { 0x0A, 0x01, 0x00, 0x00, 0x03, 0x01 }
    end
    return nil
end

-- Returns the list of key indices in a button report, or nil if it isn't one.
--   01 xx yy          HID report, with report ID
--   xx yy  /  01 xx   GATT 2A4D value, or a shortened HID report
--   xx                1-byte notification variant
--   xx yy 00 00 00 00 00 00   8-byte vendor key notification
local function keyIndices(report, len)
    local b0 = report.getByte(0)
    local b1 = len >= 2 and report.getByte(1) or 0
    local slots

    if len == 1 then
        slots = { b0 }
    elseif len == 2 then
        if b0 == 0x01 and b1 ~= 0 then
            slots = { b1 }
        elseif b0 ~= 0 or b1 == 0 then
            slots = { b0, b1 }
        end
    elseif len == 3 and b0 == 0x01 then
        slots = { b1 } -- byte 2 repeats an older button on this setup, so ignore it
    elseif len == 8 then
        for i = 2, 7 do
            if report.getByte(i) ~= 0 then return nil end
        end
        slots = { b0, b1 }
    end

    if not slots then return nil end
    for _, index in ipairs(slots) do
        if index > 17 then return nil end
    end
    return slots
end

local function registerChromecastRemote()
    controller.registerDevice({
        name      = "Chrome Cast Remote (BLE)",
        vendorId  = VENDOR_ID,
        productId = PRODUCT_ID,
        pingDevice = true,
        match = function(device)
            return isChromecastRemote(device)
        end,

        ble = {
            services = {
                "180A",
                "180F",
                "1812",
                BLE.service,
            },
            characteristics = {
                "2A19",
                "2A4B",
                "2A4D",
                BLE.characteristics.voiceTx,
                BLE.characteristics.voiceRx,
                BLE.characteristics.voiceCtrl,
            },
        },

        axes = {},

        parse = function(report)
            if not report or type(report.getLength) ~= "function" then
                return nil
            end

            local len = report.getLength()
            if not len or len < 1 then
                return nil
            end

            -- DEBUG: print every report; delete once the buttons work
            local raw = {}
            for i = 0, len - 1 do
                raw[#raw + 1] = string.format("%02X", report.getByte(i) % 256)
            end
            print("CCR handle=" .. tostring(report.handle) .. " len=" .. len .. " data=" .. table.concat(raw, " "))

            local handle = report.handle -- only used to spot voice packets
            local b0 = report.getByte(0)
            local b1 = len >= 2 and report.getByte(1) or 0

            local state = {
                buttons = {},
                axes    = {},
                triggers = {},
                voice   = nil,
            }

            -- 1. Voice ADPCM frames
            if handle == BLE.handles.voiceFrameA
                or handle == BLE.handles.voiceFrameB
                or (len > 8 and (b0 == 0x10 or b0 == 0x11)) then
                if len >= 5 then
                    local frames = {}
                    for i = 4, len - 1 do
                        frames[#frames + 1] = report.getByte(i)
                    end
                    state.voice = {
                        type         = "adpcm_frame",
                        handle       = handle,
                        prevSample   = b1,
                        index        = report.getByte(3),
                        payloadBytes = frames,
                    }
                end
                return state
            end

            -- 2. Voice control packets (opcode is the first byte).
            -- Don't guess from the opcode on short reports: 0x0A is also
            -- "home" and 0x0C is also "volume up".
            if handle == BLE.handles.voiceCtrl
                or (len >= 4 and len ~= 8
                    and (b0 == 0x04 or b0 == 0x0A or b0 == 0x0B or b0 == 0x0C)) then
                state.voice = {
                    type   = "ctrl",
                    opcode = b0,
                }
                return state
            end

            -- 3. Button reports, whatever handle they arrive on
            local slots = keyIndices(report, len)
            if not slots then
                return nil
            end

            -- The report holds up to two button numbers (not HID usages)
            local first, second = slots[1], slots[2]
            local function down(n)
                return first == n or second == n
            end
            local b = state.buttons

            b.power      = down(1)
            b.playPause  = down(2)
            b.dpadUp     = down(3)
            b.dpadDown   = down(4)
            b.dpadLeft   = down(5)
            b.dpadRight  = down(6)
            b.select     = down(7)
            b.mute       = down(8)
            b.assistant  = down(9)
            b.home       = down(10)
            b.back       = down(11)
            b.volumeUp   = down(12)
            b.volumeDown = down(13)
            b.youtube    = down(14)
            b.netflix    = down(15)
            b.app3       = down(16)
            b.returnKey  = down(17) -- TV / input

            -- Pad names, as in the DualSense definition
            b.cross    = b.select
            b.circle   = b.back
            b.triangle = b.assistant
            b.square   = b.mute
            b.ps       = b.home
            b.l1       = b.volumeDown
            b.r1       = b.volumeUp
            b.share    = b.youtube
            b.options  = b.netflix
            b.touchpad = b.playPause

            state.rawIndex = first

            return state
        end,

        output = function(device, data)
            if not data or not isSupportedTransport(device) then
                return nil
            end

            if data.voiceCommand == nil then
                return nil
            end

            local payload = buildMicCommand(data.voiceCommand)
            if not payload then
                return nil
            end

            return {
                characteristic = BLE.characteristics.voiceTx,
                payload        = payload,
            }
        end,
    })
end

registerChromecastRemote()