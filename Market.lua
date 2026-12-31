local _, M = ...

function M.itemID(link)
    return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
end

function M.money(value)
    if not value then return "-" end
    local c = math.floor(math.abs(value) + .5)
    local sign = value < 0 and "-" or ""
    if c >= 10000 then return ("%s%dg %02ds %02dc"):format(sign, math.floor(c/10000), math.floor(c/100)%100, c%100) end
    if c >= 100 then return ("%s%ds %02dc"):format(sign, math.floor(c/100), c%100) end
    return sign .. c .. "c"
end

-- Each price level represents identical buyout stacks. Keep original stack
-- prices in copper so rounding a unit price never changes the order total.
-- One closing low per item per UTC day, in copper per unit.
function M.recordPrices(snap)
    if not snap or not snap.at then return end
    local today=math.floor(snap.at/86400)
    local history=M.db.dailyPrices or {}
    M.db.dailyPrices=history
    for day in pairs(history) do
        if day<today-13 then history[day]=nil end
    end
    local prices={}
    for id,item in pairs(snap.book) do
        if item.low and item.low>0 then prices[id]=item.low end
    end
    history[today]=prices
end

function M.add(book, id, qty, cost, name, icon)
    local item = book[id]
    if not item then
        item = {id=id, name=name or ("Item #"..id), icon=icon, levels={}, qty=0, index={}}
        book[id] = item
    end
    if name and name~="" and (not item.name or item.name=="" or item.name=="Item #"..id) then item.name=name end
    item.qty = item.qty + qty
    local key = qty .. ":" .. cost
    local level = item.index[key]
    if not level then
        level = {size=qty, cost=cost, count=0}
        item.index[key] = level
        item.levels[#item.levels+1] = level
    end
    level.count = level.count + 1
end

function M.prepare(item)
    item.index = nil
    table.sort(item.levels, function(a,b)
        local delta = a.cost*b.size - b.cost*a.size
        return delta < 0 or (delta == 0 and a.size < b.size)
    end)
    local first = item.levels[1]
    item.low = first.cost / first.size
end

-- Commodities can be split. For other auctions charge for the entire stack
-- and assign no resale value to excess reagents.
function M.quote(item, need)
    if not item or need > item.qty then return end
    local paid, units = 0, 0
    for _, level in ipairs(item.levels) do
        local remaining = need - units
        if item.split then
            local n = math.min(remaining, level.size*level.count)
            paid, units = paid + math.ceil(level.cost*n/level.size), units+n
        else
            local stacks = math.min(level.count, math.ceil(remaining/level.size))
            paid, units = paid + stacks*level.cost, units+stacks*level.size
        end
        if units >= need then return paid, units end
    end
end

local function vendorDeal(item, budget)
    if not item.vendor or item.vendor <= 0 or item.noTrade then return end
    local cost, qty, lines = 0, 0, {}
    for _, level in ipairs(item.levels) do
        if level.cost >= level.size*item.vendor then break end
        local size, price, count = level.size, level.cost, level.count
        if item.split and price % size == 0 then
            count, price, size = count*size, price/size, 1
        end
        if budget then count = math.min(count, math.floor((budget-cost)/price)) end
        if count > 0 then
            cost, qty = cost + price*count, qty + size*count
            lines[#lines+1] = {qty=size*count, cost=price*count, size=size, count=count}
        end
    end
    if qty > 0 then
        return {kind="Vendor", item=item, qty=qty, cost=cost, net=qty*item.vendor,
            profit=qty*item.vendor-cost, lines=lines}
    end
end

local function makeDeal(book, recipe, cut, crafts, budget)
    local output = book[recipe.id]
    if not output or output.noTrade then return end
    local cost, lines = 0, {}
    for _, reagent in ipairs(recipe.inputs) do
        local source = book[reagent.id]
        local need = reagent.qty * crafts
        local amount, bought = M.quote(source, need)
        if not amount then return end
        cost = cost + amount
        if budget and cost > budget then return end
        lines[#lines+1] = {item=source, qty=need, bought=bought, cost=amount}
    end
    -- Compare selling the required inputs raw with posting the output.
    -- This comparison excludes surplus stack units on both sides.
    local rawNet = 0
    for _, part in ipairs(lines) do
        rawNet = rawNet + math.floor(part.item.low * part.qty * (100-cut)/100)
    end
    local qty = crafts * recipe.yield
    local net = math.floor(output.low * qty * (100-cut)/100)
    return {kind="Crafted", item=output, qty=qty,
        cost=cost, net=net, rawNet=rawNet, advantage=net-rawNet, profit=net-cost, lines=lines, recipe=recipe, crafts=crafts, cut=cut}
end

function M.analyze(snapshot, recipes, budget, crafts, cut)
    local result = {Overview={}, Vendor={}, Crafted={}, Market={},
        skipped=0, recipeCount=0, vendorProfit=0, vendorCost=0}
    local function add(row)
        local group = result[row.kind]
        group[#group+1] = row
        if row.profit > 0 then result.Overview[#result.Overview+1] = row end
    end
    for _, item in pairs(snapshot.book) do
        local row = vendorDeal(item, budget)
        if row then
            add(row)
            result.vendorProfit = result.vendorProfit + row.profit
            result.vendorCost = result.vendorCost + row.cost
        end
        result.Market[#result.Market+1] = {kind="Market", item=item, qty=item.qty, cost=item.low, net=item.vendor}
    end
    for _, recipe in pairs(recipes) do
        result.recipeCount = result.recipeCount + 1
        local row = makeDeal(snapshot.book, recipe, cut, crafts, budget)
        if row then add(row) else result.skipped = result.skipped + 1 end
        if recipe.crafters and not row then
            local info=C_Item and C_Item.GetItemInfo or GetItemInfo
            local name=info and info(recipe.id)
            local output=snapshot.book[recipe.id] or {id=recipe.id,name=name or "Item #"..recipe.id,qty=0}
            local reason="Missing output price"
            if output.noTrade then reason="Cannot sell output"
            elseif output.low then
                reason="Over budget"
                for _,mat in ipairs(recipe.inputs) do
                    if not M.quote(snapshot.book[mat.id],mat.qty*crafts) then
                        reason="Missing material or short supply"
                        break
                    end
                end
            end
            row={item=output,recipe=recipe,qty=crafts*recipe.yield,crafts=crafts,lines={},reason=reason}
            result.Crafted[#result.Crafted+1]=row
        end
    end
    local function byProfit(a,b)
        if a.profit ~= b.profit then return a.profit and (not b.profit or a.profit>b.profit) or false end
        if a.item.name ~= b.item.name then return a.item.name < b.item.name end
        return a.item.id < b.item.id
    end
    for _, key in ipairs({"Overview","Vendor","Crafted"}) do table.sort(result[key], byProfit) end
    table.sort(result.Market, function(a,b)
        if a.item.name == b.item.name then return a.item.id < b.item.id end
        return a.item.name < b.item.name
    end)
    return result
end
