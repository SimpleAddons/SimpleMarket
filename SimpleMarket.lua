local addon, M = ...
local media = "Interface\\AddOns\\SimpleMarket\\Media\\"
local ink, muted, pine, rust = {1,.953,.855}, {.79,.74,.65}, {.68,1,.27}, {1,.42,.31}
local amber = {1,.815,.35}
local serif = media.."PT_Serif-Web-Bold.ttf"
local coins = M.money
local journal = CreateFrame("Frame", "SimpleMarketJournal", UIParent,"BackdropTemplate")
journal:SetSize(1068, 538)
journal:SetFrameStrata("DIALOG")
journal:SetToplevel(true)
journal:SetMovable(true)
journal:SetClampedToScreen(true)
journal:EnableMouse(true)
journal:RegisterForDrag("LeftButton")
journal:SetScript("OnDragStart", journal.StartMoving)
journal:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local x,y = self:GetCenter()
    local cx,cy = UIParent:GetCenter()
    if x and cx then M.db.x, M.db.y = x-cx, y-cy end
end)
journal:Hide()
table.insert(UISpecialFrames, "SimpleMarketJournal")
local function fill(parent,r,g,b)
    local t=parent:CreateTexture(nil,"BACKGROUND")
    t:SetAllPoints()
    t:SetColorTexture(r,g,b,1)
    return t
end
-- Sample the full source bevel, but keep the inner rim outside the text area.
local function trim(parent,file,x,y,w,h,tw,th,pad)
    local xs,ys={0,pad,w-pad,w},{0,pad,h-pad,h}
    local u,v={0,22/tw,1-22/tw,1},{0,22/th,1-22/th,1}
    for i=1,3 do
        for j=1,3 do
            local t=parent:CreateTexture(nil,"BACKGROUND",nil,-4)
            t:SetTexture(media..file)
            t:SetPoint("TOPLEFT",x+xs[i],-y-ys[j])
            t:SetSize(xs[i+1]-xs[i],ys[j+1]-ys[j])
            t:SetTexCoord(u[i],u[i+1],v[j],v[j+1])
        end
    end
end
local function panel(parent,x,y,w,h)
    trim(parent,"Treasury",x,y,w,h,1024,512,h<60 and 5 or 7)
end
local function band(parent,x,y,w,h)
    local t=parent:CreateTexture(nil,"BACKGROUND",nil,-1)
    t:SetPoint("TOPLEFT",x,-y)
    t:SetSize(w,h)
    t:SetTexture(media.."Hide")
    return t
end
-- The art is the backplate only. All controls and captions remain live.
local leather=journal:CreateTexture(nil,"BACKGROUND",nil,-8)
leather:SetAllPoints()
leather:SetTexture(media.."Treasury")
local desk=CreateFrame("Frame",nil,journal)
desk:SetPoint("TOPLEFT",164,-16)
desk:SetSize(890,508)
panel(journal,14,76,155,448)
panel(desk,18,101,865,41)
panel(desk,18,146,616,362)
panel(desk,637,146,246,362)

local function label(parent, str, x, y, w, size, color, alignment)
    local f = parent:CreateFontString(nil,"OVERLAY")
    if not f:SetFont(serif, size, "") then f:SetFont(STANDARD_TEXT_FONT, size, "") end
    f:SetShadowColor(0,0,0,.95)
    f:SetShadowOffset(1,-1)
    f:SetSize(w, size+7)
    f:SetPoint("TOPLEFT", x, -y)
    f:SetTextColor(unpack(color or ink))
    f:SetJustifyH(alignment or "LEFT")
    f:SetJustifyV("MIDDLE")
    f:SetWordWrap(false)
    f:SetText(str)
    return f
end
local function rule(parent, x, y, width)
    local r = parent:CreateTexture(nil,"BORDER")
    r:SetPoint("TOPLEFT",x,-y)
    r:SetSize(width,1)
    r:SetColorTexture(.42,.23,.07,.6)
end
local function control(parent, x, y, w, h, action)
    local b = CreateFrame("Button", nil, parent,"BackdropTemplate")
    b:SetPoint("TOPLEFT", x, -y)
    b:SetSize(w,h)
    b:SetScript("OnClick",action)
    b:SetScript("OnEnter",function(self) self.bg:SetVertexColor(.85,.9,1) end)
    b:SetScript("OnLeave",function(self) self.bg:SetVertexColor(.77,.77,.77); GameTooltip:Hide() end)
    return b
end
local emblems={
    ["Overview"]=133784, ["Vendor flips"]=133786, ["Crafted"]=136241, ["Sniper"]=132222, ["Flips"]=133784,
    ["All items"]=133633, ["Favorites"]=135134,
    ["Market search"]=134442, ["Craft margins"]=136241,
    ["Find uses"]=134939
}
local function button(parent, str, x, y, w, h, action)
    local b = control(parent,x,y,w,h,action)
    -- Split the long button art into end caps and a flexible center.
    local faces={}
    local edge=math.min(h*.31,w*.24)
    for i=1,3 do
        local t=b:CreateTexture(nil,"BACKGROUND")
        if i==1 then
            t:SetPoint("TOPLEFT"); t:SetPoint("BOTTOMLEFT"); t:SetWidth(edge)
            t:SetTexCoord(0,.074,0,1)
        elseif i==2 then
            t:SetPoint("TOPLEFT",edge,0); t:SetPoint("BOTTOMRIGHT",-edge,0)
            t:SetTexCoord(.074,.926,0,1)
        else
            t:SetPoint("TOPRIGHT"); t:SetPoint("BOTTOMRIGHT"); t:SetWidth(edge)
            t:SetTexCoord(.926,1,0,1)
        end
        faces[i]=t
    end
    b.caption = label(b,str,0,0,w-4,12,ink,"CENTER")
    b.caption:ClearAllPoints()
    b.caption:SetPoint("CENTER",0,1)
    if emblems[str] then
        local glyph=b:CreateTexture(nil,"ARTWORK")
        glyph:SetTexture(emblems[str])
        glyph:SetTexCoord(.08,.92,.08,.92)
        if h>=40 then
            glyph:SetSize(18,18)
            glyph:SetPoint("CENTER",0,9)
            b.caption:ClearAllPoints()
            b.caption:SetPoint("CENTER",0,-9)
            b.caption:SetJustifyV("MIDDLE")
        else
            glyph:SetSize(16,16)
            glyph:SetPoint("LEFT",8,0)
            b.caption:SetWidth(w-25)
            b.caption:SetPoint("CENTER",11,0)
        end
    end
    function b:paint(active)
        self.active=active
        local art=self.primary and "Bullion" or active and "Ember" or "Bronze"
        for _,face in ipairs(faces) do
            face:SetTexture(media..art)
            face:SetVertexColor(1,1,1)
        end
        self.caption:SetTextColor(unpack((active or self.primary) and {1,.96,.78} or ink))
    end
    b:SetScript("OnEnter",function(self)
        if not self.active and not self.primary then
            for _,face in ipairs(faces) do face:SetTexture(media.."Rivet") end
        end
        self.caption:SetTextColor(1,.84,.42)
    end)
    b:SetScript("OnLeave",function(self) self:paint(self.active) end)
    b:SetScript("OnMouseDown",function() b.caption:SetShadowOffset(1,-2) end)
    b:SetScript("OnMouseUp",function() b.caption:SetShadowOffset(1,-1) end)
    b:paint(false)
    return b
end

local listMode
local current, page, query, profitable = "Overview", 1, "", true
local batch, budget, results, visible, selection, detailPage = 1, nil, nil, {}, nil, 1
local tabs, rows, details, columns = {}, {}, {}, {}
local pagesize, detailSize = 9, 6
local render, selectTab, describe, filter, route
local function snapshot() return M.db.snapshot or {book={}} end
local resetBuy, showBuy, loadTarget
local function remember(item)
    if resetBuy then resetBuy() end
    if item then
        selection,detailPage=item,1
        if current=="Sniper" and loadTarget then loadTarget(item.item) end
    end
end

band(journal,12,11,1044,58)
local brand=CreateFrame("Frame",nil,journal)
brand:SetPoint("TOPLEFT",12,-11)
brand:SetSize(293,58)
local logo=brand:CreateTexture(nil,"ARTWORK")
logo:SetTexture(media.."SimpleAddons")
logo:SetPoint("CENTER",-92,0)
logo:SetSize(44,44)
label(brand,"SimpleMarket",61,4,219,22,amber,"CENTER")
local subtitle=label(brand,"Auction House Intelligence",61,30,219,12,muted,"CENTER")
subtitle:SetFont(STANDARD_TEXT_FONT,12,"")
local freshness = label(journal,"",22,439,139,11,muted,"CENTER")
local scan = button(journal,"Scan AH",22,483,139,31,M.scan)
scan.primary=true
local close = button(journal,"X",1014,26,29,29,function() journal:Hide() end)
button(journal,"?",978,26,29,29,function()
    print("|cffffcc55SimpleMarket|r Open the AH and click Scan AH. Open each profession with recipes expanded to learn its costs. Search the result or material name. Click a row for details. /smarket to reopen.")
end)
local tabNames = {"Overview","Vendor","Crafted","Sniper","Flips","Market"}
local titles = {"Overview","Vendor flips","Crafted","Sniper","Flips","All items"}
for i,key in ipairs(tabNames) do
    tabs[key] = button(journal,titles[i],302+(i-1)*112,16,108,48,function() selectTab(key) end)
