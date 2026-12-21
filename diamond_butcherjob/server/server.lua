local recipes = {}
local function addStation(s)
    local key = s.requiredItem .. '>' .. s.rewardItem
    recipes[key] = recipes[key] or {}
    table.insert(recipes[key], s)
end

addStation(Config.Conveyor)
addStation(Config.Grinder)
for _, list in ipairs({ Config.PackagingStations, Config.ChickenPlucking, Config.ChickenGutting,
    Config.ChickenChopping, Config.ChickenPackaging }) do
    for _, s in ipairs(list) do addStation(s) end
end

local lastProcess = {}
AddEventHandler('playerDropped', function() lastProcess[source] = nil end)

RegisterNetEvent('diamond_butcherjob:processGeneric', function(requiredItem, rewardItem)
    local src = source
    if type(requiredItem) ~= 'string' or type(rewardItem) ~= 'string' then return end

    local stations = recipes[requiredItem .. '>' .. rewardItem]
    if not stations then return end

    local coords = GetEntityCoords(GetPlayerPed(src))
    local station
    for _, s in ipairs(stations) do
        if #(coords - s.coords) <= (s.radius or 1.5) + 4.0 then station = s break end
    end
    if not station then return end

    local duration = station.duration or station.travelTimeMs or 6000
    local now = GetGameTimer()
    if lastProcess[src] and now - lastProcess[src] < duration - 500 then return end

    local yields = Config.ProcessingYields[requiredItem]
    local range = yields and yields[rewardItem] or { min = 1, max = 1 }
    local yield = math.random(range.min, range.max)

    if not exports.ox_inventory:CanCarryItem(src, rewardItem, yield) then
        TriggerClientEvent('diamond_butcherjob:notify', src, 'error', _L('inventory_full'))
        return
    end
    if not exports.ox_inventory:RemoveItem(src, requiredItem, 1) then
        TriggerClientEvent('diamond_butcherjob:notify', src, 'error',
            _L('no_required_generic', (requiredItem:gsub('_', ' '))))
        return
    end
    lastProcess[src] = now

    if not exports.ox_inventory:AddItem(src, rewardItem, yield) then
        exports.ox_inventory:AddItem(src, requiredItem, 1) -- refund
        TriggerClientEvent('diamond_butcherjob:notify', src, 'error', _L('inventory_full'))
        return
    end

    TriggerClientEvent('diamond_butcherjob:notify', src, 'success',
        _L('processing_done', yield, (rewardItem:gsub('_', ' '))))
end)

RegisterNetEvent('diamond_butcherjob:sellGoods', function()
    local src = source
    local inv = exports.ox_inventory
    local totalEarnings = 0

    for item, price in pairs(Config.SellPoint.prices) do
        local count = inv:Search(src, 'count', item)
        if count and count > 0 then
            if inv:RemoveItem(src, item, count) then
                totalEarnings += count * price
            end
        end
    end

    if totalEarnings > 0 then
        if Config.Framework == 'esx' then
            local xPlayer = Config.ESX.GetPlayerFromId(src)
            if xPlayer then xPlayer.addMoney(totalEarnings) end
        elseif Config.Framework == 'qbcore' then
            local Player = Config.QBCore.Functions.GetPlayer(src)
            if Player then Player.Functions.AddMoney('cash', totalEarnings) end
        else
            inv:AddItem(src, 'money', totalEarnings)
        end

        TriggerClientEvent('diamond_butcherjob:notify', src, 'success',
            _L('sold_all', totalEarnings))
    else
        TriggerClientEvent('diamond_butcherjob:notify', src, 'error',
            _L('nothing_to_sell'))
    end
end)

RegisterNetEvent('diamond_butcherjob:sellSpecific', function(item, qty)
    local src = source
    local inv = exports.ox_inventory
    local prices = Config.SellPoint and Config.SellPoint.prices or {}
    local price = prices[item]

    if not price then
        TriggerClientEvent('diamond_butcherjob:notify', src, 'error',
            _L('not_sellable'))
        return
    end

    local have = inv:Search(src, 'count', item) or 0
    if have < 1 then
        TriggerClientEvent('diamond_butcherjob:notify', src, 'error',
            _L('no_items'))
        return
    end

    local toSell = math.floor(math.min(tonumber(qty) or 0, have))
    if toSell < 1 then
        TriggerClientEvent('diamond_butcherjob:notify', src, 'error',
            _L('invalid_quantity'))
        return
    end

    local removed = inv:RemoveItem(src, item, toSell)
    if not removed then
        TriggerClientEvent('diamond_butcherjob:notify', src, 'error',
            _L('inventory_full'))
        return
    end

    local earnings = toSell * price

    if Config.Framework == 'esx' and Config.ESX then
        local xPlayer = Config.ESX.GetPlayerFromId(src)
        if xPlayer then xPlayer.addMoney(earnings) end
    elseif Config.Framework == 'qbcore' and Config.QBCore then
        local Player = Config.QBCore.Functions.GetPlayer(src)
        if Player then Player.Functions.AddMoney('cash', earnings) end
    else
        inv:AddItem(src, 'money', earnings)
    end

    TriggerClientEvent('diamond_butcherjob:notify', src, 'success',
        _L('sold_items', toSell, item:gsub('_', ' '), earnings))
end)
