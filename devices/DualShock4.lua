
-- DualShock 4 (CUH-ZCT1 / CUH-ZCT2)
-- Sony VID: 0x054C
-- DS4 v1 PID: 0x05C4
-- DS4 v2 PID: 0x09CC
--
-- USB input:       0x01 / 64 bytes
-- Bluetooth input: 0x11 / 78-byte report, often padded to 547 bytes
-- BT alternate:    0x01 / PC-friendly report
-- USB output:      0x05 / 32 bytes
-- Bluetooth output:0x11 / 78 bytes
--
-- Preserves the DS4Lua controller.registerDevice API.

local bit = bit32

local USB_INPUT_LENGTH = 64
local BT_INPUT_LENGTH = 78
local BT_INPUT_BUFFER_LENGTH = 547

local USB_OUTPUT_LENGTH = 32
local BT_OUTPUT_LENGTH = 78

local USB_REPORT_ID = 0x01
local BT_REPORT_ID = 0x11

local function u8(value)
    return bit.band(value or 0, 0xFF)
end

local function readByte(report, index)
    return u8(report.getByte(index) or 0)
end

local function readInt16(report, index)
    if report.getInt16 then
        return report.getInt16(index) or 0
    end

    local lo = readByte(report, index)
    local hi = readByte(report, index + 1)

    local value = lo + hi * 256

    if value >= 32768 then
        value = value - 65536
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

    if path:find("bthenum", 1, true)
        or path:find("00001124", 1, true)
    then
        return true
    end

    return device.inputReportId == BT_REPORT_ID
end

-- Standard reflected CRC32, with the Sony protocol prefix.
local function crc32Seeded(seed, bytes, count)
    local crc = 0xFFFFFFFF

    local function addByte(value)
        crc = bit.bxor(crc, u8(value))

        for _ = 1, 8 do
            local low = bit.band(crc, 1)

            crc = bit.rshift(crc, 1)

            if low ~= 0 then
                crc = bit.bxor(crc, 0xEDB88320)
            end
        end
    end

    addByte(seed)

    for i = 0, count - 1 do
        addByte(bytes[i])
    end

    return bit.band(bit.bnot(crc), 0xFFFFFFFF)
end

local function readLittleEndian32(bytes, offset)
    return bit.bor(
        bytes[offset],
        bit.lshift(bytes[offset + 1], 8),
        bit.lshift(bytes[offset + 2], 16),
        bit.lshift(bytes[offset + 3], 24)
    )
end

local function writeLittleEndian32(bytes, offset, value)
    for i = 0, 3 do
        bytes[offset + i] = u8(bit.rshift(value, i * 8))
    end
end

local function verifyBluetoothInputCrc(report)
    if report.getLength() < BT_INPUT_LENGTH then
        return false, "short"
    end

    local bytes = {}

    for i = 0, BT_INPUT_LENGTH - 1 do
        bytes[i] = readByte(report, i)
    end

    local expected = readLittleEndian32(bytes, 74)
    local computed = crc32Seeded(0xA1, bytes, 74)

    -- Do not silently accept a damaged packet.
    if expected == 0 then
        return true, "zero_trailer"
    end

    return computed == expected,
        computed == expected and "ok" or "mismatch"
end

local function parseDpad(value, buttons)
    local dpad = bit.band(value, 0x0F)

    buttons.dpadUp =
        dpad == 0 or dpad == 1 or dpad == 7

    buttons.dpadRight =
        dpad == 1 or dpad == 2 or dpad == 3

    buttons.dpadDown =
        dpad == 3 or dpad == 4 or dpad == 5

    buttons.dpadLeft =
        dpad == 5 or dpad == 6 or dpad == 7
end

local function parseButtons(getByte, state)
    local b0 = getByte(4)
    local b1 = getByte(5)
    local b2 = getByte(6)

    local buttons = state.buttons

    parseDpad(b0, buttons)

    buttons.square = bit.band(b0, 0x10) ~= 0
    buttons.cross = bit.band(b0, 0x20) ~= 0
    buttons.circle = bit.band(b0, 0x40) ~= 0
    buttons.triangle = bit.band(b0, 0x80) ~= 0

    buttons.l1 = bit.band(b1, 0x01) ~= 0
    buttons.r1 = bit.band(b1, 0x02) ~= 0
    buttons.l2 = bit.band(b1, 0x04) ~= 0
    buttons.r2 = bit.band(b1, 0x08) ~= 0

    buttons.share = bit.band(b1, 0x10) ~= 0
    buttons.options = bit.band(b1, 0x20) ~= 0
    buttons.l3 = bit.band(b1, 0x40) ~= 0
    buttons.r3 = bit.band(b1, 0x80) ~= 0

    buttons.ps = bit.band(b2, 0x01) ~= 0
    buttons.touchpad = bit.band(b2, 0x02) ~= 0