end
local function edit(x,width,limit,numeric)
    local field = CreateFrame("EditBox",nil,desk,"BackdropTemplate")
    field:SetPoint("TOPLEFT", x,-109)
    field:SetSize(width,25)
    field:SetAutoFocus(false)
    field:SetFont(serif,12,"")
    field:SetTextInsets(7,7,0,0)
    field:SetTextColor(unpack(ink))
    field:SetMaxLetters(limit)
    field:SetNumeric(numeric)
    field:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    field:SetBackdropColor(.055,.047,.041,1)
    field:SetBackdropBorderColor(.53,.39,.23,1)
    field:SetScript("OnEnterPressed",field.ClearFocus)
    field:SetScript("OnEscapePressed",field.ClearFocus)
    return field
end
local search = edit(26,210,55,false)
local emptySearch = label(search,"Search item or material...",7,3,199,12,muted)
search:SetScript("OnTextChanged",function(self)
    query = self:GetText():lower():match("^%s*(.-)%s*$")
    if query~="" and current=="Overview" then current="Market" end
    emptySearch:SetShown(query=="")
    page,selection = 1,nil
    if results then filter() end
end)
local budgetLabel=label(desk,"Budget (g)",249,112,78,12)
local gold = edit(328,70,7,true)
local any = label(gold,"Any",7,3,54,12,muted)
local batchLabel=label(desk,"Crafts",414,112,51,12)
local runs = edit(466,56,3,true)
runs:SetText("1")
local fee = button(desk,"AH cut: 5%",538,109,105,25,function()
    M.db.cut = M.db.cut==5 and 15 or 5
    M.refresh()
end)
local profitOnly = button(desk,"Profitable only",654,109,145,25,function()
    profitable = not profitable; page,selection = 1,nil; filter()
end)
local clearFilters=button(desk,"Clear",805,109,70,25,function()
    listMode=nil
    query, page, selection, profitable = "",1,nil,true
    search:SetText(""); gold:SetText(""); runs:SetText("1")
    M.refresh()
end)
local sniper={}
sniper.title=label(desk,"Max each",244,112,75,12,amber)
sniper.g=edit(312,66,6,true)
sniper.s=edit(398,39,2,true)
sniper.c=edit(457,39,2,true)
sniper.gold=label(desk,"g",380,112,16,12,amber)
sniper.silver=label(desk,"s",440,112,15,12,ink)
sniper.copper=label(desk,"c",499,112,15,12,rust)
sniper.units=label(desk,"Max/order",516,112,76,12,amber)
sniper.qty=edit(590,58,5,true)
sniper.qty:SetText("100")
sniper.budgetLabel=label(desk,"Budget (g)",655,112,81,12,amber)
sniper.budget=edit(735,72,11,false)
sniper.budget:SetText("")
sniper.hint=label(sniper.budget,"No cap",6,3,61,11,muted)
-- Parse gold as decimal digits so fractional copper never rounds the limit up.
function sniper.goldLimit()
    local text=sniper.budget:GetText()
    if text=="" then return nil end
    local g,fraction=text:match("^(%d*)%.(%d*)$")
    if text:match("^%d+$") then g,fraction=text,"" end
    if not g or (g=="" and fraction=="") or #fraction>4 then return 0 end
    return (tonumber(g) or 0)*10000+tonumber((fraction.."0000"):sub(1,4))
end
sniper.clear=button(desk,"Clear",811,109,64,25,function()
    search:SetText("")
    sniper.g:SetText(""); sniper.s:SetText(""); sniper.c:SetText(""); sniper.qty:SetText("100"); sniper.budget:SetText("")
    page,selection=1,nil
    filter()
end)
function sniper.limit()
    return (tonumber(sniper.g:GetText()) or 0)*10000+(tonumber(sniper.s:GetText()) or 0)*100+(tonumber(sniper.c:GetText()) or 0)
end
function sniper.unitsWanted()
    return tonumber(sniper.qty:GetText()) or 0
end
function sniper.layout()
    local active=current=="Sniper"
    for _,widget in pairs(sniper) do
        if type(widget)=="table" and widget.SetShown then widget:SetShown(active) end
    end
    for _,widget in ipairs({budgetLabel,gold,batchLabel,runs,fee,profitOnly,clearFilters}) do widget:SetShown(not active) end
    sniper.hint:SetShown(active and sniper.budget:GetText()=="")
end
loadTarget=function(item)
    local plan=M.db.targets[item.id]
    if not plan then return end
    sniper.g:SetText(tostring(math.floor(plan.cap/10000)))
    sniper.s:SetText(tostring(math.floor(plan.cap/100)%100))
    sniper.c:SetText(tostring(plan.cap%100))
    sniper.qty:SetText(tostring(plan.qty))
end
function sniper.changed()
    if current~="Sniper" or not results then return end
    local prior=selection
    filter()
    for _,entry in ipairs(visible) do
        if entry==prior then selection=prior; render(); describe(); return end
    end
end
for _,field in ipairs({sniper.g,sniper.s,sniper.c,sniper.qty}) do
    field:SetScript("OnEditFocusLost",sniper.changed)
    field:SetScript("OnTextChanged",function(_,user)
        if user and resetBuy then resetBuy() end
    end)
end
local function inputs()
    if current=="Sniper" then return end
    any:SetShown(gold:GetText()=="")
    local value = tonumber(gold:GetText())
    budget = value and value*10000 or nil
    batch = math.max(1,tonumber(runs:GetText()) or 1)
    page, selection = 1,nil
    M.refresh()
end
gold:SetScript("OnEditFocusLost",inputs)
runs:SetScript("OnEditFocusLost",function(self)
    if (tonumber(self:GetText()) or 0)<1 then self:SetText("1") end
    inputs()
end)
local stats={}
for i,title in ipairs({"Scan status","Total listings","Unique items","Opportunities"}) do
    local x=18+(i-1)*217
    if i==1 then panel(desk,18,60,865,37) else
        local divider=desk:CreateTexture(nil,"BORDER")
        divider:SetSize(1,21)
        divider:SetPoint("TOPLEFT",x,-68)
        divider:SetColorTexture(.49,.36,.21,.8)
    end
    label(desk,title,x+13,69,110,12,amber)
    stats[i]=label(desk,"-",x+119,68,82,14,i==4 and pine or ink,"RIGHT")
end
local lists={}
local function chooseList(key)
    listMode=key
    query=""
    search:SetText("")
    selectTab("Market")
end
label(journal,"Market tools",27,86,133,15,amber)
for i,key in ipairs({"All items","Favorites"}) do
    lists[key]=button(journal,key,22,114+(i-1)*33,139,29,function()
        chooseList(key~="All items" and key or nil)
    end)
end
rule(journal,23,185,136)
label(journal,"Quick actions",27,193,132,14,amber)
button(journal,"Vendor flips",22,222,139,30,function() selectTab("Vendor") end)
button(journal,"Craft margins",22,257,139,30,function() selectTab("Crafted") end)
local findUses=button(journal,"Find uses",22,292,139,30,function() if selection then route(selection.item) end end)
local marketSearch=button(journal,"Snipe item",22,327,139,30,function()
    if not selection or not selection.item.low then return end
    local item=selection.item
    local plan=M.db.targets[item.id]
    local cap=plan and plan.cap or math.ceil(item.low)
    sniper.g:SetText(tostring(math.floor(cap/10000)))
    sniper.s:SetText(tostring(math.floor(cap/100)%100))
    sniper.c:SetText(tostring(cap%100))
    sniper.qty:SetText(tostring(plan and plan.qty or 100))
    selectTab("Sniper")
    search:SetText(tostring(item.id))
    query=tostring(item.id)
    page,selection=1,nil
    filter()
end)
rule(journal,23,414,136)
local updateFavorite, saveFavorite
local function updateLists()
    updateFavorite()
    local count=0
    for _,saved in pairs(M.db.Favorites) do
        if saved then count=count+1 end
    end
    lists.Favorites.caption:SetText("Favorites ("..count..")")
    local on=selection and M.db.Favorites[selection.item.id]
    saveFavorite:SetEnabled(selection~=nil)
    saveFavorite:paint(on)
    saveFavorite.caption:SetText(on and "Unfavorite" or "Add to Favorites")
