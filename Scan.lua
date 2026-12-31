local _, M = ...
local AH = C_AuctionHouse
local frame = CreateFrame("Frame")
local job, open
local function now() return GetServerTime and GetServerTime() or time() end
M.now = now

local function clean(v)
    if not (issecretvalue and issecretvalue(v)) then return v end
end

local function read(i)
    local name, icon, qty, _, _, _, _, _, _, buyout, _, _, _, seller, fullName, sold, id, _, auctionID =
        AH.GetReplicateItemInfo(i)
    if not clean(qty) or not clean(buyout) then return "missing" end
    if clean(buyout) == 0 then return "ignored" end
    if qty <= 0 or buyout <= 0 or clean(sold) == 1 then return "ignored" end
    id = clean(id)
    if not id or id <= 0 then id = M.itemID(clean(AH.GetReplicateItemLink(i))) end
    if not id or id <= 0 then return "missing" end
    if clean(auctionID) and job.owned[auctionID] then return "ownedCount" end
    if job.player and (clean(seller) == job.player or clean(fullName) == job.full) then return "ownedCount" end
    M.add(job.book, id, qty, buyout, clean(name), clean(icon))
    return "included"
end

local function metadata(item)
    local info = C_Item and C_Item.GetItemInfo or GetItemInfo
    if not info then return false end
    local name, _, _, _, _, _, _, _, _, icon, vendor, class, _, binding = info(item.id)
    if not clean(name) or type(clean(vendor)) ~= "number" or vendor < 0 then return false end
    item.name, item.icon, item.vendor = name, clean(icon) or item.icon, vendor
    item.noTrade = clean(binding) == 1 or clean(class) == 12
    if AH.GetItemCommodityStatus and Enum and Enum.ItemCommodityStatus then
        item.split = AH.GetItemCommodityStatus(item.id) == Enum.ItemCommodityStatus.Commodity
    end
    return true
end

-- Retry incomplete saved scans as the client fills its item cache.
function M.loadVendor(item)
    if item.vendor~=nil or not item.low then return false end
    local ok,ready=pcall(metadata,item)
    if ok and ready then
        local snap=M.db.snapshot
        if snap and snap.book[item.id]==item then
            snap.unpriced=math.max(0,(snap.unpriced or 0)-1)
        end
        return true
    end
    return false
end

local function message(value)
    M.status = value
    if M.updateStatus then M.updateStatus() end
end

function M.stop(reason)
    if not job then return end
    if M.scanPercent~=100 then M.scanPercent=nil end
    job = nil
    frame:SetScript("OnUpdate", nil)
    M.scanning = false
    message(reason or "Stopped. Previous scan kept.")
end

local function publish()
    local result = job
    result.at = result.receivedAt or now()
    result.receivedAt = nil
    result.unpriced = 0
    for _, item in pairs(result.book) do
        if item.vendor == nil then result.unpriced = result.unpriced + 1 end
    end
    result.retry, result.keys, result.owned, result.player, result.full = nil, nil, nil, nil, nil
    result.phase, result.deadline, result.index, result.nextTry = nil, nil, nil, nil
    M.recordPrices(result)
    M.db.snapshot = result
    M.scanPercent=100
    M.stop("Scan complete.")
    M.refresh()
end

local function tick()
    if not job then return end
    if GetTime() >= job.deadline then
        return M.stop("Scan timed out. Previous prices kept.")
    end
    if job.phase == "wait" then return end
    if job.phase == "list" and AH.GetNumReplicateItems() ~= job.total then
        return M.stop("Listings changed during scan. Previous prices kept.")
    end
    if job.phase == "list" then
        for i = job.index, math.min(job.index+349, job.total-1) do
            local ok, kind = pcall(read, i)
            if not ok then kind = "missing" end
            job[kind] = job[kind]+1
            job.index = i+1
        end
        M.scanPercent=math.floor(90*job.index/job.total)
        message("Reading auctions...")
        if job.index >= job.total then
            if job.missing == job.total then return M.stop("Unreadable results. Previous prices kept.") end
            job.keys = {}
            for id in pairs(job.book) do job.keys[#job.keys+1] = id end
            job.phase, job.index = "items", 1
        end
        return
    end
    for i = job.index, math.min(job.index+64, #job.keys) do
        local id = job.keys[i]
        local item = job.book[id]
        M.prepare(item)
        local ok, ready = pcall(metadata, item)
        if not ok or not ready then
            if C_Item and C_Item.RequestLoadItemDataByID then
                pcall(C_Item.RequestLoadItemDataByID, id)
            end
        end
        job.index = i+1
    end
    if job.index > #job.keys then return publish() end
    M.scanPercent=90+math.floor(10*(job.index-1)/#job.keys)
    message("Preparing prices...")
end

function M.scan()
    if job then return M.stop() end
    if not open and not (AuctionHouseFrame and AuctionHouseFrame:IsShown()) then return message("Open the Auction House to scan.") end
    if not AH or not AH.ReplicateItems or not AH.GetReplicateItemInfo or not AH.GetNumReplicateItems then
        return message("Full scan unavailable on this client.")
    end
    local remaining = (M.db.request or 0)+900-now()
    if remaining > 0 then return message(("Scan cooldown   %d:%02d"):format(math.floor(remaining/60),remaining%60)) end
    if InCombatLockdown() then return message("Scan after combat.") end
    local player, realm
    if UnitFullName then player, realm = UnitFullName("player")
    elseif UnitName then player = UnitName("player") end
    job = {phase="wait", deadline=GetTime()+60, book={}, owned={}, player=player,
        full=player and (player.."-"..(realm or GetRealmName())), included=0, ignored=0, ownedCount=0, missing=0}
    if AH.GetNumOwnedAuctions and AH.GetOwnedAuctionInfo then
        for i = 1, AH.GetNumOwnedAuctions() do
            local sale = AH.GetOwnedAuctionInfo(i)
            if sale and clean(sale.auctionID) then job.owned[sale.auctionID] = true end
        end
    end
    M.scanPercent=0
    M.scanning = true
    frame:SetScript("OnUpdate", tick)
    message("Waiting for the Auction House...")
    local ok, sent = pcall(AH.ReplicateItems)
    if not ok or sent == false then return M.stop("Scan unavailable. Try again later.") end
    M.db.request = now()
end

frame:SetScript("OnEvent", function(_, event, key)
    if event == "AUCTION_HOUSE_SHOW" then
        open = true
        if M.open then M.open() end
    elseif event == "AUCTION_HOUSE_CLOSED" then
        open = false
        M.stop("AH closed. Previous scan kept.")
    elseif event == "REPLICATE_ITEM_LIST_UPDATE" and job and job.phase == "wait" then
        local total = AH.GetNumReplicateItems()
        if not total or total < 1 then return M.stop("Empty response. Previous scan kept.") end
        job.receivedAt = now()
        job.phase, job.index, job.total, job.deadline = "list", 0, total, GetTime()+180
    end
end)
for _, event in ipairs({"AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "REPLICATE_ITEM_LIST_UPDATE"}) do
    pcall(frame.RegisterEvent, frame, event)
end
