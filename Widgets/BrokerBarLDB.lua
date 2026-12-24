local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function supported(object)
    return lib.BrokerBarPublic(object) and type(object) == "table" and lib.BrokerBarPublic(object.type)
        and (object.type == "data source" or object.type == "launcher")
end

function lib.contextMethods.ListBrokers()
    local names = {}
    local ldb = LibStub:GetLibrary("LibDataBroker-1.1", true)
    if ldb then
        for name, object in ldb:DataObjectIterator() do
            if supported(object) then names[#names + 1] = name end
        end
        table.sort(names)
    end
    return names
end

function lib.CreateBrokerBarLDB(bar, refresh)
    local ldb, names
    local receiver = {}
    local attributes = {
        type = true, label = true, text = true, value = true, icon = true, iconCoords = true,
        iconR = true, iconG = true, iconB = true, iconDesaturated = true,
    }

    local function onCreated(_, name)
        if names and names[name] then refresh() end
    end

    local function onChanged(_, name, key)
        if names and names[name] and attributes[key] then refresh() end
    end

    bar:SetScript("OnEvent", function()
        if LibStub:GetLibrary("LibDataBroker-1.1", true) then refresh() end
    end)

    local function synchronize(nextNames)
        names = nextNames
        local active = bar:IsVisible() and names and next(names) ~= nil
        local nextLibrary = active and LibStub:GetLibrary("LibDataBroker-1.1", true) or nil
        if nextLibrary ~= ldb then
            if ldb then
                ldb.UnregisterCallback(receiver, "LibDataBroker_DataObjectCreated")
                ldb.UnregisterCallback(receiver, "LibDataBroker_AttributeChanged")
            end
            ldb = nextLibrary
            if ldb then
                ldb.RegisterCallback(receiver, "LibDataBroker_DataObjectCreated", onCreated)
                ldb.RegisterCallback(receiver, "LibDataBroker_AttributeChanged", onChanged)
            end
        end
        if active and not ldb then bar:RegisterEvent("ADDON_LOADED")
        else bar:UnregisterEvent("ADDON_LOADED") end
    end

    local function resolve(name)
        local library = ldb or LibStub:GetLibrary("LibDataBroker-1.1", true)
        local object = library and library:GetDataObjectByName(name)
        if supported(object) then return object end
    end

    return synchronize, resolve
end
