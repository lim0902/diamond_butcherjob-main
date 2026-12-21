local function cNotify(ntype, key_or_text, duration, ...)
    local msg = Locales and _L and Locales[Config.Locale] and Locales[Config.Locale][key_or_text] and _L(key_or_text, ...) or key_or_text
    Config.Notify(ntype, msg, duration or 4000)
end

CreateThread(function()
    local c = Config.Conveyor
    exports.ox_target:addSphereZone({
        coords = c.coords,
        radius = c.radius or 3.0,
        debug = false,
        options = {
            {
                name = 'butcher_process_meat',
                icon = c.icon,
                label = c.label,
                distance = 3.0,
                onSelect = function()
                    local ped = PlayerPedId()
                    local hasItem = exports.ox_inventory:Search('count', c.requiredItem)
                    if hasItem < 1 then
                        cNotify('error', 'no_raw_meat')
                        return
                    end
                    if lib.progressActive() then return end

                    local propModel = c.prop
                    RequestModel(propModel)
                    while not HasModelLoaded(propModel) do Wait(10) end

                    local px, py, pz = table.unpack(GetEntityCoords(ped))
                    local belt = GetClosestObjectOfType(px, py, pz, c.searchRadius or 25.0, c.model, false, false, false)
                    if not belt or belt == 0 then
                        cNotify('error', 'no_conveyor')
                        return
                    end

                    local bMin, bMax = GetModelDimensions(c.model)
                    local offR = c.offsetRight or 0.0
                    local offZ = c.offsetUp or 0.03
                    local lipLocal = vector3(offR, bMax.y - 0.05, bMax.z + 0.05)
                    local lipWorld = GetOffsetFromEntityInWorldCoords(belt, lipLocal.x, lipLocal.y, lipLocal.z)

                    local function rayDown(origin, len)
                        local to = vector3(origin.x, origin.y, origin.z - len)
                        local ray = StartShapeTestRay(origin.x, origin.y, origin.z, to.x, to.y, to.z, 1, 0, 7)
                        local _, hit, hitCoords = GetShapeTestResult(ray)
                        if hit == 1 then return hitCoords end
                        return origin
                    end

                    local hit = rayDown(lipWorld + vector3(0.0, 0.0, 0.25), 0.9)
                    local start = vector3(hit.x, hit.y, hit.z + offZ)

                    local prop = CreateObjectNoOffset(propModel, start.x, start.y, start.z, true, true, false)
                    if not DoesEntityExist(prop) then
                        exports['core_notify']:ShowError('Could not create prop (model not streamed).', true, 3000)
                        return
                    end

                    SetEntityAsMissionEntity(prop, true, true)
                    SetEntityCollision(prop, true, true)
                    SetEntityHasGravity(prop, false)
                    SetEntityVisible(prop, true, 0)
                    FreezeEntityPosition(prop, false)

                    local travel = c.travelTimeMs or 9000
                    local dist = c.travelDistance or 2.2
                    local dirSign = (c.reverse and -1 or 1)
                    local fwd = GetEntityForwardVector(belt)
                    local dir = vector3(fwd.x * dirSign, fwd.y * dirSign, fwd.z * dirSign)

                    local moverActive = true
                    CreateThread(function()
                        local step = 0
                        while moverActive do
                            Wait(0)
                            step = step + 16
                            local t = math.min(step / travel, 1.0)
                            SetEntityCoordsNoOffset(prop,
                                start.x + (dir.x * dist * t),
                                start.y + (dir.y * dist * t),
                                start.z + (dir.z * dist * t),
                                false, false, false
                            )
                            if t >= 1.0 then break end
                        end
                    end)

                    local ok = lib.progressBar({
                        duration = travel,
                        label = c.label,
                        canCancel = true,
                        disable = { move = true, car = true, combat = true },
                        anim = { dict = 'mini@repair', clip = 'fixing_a_ped' }
                    })

                    moverActive = false
                    if DoesEntityExist(prop) then DeleteEntity(prop) end
                    SetModelAsNoLongerNeeded(propModel)

                    if ok then
                        TriggerServerEvent('diamond_butcherjob:processGeneric', c.requiredItem, c.rewardItem)                            
                    else
                        cNotify('error', 'processing_cancelled', 2500)
                    end
                end
            }
        }
    })
end)