end
local function toggleFavorite()
    if not selection then return end
    local item=selection.item
    local saved=M.db.Favorites
    if saved[item.id] then
        saved[item.id]=nil
    else
        saved[item.id]={name=item.name,icon=item.icon}
    end
    if listMode=="Favorites" then selection=nil; filter() else updateLists() end
end
saveFavorite=button(journal,"Add to Favorites",22,362,139,30,toggleFavorite)
local headline = label(desk,"",30,154,592,14,amber)
local subline = label(desk,"",30,175,592,11,muted)
rule(desk,27,198,598)
local cols = { {29,176}, {208,79}, {288,53}, {343,90}, {437,90}, {530,87} }
for i,v in ipairs(cols) do columns[i]=label(desk,"",v[1],204,v[2],11,muted,i>=3 and "RIGHT" or "LEFT") end
band(desk,26,202,602,24)
local function tip(self)
    local item = self.item
    if not item then return end
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    if self.data and self.data.absent then GameTooltip:SetText(item.name); GameTooltip:Show(); return end
    if item.link then GameTooltip:SetHyperlink(item.link); GameTooltip:Show(); return end
    GameTooltip:SetText(item.name)
    local deal=self.data
    if deal and deal.recipe then
        GameTooltip:AddLine(deal.recipe.profession,1,.8,.4)
        for _,who in ipairs(deal.recipe.crafters or {}) do GameTooltip:AddLine(who,.8,.85,1) end
        if deal.reason then
            GameTooltip:AddLine(deal.reason,1,.59,.33)
        else
            GameTooltip:AddDoubleLine("Materials",coins(deal.cost))
            GameTooltip:AddDoubleLine("Net after "..deal.cut.."% cut",coins(deal.net))
            GameTooltip:AddDoubleLine("Estimated profit",coins(deal.profit),1,.84,.4,
                deal.profit>=0 and .5 or 1,deal.profit>=0 and 1 or .35,.3)
        end
        GameTooltip:Show()
        return
    end
    GameTooltip:AddLine("Item #"..item.id.."    "..item.qty.." listed")
    GameTooltip:AddLine("Lowest each: "..coins(item.low))
    GameTooltip:AddLine("Vendor each: "..coins(item.vendor))
    GameTooltip:Show()
end
for i=1,pagesize do
    local row = control(desk,26,229+(i-1)*27,602,25,function(self)
        remember(self.data); describe(); render()
    end)
    rows[i] = row
    row.bg = band(row,0,0,602,25)
    row.mark=row:CreateTexture(nil,"BORDER")
    row.mark:SetPoint("LEFT",0,0)
    row.mark:SetSize(2,23)
    row.mark:SetColorTexture(1,.76,.26)
    row.icon = row:CreateTexture(nil,"ARTWORK")
    row.icon:SetPoint("LEFT",4,0)
    row.icon:SetSize(21,21)
    row.icon:SetTexCoord(.07,.93,.07,.93)
    for j,v in ipairs(cols) do
        local left = j==1 and 29 or v[1]-26
        row[j]=label(row,"",left,3,j==1 and 146 or v[2],11,ink,j>=3 and "RIGHT" or "LEFT")
    end
    row:SetScript("OnEnter",function(self) self.bg:SetVertexColor(1,.8,.46); tip(self) end)
    row:SetScript("OnLeave",function() GameTooltip:Hide(); render() end)
end
local empty = label(desk,"",38,302,578,14,muted,"CENTER")
empty:SetHeight(70)
empty:SetWordWrap(true)
local back = button(desk,"<",42,476,34,21,function() page=page-1; render() end)
local counter = label(desk,"",77,477,80,11,ink,"CENTER")
local forward = button(desk,">",158,476,34,21,function() page=page+1; render() end)
local status = label(desk,"",203,477,418,11,muted,"RIGHT")
local detail = CreateFrame("Frame",nil,desk)
detail:SetPoint("TOPLEFT",641,-153)
detail:SetSize(238,350)
band(detail,3,2,232,48)
local portrait=detail:CreateTexture(nil,"ARTWORK")
portrait:SetSize(34,34)
portrait:SetPoint("TOPLEFT",8,-9)
local detailTitle = label(detail,"",47,3,180,13,amber)
local favorite=button(detail,"Favorite",8,225,92,21,toggleFavorite)
updateFavorite=function()
    favorite:SetShown(selection~=nil)
    local saved=selection and M.db.Favorites[selection.item.id]
    favorite:paint(saved)
    favorite.caption:SetText(saved and "Unfavorite" or "Favorite")
end
local detailNote = label(detail,"",47,26,181,11,muted)
rule(detail,10,54,218)
for i=1,detailSize do
    local row = control(detail,9,58+(i-1)*27,220,26,function(self)
        if self.target then route(self.target) end
    end)
    details[i]=row
    row.bg=band(row,0,0,220,26)
    row.left=label(row,"",4,2,126,11)
    row.right=label(row,"",131,2,86,11,ink,"RIGHT")
    row:SetScript("OnEnter",function(self) self.bg:SetVertexColor(1,.8,.46);tip(self) end)
end
local stepBack=button(detail,"<",104,225,22,20,function() detailPage=detailPage-1;describe() end)
local detailCount=label(detail,"",126,226,33,11,muted,"CENTER")
local stepNext=button(detail,">",159,225,22,20,function() detailPage=detailPage+1;describe() end)
sniper.store=button(journal,"Save target",22,362,139,30,function()
    if not selection then return end
    local cap,qty=sniper.limit(),sniper.unitsWanted()
    if cap<1 or qty<1 then
        M.status="Enter a maximum unit price and quantity."
        return M.updateStatus()
    end
    M.db.targets[selection.item.id]={cap=cap,qty=qty}
    sniper.changed()
end)
sniper.remove=button(journal,"Remove target",22,327,139,30,function()
    if not selection then return end
    M.db.targets[selection.item.id]=nil
    selection=nil
    filter()
end)
local compare=button(detail,"Uses",184,225,46,20,function() if selection then route(selection.item) end end)
local foot = label(detail,"",9,248,220,10,muted)
local meter=CreateFrame("Frame",nil,journal)
meter:SetPoint("TOPLEFT",22,-458)
meter:SetSize(139,21)
fill(meter,.035,.028,.015)
local track=meter:CreateTexture(nil,"BORDER")
track:SetPoint("LEFT",2,0)
track:SetSize(135,17)
track:SetColorTexture(.19,.15,.09,1)
local bar=meter:CreateTexture(nil,"ARTWORK")
bar:SetPoint("LEFT",2,0)
bar:SetHeight(17)
bar:SetColorTexture(.92,.57,.085,1)
local progress=label(meter,"Ready",0,1,139,12,ink,"CENTER")



