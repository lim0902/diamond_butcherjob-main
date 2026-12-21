local H = Config.Hunting
if not H or not H.enabled then return end

CreateThread(function()
    local models, seen = {}, {}

    for _, z in pairs(H.zones) do
        local blip = AddBlipForCoord(z.coords.x, z.coords.y, z.coords.z)
        SetBlipSprite(blip, z.blip.sprite)
        SetBlipColour(blip, z.blip.color)
        SetBlipScale(blip, z.blip.scale)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(z.label)
        EndTextCommandSetBlipName(blip)

        if not seen[z.model] then
            seen[z.model] = true
            models[#models + 1] = joaat(z.model)
        end
    end

    exports.ox_target:addModel(models, {
        {
            name = 'butcher_harvest',
            icon = 'fa-solid fa-drumstick-bite',
            label = 'Harvest Animal',
            distance = H.harvestDistance,
            canInteract = function(entity)
                return IsEntityDead(entity) and Entity(entity).state.butcherAnimal ~= nil
            end,
            onSelect = function(data)
                if lib.progressActive() then return end
                local netId = NetworkGetNetworkIdFromEntity(data.entity)
                local duration = lib.callback.await('diamond_butcherjob:startHarvest', false, netId)
                if not duration then return end

                local ok = lib.progressBar({
                    duration = duration,
                    label = 'Harvesting...',
                    canCancel = true,
                    disable = { move = true, car = true, combat = true },
                    anim = { dict = 'amb@medic@standing@kneel@base', clip = 'base' }
                })
                TriggerServerEvent('diamond_butcherjob:finishHarvest', netId, ok)
            end
        }
    })
end)

CreateThread(function()
    local ready = {}
    while true do
        Wait(2000)
        for _, ped in ipairs(GetGamePool('CPed')) do
            local zoneId = Entity(ped).state.butcherAnimal
            local z = zoneId and H.zones[zoneId]
            if z and not ready[ped] and NetworkHasControlOfEntity(ped) and not IsEntityDead(ped) then
                local c = GetEntityCoords(ped)
                local found, ground = GetGroundZFor_3dCoord(c.x, c.y, c.z + 50.0, false)
                if found then
                    SetEntityCoords(ped, c.x, c.y, ground, false, false, false, false)
                    TaskWanderInArea(ped, z.coords.x, z.coords.y, z.coords.z, z.radius, 2.0, 8.0)
                    ready[ped] = true
                end
            end
        end
        for ped in pairs(ready) do
            if not DoesEntityExist(ped) then ready[ped] = nil end
        end
    end
end)