CreateThread(function()
    local g = Config.Grinder
    exports.ox_target:addSphereZone({
        coords = g.coords,
        radius = g.radius or 3.0,
        debug = false,
        options = {
            {
                name = 'butcher_grind_meat',
                icon = g.icon,
                label = g.label,
                distance = 3.0,
                onSelect = function()
                    local ped = PlayerPedId()
                    local hasItem = exports.ox_inventory:Search('count', g.requiredItem)
                    if hasItem < 1 then
                        cNotify('error', 'no_required_to_grind', 4000, g.requiredItem:gsub('_',' '))
                        return
                    end
                    if lib.progressActive() then return end
                    local handModel = g.attachProp or `bkr_prop_meth_sacid`
                    RequestModel(handModel) while not HasModelLoaded(handModel) do Wait(10) end

                    local handProp = CreateObjectNoOffset(handModel, GetEntityCoords(ped), true, true, false)
                    AttachEntityToEntity(
                        handProp, ped, GetPedBoneIndex(ped, 57005),
                        0.10, 0.02, -0.02, 15.0, 90.0, 10.0,
                        true, true, false, true, 1, true
                    )
                    SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, true)

                    local dict, clip = 'anim@heists@box_carry@', 'idle'
                    RequestAnimDict(dict) while not HasAnimDictLoaded(dict) do Wait(10) end
                    TaskPlayAnim(ped, dict, clip, 1.0, 1.0, -1, 50, 0.0, false, false, false)
                    local ok = lib.progressBar({
                        duration = g.duration or 7000,
                        label = g.label,
                        canCancel = true,
                        disable = { move = true, car = true, combat = true },
                        anim = { dict = 'mini@repair', clip = 'fixing_a_ped' }
                    })

                    if DoesEntityExist(handProp) then
                        DetachEntity(handProp, true, true)
                        DeleteEntity(handProp)
                    end
                    ClearPedTasks(ped)
                    if ok then
                        TriggerServerEvent('diamond_butcherjob:processGeneric', g.requiredItem, g.rewardItem)
                    else
                      cNotify('error', 'processing_cancelled', 2500)
                    end
                end
            }
        }
    })
end)

CreateThread(function()
    for i, station in ipairs(Config.PackagingStations) do
        exports.ox_target:addSphereZone({
            coords = station.coords,
            radius = station.radius or 1.5,
            debug = false,
            options = {
                {
                    name = 'butcher_pack_' .. i,
                    icon = station.icon or 'fa-solid fa-box',
                    label = station.label,
                    distance = 2.0,
                    onSelect = function()
                        local ped = PlayerPedId()
                        local hasItem = exports.ox_inventory:Search('count', station.requiredItem)
                        if hasItem < 1 then
                            cNotify('error', 'no_required_to_package', 4000, station.requiredItem:gsub('_',' '))
                            return
                        end
                        if lib.progressActive() then return end

                        local propModel = `prop_knife`
                        RequestModel(propModel) while not HasModelLoaded(propModel) do Wait(10) end
                        local handProp = CreateObjectNoOffset(propModel, GetEntityCoords(ped), true, true, false)
                        AttachEntityToEntity(handProp, ped, GetPedBoneIndex(ped, 57005),
                            0.15, 0.02, -0.02, 10.0, 270.0, 10.0, true, true, false, true, 1, true)
                        SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, true)

                        local dict, clip = 'anim@amb@business@coc@coc_unpack_cut_left@', 'coke_cut_v5_coccutter'
                        RequestAnimDict(dict) while not HasAnimDictLoaded(dict) do Wait(10) end
                        TaskPlayAnim(ped, dict, clip, 1.0, 1.0, -1, 50, 0.0, false, false, false)

                        local ok = lib.progressBar({
                            duration = station.duration or 6000,
                            label = station.label,
                            canCancel = true,
                            disable = { move = true, car = true, combat = true },
                            anim = { dict = 'anim@amb@business@coc@coc_unpack_cut_left@', clip = 'coke_cut_v5_coccutter' }
                        })

                        if DoesEntityExist(handProp) then
                            DetachEntity(handProp, true, true)
                            DeleteEntity(handProp)
                        end
                        ClearPedTasks(ped)

                        if ok then
                            TriggerServerEvent('diamond_butcherjob:processGeneric', station.requiredItem, station.rewardItem)                            
                        else
                           cNotify('error', 'processing_cancelled', 2500)
                        end
                    end
                }
            }
        })
    end
end)

