local host, addon = ...

local lib = LibStub:NewLibrary("libOUS-1.0", 10)
addon.libOUS = lib
if not lib then return end

local root = "Interface\\AddOns\\" .. host .. "\\"
if host:lower() ~= "libous" then
    root = root .. "Libs\\libOUS\\"
end

lib.version = "0.0.1"
lib.mediaRoot = root .. "Themes\\"
lib.themes = lib.themes or {}
lib.contextMethods = lib.contextMethods or {}
lib.windowSerial = lib.windowSerial or 0
