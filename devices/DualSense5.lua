-- Approximate scale; exact values need the calibration feature report (0x05)
local GYRO_LSB_PER_DPS = 16.4
local STILL_THRESHOLD  = 40     -- raw units
local BIAS_RATE        = 0.01
local gyroBias = { pitch = 0, yaw = 0, roll = 0 }

-- Sequence counter for Bluetooth 0x31 output reports (matches ps-hid.cpp 4-bit seq_tag)
local btOutputSeq = 0

local function processGyro(raw)
    local still = true
    for axis, value in pairs(raw) do
        if math.abs(value - gyroBias[axis]) > STILL_THRESHOLD then still = false end
    end

    local dps = {}
    for axis, value in pairs(raw) do
        if still then
            gyroBias[axis] = gyroBias[axis] + (value - gyroBias[axis]) * BIAS_RATE
        end
        dps[axis] = (value - gyroBias[axis]) / GYRO_LSB_PER_DPS
    end
    return dps
end

local function parseTriggerStop(byte)
    return {
        location = bit32.band(byte, 0x0F),   -- 0-9
        status   = bit32.rshift(byte, 4),    -- meaning depends on the active effect
    }
end

local function isBluetoothDevice(device)
    if not device then return false end
    if device.inputReportId == 0x31 then return true end
    local t = device.transport
    return t == "bt" or t == "bluetooth" or t == "hid-bt"
end

local function crc32Seeded(seed, bytes, count)
    local crc = 0xFFFFFFFF
    local function addByte(byte)
        crc = bit32.bxor(crc, bit32.band(byte or 0, 0xFF))
        for _ = 1, 8 do
            local odd = bit32.band(crc, 1)
            crc = bit32.rshift(crc, 1)
            if odd ~= 0 then crc = bit32.bxor(crc, 0xEDB88320) end
        end
    end

    addByte(seed)
    for i = 0, count - 1 do
        addByte(bytes[i])
    end
    return bit32.bnot(crc)
end

local function verifyBluetoothInputCrc(report)
    local len = report.getLength()
    if len ~= 78 then return true end -- Only 78-byte BT 0x31 reports carry the trailing CRC32

    local bytes = {}
    for i = 0, len - 1 do
        bytes[i] = report.getByte(i)
    end

    local expected = bit32.bor(
        bytes[len - 4],
        bit32.lshift(bytes[len - 3], 8),
        bit32.lshift(bytes[len - 2], 16),
        bit32.lshift(bytes[len - 1], 24)
    )
    local actual = crc32Seeded(0xA1, bytes, len - 4)
    return actual == expected
end

local function bluetoothOutput(report)
    local seqTag = bit32.lshift(bit32.band(btOutputSeq, 0x0F), 4)
    btOutputSeq = (btOutputSeq + 1) % 16

    local bt = { [0] = 0x31, [1] = seqTag, [2] = 0x10 }
    for i = 1, 47 do bt[i + 2] = report[i] or 0 end
    for i = 50, 73 do bt[i] = 0 end

    local crc = crc32Seeded(0xA2, bt, 74)
    for i = 0, 3 do
        bt[74 + i] = bit32.band(bit32.rshift(crc, i * 8), 0xFF)
    end
    return bt
end