-- A search and a price check never spend money. Only the final click buys.
do
    local AH=C_AuctionHouse
    local ownQuote, manualQuote
    local pending, atAH
    local events=CreateFrame("Frame",nil,detail)
    local msg=label(detail,"",6,264,226,11,amber,"CENTER")
    msg:SetHeight(43)
    msg:SetWordWrap(true)
    local quantity=edit(0,43,4,true)
    quantity:SetParent(detail)
    quantity:ClearAllPoints()
    quantity:SetPoint("TOPLEFT",8,-309)
    quantity:SetText("1")
    local action
    local session
    local function countdown()
        local seconds=math.max(0,math.ceil((sniper.nextCheck or 0)-GetTime()))
        if session.seconds~=seconds then
            session.seconds=seconds
            local text=session.receipt and "Purchased" or "Searching..."
            msg:SetText(seconds>0 and (text.."  /  "..seconds.."s") or text)
        end
    end
    local function finish(note,waiting)
        local old=pending
        pending=nil
        events:SetScript("OnUpdate",nil)
        if old and old.quoted and AH.CancelCommoditiesPurchase then AH.CancelCommoditiesPurchase() end
        quantity:SetEnabled(true)
        action:SetEnabled(not session)
        action.caption:SetText(session and "Monitoring..." or current=="Sniper" and "Check once" or "Check price to buy")
        if session then
            session.waiting=waiting
            session.seconds=nil
            if waiting then return countdown() end
        end
        msg:SetText(note or "")
    end
    -- Price checks can run while watching. Only a player click submits an order.
    local watch=CreateFrame("Frame",nil,journal)
    local function sound(which)
        if M.db[which]~=false and PlaySoundFile then PlaySoundFile(media..which..".ogg","Master") end
    end
    local function remaining(q)
        local cap=q.session and q.session.budget or q.maxSpend
        local spent=q.session and q.session.spent or 0
        return math.min(GetMoney(),cap and math.max(0,cap-spent) or math.huge)
    end
    local function paintSession()
        sniper.arm.caption:SetText(session and "Stop" or "Start")
        sniper.arm:paint(not session)
        sniper.ping.caption:SetText(M.db.Deal==false and "Deal: Off" or "Deal: On")
        sniper.ding.caption:SetText(M.db.Coins==false and "Buy: Off" or "Buy: On")
        sniper.ping:paint(M.db.Deal~=false)
        sniper.ding:paint(M.db.Coins~=false)
        local mode=M.db.orderMode or 1
        sniper.order.caption:SetText(({"Smart bulk","Fixed batch","Single"})[mode])
        sniper.batch:SetEnabled(mode==2)
        sniper.budget:SetEnabled(not session)
        if session then
            headline:SetText(session.done.." bought   |   "..coins(session.spent).." spent")
            local avg=session.done>0 and coins(session.spent/session.done) or "-"
            local limit=session.budget and coins(session.budget-session.spent).." left" or "No budget cap"
            subline:SetText("Avg "..avg.."   |   "..limit)
        end
    end
    local function stop(note)
        local old=session
        session=nil
        watch:SetScript("OnUpdate",nil)
        if not pending or pending.phase~="sent" then
            finish(note)
            if old then
                action.caption:SetText(current=="Sniper" and "Check once" or "Check price to buy")
                action:SetEnabled(not M.scanning)
            end
        end
        if old and current=="Sniper" then
            headline:SetText(old.done.." bought   |   "..coins(old.spent).." spent")
            subline:SetText((note or "Stopped").."   |   Avg "..(old.done>0 and coins(old.spent/old.done) or "-"))
        end
        if M.db then paintSession() end
    end
    sniper.stop=stop
    local function alert(q)
        if q.session and q.session==session and not q.alerted then
            q.alerted=true
            sound("Deal")
        end
    end
    local function resetQuantity()
        if not pending then quantity:SetText("1") end
    end
    resetBuy=function()
        if session then stop("Search stopped.") end
        if not pending or pending.phase~="sent" then finish(); resetQuantity() end
    end
    local function valid(r)
        return r and not r.containsOwnerItem and not r.containsAccountItem and
            (r.numOwnerItems or 0)==0 and r.quantity>0
    end
    local function listing(q)
        local best
        for i=1,AH.GetNumItemSearchResults(q.key) do
            local r=AH.GetItemSearchResultInfo(q.key,i)
            if valid(r) and r.auctionID and r.itemKey and r.itemKey.itemID==q.item.id
                and r.buyoutAmount and r.buyoutAmount>0 and r.itemLink and M.itemID(r.itemLink)==q.item.id
                and (not q.item.link or q.item.link==r.itemLink)
                and (not q.cap or (r.quantity<=q.maxUnits and r.buyoutAmount<=q.cap*r.quantity and r.buyoutAmount<=remaining(q)))
                and (not best or r.buyoutAmount*best.quantity<best.buyoutAmount*r.quantity) then best=r end
        end
        return best
    end
    local function price(q)
        local left,total=q.n,0
        local funds=q.cap and remaining(q) or math.huge
        for i=1,AH.GetNumCommoditySearchResults(q.item.id) do
            local r=AH.GetCommoditySearchResultInfo(q.item.id,i)
            if not valid(r) or not r.unitPrice or r.unitPrice<=0 or (q.cap and r.unitPrice>q.cap) then break end
            local take=math.min(r.quantity,left,math.floor((funds-total)/r.unitPrice))
            if take<=0 then break end
            total,left=total+take*r.unitPrice,left-take
            if left==0 then return total end
        end
        if q.cap and q.phase=="search" and left<q.n then
            q.n=q.n-left
            return total
        end
    end
    local function allowed(q)
        return q.total and q.total>0 and q.total<=remaining(q) and (q.cap or not budget or q.total<=budget)
            and (not q.cap or (q.n<=q.maxUnits and q.total<=q.cap*q.n))
            and (not q.vendor or q.total<q.n*(q.sell or q.item.vendor))
    end
    local function offer(q)
        alert(q)
        q.phase,q.untilTime="ready",GetTime()+5
        msg:SetText(q.name.." x"..q.n.."  /  "..coins(q.total).." total")
        action.caption:SetText("Buy "..q.n.." for "..coins(q.total))
        action:SetEnabled(true)
    end
    local function manual(q)
        manualQuote=true
        q.phase,q.quoted,q.untilTime="request",false,GetTime()+8
        action.caption:SetText("Quote "..q.n.." for "..coins(q.total))
        msg:SetText("Click to request the live price.")
        action:SetEnabled(true)
    end
    local function fresh(q)
        return q.row==selection and journal:IsShown() and atAH and not InCombatLockdown()
            and GetTime()<q.untilTime and allowed(q) and price(q)==q.total
            and (not q.cap or (sniper.limit()==q.cap and sniper.unitsWanted()==q.requested
                and sniper.goldLimit()==q.maxSpend))
    end
    local function requestQuote(q,automatic)
        if not fresh(q) then return finish("Price changed. Check again.") end
        q.phase,q.automatic,q.untilTime="quote",automatic,GetTime()+6
        ownQuote=true
        local ok,sent=pcall(AH.StartCommoditiesPurchase,q.item.id,q.n)
        ownQuote=false
        if pending~=q or q.phase~="quote" then return end
        if not ok or sent==false then
            if automatic then return manual(q) end
            return stop("Quote unavailable. Search stopped.")
        end
        q.quoted=true
        action:SetEnabled(false)
        msg:SetText("Checking live price...")
    end
    local function click(fromTimer)
        if fromTimer==true and pending then return end
        if session and not pending and fromTimer~=true then return end
        if pending and pending.phase=="sent" then return end
        if not atAH then return finish("Open the Auction House first.") end
        if M.scanning or InCombatLockdown() then return finish("Finish scanning or leave combat first.") end
        local q=pending
        if q then
            if q.cap and (sniper.limit()~=q.cap or sniper.unitsWanted()~=q.requested or sniper.goldLimit()~=q.maxSpend) then
                return finish("Limits changed. Check again.")
            end
            if fromTimer==true then return end
            if q.phase=="request" then return requestQuote(q,false) end
            if q.phase~="ready" then return end
            if q.row~=selection or GetTime()>=q.untilTime or not allowed(q) then return finish("Check the listing again.") end
            if q.bulk then
                if not q.quoted or AH.GetQuoteDurationRemaining()<=0 or not fresh(q) then
                    return finish("Price changed or expired. Check again.")
                end
            else
                local r=listing(q)
                if not r or r.auctionID~=q.auction or r.buyoutAmount~=q.total or r.quantity~=q.n then
                    return finish("Listing changed. Check again.")
                end
            end
            q.phase,q.quoted,q.untilTime="sent",false,GetTime()+10
            action:SetEnabled(false)
            msg:SetText("Waiting for the auctioneer...")
            if q.bulk then AH.ConfirmCommoditiesPurchase(q.item.id,q.n)
            else AH.PlaceBid(q.auction,q.total) end
            return
        end
        if not selection or current=="Flips" or selection.kind=="Routes" or selection.absent then return finish("Select a listing first.") end
        local item=selection.item
        if AH.IsThrottledMessageSystemReady and not AH.IsThrottledMessageSystemReady() then
            if session then
                sniper.nextCheck=GetTime()+1
                return finish(nil,true)
            end
            return finish("The AH is busy. Try again in a moment.")
        end
        local n=item.split and tonumber(quantity:GetText()) or 1
        if not n or n<1 then return finish("Enter a quantity above zero.") end
        q={row=selection,item=item,key=AH.MakeItemKey(item.id),n=n,name=item.name,
            phase="search",bulk=item.split,vendor=selection.kind=="Vendor",untilTime=GetTime()+10}
        if current=="Sniper" then
            q.cap,q.maxUnits=sniper.limit(),sniper.unitsWanted()
            if q.cap<1 or q.maxUnits<1 then return finish("Enter price and max per order.") end
            q.session=session
            q.requested=q.maxUnits
            local mode=M.db.orderMode or 1
            local batchSize=mode==3 and 1 or mode==2 and math.max(1,tonumber(sniper.batch:GetText()) or 1) or q.maxUnits
            q.maxSpend=sniper.goldLimit()
            if q.maxSpend==0 then return finish("Use a positive gold budget or leave blank.") end
            q.maxUnits=math.min(batchSize,q.maxUnits)
            q.n=q.maxUnits
        end
        pending=q
        quantity:SetEnabled(false)
        action:SetEnabled(false)
        if session then session.receipt=nil end
        msg:SetText(session and "Searching..." or "Checking live buyouts...")
        events:SetScript("OnUpdate",function()
            if pending and GetTime()>=pending.untilTime then
                local phase=pending.phase
                if phase=="sent" and session then
                    session=nil
                    watch:SetScript("OnUpdate",nil)
                    paintSession()
                    headline:SetText("Purchase status unknown")
                    subline:SetText("Check your mail before restarting.")
                end
                finish(phase=="sent" and "Check your mail before retrying."
                    or phase=="search" and "No live AH reply. Reopen the AH and retry."
                    or "Price expired. Check again.")
            end
        end)
        local ok,sent=pcall(AH.SendSearchQuery,q.key,{},true)
        if pending==q and (not ok or sent==false) then finish("Search unavailable. Try again.") end
    end
    function sniper.start()
        for _,box in ipairs({sniper.g,sniper.s,sniper.c,sniper.qty,sniper.batch,sniper.budget}) do box:ClearFocus() end
        if session then return stop("Stopped.") end
        if pending and pending.phase=="sent" then return end
        if not atAH then return finish("Open the Auction House first.") end
        if M.scanning or InCombatLockdown() then return finish("Finish the scan or leave combat first.") end
        if not selection or selection.absent then return finish("Select an item first.") end
        local units,cap=sniper.unitsWanted(),sniper.limit()
        if units<1 or cap<1 then return finish("Enter a price and maximum per order.") end
        local limit=sniper.goldLimit()
        if limit==0 then return finish("Use a positive gold budget or leave blank.") end
        finish()
        session={row=selection,name=selection.item.name,cap=cap,units=units,budget=limit,done=0,spent=0,count=0}
        paintSession()
        local function check()
            if not session or pending then return end
            if selection~=session.row or current~="Sniper" or M.scanning or not atAH or InCombatLockdown()
                or session.cap~=sniper.limit() or session.units~=sniper.unitsWanted() then
                return stop("Search stopped. Check your settings.")
            end
            if GetMoney()<1 then return stop("Out of gold.") end
            local now=GetTime()
            if now<(sniper.nextCheck or 0) then
                if session.waiting then countdown() end
                return
            end
            session.waiting=false
            sniper.nextCheck=now+3
            session.count=session.count+1
            paintSession()
            click(true)
        end
        watch:SetScript("OnUpdate",check)
        check()
    end
    sniper.arm=button(desk,"Start",28,154,94,39,sniper.start)
    sniper.ping=button(desk,"Deal: On",127,154,96,19,function()
        M.db.Deal=M.db.Deal==false
        paintSession()
        sound("Deal")
    end)
    sniper.ding=button(desk,"Buy: On",127,174,96,19,function()
        M.db.Coins=M.db.Coins==false
        paintSession()
        sound("Coins")
    end)
    sniper.order=button(desk,"Smart bulk",228,154,111,19,function()
        resetBuy()
        M.db.orderMode=(M.db.orderMode or 1)%3+1
        paintSession()
    end)
    sniper.batch=edit(285,54,5,true)
    sniper.batch:ClearAllPoints()
    sniper.batch:SetPoint("TOPLEFT",283,-174)
    sniper.batch:SetWidth(48)
    sniper.batch:SetJustifyH("CENTER")
    sniper.batch:SetTextInsets(2,2,0,0)
    sniper.batch:SetHeight(19)
    sniper.batch:SetText("20")
    sniper.batch:SetScript("OnEditFocusLost",function(self)
        M.db.orderSize=math.max(1,tonumber(self:GetText()) or 1)
        self:SetText(tostring(M.db.orderSize))
    end)
    sniper.batch:SetScript("OnTextChanged",function(_,user) if user then resetBuy() end end)
    sniper.budget:SetScript("OnTextChanged",function(self,user)
        sniper.hint:SetShown(self:GetText()=="")
        if user then resetBuy() end
    end)
    sniper.budget:SetScript("OnEditFocusLost",function()
        if current=="Sniper" and results and not session then describe() end
    end)
    sniper.batchLabel=label(desk,"Batch",236,174,43,11,muted,"CENTER")
    function sniper.header()
        local active=current=="Sniper"
        headline:SetWidth(active and 275 or 592)
        subline:SetWidth(active and 275 or 592)
        headline:ClearAllPoints()
        subline:ClearAllPoints()
        headline:SetPoint("TOPLEFT",active and 350 or 30,-154)
        subline:SetPoint("TOPLEFT",active and 350 or 30,-175)
        if active then
            sniper.batch:SetText(tostring(M.db.orderSize or 20))
            paintSession()
        end
    end
    action=button(detail,"Check price to buy",56,309,174,29,click)
    action.primary=true
    action:paint(true)
    showBuy=function(row)
        local available=row and current~="Flips" and not row.absent and not row.reason and row.kind~="Routes"
        local bulk=available and row.item.split and current~="Sniper"
        quantity:SetShown(bulk or false)
        action:SetShown(available or false)
        action:SetWidth(bulk and 174 or 222)
        action.caption:SetWidth(bulk and 166 or 214)
        action:ClearAllPoints()
        action:SetPoint("TOPLEFT",bulk and 56 or 8,-307)
        if not pending then
            action.primary=not M.scanning
            action:SetEnabled(not M.scanning)
            action:paint(not M.scanning)
            action.caption:SetText(M.scanning and "Scanning..." or current=="Sniper" and "Check once" or "Check price to buy")
            msg:SetText(not available and "" or M.scanning and "Wait for the scan to finish or click Stop scan to use saved prices."
                or current=="Sniper" and "Start to monitor or check once below." or bulk and "Enter quantity. Review the total before buying." or "Review the full stack price before buying.")
        end
    end
    finish()
    if AH and AH.StartCommoditiesPurchase and hooksecurefunc then
        hooksecurefunc(AH,"StartCommoditiesPurchase",function()
            if not ownQuote and pending and (pending.quoted or pending.phase=="quote") then
                pending.quoted=false
                stop("Another quote started. Check again.")
            end
        end)
    end
    events:SetScript("OnEvent",function(_,event,a,b)
        if event=="ADDON_ACTION_BLOCKED" or event=="ADDON_ACTION_FORBIDDEN" then
            if a~=addon then return end
            if pending and pending.phase=="quote" and pending.automatic then
                return manual(pending)
            end
            local phase=pending and pending.phase
            local step=phase=="search" and "search" or phase=="quote" and "price quote"
                or phase=="sent" and "purchase" or "auction action"
            print("|cffffc456SimpleMarket|r WoW blocked "..step.." ("..tostring(b)..").")
            if pending then pending.quoted=false end
            if phase=="sent" then
                stop("Purchase blocked.")
                finish("Check mail and gold before retrying.")
            else
                stop("WoW blocked the "..step..". Try the AH Buy tab.")
            end
            return
        end
        if event=="AUCTION_HOUSE_SHOW" then atAH=true; manualQuote=false; return end
        if event=="AUCTION_HOUSE_CLOSED" then atAH=false; if pending then pending.quoted=false end; stop("Auction House closed."); return end
        local q=pending
        if not q then return end
        if event=="COMMODITY_PRICE_UPDATED" and q.bulk then
            if q.phase=="ready" then return finish("Quote changed. Check again.") end
            if q.phase~="quote" then return end
            q.quoted=true
            if not a or a<=0 or (q.cap and a>q.cap) or b~=q.total
                or AH.GetQuoteDurationRemaining()<=0 or not fresh(q) then
                return finish("Quote changed. No purchase sent.")
            end
            offer(q)
            q.untilTime=GetTime()+math.min(5,AH.GetQuoteDurationRemaining())
            return
        elseif event=="COMMODITY_PRICE_UNAVAILABLE" and q.phase=="quote" then
            q.quoted=false
            return finish("Quote unavailable. Check again.")
        end
        if q.phase=="sent" then
            if (q.bulk and event=="COMMODITY_PURCHASE_SUCCEEDED") or
                (q.bulk and event=="COMMODITY_PURCHASED" and a==q.item.id and b==q.n) or
                (event=="AUCTION_HOUSE_PURCHASE_COMPLETED" and q.auction and a==q.auction) then
                if q.cap then sound("Coins") end
                if q.session and session==q.session then
                    session.done=session.done+q.n
                    session.spent=session.spent+q.total
                    if session.budget and session.spent>=session.budget then
                        finish("Budget reached. Check your mailbox.")
                        return stop("Budget reached.")
                    end
                    if GetMoney()<1 then
                        finish("Purchased. Check your mailbox.")
                        return stop("Out of gold.")
                    end
                    -- Start a fresh interval at confirmation, not at the previous search.
                    sniper.nextCheck=GetTime()+3
                    session.receipt=true
                    paintSession()
                    return finish(nil,true)
                end
                finish("Purchased. Check your mailbox.")
            elseif q.bulk and event=="COMMODITY_PURCHASE_FAILED" then
                finish("Purchase failed. Recheck the listing.")
            elseif event=="AUCTION_HOUSE_SHOW_ERROR" then
                -- Generic errors may belong to another query. Wait for a definitive result.
                msg:SetText("Waiting for purchase confirmation...")
            end
            return
        end
        if q.phase~="search" then return end
        if event=="AUCTION_HOUSE_SHOW_ERROR" then return finish("The auctioneer rejected the search. Try again.") end
        -- Replication can finish before the client knows the commodity type.
        -- Route by the live response, binding the offer to that result type.
        local id=type(a)=="table" and a.itemID or a
        if id~=q.item.id then return end
        if event=="COMMODITY_SEARCH_RESULTS_UPDATED" then
            q.bulk,q.item.split=true,true
            if snapshot().book[id] then snapshot().book[id].split=true end
            showBuy(q.row)
            q.total=price(q)
            if not allowed(q) then return finish("Check supply, funds and price limits.",true) end
            alert(q)
            if manualQuote then return manual(q) end
            return requestQuote(q,true)
        elseif event=="ITEM_SEARCH_RESULTS_UPDATED" then
            if type(a)=="table" then
                if (a.itemSuffix or 0)~=(q.key.itemSuffix or 0) then return end
                q.key=a
            end
            q.bulk,q.item.split=false,false
            showBuy(q.row)
            local r=listing(q)
            if not r then return finish(q.cap and "No stack within your limits." or "No matching buyout available.",true) end
            if q.vendor then
                local info=C_Item and C_Item.GetItemInfo or GetItemInfo
                if not info then return finish("Vendor value unavailable.") end
                local sell=select(11,info(r.itemLink))
                if not sell or sell*r.quantity<=r.buyoutAmount then return finish("No live vendor profit on this stack.") end
                q.sell=sell
            end
            q.auction,q.total,q.n=r.auctionID,r.buyoutAmount,r.quantity
            q.name=r.itemLink:match("%[(.-)%]") or q.item.name
            if not allowed(q) then return finish("Check funds, budget or vendor value.",true) end
            offer(q)
        end
    end)
    for _,event in ipairs({"ADDON_ACTION_BLOCKED","ADDON_ACTION_FORBIDDEN","AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED","ITEM_SEARCH_RESULTS_UPDATED",
        "COMMODITY_SEARCH_RESULTS_UPDATED","COMMODITY_PRICE_UPDATED","COMMODITY_PRICE_UNAVAILABLE",
        "COMMODITY_PURCHASE_SUCCEEDED","COMMODITY_PURCHASED","COMMODITY_PURCHASE_FAILED","AUCTION_HOUSE_PURCHASE_COMPLETED","AUCTION_HOUSE_SHOW_ERROR"}) do
        events:RegisterEvent(event)
    end