local function loadChickenStations(stations, action)
    for i, station in ipairs(stations) do
        exports.ox_target:addSphereZone({
            coords = station.coords,
            radius = station.radius or 1.5,
            debug = false,
            options = {
                {
                    name = 'butcher_' .. action .. '_' .. i,
                    icon = station.icon or 'fa-solid fa-hammer',
                    label = station.label or 'Process Chicken',
                    distance = 2.0,
                    onSelect = function()
                        local ped = PlayerPedId()
                        local hasItem = exports.ox_inventory:Search('count', station.requiredItem)
                        if hasItem < 1 then
                            cNotify('error', 'no_required_generic', 4000, station.requiredItem:gsub('_',' '))
                            return
                        end
                        if lib.progressActive() then return end
                        local ok = lib.progressBar({
                            duration = station.duration or 6000,
                            label = station.label,
                            canCancel = true,
                            disable = { move = true, car = true, combat = true },
                            anim = { dict = 'mini@repair', clip = 'fixing_a_ped' }
                        })

                        if ok then
                            TriggerServerEvent('diamond_butcherjob:processGeneric', station.requiredItem, station.rewardItem)
                        else
                            cNotify('error', 'processing_cancelled', 2500)
                        end
                    end
                }
            }
        })
    end
end

CreateThread(function()
    loadChickenStations(Config.ChickenPlucking, 'plucking')
    loadChickenStations(Config.ChickenGutting, 'gutting')
    loadChickenStations(Config.ChickenChopping, 'chopping')
    loadChickenStations(Config.ChickenPackaging, 'packaging')
end)

