local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local CFG = require(RS:WaitForChild("StoreConfig"))
local event = RS:WaitForChild("StoreEvent")
local player = Players.LocalPlayer
local stats = player:WaitForChild("leaderstats")
local coins = stats:WaitForChild("Coins")

local gui = Instance.new("ScreenGui")
gui.Name = "StoreUI"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function box(parent, size, pos, color)
	local f = Instance.new("Frame")
	f.Size = size f.Position = pos f.BackgroundColor3 = color
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
	f.Parent = parent
	return f
end
local function text(parent, size, pos, str, ts, color)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size l.Position = pos
	l.Font = Enum.Font.FredokaOne
	l.TextSize = ts
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = str
	l.Parent = parent
	return l
end

-- top-left: coins and carrying
local top = box(gui, UDim2.fromOffset(190, 62), UDim2.fromOffset(10, 10), Color3.fromRGB(30, 30, 45))
local coinLabel = text(top, UDim2.new(1, -16, 0, 34), UDim2.fromOffset(10, 2), "$ 0", 28, Color3.fromRGB(255, 215, 50))
local carryLabel = text(top, UDim2.new(1, -16, 0, 22), UDim2.fromOffset(10, 36), "Carrying 0/3", 16)

-- top-center hint
local hint = Instance.new("TextLabel")
hint.AnchorPoint = Vector2.new(0.5, 0)
hint.Position = UDim2.new(0.5, 0, 0, 10)
hint.Size = UDim2.fromOffset(470, 34)
hint.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
hint.BackgroundTransparency = 0.15
hint.TextColor3 = Color3.new(1, 1, 1)
hint.Font = Enum.Font.FredokaOne
hint.TextSize = 16
hint.TextWrapped = true
hint.Parent = gui
Instance.new("UICorner", hint).CornerRadius = UDim.new(0, 10)

-- toast
local toast = Instance.new("TextLabel")
toast.AnchorPoint = Vector2.new(0.5, 1)
toast.Position = UDim2.new(0.5, 0, 1, -90)
toast.Size = UDim2.fromOffset(280, 34)
toast.BackgroundColor3 = Color3.fromRGB(40, 140, 80)
toast.TextColor3 = Color3.new(1, 1, 1)
toast.Font = Enum.Font.FredokaOne
toast.TextSize = 20
toast.Visible = false
toast.Parent = gui
Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 10)
-- sounds
local function mkSound(id, vol)
	local snd = Instance.new("Sound")
	snd.SoundId = "rbxassetid://" .. id
	snd.Volume = vol
	snd.Parent = gui
	return snd
end
local cashSound = mkSound("101396758527961", 0.7)
local popSound = mkSound("140323850218372", 0.6)
local toastId = 0
event.OnClientEvent:Connect(function(kind, msg)
	if kind ~= "Toast" then return end
	toastId += 1
	if msg:find("coins!") then cashSound:Play() task.delay(1.4, function() cashSound:Stop() end) elseif msg:sub(1, 1) == "+" or msg:find("level") then popSound:Play() end
	local mine = toastId
	toast.Text = msg
	toast.Visible = true
	task.delay(2.2, function() if mine == toastId then toast.Visible = false end end)
end)

-- upgrades panel
local open = Instance.new("TextButton")
open.AnchorPoint = Vector2.new(1, 0.5)
open.Position = UDim2.new(1, -10, 0.45, 0)
open.Size = UDim2.fromOffset(130, 48)
open.BackgroundColor3 = Color3.fromRGB(60, 130, 220)
open.TextColor3 = Color3.new(1, 1, 1)
open.Font = Enum.Font.FredokaOne
open.TextSize = 20
open.Text = "UPGRADES"
open.Parent = gui
Instance.new("UICorner", open).CornerRadius = UDim.new(0, 10)

local panel = box(gui, UDim2.fromOffset(330, 380), UDim2.fromScale(0.5, 0.5), Color3.fromRGB(35, 35, 55))
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Visible = false
local limit = Instance.new("UISizeConstraint", panel) limit.MaxSize = Vector2.new(330, 380)
text(panel, UDim2.new(1, -20, 0, 34), UDim2.fromOffset(14, 6), "UPGRADES", 26, Color3.fromRGB(255, 215, 50))
local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(34, 30)
close.Position = UDim2.new(1, -42, 0, 8)
close.BackgroundColor3 = Color3.fromRGB(200, 70, 70)
close.TextColor3 = Color3.new(1, 1, 1)
close.Font = Enum.Font.FredokaOne
close.TextSize = 18
close.Text = "X"
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)
close.Activated:Connect(function() panel.Visible = false end)
open.Activated:Connect(function() panel.Visible = not panel.Visible end)

