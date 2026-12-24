local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local PhysicsService = game:GetService("PhysicsService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local CFG = require(RS:WaitForChild("StoreConfig"))
local event = RS:WaitForChild("StoreEvent")

local store = workspace:WaitForChild("Store")
local shelfFolder = store:WaitForChild("Shelves")
local pallet = store:WaitForChild("Delivery"):WaitForChild("Pallet")
local register = store:WaitForChild("Checkout"):WaitForChild("Register")
local marks = store:WaitForChild("Marks")
local V = Vector3.new

local function toast(player, text) event:FireClient(player, "Toast", text) end

------------------------------------------------------------ data
local ds
pcall(function() ds = DataStoreService:GetDataStore("SupermarketRush_v1") end)
local loaded = {}

local function setupChar(player, char)
	local hum = char:WaitForChild("Humanoid")
	hum.WalkSpeed = CFG.speed(player:GetAttribute("SpeedLevel") or 1)
	local torso = char:WaitForChild("UpperTorso", 5) or char:FindFirstChild("Torso")
	if not torso then return end
	local box = Instance.new("Part")
	box.Name = "CarryBox"
	box.Size = V(2, 1.6, 1.4)
	box.Color = Color3.fromRGB(200, 150, 90)
	box.Material = Enum.Material.Cardboard
	box.CanCollide = false
	box.Massless = true
	box.Transparency = (player:GetAttribute("Carry") or 0) > 0 and 0 or 1
	local weld = Instance.new("Weld")
	weld.Part0 = torso
	weld.Part1 = box
	weld.C0 = CFrame.new(0, 0, 0.9)
	box.Parent = char
	weld.Parent = box
end

local function onPlayer(player)
	local ls = Instance.new("Folder") ls.Name = "leaderstats"
	local coins = Instance.new("IntValue") coins.Name = "Coins" coins.Parent = ls
	local served = Instance.new("IntValue") served.Name = "Served" served.Parent = ls
	player:SetAttribute("Carry", 0)
	player:SetAttribute("CarryLevel", 1)
	player:SetAttribute("EarnLevel", 1)
	player:SetAttribute("SpeedLevel", 1)
	if ds then
		local ok, data = pcall(ds.GetAsync, ds, "p_" .. player.UserId)
		if ok then
			loaded[player] = true
			if type(data) == "table" then
				coins.Value = data.coins or 0
				served.Value = data.served or 0
				player:SetAttribute("CarryLevel", math.clamp(data.carry or 1, 1, CFG.Upgrades.Carry.max))
				player:SetAttribute("EarnLevel", math.clamp(data.earn or 1, 1, CFG.Upgrades.Earn.max))
				player:SetAttribute("SpeedLevel", math.clamp(data.speed or 1, 1, CFG.Upgrades.Speed.max))
			end
		end
	end
	ls.Parent = player
	-- game passes
	local free = CFG.OWNER_TESTS_FREE and (RunService:IsStudio() or player.UserId == game.CreatorId)
	for attr, id in { Has2x = CFG.PASS_2X, HasAuto = CFG.PASS_AUTO } do
		local owns = free
		if not owns then
			local ok, res = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
			owns = ok and res
		end
		player:SetAttribute(attr, owns == true)
	end
	player:GetAttributeChangedSignal("Carry"):Connect(function()
		local box = player.Character and player.Character:FindFirstChild("CarryBox")
		if box then box.Transparency = (player:GetAttribute("Carry") or 0) > 0 and 0 or 1 end
	end)
	player:GetAttributeChangedSignal("SpeedLevel"):Connect(function()
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.WalkSpeed = CFG.speed(player:GetAttribute("SpeedLevel") or 1) end
	end)
	player.CharacterAdded:Connect(function(char) setupChar(player, char) end)
	if player.Character then task.spawn(setupChar, player, player.Character) end
end

local function save(player)
	local ls = player:FindFirstChild("leaderstats")
	if not ds or not loaded[player] or not ls then return end
	local data = {
		coins = ls.Coins.Value, served = ls.Served.Value,
		carry = player:GetAttribute("CarryLevel"), earn = player:GetAttribute("EarnLevel"), speed = player:GetAttribute("SpeedLevel"),
	}
	local ok, err = pcall(ds.SetAsync, ds, "p_" .. player.UserId, data, { player.UserId })
	if not ok then warn("Save failed:", err) end
end

Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do task.spawn(onPlayer, p) end
Players.PlayerRemoving:Connect(function(p) save(p) loaded[p] = nil end)
game:BindToClose(function() for _, p in Players:GetPlayers() do save(p) end end)
task.spawn(function()
	while task.wait(60) do for _, p in Players:GetPlayers() do save(p) end end
end)

local function pay(player, amount)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then return 0 end
	local mult = CFG.mult(player:GetAttribute("EarnLevel") or 1)
	if player:GetAttribute("Has2x") then mult *= 2 end
	local n = math.floor(amount * mult + 0.5)
	ls.Coins.Value += n
	return n
end

------------------------------------------------------------ shelves and delivery
local function drawShelf(shelf)
	local stock = shelf:GetAttribute("Stock")
	for i, slot in shelf.Slots:GetChildren() do
		slot.Transparency = tonumber(slot.Name:match("%d+")) <= stock and 0 or 1
	end
end

pallet.ProximityPrompt.Triggered:Connect(function(player)
	local max = CFG.carryMax(player:GetAttribute("CarryLevel") or 1)
	if (player:GetAttribute("Carry") or 0) >= max then toast(player, "Your hands are full - stock a shelf!") return end
	player:SetAttribute("Carry", max)
	toast(player, "Carrying " .. max .. " boxes")
end)

for _, shelf in shelfFolder:GetChildren() do
	drawShelf(shelf)
	shelf.Body.ProximityPrompt.Triggered:Connect(function(player)
		local carry = player:GetAttribute("Carry") or 0
		if carry <= 0 then toast(player, "Grab boxes at the DELIVERY crates first") return end
		local room = shelf:GetAttribute("Capacity") - shelf:GetAttribute("Stock")
		local n = math.min(carry, room)
		if n <= 0 then toast(player, "This shelf is full") return end
		shelf:SetAttribute("Stock", shelf:GetAttribute("Stock") + n)
		player:SetAttribute("Carry", carry - n)
		drawShelf(shelf)
		local got = pay(player, CFG.ITEM_PAY * n)
		toast(player, "+" .. got .. " coins")
	end)
end

------------------------------------------------------------ shoppers
local PhysicsOk = pcall(function()
	PhysicsService:RegisterCollisionGroup("Shoppers")
	PhysicsService:CollisionGroupSetCollidable("Shoppers", "Shoppers", false)
end)

local shopperFolder = Instance.new("Folder") shopperFolder.Name = "Shoppers" shopperFolder.Parent = workspace
local template
do
	local ok, m = pcall(Players.CreateHumanoidModelFromDescription, Players, Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	if ok and m then template = m else warn("Could not build the shopper template:", m) end
end

local queue = {}
local live = 0
local spawnPos = marks.ShopperSpawn.Position
local exitPos = marks.ShopperExit.Position
local function slotPos(i) return marks["Queue" .. i].Position + V(0, 2, 0) end
local function flat(a, b) return (V(a.X, 0, a.Z) - V(b.X, 0, b.Z)).Magnitude end

local function newShopper()
	local m = template:Clone()
	m.Name = "Shopper"
	local skins = { Color3.fromRGB(255, 220, 177), Color3.fromRGB(224, 172, 105), Color3.fromRGB(141, 85, 36), Color3.fromRGB(198, 134, 66) }
	local skin = skins[math.random(#skins)]
	local shirt = Color3.fromHSV(math.random(), 0.6, 0.9)
	local pants = Color3.fromHSV(math.random(), 0.4, 0.45)
	local function color(name, col) local p = m:FindFirstChild(name) if p then p.Color = col end end
	color("Head", skin) color("LeftHand", skin) color("RightHand", skin)
	for _, n in { "UpperTorso", "LowerTorso", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm" } do color(n, shirt) end
	for _, n in { "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot" } do color(n, pants) end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and PhysicsOk then d.CollisionGroup = "Shoppers" end
		if d:IsA("Decal") and d.Name == "face" then d.Texture = "rbxasset://textures/face.png" end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.WalkSpeed = 13
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	local root = m.HumanoidRootPart
	m:PivotTo(CFrame.new(spawnPos + V(math.random(-4, 4), 3, 0)))
	m.Parent = shopperFolder
	pcall(root.SetNetworkOwner, root, nil)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(170, 30)
	bb.StudsOffset = V(0, 3.4, 0)
	bb.AlwaysOnTop = true
	bb.Adornee = m:FindFirstChild("Head")
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.new(1, 1, 1)
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Color3.fromRGB(40, 40, 60)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = "Shopping..."
	label.Parent = bb
	Instance.new("UICorner", label).CornerRadius = UDim.new(0, 8)
	bb.Parent = m:FindFirstChild("Head")
	return { model = m, hum = hum, root = root, label = label }
end

local function say(c, text) if c.label then c.label.Text = text end end
local function alive(c) return c.model.Parent ~= nil and c.hum.Health > 0 end

local function walkTo(c, pos)
	local t = 0
	c.hum:MoveTo(pos)
	while t < 25 and alive(c) do
		if flat(c.root.Position, pos) < 2.5 then return true end
		task.wait(0.15)
		t += 0.15
		if math.floor(t * 10) % 40 == 0 then c.hum:MoveTo(pos) end
	end
	return false
end

local function pickShelf()
	local list = {}
	for _, s in shelfFolder:GetChildren() do
		if s:GetAttribute("Stock") - s:GetAttribute("Reserved") > 0 then table.insert(list, s) end
	end
	if #list == 0 then return nil end
	local s = list[math.random(#list)]
	s:SetAttribute("Reserved", s:GetAttribute("Reserved") + 1)
	return s
end

local function available()
	local n = 0
	for _, s in shelfFolder:GetChildren() do n += s:GetAttribute("Stock") - s:GetAttribute("Reserved") end
	return n
end

local function runShopper()
	local shelf = pickShelf()
	if not shelf then return end
	local c = newShopper()
	live += 1
	local tookItem = false
	local ok, err = pcall(function()
		local sx, sz = shelf:GetAttribute("StandX"), shelf:GetAttribute("StandZ")
		local rowA = shelf:GetAttribute("Row") == "A"
		walkTo(c, V(0, 3, 36))
		if rowA then
			walkTo(c, V(0, 3, 4))
			walkTo(c, V(0, 3, -20))
		else
			walkTo(c, V(sx, 3, 6))
		end
		walkTo(c, V(sx, 3, sz))
		if not alive(c) then return end
		local sp = shelf.Body.Position
		c.root.CFrame = CFrame.lookAt(c.root.Position, V(sp.X, c.root.Position.Y, sp.Z))
		say(c, "Picking an item...")
		task.wait(1.3)
		shelf:SetAttribute("Stock", shelf:GetAttribute("Stock") - 1)
		shelf:SetAttribute("Reserved", shelf:GetAttribute("Reserved") - 1)
		tookItem = true
		drawShelf(shelf)
		say(c, "Got it!")
		task.wait(0.5)
		if rowA then
			walkTo(c, V(0, 3, -20))
			walkTo(c, V(0, 3, 4))
		end
		-- join the checkout queue
		if #queue >= 6 then say(c, "Too busy! Bye") error("queue full") end
		table.insert(queue, c)
		c.joined = os.clock()
		say(c, "Waiting to pay...")
		while alive(c) and not c.paid do
			if os.clock() - c.joined > 60 then break end
			task.wait(0.3)
		end
		local idx = table.find(queue, c)
		if idx then table.remove(queue, idx) end
		if c.paid then say(c, "Thanks! :)") else say(c, "Too slow! :(") end
		task.wait(0.4)
		walkTo(c, V(0, 3, 36))
		walkTo(c, exitPos + V(0, 3, 0))
	end)
	if not ok then warn("Shopper error:", err) end
	if not tookItem then
		shelf:SetAttribute("Reserved", math.max(0, shelf:GetAttribute("Reserved") - 1))
	end
	local idx = table.find(queue, c)
	if idx then table.remove(queue, idx) end
	live -= 1
	c.model:Destroy()
end

-- queue manager: walks people to their slot and enables the register
task.spawn(function()
	while true do
		task.wait(0.3)
		for i, c in queue do
			local pos = slotPos(i)
			if c.target ~= pos or os.clock() - (c.lastMove or 0) > 3 then
				c.target = pos
				c.lastMove = os.clock()
				c.hum:MoveTo(pos)
			end
			c.ready = i == 1 and flat(c.root.Position, pos) < 3
		end
		local front = queue[1]
		register.ProximityPrompt.Enabled = front ~= nil and front.ready == true
		workspace:SetAttribute("Waiting", #queue)
	end
end)

local function serveFront(player)
	local front = queue[1]
	if not (front and front.ready) then return end
	table.remove(queue, 1)
	front.paid = true
	front.ready = false
	local got = pay(player, CFG.CUSTOMER_PAY)
	local ls = player:FindFirstChild("leaderstats")
	if ls then ls.Served.Value += 1 end
	toast(player, "+" .. got .. " coins!")
end
register.ProximityPrompt.Triggered:Connect(serveFront)

-- Auto Cashier game pass: a player who owns it gets the front customer rung up automatically
task.spawn(function()
	while task.wait(5) do
		local owners = {}
		for _, p in Players:GetPlayers() do
			if p:GetAttribute("HasAuto") then table.insert(owners, p) end
		end
		if #owners > 0 then serveFront(owners[math.random(#owners)]) end
	end
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then return end
	if passId == CFG.PASS_2X then player:SetAttribute("Has2x", true) toast(player, "2x Coins unlocked!")
	elseif passId == CFG.PASS_AUTO then player:SetAttribute("HasAuto", true) toast(player, "Auto Cashier unlocked!") end
end)

-- spawner: faster with more players
task.spawn(function()
	if not template then return end
	local nextAt = os.clock() + 3
	while task.wait(1) do
		local n = #Players:GetPlayers()
		if n > 0 and os.clock() >= nextAt and live < math.min(10, 3 + 2 * n) and available() > 0 and #queue < 6 then
			task.spawn(runShopper)
			nextAt = os.clock() + math.clamp(13 - 2 * n, 5, 13)
		end
	end
end)

------------------------------------------------------------ upgrades
event.OnServerEvent:Connect(function(player, action, key)
	if action ~= "Buy" then return end
	local u = CFG.Upgrades[key]
	local ls = player:FindFirstChild("leaderstats")
	if not u or not ls then return end
	local lvl = player:GetAttribute(u.attr) or 1
	if lvl >= u.max then toast(player, "Already max level") return end
	local cost = u.cost(lvl)
	if ls.Coins.Value < cost then toast(player, "Not enough coins") return end
	ls.Coins.Value -= cost
	player:SetAttribute(u.attr, lvl + 1)
	toast(player, u.name .. " - level " .. (lvl + 1) .. "!")
end)
