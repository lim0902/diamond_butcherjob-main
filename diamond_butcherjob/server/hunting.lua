local H = Config.Hunting
if not H or not H.enabled then return end

local animals = {}
local nextSpawn = {}

local function hashSet(list)
    local set = {}
    for _, name in ipairs(list or {}) do set[joaat(name) & 0xFFFFFFFF] = true end
    return set
end

local harvestSet = hashSet(H.harvestWeapons)
local killSets = {}
for id, z in pairs(H.zones) do
    if z.killWeapons then killSets[id] = hashSet(z.killWeapons) end
end

local function notify(src, kind, key, ...)
    TriggerClientEvent('diamond_butcherjob:notify', src, kind, _L(key, ...))
end

local function playerNear(coords, dist)
    for _, id in ipairs(GetPlayers()) do
        local ped = GetPlayerPed(id)
        if ped ~= 0 and #(GetEntityCoords(ped) - coords) <= dist then return true end
    end
    return false
end

local function remove(entity)
    if DoesEntityExist(entity) then DeleteEntity(entity) end
    local data = animals[entity]
    if data then nextSpawn[data.zone] = os.time() + H.respawnSeconds end
    animals[entity] = nil
end

local function spawn(zoneId, z)
    local angle, r = math.random() * math.pi * 2, math.sqrt(math.random()) * z.radius
    local x, y = z.coords.x + math.cos(angle) * r, z.coords.y + math.sin(angle) * r
    local entity = CreatePed(28, joaat(z.model), x, y, z.coords.z + 1.0, math.random(0, 359) + 0.0, true, true)

    local tries = 0
    while not DoesEntityExist(entity) and tries < 50 do Wait(50) tries = tries + 1 end
    if not DoesEntityExist(entity) then return end

    animals[entity] = { zone = zoneId }
    Entity(entity).state:set('butcherAnimal', zoneId, true)
end

CreateThread(function()
    while true do
        Wait(5000)
        local now = os.time()

        for entity, data in pairs(animals) do
            if not DoesEntityExist(entity) then
                animals[entity] = nil
            elseif GetEntityHealth(entity) <= 0 then
                data.diedAt = data.diedAt or now
                if not data.claim and now - data.diedAt > H.carcassSeconds then remove(entity) end
            elseif not playerNear(H.zones[data.zone].coords, H.activationDistance * 1.5) then
                DeleteEntity(entity)
                animals[entity] = nil
            end
        end

        for zoneId, z in pairs(H.zones) do
            local count = 0
            for _, data in pairs(animals) do
                if data.zone == zoneId then count = count + 1 end
            end
            if count < z.maxSpawns and now >= (nextSpawn[zoneId] or 0)
                and playerNear(z.coords, H.activationDistance) then
                spawn(zoneId, z)
            end
        end
    end
end)

-- Shared checks for starting and finishing a harvest
local function validate(src, netId)
    if type(netId) ~= 'number' then return end
    local entity = NetworkGetEntityFromNetworkId(netId)
    local data = animals[entity]
    if not data or not DoesEntityExist(entity) or GetEntityHealth(entity) > 0 then return end

    local ped = GetPlayerPed(src)
    if ped == 0 or GetEntityHealth(ped) <= 0 then return end
    if #(GetEntityCoords(ped) - GetEntityCoords(entity)) > H.harvestDistance + 2.0 then return end
    return entity, data, ped
end

lib.callback.register('diamond_butcherjob:startHarvest', function(src, netId)
    local entity, data, ped = validate(src, netId)
    if not entity then return false end

    if data.claim and data.claim.src ~= src and GetGameTimer() < data.claim.expires then
        notify(src, 'error', 'hunt_busy')
        return false
    end
    if not harvestSet[GetSelectedPedWeapon(ped) & 0xFFFFFFFF] then
        notify(src, 'error', 'hunt_no_tool')
        return false
    end

    local allowed = killSets[data.zone]
    if allowed and not allowed[GetPedCauseOfDeath(entity) & 0xFFFFFFFF] then
        notify(src, 'error', 'hunt_spoiled')
        remove(entity)
        return false
    end

    local duration = H.zones[data.zone].harvestTime
    data.claim = { src = src, started = GetGameTimer(), expires = GetGameTimer() + duration + 10000 }
    return duration
end)

RegisterNetEvent('diamond_butcherjob:finishHarvest', function(netId, completed)
    local src = source
    local entity, data = validate(src, netId)
    if not entity or not data.claim or data.claim.src ~= src then return end

    local zone = H.zones[data.zone]
    local elapsed = GetGameTimer() - data.claim.started
    if completed ~= true or elapsed < zone.harvestTime - 500 then
        data.claim = nil
        return
    end

    local rewards = {}
    for _, loot in ipairs(zone.loot) do
        if math.random(100) <= loot.chance then
            local count = math.random(loot.min, loot.max)
            if not exports.ox_inventory:CanCarryItem(src, loot.item, count) then
                data.claim = nil
                return notify(src, 'error', 'inventory_full')
            end
            rewards[#rewards + 1] = { item = loot.item, count = count }
        end
    end

    remove(entity)
    for _, r in ipairs(rewards) do
        if exports.ox_inventory:AddItem(src, r.item, r.count) then
            notify(src, 'success', 'hunt_harvested', r.count, (r.item:gsub('_', ' ')))
        else
            notify(src, 'error', 'inventory_full')
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for entity in pairs(animals) do
        if DoesEntityExist(entity) then DeleteEntity(entity) end
    end
end)