end

local function parseTouchPoint(getByte, offset)
    local contact = getByte(offset)

    local active = bit.band(contact, 0x80) == 0

    local xLow = getByte(offset + 1)
    local xyHigh = getByte(offset + 2)
    local yHigh = getByte(offset + 3)

    local x = bit.bor(
        xLow,
        bit.lshift(bit.band(xyHigh, 0x0F), 8)
    )

    local y = bit.bor(
        bit.rshift(bit.band(xyHigh, 0xF0), 4),
        bit.lshift(yHigh, 4)
    )

    return {
        active = active,
        id = bit.band(contact, 0x7F),
        x = active and x or 0,
        y = active and y or 0
    }
end

local function createState()
    return {
        buttons = {},
        axes = {},
        triggers = {},
        touchpad = {
            count = 0,
            counter = 0
        }
    }
end

-- base:
-- USB: report ID is byte 0, payload starts at byte 1.
-- BT:  report header is bytes 0-2, payload starts at byte 3.
local function parseFullReport(report, bluetooth)
    local state = createState()

    local base = bluetooth and 3 or 1

    local function getByte(index)
        return readByte(report, base + index)
    end

    local function getInt16(index)
        return readInt16(report, base + index)
    end

    parseButtons(getByte, state)

    -- Analog sticks.
    state.axes.lx = (getByte(0) - 128) * 256
    state.axes.ly = (getByte(1) - 128) * 256
    state.axes.rx = (getByte(2) - 128) * 256
    state.axes.ry = (getByte(3) - 128) * 256

    -- Analog triggers.
    state.triggers.l2 = getByte(7)
    state.triggers.r2 = getByte(8)

    -- Motion sensor data.
    --
    -- USB raw offsets:
    -- Gyroscope:     13-18
    -- Accelerometer: 19-24
    --
    -- Bluetooth has a three-byte header, handled by base.

    local gyro = {
        x = getInt16(12),
        y = getInt16(14),
        z = getInt16(16)
    }

    local accel = {
        x = getInt16(18),
        y = getInt16(20),
        z = getInt16(22)
    }

    state.gyro = {
        x = gyro.x,
        y = gyro.y,
        z = gyro.z,

        dps = {
            x = gyro.x / 1024,
            y = gyro.y / 1024,
            z = gyro.z / 1024
        }
    }

    state.accel = {
        x = accel.x,
        y = accel.y,
        z = accel.z,

        g = {
            x = accel.x / 8192,
            y = accel.y / 8192,
            z = accel.z / 8192
        }
    }

    state.motion = {
        gyro = state.gyro.dps,
        accel = state.accel.g
    }

    -- Battery and charging.
    local battery = getByte(29)

    state.battery = bit.band(battery, 0x0F)
    state.charging = bit.band(battery, 0x10) ~= 0

    -- Touchpad.
    --
    -- USB raw offset 34: packet counter.
    -- USB raw offset 35: first finger.
    -- Bluetooth raw offsets are shifted by 2 in the
    -- Windows inputReport representation, handled by base.

    local touchCounter = getByte(33)
    local touchBase = 34

    local finger1 = parseTouchPoint(getByte, touchBase)
    local finger2 = parseTouchPoint(getByte, touchBase + 4)

    local touchCount = 0

    if finger1.active then
        touchCount = touchCount + 1
    end

    if finger2.active then
        touchCount = touchCount + 1
    end

    state.touchpad = {
        count = touchCount,
        counter = touchCounter,
        finger1 = finger1,
        finger2 = finger2
    }

    state.minimal = false

    return state
end

-- Some Bluetooth HID implementations expose the short 0x01
-- PC-friendly report instead of the full 0x11 report.
local function parseMinimalReport(report)
    local state = createState()

    local function getByte(index)
        return readByte(report, index + 1)
    end

    parseButtons(getByte, state)

    state.axes.lx = (getByte(0) - 128) * 256
    state.axes.ly = (getByte(1) - 128) * 256
    state.axes.rx = (getByte(2) - 128) * 256
    state.axes.ry = (getByte(3) - 128) * 256

    state.triggers.l2 = getByte(7)
    state.triggers.r2 = getByte(8)

    state.minimal = true

    return state