local function parseBasicButtonsAndAxes(getByte, state, includeExtended)
    local byte8  = getByte(8)
    local byte9  = getByte(9)
    local byte10 = getByte(10)

    -- D-pad (lower 4 bits of byte 8)
    -- 0=Up, 1=Up-Right, 2=Right, 3=Down-Right,
    -- 4=Down, 5=Down-Left, 6=Left, 7=Up-Left, 8=Neutral
    local dpad = bit32.band(byte8, 0x0F)
    state.buttons.dpadUp    = (dpad == 0 or dpad == 1 or dpad == 7)
    state.buttons.dpadRight = (dpad == 1 or dpad == 2 or dpad == 3)
    state.buttons.dpadDown  = (dpad == 3 or dpad == 4 or dpad == 5)
    state.buttons.dpadLeft  = (dpad == 5 or dpad == 6 or dpad == 7)

    -- Face buttons (upper 4 bits of byte 8)
    state.buttons.square   = bit32.band(byte8, 0x10) ~= 0
    state.buttons.cross    = bit32.band(byte8, 0x20) ~= 0
    state.buttons.circle   = bit32.band(byte8, 0x40) ~= 0
    state.buttons.triangle = bit32.band(byte8, 0x80) ~= 0

    -- Shoulder + menu buttons (byte 9)
    state.buttons.l1      = bit32.band(byte9, 0x01) ~= 0
    state.buttons.r1      = bit32.band(byte9, 0x02) ~= 0
    state.buttons.l2      = bit32.band(byte9, 0x04) ~= 0
    state.buttons.r2      = bit32.band(byte9, 0x08) ~= 0
    state.buttons.share   = bit32.band(byte9, 0x10) ~= 0
    state.buttons.options = bit32.band(byte9, 0x20) ~= 0
    state.buttons.l3      = bit32.band(byte9, 0x40) ~= 0
    state.buttons.r3      = bit32.band(byte9, 0x80) ~= 0

    -- PS/Touchpad/Mute (byte 10)
    state.buttons.ps       = bit32.band(byte10, 0x01) ~= 0
    state.buttons.touchpad = bit32.band(byte10, 0x02) ~= 0
    state.buttons.mute     = bit32.band(byte10, 0x04) ~= 0

    if includeExtended then
        -- DualSense Edge: 2 function keys + 2 back paddles (byte 10 upper bits)
        state.buttons.fnl = bit32.band(byte10, 0x10) ~= 0
        state.buttons.fnr = bit32.band(byte10, 0x20) ~= 0
        state.buttons.blp = bit32.band(byte10, 0x40) ~= 0
        state.buttons.brp = bit32.band(byte10, 0x80) ~= 0
    end

    -- Analog sticks (0-255, center 128, scaled to signed 16-bit range)
    state.axes.lx = (getByte(1) - 128) * 256
    state.axes.ly = (getByte(2) - 128) * 256
    state.axes.rx = (getByte(3) - 128) * 256
    state.axes.ry = (getByte(4) - 128) * 256

    -- Triggers (0-255)
    state.triggers.l2 = getByte(5)
    state.triggers.r2 = getByte(6)
end