end

local function match(item)
    return item and (item.name:lower():find(query,1,true) or tostring(item.id)==query)
end
local function matches(row)
    if listMode and not M.db[listMode][row.item.id] then return false end
    if query=="" or match(row.item) then return true end
    if row.recipe then
        if row.recipe.profession:lower():find(query,1,true) then return true end
        for _, line in ipairs(row.lines) do if match(line.item) then return true end end
    end
    return false
end
M.priceRequests={}
local function lineText(row, data)
    local item = data.item
    row.item, row.data = item, data
    if item.vendor==nil and item.low and not M.loadVendor(item) and not M.priceRequests[item.id] then
        if C_Item and C_Item.RequestLoadItemDataByID then
            M.priceRequests[item.id]=true
            pcall(C_Item.RequestLoadItemDataByID,item.id)
        end
    end
    if not item.icon or item.name=="Item #"..item.id then
        local info=C_Item and C_Item.GetItemInfo or GetItemInfo
        if info then
            local name,_,_,_,_,_,_,_,_,icon=info(item.id)
            if name and name~="" then item.name=name end
            if icon and icon~=0 then item.icon=icon end
        end
    end
    row.icon:SetTexture(item.icon or 133784)
    row[1]:SetText(item.name)
    if data.ledger then
        local lot=data.ledger
        row[2]:SetText(lot.bought)
        row[3]:SetText(lot.openQty)
        row[4]:SetText(coins(lot.average))
        row[5]:SetText(coins(lot.market))
        row[6]:SetText(coins(lot.estimated))
    else
    row[2]:SetText(data.reason and "Unpriced" or data.kind=="Market" and #item.levels.." levels" or data.kind)
    row[3]:SetText(tostring(data.qty))
    row[4]:SetText(coins(data.cost))
    row[5]:SetText(data.absent and "-" or data.kind=="Market" and (item.vendor and coins(item.vendor) or "Loading") or coins(data.net))
    if current=="Sniper" then
        local target=M.db.targets[item.id]
        local cap=selection==data and sniper.limit() or target and target.cap or sniper.limit()
        row[5]:SetText(cap>0 and coins(cap) or "-")
        row[6]:SetText(cap>0 and coins(cap-item.low) or "-")
    elseif data.kind=="Market" then
        row[6]:SetText(item.vendor and coins(item.vendor-item.low) or "-")
    else
        row[6]:SetText(coins(data.profit))
    end
    end
    local value = data.profit or (not data.ledger and item.vendor and item.vendor-item.low) or 0
    if current=="Sniper" then
        local target=M.db.targets[item.id]
        local cap=selection==data and sniper.limit() or target and target.cap or sniper.limit()
        value=cap>0 and cap-item.low or 0
    end
    row[6]:SetTextColor(unpack(value > 0 and pine or value < 0 and rust or muted))
    row.mark:SetShown(selection==data)
    row.bg:SetTexture(media..(selection==data and "Focus" or "LedgerRow"))
    row.bg:SetVertexColor(unpack(selection==data and {.84,.78,.71} or {1,1,1}))
    row[1]:SetTextColor(unpack(selection==data and amber or ink))
end

local function refreshAge()
    local snap = M.db.snapshot
    if not snap then freshness:SetText("No saved scan"); return end
    local age = math.max(0, M.now()-snap.at)
    freshness:SetText("Scanned "..date("%H:%M",snap.at))
    freshness:SetTextColor(unpack(age>=3600 and rust or muted))
end
function M.updateStatus()
    local saved=M.db.snapshot
    stats[1]:SetText(M.scanning and "Working" or not saved and "Ready" or
        (saved.missing>0 and "Partial" or "Complete"))
    refreshAge()
    local percent=M.scanPercent or 0
    bar:SetWidth(math.max(1,135*percent/100))
    bar:SetShown(percent>0)
    progress:SetText(M.scanPercent and (percent.."%") or "Ready")

    scan.caption:SetText(M.scanning and "Stop scan" or "Scan AH")
    scan:paint(not M.scanning)
    if M.scanning and M.wasScanning~=true then resetBuy() end
    if M.wasScanning~=M.scanning then
        M.wasScanning=M.scanning
        showBuy(selection)
    end
    status:SetText(M.status or "Open the Auction House to scan.")
end

describe = function()
    updateLists()
    findUses:Show()
    marketSearch:SetShown(current~="Sniper")
    marketSearch:SetEnabled(selection and selection.item.low~=nil or false)
    saveFavorite:SetShown(current~="Sniper")
    sniper.store:SetShown(current=="Sniper")
    sniper.remove:SetShown(current=="Sniper")
    sniper.store:SetEnabled(selection~=nil)
    sniper.store.caption:SetText(selection and M.db.targets[selection.item.id] and "Update target" or "Save target")
    sniper.remove:SetEnabled(selection and M.db.targets[selection.item.id]~=nil or false)
    showBuy(selection)
    portrait:SetTexture(selection and selection.item.icon or 133784)
    local row, lines = selection, {}

    local function line(left, right, item, target)
        lines[#lines+1] = {left=left, right=right, item=item, target=target}
    end
    compare:Hide()
    if not row then
        detailTitle:SetText("Field notes")
        detailNote:SetText("Getting started")
        line("1. Visit the AH","Scan AH")
        line("2. Open skills","Learn costs")
        line("3. Select a deal","See costs")
        line("4. Click a mat","Compare")
        line("Blank budget","No limit")
        line("AH fee",M.db.cut .. "%")
        line("Base recipes","Examples")
        foot:SetText("Select an item to check its buyout.")
    elseif current=="Sniper" then
        local item=row.item
        local plan=M.db.targets[item.id]
        detailTitle:SetText(item.name)
        detailNote:SetText(plan and "Saved target" or "Live buyout check")
        line("Scan low",coins(item.low))
        line("Max each",coins(sniper.limit()))
        line("Max per order",sniper.unitsWanted())
        local limit=sniper.goldLimit()
        line("Session budget",limit==0 and "Invalid" or limit and coins(limit) or "No limit")
        for _,level in ipairs(item.levels) do
            line(level.count.." x "..level.size.." units",coins(level.cost/level.size))
        end
        foot:SetText("Budget in gold. Blank for no cap.")
    elseif row.ledger then
        local lot=row.ledger
        detailTitle:SetText(row.item.name)
        detailNote:SetText("Purchase history")
        line("Total spent",coins(lot.spent))
        line("Unsold cost",coins(lot.openCost))
        line("Break-even each",coins(lot.breakEven))
        line("Net resale",coins(lot.net))
        line("Est. open profit",coins(lot.estimated))
        for i=#M.ledger.records,1,-1 do
            local r=M.ledger.records[i]
            if r.id==lot.id and r.kind=="buy" then line(date("%b %d",r.at).." x"..r.qty,coins(r.cost)) end
        end
        foot:SetText("Open your mailbox to match sales.")
    elseif row.absent then
        detailTitle:SetText(row.item.name)
        detailNote:SetText("No listing in this scan")
        foot:SetText("Saved until you remove it.")
    elseif row.reason then
        detailTitle:SetText(row.item.name)
        detailNote:SetText(row.recipe.profession)
        for _,who in ipairs(row.recipe.crafters or {}) do line("Known by",who) end
        for _,mat in ipairs(row.recipe.inputs) do
            local source=snapshot().book[mat.id]
            local info=C_Item and C_Item.GetItemInfo or GetItemInfo
            local name=source and source.name or (info and info(mat.id)) or "Item #"..mat.id
            line(mat.qty*row.crafts.."x "..name,coins(M.quote(source,mat.qty*row.crafts)))
        end
        foot:SetText(row.reason)
    elseif row.kind == "Routes" then
        detailTitle:SetText(row.item.name)
        detailNote:SetText("Net gain vs. selling inputs raw")
        line("Raw asking price",coins(row.item.low),row.item)
        for _, deal in ipairs(row.routes) do
            line(deal.item.name,coins(deal.advantage),deal.item,deal)
        end
        if #row.routes == 0 then line("No priced uses","") end
        foot:SetText("Both paths include the AH cut.")
        compare:Show(); compare.caption:SetText("Levels")
    else
        local item = row.item
        detailTitle:SetText(item.name)
        compare:Show()
        compare.caption:SetText("Uses")
        if row.kind == "Vendor" then
            detailNote:SetText("Buy " .. row.qty .. "   /   Vendor for " .. coins(row.net))
            line("Buy quantity",row.qty)
            line("Average each",coins(row.cost/row.qty))
            line("Vendor each",coins(item.vendor))
            line("Total cost",coins(row.cost))
            line("Vendor total",coins(row.net))
            line("Vendor profit", coins(row.profit))
            line("Return",("%.2f%%"):format(100*row.profit/row.cost))
            for _, part in ipairs(row.lines) do
                line(part.count.." x "..part.size.." units",coins(part.cost/part.count))
            end
            foot:SetText("Per stack. Check the live price first.")
        elseif row.recipe then
            detailNote:SetText(row.recipe.profession .. "   /   " .. row.crafts .. " craft(s)")
            line("Materials",coins(row.cost))
            for _, part in ipairs(row.lines) do
                line(part.qty.."x "..part.item.name,coins(part.cost),part.item,part.item)
                if part.bought > part.qty then line("Buy whole stack",part.bought.." units") end
            end
            line("Output",row.qty.." units")
            line("Sell inputs raw",coins(row.rawNet))
            line("Gain vs. raw",coins(row.advantage))
            line("Ask per unit",coins(item.low))
            line("Net after "..row.cut.."%",coins(row.net))
            line("Break-even ea.",coins(math.ceil(row.cost*100/(row.qty*(100-row.cut)))))
            line("Est. profit",coins(row.profit))
            foot:SetText("Minimum yield. Extra inputs count as 0.")
        else
            detailNote:SetText(item.qty.." units  /  "..(item.split and "By unit" or "Whole stacks"))
            local day=math.floor(snapshot().at/86400)
            local prices=M.db.dailyPrices or {}
            line("Current low each",coins(item.low))
            line("Vendor each",item.vendor and coins(item.vendor) or "Loading")
            line("Spread each",item.vendor and coins(item.vendor-item.low) or "-")
            for _, part in ipairs(item.levels) do
                line(part.count.." x "..part.size.." units",coins(part.cost))
            end
            foot:SetText("Stack totals  /  Daily low asks below")
            for offset=1,13 do
                local past=prices[day-offset]
                if past and past[item.id] then
                    line(date("%b %d",(day-offset)*86400+43200).." low each",coins(past[item.id]))
                end
            end
        end
    end
    local last = math.max(1,math.ceil(#lines/detailSize))
    detailPage = math.max(1,math.min(last,detailPage))
    for i,b in ipairs(details) do
        local entry = lines[(detailPage-1)*detailSize+i]
        b:SetShown(entry~=nil)
        if entry then
            b.item,b.target=entry.item,entry.target
            b.left:SetText(entry.left)
            b.right:SetText(entry.right)
            b.left:SetTextColor(unpack(entry.target and pine or ink))
            b.bg:SetVertexColor(.77,.77,.77)
            b:EnableMouse(entry.item~=nil)
        end
    end
    detailCount:SetText(detailPage.."/"..last)
    stepBack:SetEnabled(detailPage>1)
    stepNext:SetEnabled(detailPage<last)
end

route = function(target)
    if target.kind then remember(target)
    elseif selection and selection.kind == "Routes" and selection.item == target then
        remember({kind="Market",item=target})
    else
        local routes = {}
        for _, deal in ipairs(results.Crafted) do
            for _, part in ipairs(deal.lines) do
                if not deal.reason and part.item == target then routes[#routes+1] = deal; break end
            end
        end
        table.sort(routes,function(a,b) return a.advantage>b.advantage end)
        remember({item=target,kind="Routes",routes=routes})
    end
    describe()
end
render = function()
    local last = math.max(1, math.ceil(#visible/pagesize))
    page = math.max(1, math.min(page,last))
    local start = (page-1)*pagesize
    for i, row in ipairs(rows) do
        local data = visible[start+i]
        row:SetShown(data~=nil)
        if data then lineText(row,data) end
    end
    counter:SetText(page.." / "..last)
    back:SetEnabled(page>1)
    forward:SetEnabled(page<last)
end

filter = function()
    resetBuy()
    visible = {}
    local market = current=="Market"
    local recipe = current=="Crafted"
    sniper.layout()
    sniper.header()
    if current=="Flips" then
        local book=snapshot().book
        results.Flips={}
        local report=M.flipSummary(book,M.db.cut)
        results.report=report
        for _,lot in ipairs(report.rows) do
            local item=book[lot.id] or {id=lot.id,name=lot.name,qty=0,levels={}}
            results.Flips[#results.Flips+1]={kind="Flips",item=item,ledger=lot,profit=lot.estimated,absent=not book[lot.id]}
        end
    elseif current=="Sniper" then
        results.Sniper={}
        -- A stale scan above the cap must not hide a target from live search.
        for _,deal in ipairs(results.Market) do
            results.Sniper[#results.Sniper+1]=deal
        end
        table.sort(results.Sniper,function(a,b)
            local x,y=a.item,b.item
            local ax,by=M.db.targets[x.id],M.db.targets[y.id]
            local hitA=ax and x.low<=ax.cap or false
            local hitB=by and y.low<=by.cap or false
            if hitA~=hitB then return hitA end
            return x.name<y.name
        end)
    end
    if market and listMode then
        for id,saved in pairs(M.db[listMode]) do
            if not snapshot().book[id] then
                local item={id=id,name=type(saved)=="table" and saved.name or "Item #"..id,
                    icon=type(saved)=="table" and saved.icon or nil,levels={},qty=0}
                local row={item=item,kind="Market",qty=0,absent=true}
                if matches(row) then visible[#visible+1]=row end
            end
        end
    end
    for _, entry in ipairs(results[current]) do
        if matches(entry) and (not recipe or not profitable or (entry.profit and entry.profit>0)) then visible[#visible+1] = entry end
    end
    if market and query~="" then
        local function rank(item)
            local name=item.name:lower()
            if name==query or tostring(item.id)==query then return 1 end
            return name:sub(1,#query)==query and 2 or 3
        end
        table.sort(visible,function(a,b)
            local x,y=rank(a.item),rank(b.item)
            if x~=y then return x<y end
            return a.item.name<b.item.name
        end)
    end
    for key, tab in pairs(tabs) do tab:paint(current==key) end
    profitOnly:SetEnabled(recipe)
    profitOnly:paint(recipe and profitable)
    profitOnly.caption:SetText(recipe and (profitable and "Profitable only" or "All margins") or "By profit")
    if current=="Crafted" and not profitable then profitOnly.caption:SetText("All recipes") end
    if market then profitOnly.caption:SetText("By name") end
    fee.caption:SetText("AH cut: "..M.db.cut.."%")
    local headings = market and {"Item","Depth","Units","Low each","Vendor ea.","Spread ea."}
        or {"Item","Method","Units","Buy cost","Net total","Profit"}
    if current=="Flips" then headings={"Item","Bought","Open","Avg paid","AH each","Est. profit"} end
    if current=="Sniper" then headings={"Item","Depth","Listed","Low each","Cap each","Below cap"} end
    for i,f in ipairs(columns) do f:SetText(headings[i]) end
    local snap = snapshot()
    for key,b in pairs(lists) do b:paint(market and key==(listMode or "All items")) end
    stats[2]:SetText(snap.total or "-")
    stats[3]:SetText(#results.Market)
    stats[4]:SetText(#results.Overview)
    if current=="Flips" then
        local r=results.report
        headline:SetText("Spent "..coins(r.spent).."   |   Realized "..coins(r.realized).."   |   Est. open "..coins(r.estimated))
        subline:SetText(#visible.." items   |   "..r.unknownQty.." unpriced units   |   "..r.unmatchedSales.." unmatched sales   |   AH cut "..M.db.cut.."%")
    elseif current=="Sniper" then
        headline:SetText(#visible.." items   |   ".."Live sniper")
        subline:SetText("Every 3s   /   Runs until stopped")
    elseif not snap.at then
        headline:SetText("Your first market scan")
        subline:SetText("Open the Auction House and click Scan AH. You can browse saved results anywhere.")
    elseif current=="Overview" then
        headline:SetText(#visible.." opportunities    |    "..#results.Vendor.." vendor flips    |    "..#results.Market.." items scanned")
        subline:SetText("All tabs use the last AH scan. Budget applies per deal.")
    elseif current=="Vendor" then
        headline:SetText(#visible.." vendor flips    |    "..coins(results.vendorProfit).." across all rows before filters")
        subline:SetText("Estimated from the last scan. Check the live stack price before buying.")
    elseif current=="Crafted" then
        local priced=0
        for _,deal in ipairs(visible) do if deal.profit then priced=priced+1 end end
        headline:SetText(#visible.." recipes shown   |   "..priced.." priced")
        subline:SetText("Hover for profit and crafters. Known recipes replace matching reference recipes.")
    else
        headline:SetText((listMode or "All items").."   |   "..#visible.." items   |   "..snap.included.." buyout listings")
        subline:SetText(("%d excluded    |    %d of your listings skipped"):format(snap.ignored,snap.ownedCount))
    end
    local reason = "No results. Clear the search or raise the budget."
    if current=="Flips" and #results.Flips==0 then reason="Purchases appear here after a buy. Visit your mailbox to match sales."
    elseif listMode and query~="" then reason="No saved items match this search."
    elseif listMode and snap.at then reason="Select an item in All items and add it to this list."
    elseif current=="Crafted" and #results.Crafted==0 then reason="Open a profession on each character to import known recipes."
    elseif not snap.at then reason="Visit an auctioneer to start. Your last scan will be saved here."
    elseif query=="" and current=="Vendor" then reason="No buyouts below known vendor prices in this scan."
    elseif recipe then reason="No matching crafts. Try All margins, open your profession with recipes expanded, or scan again for missing materials." end
    empty:SetText(reason)
    empty:SetShown(#visible==0)
    if not selection and visible[1] then
        if current=="Sniper" then
            selection=visible[1]
            detailPage=1
        else remember(visible[1]) end
    end
    render(); describe(); M.updateStatus()
end
selectTab = function(key)
    if key~="Market" then listMode=nil end
    if key~=current then
        resetBuy()
        current=key
        query=""
        search:SetText("")
    end
    if key=="Crafted" then profitable=false end
    current, page, selection = key, 1, nil
    filter()
end
function M.refresh()
    if not journal:IsShown() then results=nil; return end
    local snap=snapshot()
    if snap.at and M.loadedBook~=snap.book then
        M.loadedBook=snap.book
        M.priceRequests={}
        for id,item in pairs(snap.book) do
            if not item.name or item.name=="" or item.name=="Item #"..id or not item.icon or item.icon==0 then
                local info=C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
                if info then
                    local _,_,_,_,icon=info(id)
                    if icon and icon~=0 then item.icon=icon end
                end
                if not item.name or item.name=="" or item.name=="Item #"..id then
                    local info=C_Item and C_Item.GetItemInfo or GetItemInfo
                    local name=info and info(id)
                    item.name=name and name~="" and name or "Item #"..id
                end
                if item.icon==0 then item.icon=nil end
            end
        end
    end
    results = M.analyze(snap, M.catalog(), budget, batch, M.db.cut)
    page,selection = 1,nil
    filter()
end
function M.refreshFlips()
    if current=="Flips" and journal:IsShown() and results then selection=nil; filter() end
end
journal:EnableMouseWheel(true)
journal:SetScript("OnMouseWheel",function(_,step) page=page-step; render() end)
journal:SetScript("OnShow",M.refresh)
journal:SetScript("OnHide", function()
    resetBuy()
    search:ClearFocus()
    gold:ClearFocus()
    runs:ClearFocus()
    if M.scanning then M.stop("Journal closed. Previous scan kept.") end
end)
local function resize()
    journal:SetScale(math.min(1,UIParent:GetWidth()/1084,UIParent:GetHeight()/554))
end
function M.open()
    if not M.db then return end
    resize()
    journal:Show()
    if journal.Raise then journal:Raise() end
end
local function toggle()
    if journal:IsShown() then journal:Hide() else M.open() end
end
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
events:RegisterEvent("AUCTION_HOUSE_SHOW")
events:RegisterEvent("UI_SCALE_CHANGED")
events:SetScript("OnEvent",function(self,event,name)
    if event=="ADDON_LOADED" then
        if name~=addon then return end
        SimpleMarketDB = SimpleMarketDB or {}
        M.db = SimpleMarketDB
        if not M.db.dailyPrices then M.recordPrices(M.db.snapshot) end
        M.db.targets=M.db.targets or {}
        M.db.Favorites=M.db.Favorites or {}
        for id,entry in pairs(M.db.Watchlist or {}) do
            if entry and not M.db.Favorites[id] then M.db.Favorites[id]=entry end
        end
        M.db.Watchlist=nil
        M.initRecipes()
        M.learn()
        M.db.cut = M.db.cut==15 and 15 or 5
        journal:SetPoint("CENTER",UIParent,"CENTER",M.db.x or 0,M.db.y or 0)
        self:UnregisterEvent(event)
        print("|cffffc456SimpleMarket|r   /smarket to open your market journal.")
    elseif event=="GET_ITEM_INFO_RECEIVED" then
        local item=snapshot().book[name]
        if item and item.vendor==nil and M.loadVendor(item) and results and not M.pendingPrices then
            M.pendingPrices=true
            C_Timer.After(.5,function()
                M.pendingPrices=nil
                if not results or not journal:IsShown() then return end
                results=M.analyze(snapshot(),M.catalog(),budget,batch,M.db.cut)
                if current=="Vendor" or current=="Overview" then selection=nil end
                filter()
            end)
        end
        if item and (not item.name or item.name=="" or item.name=="Item #"..name) then
            local info=C_Item and C_Item.GetItemInfo or GetItemInfo
            local loaded=info and info(name)
            if loaded and loaded~="" then
                item.name=loaded
                if results and query~="" and not M.searchPending then
                    M.searchPending=true
                    C_Timer.After(.25,function()
                        M.searchPending=nil
                        if results and query~="" then selection=nil; filter() end
                    end)
                end
            end
        end
        if results and journal:IsShown() then
            for _,row in ipairs(rows) do
                if row:IsShown() and row.item and row.item.id==name then
                    render(); describe()
                    break
                end
            end
        end
    elseif event=="UI_SCALE_CHANGED" then resize()
    elseif event=="AUCTION_HOUSE_SHOW" and AuctionHouseFrame and not M.shortcut then
        M.shortcut = button(AuctionHouseFrame,"SimpleMarket",126,24,0,0,toggle)
        M.shortcut:ClearAllPoints()
        M.shortcut:SetPoint("BOTTOMRIGHT",AuctionHouseFrame,"TOPRIGHT",-36,4)
        M.shortcut:SetClampedToScreen(true)
    end
end)
SLASH_SIMPLEMARKET1 = "/smarket"
SLASH_SIMPLEMARKET2 = "/simplemarket"
SlashCmdList.SIMPLEMARKET = toggle
