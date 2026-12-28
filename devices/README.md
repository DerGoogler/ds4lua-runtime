# DS4Lua device definitions

Lua device definitions register a `match(device)` function and a `parse(report)`
function. Optional `output(device, data)` can produce HID output report bytes or
a BLE characteristic write request. Paired BLE GATT devices can be configured
with a `ble` table; arbitrary HID devices can also be matched by a definition.
The optional `buttons` and `axes` metadata is descriptive; parsing is performed
by the Lua `parse` function.

See [`DualSense5.lua`](DualSense5.lua) for a working example and the
[usage guide](../../docs/usage.md) for the report wrapper and required return
shape and Bluetooth configuration.