end

local function createUsbOutput(data)
    local report = {}

    for i = 0, USB_OUTPUT_LENGTH - 1 do
        report[i] = 0
    end

    report[0] = 0x05
    report[1] = 0xFF

    -- Rumble.
    report[4] = u8(data.rumbleRight)
    report[5] = u8(data.rumbleLeft)

    -- Lightbar.
    local led = data.lightbarLed or {}

    report[6] = u8(led.r or led.red)
    report[7] = u8(led.g or led.green)
    report[8] = u8(led.b or led.blue)

    report[9] = u8(data.lightbarBlinkOn)
    report[10] = u8(data.lightbarBlinkOff)

    return report
end

local function createBluetoothOutput(data)
    local report = {}

    for i = 0, BT_OUTPUT_LENGTH - 1 do
        report[i] = 0
    end

    report[0] = 0x11
    report[1] = 0xC0
    report[2] = 0x00
    report[3] = 0xF0

    -- Rumble.
    report[6] = u8(data.rumbleRight)
    report[7] = u8(data.rumbleLeft)

    -- Lightbar.
    local led = data.lightbarLed or {}

    report[8] = u8(led.r or led.red)
    report[9] = u8(led.g or led.green)
    report[10] = u8(led.b or led.blue)

    report[11] = u8(data.lightbarBlinkOn)
    report[12] = u8(data.lightbarBlinkOff)

    -- Sony Bluetooth output CRC32.
    local crc = crc32Seeded(0xA2, report, 74)

    writeLittleEndian32(report, 74, crc)

    return report
end

local deviceStates = {}

local function getDeviceSlot(report)
    local key = tostring(
        report.devicePath
        or report.deviceId
        or "default"
    )

    if not deviceStates[key] then
        deviceStates[key] = {
            crcMismatchCount = 0,
            lastGood = nil
        }
    end

    return deviceStates[key]
end

controller.registerDevice({
    name = "Sony DualShock 4",

    vendorId = 0x054C,
    productId = 0x05C4,

    match = function(device)
        if not device then
            return false
        end

        local vendor = device.vendorId
        local product = device.productId

        if vendor ~= 0x054C then
            return false
        end

        if product ~= 0x05C4 and product ~= 0x09CC then
            return false
        end

        -- BLE is not the standard DS4 HID transport.
        if device.transport == "ble" then
            return false
        end

        local transport = device.transport

        return transport == nil
            or transport == "hid"
            or transport == "bt"
            or transport == "bluetooth"
            or transport == "hid-bt"
    end,

    parse = function(report)
        if not report then
            return nil
        end

        local len = report.getLength()

        if not len or len < 2 then
            return nil
        end

        local slot = getDeviceSlot(report)
        local reportId = readByte(report, 0)

        -- USB and PC-friendly 0x01 input.
        if reportId == USB_REPORT_ID then
            if len == USB_INPUT_LENGTH then
                local state = parseFullReport(report, false)

                slot.lastGood = state

                return state
            end

            -- Windows HID can pad the actual USB-format report
            -- to the maximum Bluetooth input buffer size.
            if len >= BT_INPUT_BUFFER_LENGTH then
                local state = parseFullReport(report, false)

                slot.lastGood = state

                return state
            end

            -- Short PC-friendly Bluetooth report.
            if len >= 10 then
                local state = parseMinimalReport(report)

                slot.lastGood = state

                return state
            end

            return nil
        end

        -- Native Bluetooth report.
        if reportId == BT_REPORT_ID then
            if len < BT_INPUT_LENGTH then
                return nil
            end

            local valid, reason = verifyBluetoothInputCrc(report)

            if not valid then
                slot.crcMismatchCount =
                    slot.crcMismatchCount + 1

                -- Never replay stale button states after a
                -- damaged packet. That can leave keys held.
                return nil
            end

            local state = parseFullReport(report, true)

            state.crcMismatch = false
            state.crcMismatchCount = slot.crcMismatchCount
            state.crcStatus = reason

            slot.lastGood = state
            slot.crcMismatchCount = 0

            return state
        end

        -- Ignore unrelated report IDs instead of returning
        -- stale controller state.
        return nil
    end,

    output = function(device, data)
        data = data or {}

        if isBluetoothDevice(device) then
            return createBluetoothOutput(data)
        end

        return createUsbOutput(data)
    end
})
