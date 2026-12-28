controller.registerDevice({
    name = "Valve Steam Controller",

    match = function(device)
        -- Wired: 0x1102, Wireless dongle: 0x1142
        return device.vendorId == 0x28DE and
               (device.productId == 0x1102 or device.productId == 0x1142)
    end,

    --[[
        Steam Controller HID report layout (wired/wireless, type 0x01):
        All values are little-endian. Full report is 64 bytes.

        Offset | Type  | Meaning
        -------+-------+---------------------------
         0     | u8    | always 0x01
         1     | u8    | always 0x00
         2     | u8    | message type (0x01 = input, 0x03 = wireless, 0x04 = battery)
         3     | u8    | payload length
         4-7   | u32   | sequence number
         8     | u8    | buttons byte 0  (see bitmask table below)
         9     | u8    | buttons byte 1
        10     | u8    | buttons byte 2
        11     | u8    | left trigger  (0-255)
        12     | u8    | right trigger (0-255)
        13-15  | --    | always 0
        16-17  | s16   | left-pad/joystick X  (shared, see lpad_touched)
        18-19  | s16   | left-pad/joystick Y  (shared, see lpad_touched)
        20-21  | s16   | right-pad X
        22-23  | s16   | right-pad Y
        24-25  | s16   | left  trigger (16-bit, wireless only)
        26-27  | s16   | right trigger (16-bit, wireless only)
        28-29  | s16   | accelerometer X  (wireless only)
        30-31  | s16   | accelerometer Y  (wireless only)
        32-33  | s16   | accelerometer Z  (wireless only)
        34-35  | s16   | gyro X
        36-37  | s16   | gyro Y
        38-39  | s16   | gyro Z
        40-41  | s16   | quaternion W
        42-43  | s16   | quaternion X
        44-45  | s16   | quaternion Y
        46-47  | s16   | quaternion Z

        Button bitmask:
         8.0  | BTN_TR2    | right trigger fully pressed (digital)
         8.1  | BTN_TL2    | left  trigger fully pressed (digital)
         8.2  | BTN_TR     | right shoulder
         8.3  | BTN_TL     | left  shoulder
         8.4  | BTN_Y      | button Y
         8.5  | BTN_B      | button B
         8.6  | BTN_X      | button X
         8.7  | BTN_A      | button A
         9.0  | dpadUp     | left-pad up
         9.1  | dpadRight  | left-pad right
         9.2  | dpadLeft   | left-pad left
         9.3  | dpadDown   | left-pad down
         9.4  | back       | menu left  (SELECT/BACK)
         9.5  | steam      | Steam logo button
         9.6  | forward    | menu right (START/FORWARD)
         9.7  | gripLeft   | left  back paddle
        10.0  | gripRight  | right back paddle
        10.1  | lpadClick  | left-pad clicked (not exposed as BTN by kernel)
        10.2  | rpadClick  | right-pad clicked
        10.3  | lpadTouch  | left-pad touched  (axis routing flag, not a button)
        10.4  | rpadTouch  | right-pad touched
        10.5  | --         | unknown
        10.6  | stickClick | joystick clicked
        10.7  | lpadAndJoy | left-pad + joystick active simultaneously (routing flag)
    --]]

    buttons = {
        -- Face buttons (byte 8 upper nibble)
        a        = { byte = 8, bit = 7 },
        b        = { byte = 8, bit = 5 },
        x        = { byte = 8, bit = 6 },
        y        = { byte = 8, bit = 4 },

        -- Shoulder / trigger digital
        lb       = { byte = 8, bit = 3 },   -- left  shoulder
        rb       = { byte = 8, bit = 2 },   -- right shoulder
        lt       = { byte = 8, bit = 1 },   -- left  trigger fully pressed
        rt       = { byte = 8, bit = 0 },   -- right trigger fully pressed

        -- D-pad (left touchpad cardinal clicks)
        dpadUp    = { byte = 9, bit = 0 },
        dpadRight = { byte = 9, bit = 1 },
        dpadLeft  = { byte = 9, bit = 2 },
        dpadDown  = { byte = 9, bit = 3 },

        -- Menu / special
        back      = { byte = 9, bit = 4 },  -- SELECT / BACK
        steam     = { byte = 9, bit = 5 },  -- Steam logo
        forward   = { byte = 9, bit = 6 },  -- START / FORWARD

        -- Grip paddles
        gripLeft  = { byte = 9, bit = 7 },
        gripRight = { byte = 10, bit = 0 },

        -- Touchpad / stick clicks
        lpadClick  = { byte = 10, bit = 1 },
        rpadClick  = { byte = 10, bit = 2 },
        stickClick = { byte = 10, bit = 6 },
    },

    axes = {
        -- Left pad / joystick (multiplexed; see parse() for routing logic)
        lx = { offset = 16, size = 16, signed = true },
        ly = { offset = 18, size = 16, signed = true },

        -- Right pad
        rx = { offset = 20, size = 16, signed = true },
        ry = { offset = 22, size = 16, signed = true },

        -- Triggers (analog, 0-255)
        lt_analog = { offset = 11, size = 8, signed = false },
        rt_analog = { offset = 12, size = 8, signed = false },
    },

    gyro = {
        x = { offset = 34, size = 16, signed = true },
        y = { offset = 36, size = 16, signed = true },
        z = { offset = 38, size = 16, signed = true },
    },

    -- Note: accelerometer data is only sent over the wireless protocol.
    accel = {
        x = { offset = 28, size = 16, signed = true },
        y = { offset = 30, size = 16, signed = true },
        z = { offset = 32, size = 16, signed = true },
    },

    parse = function(report)
        local state = {
            buttons  = {},
            axes     = {},
            triggers = {},
            gyro     = {},
            accel    = {},
            pad      = {},
        }

        -- Validate Steam Controller framing bytes
        if report.getByte(0) ~= 0x01 or report.getByte(1) ~= 0x00 then
            return nil
        end

        -- Only handle standard input reports (type 0x01)
        local msgType = report.getByte(2)
        if msgType ~= 0x01 then
            return nil
        end

        local b8  = report.getByte(8)
        local b9  = report.getByte(9)
        local b10 = report.getByte(10)

        -- Face buttons
        state.buttons.a = bit32.band(b8, 0x80) ~= 0
        state.buttons.b = bit32.band(b8, 0x20) ~= 0
        state.buttons.x = bit32.band(b8, 0x40) ~= 0
        state.buttons.y = bit32.band(b8, 0x10) ~= 0

        -- Shoulder / trigger digital 
        state.buttons.lb = bit32.band(b8, 0x08) ~= 0
        state.buttons.rb = bit32.band(b8, 0x04) ~= 0
        state.buttons.lt = bit32.band(b8, 0x02) ~= 0
        state.buttons.rt = bit32.band(b8, 0x01) ~= 0

        -- D-pad (left touchpad cardinal presses) 
        state.buttons.dpadUp    = bit32.band(b9, 0x01) ~= 0
        state.buttons.dpadRight = bit32.band(b9, 0x02) ~= 0
        state.buttons.dpadLeft  = bit32.band(b9, 0x04) ~= 0
        state.buttons.dpadDown  = bit32.band(b9, 0x08) ~= 0

        -- Menu / special 
        state.buttons.back    = bit32.band(b9, 0x10) ~= 0
        state.buttons.steam   = bit32.band(b9, 0x20) ~= 0
        state.buttons.forward = bit32.band(b9, 0x40) ~= 0

        -- Grip paddles 
        state.buttons.gripLeft  = bit32.band(b9, 0x80) ~= 0
        state.buttons.gripRight = bit32.band(b10, 0x01) ~= 0

        -- Touchpad / stick clicks 
        state.buttons.lpadClick  = bit32.band(b10, 0x02) ~= 0
        state.buttons.rpadClick  = bit32.band(b10, 0x04) ~= 0
        state.buttons.stickClick = bit32.band(b10, 0x40) ~= 0

        -- Axis routing flags 
        -- lpad_touched: byte 10 bit 3 - when set, offsets 16-17/18-19 carry
        --               left-pad coordinates; otherwise they carry joystick.
        -- lpad_and_joy: byte 10 bit 7 - both are active at the same time.
        local lpadTouched = bit32.band(b10, 0x08) ~= 0
        local lpadAndJoy  = bit32.band(b10, 0x80) ~= 0

        -- Raw s16 values from the report (clamped away from -32768)
        local rawX = report.getInt16(16)
        local rawY = report.getInt16(18)

        -- Clamp to symmetrical range, matching kernel steam_le16()
        if rawX == -32768 then rawX = -32767 end
        if rawY == -32768 then rawY = -32767 end

        if lpadTouched then
            -- Left touchpad is active
            state.pad.lx = rawX
            state.pad.ly = rawY
            -- Center the joystick unless both are active simultaneously
            if not lpadAndJoy then
                state.axes.lx = 0
                state.axes.ly = 0
            end
        else
            -- Joystick is active
            state.axes.lx = rawX
            state.axes.ly = -rawY   -- Y axis is inverted for sticks
            -- Zero the left pad
            state.pad.lx = 0
            state.pad.ly = 0
        end

        -- Right pad is always at offsets 20-21/22-23
        state.pad.rx = report.getInt16(20)
        state.pad.ry = report.getInt16(22)

        -- Triggers (analog 0-255) 
        state.triggers.lt = report.getByte(11)
        state.triggers.rt = report.getByte(12)

        -- Gyroscope 
        state.gyro.x = report.getInt16(34)
        state.gyro.y = report.getInt16(36)
        state.gyro.z = report.getInt16(38)

        -- Accelerometer (wireless only; zeros on wired) 
        state.accel.x = report.getInt16(28)
        state.accel.y = report.getInt16(30)
        state.accel.z = report.getInt16(32)

        return state
    end,

    --[[
        The Steam Controller has no traditional rumble motor output.
        Output is done via haptic actuators in the two touchpads.

        Haptic pulse command (feature report, command 0x8F):
          Byte 0: 0x8F  (ID_TRIGGER_HAPTIC_PULSE)
          Byte 1: 0x08  (payload length)
          Byte 2: pad   (0=left, 1=right; note: left/right are swapped in the
                         kernel driver relative to what you might expect)
          Byte 3-4: duration  (u16 LE, microseconds)
          Byte 5-6: interval  (u16 LE, microseconds between pulses)
          Byte 7-8: count     (u16 LE, number of pulses)
          Byte 9:   gain      (s8, dB, -24 to +6)

        Rumble command (feature report, command 0xEB):
          Byte 0:   0xEB  (ID_TRIGGER_RUMBLE_CMD)
          Byte 1:   0x09  (payload length)
          Byte 2:   0x00  (pad, unused for rumble)
          Byte 3-4: intensity   (u16 LE)
          Byte 5-6: left_speed  (u16 LE)
          Byte 7-8: right_speed (u16 LE)
          Byte 9:   left_gain
          Byte 10:  right_gain

        The output() function below builds a haptic-pulse report.
        data fields:
          data.pad          -- 0 = left pad, 1 = right pad (default 1)
          data.duration     -- pulse duration us  (default 400 / 0x190)
          data.interval     -- interval between pulses us (default 0)
          data.count        -- number of pulses (default 1)
          data.gain         -- gain in dB (default 0)

        Note: this must be sent as a HID feature report (SET_REPORT),
        not an interrupt/output report.
    --]]
    output = function(device, data)
        if data.outputKind == "vibration" then
            return nil, "unsupported"
        end
        local report = {}

        -- Choose haptic pulse vs rumble based on what fields are provided
        if data.leftSpeed or data.rightSpeed then
            --  Rumble command 
            local intensity   = data.intensity   or 0
            local leftSpeed   = data.leftSpeed   or 0
            local rightSpeed  = data.rightSpeed  or 0
            local leftGain    = data.leftGain    or 2
            local rightGain   = data.rightGain   or 0

            report[0]  = 0xEB   -- ID_TRIGGER_RUMBLE_CMD
            report[1]  = 0x09   -- payload length
            report[2]  = 0x00   -- pad (unused)
            report[3]  = bit32.band(intensity, 0xFF)
            report[4]  = bit32.rshift(intensity, 8)
            report[5]  = bit32.band(leftSpeed, 0xFF)
            report[6]  = bit32.rshift(leftSpeed, 8)
            report[7]  = bit32.band(rightSpeed, 0xFF)
            report[8]  = bit32.rshift(rightSpeed, 8)
            report[9]  = leftGain
            report[10] = rightGain
        else
            -- Haptic pulse command 
            -- Pad: kernel swaps left (0) and right (1) internally,
            -- so pass the value as-is and let the firmware sort it out.
            local pad      = data.pad      or 1        -- default: right pad
            local duration = data.duration or 0x0190   -- 400 us
            local interval = data.interval or 0
            local count    = data.count    or 1
            local gain     = data.gain     or 0

            report[0]  = 0x8F               -- ID_TRIGGER_HAPTIC_PULSE
            report[1]  = 0x08               -- payload length
            report[2]  = bit32.band(pad, 0xFF)
            report[3]  = bit32.band(duration, 0xFF)
            report[4]  = bit32.band(bit32.rshift(duration, 8), 0xFF)
            report[5]  = bit32.band(interval, 0xFF)
            report[6]  = bit32.band(bit32.rshift(interval, 8), 0xFF)
            report[7]  = bit32.band(count, 0xFF)
            report[8]  = bit32.band(bit32.rshift(count, 8), 0xFF)
            report[9]  = bit32.band(gain, 0xFF)
        end

        return report
    end
})