CreateThread(function()
    local pedCfg = Config.SellPed
    local model = joaat(pedCfg.model)
    RequestModel(model)
    while not HasModelLoaded(model) do Wait(10) end

    local ped = CreatePed(4, model, pedCfg.coords.x, pedCfg.coords.y, pedCfg.coords.z - 1.0, pedCfg.coords.w, false, true)
    SetEntityAsMissionEntity(ped, true, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedDiesWhenInjured(ped, false)
    SetPedCanPlayAmbientAnims(ped, true)
    SetPedCanRagdollFromPlayerImpact(ped, false)
    SetEntityInvincible(ped, pedCfg.invincible or false)
    FreezeEntityPosition(ped, pedCfg.freeze or false)

    if pedCfg.scenario then
        TaskStartScenarioInPlace(ped, pedCfg.scenario, 0, true)
    end

    -- 🎯 Add ox_target interaction
    exports.ox_target:addLocalEntity(ped, {
        {
            name = 'butcher_ped_interact',
            icon = pedCfg.targetIcon,
            label = pedCfg.targetLabel,
            onSelect = function()
                TriggerEvent('diamond_butcherjob:openButcherMenu')
            end
        }
    })
end)

RegisterNetEvent('diamond_butcherjob:openButcherMenu', function()
    lib.registerContext({
        id = 'butcher_main_menu',
        title = _L('butcher_menu_title'),
        options = {
            {
            title = _L('butcher_menu_sell_title'),
            description = _L('butcher_menu_sell_desc'),
            event = 'diamond_butcherjob:openSellDialog'
            },
            {
            title = _L('butcher_menu_job_title'),
            description = _L('butcher_menu_job_desc'),
            event = 'diamond_butcherjob:pedDialog',
            args = { topic = 'job' }
            },
            {
            title = _L('butcher_menu_tips_title'),
            description = _L('butcher_menu_tips_desc'),
            event = 'diamond_butcherjob:pedDialog',
            args = { topic = 'tips' }
            },
            {
            title = _L('butcher_menu_leave_title'),
            description = _L('butcher_menu_leave_desc'),
            event = 'diamond_butcherjob:endDialog'
            }
        }
        })

    lib.showContext('butcher_main_menu')
end)

RegisterNetEvent('diamond_butcherjob:pedDialog', function(data)
    local topic = data and data.topic or nil
    local dialogText =
    topic == 'job'  and _L('butcher_job_dialog') or
    topic == 'tips' and _L('butcher_tips_dialog') or
                        _L('butcher_default_dialog')

    lib.alertDialog({
    header = _L('dialog_header'),
    content = dialogText,
    centered = true, size = 'lg',
    labels = { confirm = _L('btn_close') }
    })

    -- endDialog
    lib.alertDialog({
    header = _L('dialog_end_header'),
    content = _L('dialog_end_body'),
    centered = true, size = 'lg',
    labels = { confirm = _L('btn_got_it') }
    })
end)

RegisterNetEvent('diamond_butcherjob:endDialog', function()
    lib.alertDialog({
        header = "💬 Conversation Ended",
        content = "Butcher:\n\nAlright then, don’t forget to bring me some fresh cuts next time!",
        centered = true,
        size = 'lg',
        labels = { confirm = "GOT IT" }
    })
end)

local function cNotify(ntype, key_or_text, duration, ...)
    local msg = Locales and _L and Locales[Config.Locale] and Locales[Config.Locale][key_or_text] and _L(key_or_text, ...) or key_or_text
    Config.Notify(ntype, msg, duration or 4000)
end

-- Build array of sellables the player actually has
local function getPlayerSellables()
    local inv = exports.ox_inventory
    local prices = (Config.SellPoint and Config.SellPoint.prices) or {}
    local sellables = {}

    for item, price in pairs(prices) do
        local count = inv:Search('count', item) or 0
        if count > 0 then
            sellables[#sellables+1] = {
                item   = item,
                count  = count,
                price  = price,
                label  = (("%s x%d  |  $%d ea"):format(item:gsub('_',' '), count, price))
            }
        end
    end
    return sellables
end

local function registerSellSpecificContext()
    local sellables = getPlayerSellables()
    if #sellables == 0 then
        lib.alertDialog({
            header = _L('no_sellables_title'),
            content = _L('no_sellables_body'),
            centered = true, size = 'lg',
            labels = { confirm = _L('btn_close') }
        })
        return false
    end

    local options = {}
    for i, it in ipairs(sellables) do
        options[i] = {
            title = it.label,
            icon = ('nui://ox_inventory/web/images/%s.png'):format(it.item),
            onSelect = function()
                local quantityInput = lib.inputDialog(_L('sell_choose_title'), {
                    { type = 'number', label = _L('sell_qty_label'), description = _L('sell_qty_desc'), min = 1, default = 1, required = true }
                })
                if not quantityInput then return end
                local qty = tonumber(quantityInput[1]) or 0
                if qty < 1 then
                    cNotify('error', 'invalid_quantity', 3000)
                    return
                end
                qty = math.min(qty, it.count)
                if qty < 1 then
                    cNotify('error', 'no_items', 3000)
                    return
                end
                TriggerServerEvent('diamond_butcherjob:sellSpecific', it.item, qty)
            end
        }
    end

    lib.registerContext({
        id = 'butcher_sell_specific',
        title = _L('sell_choose_title'),
        options = options
    })
    return true
end

local function registerSellMainContext()
    local options = {
        {
            title = _L('sell_mode_all'),
            description = _L('butcher_menu_sell_desc'),
            icon = 'fa-solid fa-sack-dollar',
            onSelect = function()
                local sellables = getPlayerSellables()
                if #sellables == 0 then
                    lib.alertDialog({
                        header = _L('no_sellables_title'),
                        content = _L('no_sellables_body'),
                        centered = true, size = 'lg',
                        labels = { confirm = _L('btn_close') }
                    })
                    return
                end
                TriggerServerEvent('diamond_butcherjob:sellGoods')
            end
        },
        {
            title = _L('sell_mode_one'),
            description = _L('sell_item_label'),
            icon = 'fa-solid fa-dolly',
            onSelect = function()
                if registerSellSpecificContext() then
                    lib.showContext('butcher_sell_specific')
                end
            end
        }
    }

    lib.registerContext({
        id = 'butcher_sell_menu',
        title = _L('sell_title'),
        options = options
    })
end

RegisterNetEvent('diamond_butcherjob:openSellDialog', function()
    registerSellMainContext()
    lib.showContext('butcher_sell_menu')
end)

RegisterCommand('propfix', function()
    local ped = PlayerPedId()
    local attachedEnt = GetEntityAttachedTo(ped)

    if attachedEnt and attachedEnt ~= 0 then
        DetachEntity(attachedEnt, true, true)
        DeleteEntity(attachedEnt)
        ClearPedTasksImmediately(ped)
        cNotify('success', 'propfix_done', 2500)
    else
        cNotify('error', 'propfix_none', 2500)
    end
end, false)

RegisterNetEvent('diamond_butcherjob:propFix', function()
    ExecuteCommand('propfix')
end)

RegisterNetEvent('diamond_butcherjob:notify', function(ntype, message, duration)
    Config.Notify(ntype, message, duration or 4000)
end)
