local _, M = ...
-- Starter conversions are examples, not claims that the character knows them.
-- Prefer the recipe and yield actually reported by the client's profession UI.
local conversions = {
    {2840, 2770, 1}, {3576, 2771, 1}, {2841, 2840, 1, 2, 3576, 1},
    {2842, 2775, 1}, {3575, 2772, 1}, {3577, 2776, 1}, {3860, 3858, 1},
    {14048, 14047, 5}, {2996, 2589, 2}, {2997, 2592, 3}, {4305, 4306, 4}, {4339, 4338, 5},
    {2318, 2934, 3}, {2319, 2318, 4}, {4234, 2319, 5}, {4304, 4234, 6},
}
-- Basic first-aid examples keep Crafted useful before profession import.
local bandages = {
    {1251, 2589, 1}, {2581, 2589, 2}, {3530, 2592, 1}, {3531, 2592, 2},
    {6450, 4306, 1}, {6451, 4306, 2}, {8544, 4338, 1}, {8545, 4338, 2},
    {14529, 14047, 1}, {14530, 14047, 2},
}
local owner
function M.initRecipes()
    SimpleMarketRecipes=SimpleMarketRecipes or {}
    owner=UnitName("player").."-"..GetRealmName()
    SimpleMarketRecipes[owner]=SimpleMarketRecipes[owner] or {}
    for key,recipe in pairs(M.db.recipes or {}) do
        SimpleMarketRecipes[owner][key]=recipe
    end
    M.db.recipes=nil
end

function M.catalog()
    local recipes, learned = {}, {}
    for who,book in pairs(SimpleMarketRecipes) do
        for key, recipe in pairs(book) do
            local entry=recipes[key]
            if not entry then
                entry={}
                for k,v in pairs(recipe) do entry[k]=v end
                entry.crafters={}
                recipes[key]=entry
            end
            table.insert(entry.crafters,who)
            learned[recipe.id]=true
        end
    end
    for _, c in ipairs(conversions) do
        if not learned[c[1]] then
            local inputs = {{id=c[2], qty=c[3]}}
            if c[5] then inputs[2] = {id=c[5], qty=c[6]} end
            recipes["base:"..c[1]] = {id=c[1], inputs=inputs, yield=c[4] or 1, profession="Reference recipe"}
        end
    end
    for _, b in ipairs(bandages) do
        if not learned[b[1]] then
            recipes["aid:"..b[1]] = {id=b[1], inputs={{id=b[2],qty=b[3]}}, yield=1,
                profession="First Aid (reference)"}
        end
    end
    return recipes
end

local function save(profession, key, output, amount, inputs)
    if not output or not amount or amount < 1 or #inputs == 0 then return false end
    local merged, counts = {}, {}
    for _, input in ipairs(inputs) do
        if not input.id or not input.qty or input.qty <= 0 or input.id == output then return false end
        if not counts[input.id] then merged[#merged+1] = {id=input.id, qty=0}; counts[input.id] = merged[#merged] end
        counts[input.id].qty = counts[input.id].qty + input.qty
    end
    SimpleMarketRecipes[owner][key] = {id=output, inputs=merged, yield=amount, profession=profession}
    return true
end

local function classic(index, profession)
    local name, kind = GetTradeSkillInfo(index)
    if not name or kind == "header" or kind == "subheader" then return false end
    local output = M.itemID(GetTradeSkillItemLink(index))
    if not output then return false end
    local inputs = {}
    for j = 1, GetTradeSkillNumReagents(index) do
        local _, _, qty = GetTradeSkillReagentInfo(index, j)
        inputs[j] = {id=M.itemID(GetTradeSkillReagentItemLink(index, j)), qty=qty}
    end
    local amount = GetTradeSkillNumMade(index)
    return save(profession, profession..":"..output..":"..name, output, amount, inputs)
end

local TS
local function modern(id, profession)
    local info = TS.GetRecipeInfo(id)
    if not info or not info.learned then return false end
    local data = TS.GetRecipeSchematic(id, false)
    if not data or not data.outputItemID then return false end
    local inputs = {}
    for _, slot in ipairs(data.reagentSlotSchematics or {}) do
        if slot.required ~= false and slot.quantityRequired > 0 then
            if slot.currencyID then return false end
            if not slot.reagents or #slot.reagents ~= 1 then return false end
            inputs[#inputs+1] = {id=slot.reagents[1].itemID, qty=slot.quantityRequired}
        end
    end
    return save(profession, "spell:"..id, data.outputItemID, data.quantityMin, inputs)
end

local pending
function M.learn()
    if pending or not owner then return end
    pending = true
    C_Timer.After(.35, function()
        pending = false
        TS = C_TradeSkillUI
        if TS and ((TS.IsTradeSkillLinked and TS.IsTradeSkillLinked()) or
            (TS.IsTradeSkillGuild and TS.IsTradeSkillGuild()) or
            (TS.IsTradeSkillNPC and TS.IsTradeSkillNPC())) then return end
        local count, fn, ids, profession = 0
        if TS and TS.GetAllRecipeIDs and TS.GetRecipeSchematic and TS.GetRecipeInfo and #(TS.GetAllRecipeIDs() or {})>0 then
            fn, ids = modern, TS.GetAllRecipeIDs()
            local info = TS.GetBaseProfessionInfo and TS.GetBaseProfessionInfo()
            profession = info and info.professionName or "Profession"
        elseif GetNumTradeSkills and GetTradeSkillItemLink and GetNumTradeSkills() > 0 then
            fn, ids = classic, {}
            profession = GetTradeSkillLine and GetTradeSkillLine() or "Profession"
            for i = 1, GetNumTradeSkills() do ids[i] = i end
        end
        for _, id in ipairs(ids or {}) do
            local ok, saved = pcall(fn, id, profession)
            if ok and saved then count = count + 1 end
        end
        if count > 0 then
            M.lastImport = profession .. ": read " .. count .. " recipes"
            if M.refresh then M.refresh() end
        end
    end)
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function() M.learn() end)
for _, name in ipairs({"TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED"}) do
    pcall(events.RegisterEvent, events, name)
end