local function registerDualSense(isEdge)
    controller.registerDevice({
        name = isEdge and "DualSense Edge Wireless Controller" or "DualSense Wireless Controller",

        match = function(device)
            if device.transport == "ble" then return false end
            local validTransport = (device.transport == nil or device.transport == "hid"
                or device.transport == "bt" or device.transport == "bluetooth" or device.transport == "hid-bt")
            return validTransport
                and device.vendorId == 0x054C
                and device.productId == (isEdge and 0x0DF2 or 0x0CE6)
        end,

        buttons = {
            square   = { byte = 8, bit = 4 },
            cross    = { byte = 8, bit = 5 },
            circle   = { byte = 8, bit = 6 },
            triangle = { byte = 8, bit = 7 },

            l1 = { byte = 9, bit = 0 },
            r1 = { byte = 9, bit = 1 },
            l2 = { byte = 9, bit = 2 },
            r2 = { byte = 9, bit = 3 },

            share   = { byte = 9, bit = 4 },
            options = { byte = 9, bit = 5 },
            l3      = { byte = 9, bit = 6 },
            r3      = { byte = 9, bit = 7 },

            ps       = { byte = 10, bit = 0 },
            touchpad = { byte = 10, bit = 1 },
            mute     = { byte = 10, bit = 2 },

            -- DualSense Edge: 2 function keys + 2 back paddles (byte 10 upper bits)
            fnl = { byte = 10, bit = 4 },
            fnr = { byte = 10, bit = 5 },
            blp = { byte = 10, bit = 6 },
            brp = { byte = 10, bit = 7 },

            dpadUp    = { byte = 8, bit = 0, special = "dpad" },
            dpadDown  = { byte = 8, bit = 0, special = "dpad" },
            dpadLeft  = { byte = 8, bit = 0, special = "dpad" },
            dpadRight = { byte = 8, bit = 0, special = "dpad" },
        },

        axes = {
            lx = { offset = 1, size = 8, signed = false, center = 128 },
            ly = { offset = 2, size = 8, signed = false, center = 128 },
            rx = { offset = 3, size = 8, signed = false, center = 128 },
            ry = { offset = 4, size = 8, signed = false, center = 128 },

            l2_analog = { offset = 5, size = 8, signed = false },
            r2_analog = { offset = 6, size = 8, signed = false },
        },

        gyro = {
            pitch = { offset = 16, size = 16, signed = true },
            yaw   = { offset = 18, size = 16, signed = true },
            roll  = { offset = 20, size = 16, signed = true },
        },

        accel = {
            x = { offset = 22, size = 16, signed = true },
            y = { offset = 24, size = 16, signed = true },
            z = { offset = 26, size = 16, signed = true },
        },

        triggerStop = {
            r2 = { offset = 42, size = 8 },
            l2 = { offset = 43, size = 8 },
        },

        parse = function(report)
            local reportId = report.getByte(0)
            local len = report.getLength()

            local state = {
                buttons  = {},
                axes     = {},
                triggers = {},
            }

            -- 1. Short Bluetooth basic-mode report (0x01, strictly 10 bytes)
            if reportId == 0x01 and len == 10 then
                local byte5 = report.getByte(5) -- D-pad (low 4) + face buttons (high 4)
                local byte6 = report.getByte(6) -- L1/R1/L2/R2/Share/Options/L3/R3
                local byte7 = report.getByte(7) -- PS/Touchpad

                local dpad = bit32.band(byte5, 0x0F)
                state.buttons.dpadUp    = (dpad == 0 or dpad == 1 or dpad == 7)
                state.buttons.dpadRight = (dpad == 1 or dpad == 2 or dpad == 3)
                state.buttons.dpadDown  = (dpad == 3 or dpad == 4 or dpad == 5)
                state.buttons.dpadLeft  = (dpad == 5 or dpad == 6 or dpad == 7)

                state.buttons.square   = bit32.band(byte5, 0x10) ~= 0
                state.buttons.cross    = bit32.band(byte5, 0x20) ~= 0
                state.buttons.circle   = bit32.band(byte5, 0x40) ~= 0
                state.buttons.triangle = bit32.band(byte5, 0x80) ~= 0

                state.buttons.l1      = bit32.band(byte6, 0x01) ~= 0
                state.buttons.r1      = bit32.band(byte6, 0x02) ~= 0
                state.buttons.l2      = bit32.band(byte6, 0x04) ~= 0
                state.buttons.r2      = bit32.band(byte6, 0x08) ~= 0
                state.buttons.share   = bit32.band(byte6, 0x10) ~= 0
                state.buttons.options = bit32.band(byte6, 0x20) ~= 0
                state.buttons.l3      = bit32.band(byte6, 0x40) ~= 0
                state.buttons.r3      = bit32.band(byte6, 0x80) ~= 0

                state.buttons.ps       = bit32.band(byte7, 0x01) ~= 0
                state.buttons.touchpad = bit32.band(byte7, 0x02) ~= 0

                state.axes.lx = (report.getByte(1) - 128) * 256
                state.axes.ly = (report.getByte(2) - 128) * 256
                state.axes.rx = (report.getByte(3) - 128) * 256
                state.axes.ry = (report.getByte(4) - 128) * 256

                state.triggers.l2 = report.getByte(8)
                state.triggers.r2 = report.getByte(9)

                return state
            end

            -- 2. Full USB (0x01, >= 64 bytes) or Full Bluetooth (0x31, >= 78 bytes)
            local offset
            if reportId == 0x01 then
                if len < 64 then return nil end
                offset = 0
            elseif reportId == 0x31 then
                if len < 78 then return nil end
                if not verifyBluetoothInputCrc(report) then return nil end
                offset = 1
            else
                return nil
            end

            if len < 44 + offset then
                return nil
            end

            local function getByte(index)
                return report.getByte(index + offset)
            end

            local function getInt16(index)
                return report.getInt16(index + offset)
            end

            parseBasicButtonsAndAxes(getByte, state, isEdge)

            local rawGyro = {
                pitch = getInt16(16),
                yaw   = getInt16(18),
                roll  = getInt16(20),
            }
            state.gyro = {
                pitch = rawGyro.pitch,
                yaw   = rawGyro.yaw,
                roll  = rawGyro.roll,
                dps   = processGyro(rawGyro),
            }

            state.triggerStop = {
                r2 = parseTriggerStop(getByte(42)),
                l2 = parseTriggerStop(getByte(43)),
            }
            if isEdge and len >= 51 + offset then
                local stops = getByte(50)
                state.triggerStop.l2.position = bit32.band(bit32.rshift(stops, 4), 0x03)
                state.triggerStop.r2.position = bit32.band(bit32.rshift(stops, 6), 0x03)
            end

            state.accel = {
                x = getInt16(22),
                y = getInt16(24),
                z = getInt16(26),
            }
            state.motion = {
                gyro = {
                    x = rawGyro.pitch / 16.384,
                    y = rawGyro.yaw / 16.384,
                    z = rawGyro.roll / 16.384,
                },
                accel = {
                    x = state.accel.x / 835.07,
                    y = state.accel.y / 835.07,
                    z = state.accel.z / 835.07,
                },
            }

            local t0_stat = getByte(33)
            local t0_xlo  = getByte(34)
            local t0_mid  = getByte(35)
            local t0_yhi  = getByte(36)
            local touch1Active = bit32.band(t0_stat, 0x80) == 0
            state.touchpad = {
                active = touch1Active,
                x      = touch1Active and bit32.bor(bit32.lshift(bit32.band(t0_mid, 0x0F), 8), t0_xlo) or 0,
                y      = touch1Active and bit32.bor(bit32.lshift(t0_yhi, 4), bit32.rshift(t0_mid, 4)) or 0,
            }

            return state
        end,

        output = function(device, data)
            local report = {}

            -- Report ID for USB output
            report[0] = 0x02

            local rumbleRight = data.rumbleRight or 0
            local rumbleLeft  = data.rumbleLeft or 0
            report[1] = 0x03
            if data.rightTriggerEffect ~= nil then report[1] = report[1] + 0x04 end
            if data.leftTriggerEffect ~= nil then report[1] = report[1] + 0x08 end

            -- Output control flags: 0x01 = mic LED toggle, 0x04 = touchpad LED strips, 0x10 = player LEDs
            local enableFlags = 0x05
            if data.playerLed ~= nil then
                enableFlags = enableFlags + 0x10
            end
            report[2] = enableFlags

            -- Rumble motors (0-255)
            report[3] = rumbleRight
            report[4] = rumbleLeft

            -- Audio: headphone vol, speaker vol, mic vol, audio enable flags
            report[5] = 0x00
            report[6] = 0x00
            report[7] = 0x00
            report[8] = 0x00

            -- ucMicLightMode (0=off, 1=on, 2=pulse)
            report[9] = data.micLed or data.muteLed or 0

            -- ucAudioMuteBits
            report[10] = 0x00

            for i = 0, 10 do
                report[11 + i] = data.rightTriggerEffect and data.rightTriggerEffect[i] or 0
                report[22 + i] = data.leftTriggerEffect and data.leftTriggerEffect[i] or 0
            end

            for i = 33, 36 do report[i] = 0x00 end

            -- Common LED/rumble flags
            report[37] = 0x00
            report[38] = 0x00
            report[39] = 0x02
            report[40] = 0x00
            report[41] = 0x00
            report[42] = 0x02
            report[43] = 0x02

            -- ucPadLeds: player LED bitmask (bits 0-4)
            report[44] = data.playerLed or 0x00

            -- Lightbar RGB values
            local lightbar = data.lightbarLed or {}
            report[45] = lightbar.r or lightbar.red or 0x00
            report[46] = lightbar.g or lightbar.green or 0x00
            report[47] = lightbar.b or lightbar.blue or 0x00

            if isBluetoothDevice(device) then
                return bluetoothOutput(report)
            end
            return report
        end
    })
end

registerDualSense(false)
registerDualSense(true)