local rows = {}
for i, key in CFG.Order do
	local u = CFG.Upgrades[key]
	local row = box(panel, UDim2.new(1, -24, 0, 56), UDim2.fromOffset(12, 48 + (i - 1) * 64), Color3.fromRGB(55, 55, 85))
	local name = text(row, UDim2.new(1, -110, 0, 26), UDim2.fromOffset(10, 4), u.name, 17)
	local info = text(row, UDim2.new(1, -110, 0, 22), UDim2.fromOffset(10, 29), "", 14, Color3.fromRGB(200, 200, 220))
	local buy = Instance.new("TextButton")
	buy.AnchorPoint = Vector2.new(1, 0.5)
	buy.Position = UDim2.new(1, -8, 0.5, 0)
	buy.Size = UDim2.fromOffset(92, 40)
	buy.BackgroundColor3 = Color3.fromRGB(50, 170, 90)
	buy.TextColor3 = Color3.new(1, 1, 1)
	buy.Font = Enum.Font.FredokaOne
	buy.TextSize = 16
	buy.Parent = row
	Instance.new("UICorner", buy).CornerRadius = UDim.new(0, 8)
	buy.Activated:Connect(function() event:FireServer("Buy", key) end)
	rows[key] = { info = info, buy = buy }
end

-- game pass rows
local passRows = {}
local passes = {
	{ attr = "Has2x", id = CFG.PASS_2X, name = "2x Coins", info = "Double coins forever", price = 99 },
	{ attr = "HasAuto", id = CFG.PASS_AUTO, name = "Auto Cashier", info = "Rings up customers for you", price = 149 },
}
for i, pz in passes do
	local row = box(panel, UDim2.new(1, -24, 0, 56), UDim2.fromOffset(12, 48 + (#CFG.Order + i - 1) * 64), Color3.fromRGB(80, 60, 110))
	text(row, UDim2.new(1, -110, 0, 26), UDim2.fromOffset(10, 4), pz.name, 17, Color3.fromRGB(255, 215, 50))
	text(row, UDim2.new(1, -110, 0, 22), UDim2.fromOffset(10, 29), pz.info, 14, Color3.fromRGB(210, 200, 230))
	local buy = Instance.new("TextButton")
	buy.AnchorPoint = Vector2.new(1, 0.5)
	buy.Position = UDim2.new(1, -8, 0.5, 0)
	buy.Size = UDim2.fromOffset(92, 40)
	buy.BackgroundColor3 = Color3.fromRGB(240, 170, 40)
	buy.TextColor3 = Color3.new(1, 1, 1)
	buy.Font = Enum.Font.FredokaOne
	buy.TextSize = 16
	buy.Text = "R$" .. pz.price
	buy.Parent = row
	Instance.new("UICorner", buy).CornerRadius = UDim.new(0, 8)
	buy.Activated:Connect(function()
		if not player:GetAttribute(pz.attr) then MarketplaceService:PromptGamePassPurchase(player, pz.id) end
	end)
	passRows[pz.attr] = buy
end

local function refresh()
	for attr, b in passRows do
		if player:GetAttribute(attr) then
			b.Text = "OWNED"
			b.BackgroundColor3 = Color3.fromRGB(110, 110, 120)
		end
	end
	coinLabel.Text = "$ " .. coins.Value
	local lvl = player:GetAttribute("CarryLevel") or 1
	carryLabel.Text = ("Carrying %d/%d"):format(player:GetAttribute("Carry") or 0, CFG.carryMax(lvl))
	for key, r in rows do
		local u = CFG.Upgrades[key]
		local l = player:GetAttribute(u.attr) or 1
		r.info.Text = "Level " .. l .. (l >= u.max and " (MAX)" or "")
		if l >= u.max then
			r.buy.Text = "MAX"
			r.buy.BackgroundColor3 = Color3.fromRGB(110, 110, 120)
		else
			local cost = u.cost(l)
			r.buy.Text = "$" .. cost
			r.buy.BackgroundColor3 = coins.Value >= cost and Color3.fromRGB(50, 170, 90) or Color3.fromRGB(150, 90, 90)
		end
	end
	local carry = player:GetAttribute("Carry") or 0
	local waiting = workspace:GetAttribute("Waiting") or 0
	if waiting > 0 then
		hint.Text = "Customers are waiting at the CHECKOUT!"
	elseif carry > 0 then
		hint.Text = "Stock the shelves with your boxes"
	else
		hint.Text = "Grab boxes at DELIVERY (right side), then stock a shelf"
	end
end
coins.Changed:Connect(refresh)
for _, a in { "Carry", "CarryLevel", "EarnLevel", "SpeedLevel", "Has2x", "HasAuto" } do player:GetAttributeChangedSignal(a):Connect(refresh) end
workspace:GetAttributeChangedSignal("Waiting"):Connect(refresh)
refresh()
