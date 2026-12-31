-- Run from the project root: lua5.1 Tests/RegistrationRevision.lua <revision 1 root> [revision 9 root]
local milestone = assert(arg[1], "Pass the root of the extracted initial feature milestone")
local major = "libOUS-1.0"
local currentRevision = 11

local function sandbox()
    local env = setmetatable({ strmatch = string.match }, { __index = _G })
    env._G = env
    return env
end

local function loadRuntime(env, root, host)
    local manifest = assert(io.open(root .. "/libOUS.xml"))
    local scripts = manifest:read("*a")
    manifest:close()
    local addon = {}
    for path in scripts:gmatch('<Script file="([^"]+)"') do
        local script = assert(loadfile(root .. "/" .. path:gsub("\\", "/")))
        setfenv(script, env)(host, addon)
    end
    return addon.libOUS
end

local function checkActive(env, expected, revision, root, context)
    local lib, activeRevision = env.LibStub(major)
    assert(lib == expected and activeRevision == revision and lib.version == "0.0.1")
    assert(lib.mediaRoot == root)
    assert(context:ResolveMedia("emblem") == root .. "MidnightGold\\Media\\Emblems\\libOUS_Emblem.tga")
end

local standalone = "Interface\\AddOns\\libOUS\\Themes\\"
local embedded = "Interface\\AddOns\\ExampleHost\\Libs\\libOUS\\Themes\\"

local env = sandbox()
local first = assert(loadRuntime(env, milestone, "libOUS"))
local default = first:CreateContext("default")
checkActive(env, first, 1, standalone, default)
assert(default.CreateResponsiveGrid == nil)
assert(default.CreateIndicator == nil)
local oldTheme = default:GetTheme()
local customTheme = { media = { customAsset = "CustomAsset.tga" } }
first:RegisterTheme("Custom", customTheme)
local custom = first:CreateContext("custom", { theme = "Custom", media = { buttonSurface = 123 } })
local registry, methods = first.themes, getmetatable(custom).__index
first.windowSerial = 7

assert(loadRuntime(env, ".", "ExampleHost") == first)
checkActive(env, first, currentRevision, embedded, default)
checkActive(env, first, currentRevision, embedded, custom)
assert(first.themes == registry and first.windowSerial == 7 and first:GetTheme("Custom") == customTheme)
assert(getmetatable(custom).__index == methods and custom:GetTheme() == customTheme)
assert(custom:ResolveMedia("customAsset") == "CustomAsset.tga" and custom:ResolveMedia("buttonSurface") == 123)
assert(default:GetTheme() ~= oldTheme and type(default.CreateResponsiveGrid) == "function")
assert(type(default.CreateIndicator) == "function")

env = sandbox()
local latest = assert(loadRuntime(env, ".", "libOUS"))
local context = latest:CreateContext("default")
local theme, createGrid = context:GetTheme(), context.CreateResponsiveGrid
assert(loadRuntime(env, milestone, "OldEmbed") == nil)
checkActive(env, latest, currentRevision, standalone, context)
assert(loadRuntime(env, ".", "EqualEmbed") == nil)
checkActive(env, latest, currentRevision, standalone, context)
assert(context:GetTheme() == theme and context.CreateResponsiveGrid == createGrid)

if arg[2] then
    assert(loadRuntime(env, arg[2], "Revision9Host") == nil)
    checkActive(env, latest, currentRevision, standalone, context)

    env = sandbox()
    local previous = assert(loadRuntime(env, arg[2], "libOUS"))
    local existingContext = previous:CreateContext("existing")
    checkActive(env, previous, 9, standalone, existingContext)
    assert(existingContext.CreateIndicator == nil)
    assert(loadRuntime(env, ".", "ExampleHost") == previous)
    checkActive(env, previous, currentRevision, embedded, existingContext)
    assert(type(existingContext.CreateIndicator) == "function")
    print("Revision 9 and current load order passed in both directions.")
end

print("LibStub upgrades, older and equal revision rejection, media roots, context and theme retention passed.")
