local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local function getGameTitle()
	local title = "Roblox Model Copier"
	pcall(function()
		local info = MarketplaceService:GetProductInfo(game.PlaceId)
		if info and info.Name and info.Name ~= "" then
			title = info.Name
		end
	end)
	return title
end

local GameTitle = getGameTitle()

local PickModeEnabled = true
local IgnoreCharacters = true
local SelectedTarget = nil
local HoveredTarget = nil
local HideKey = Enum.KeyCode.RightShift
local WaitingForKey = false

local function safeParentGui(gui)
	local ok = pcall(function()
		if gethui then
			gui.Parent = gethui()
			return
		end
		gui.Parent = CoreGui
	end)
	if not ok or not gui.Parent then
		gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end
end

local function clearOldGui()
	for _, container in ipairs({CoreGui, LocalPlayer:FindFirstChildOfClass("PlayerGui")}) do
		if container then
			local old = container:FindFirstChild("ThaiModelCopierUI")
			if old then
				pcall(function() old:Destroy() end)
			end
		end
	end
	pcall(function()
		if gethui then
			local oldH = gethui():FindFirstChild("ThaiModelCopierUI")
			if oldH then oldH:Destroy() end
		end
	end)
end

clearOldGui()

local HoverBox = Instance.new("SelectionBox")
HoverBox.Name = "HoverModelBox"
HoverBox.Color3 = Color3.fromRGB(90, 200, 255)
HoverBox.LineThickness = 0.04
HoverBox.SurfaceTransparency = 0.85
HoverBox.SurfaceColor3 = Color3.fromRGB(90, 200, 255)
pcall(function() HoverBox.Parent = CoreGui end)

local SelectBox = Instance.new("SelectionBox")
SelectBox.Name = "SelectedModelBox"
SelectBox.Color3 = Color3.fromRGB(110, 255, 140)
SelectBox.LineThickness = 0.07
SelectBox.SurfaceTransparency = 0.75
SelectBox.SurfaceColor3 = Color3.fromRGB(110, 255, 140)
pcall(function() SelectBox.Parent = CoreGui end)

local function isCharacterModel(inst)
	if not inst or not inst:IsA("Model") then
		return false
	end
	if inst:FindFirstChildOfClass("Humanoid") then
		return true
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character == inst then
			return true
		end
	end
	return false
end

local function resolveWholeModel(hitInstance)
	if not hitInstance then
		return nil
	end

	if IgnoreCharacters then
		local check = hitInstance
		while check and check ~= workspace do
			if check:IsA("Model") and isCharacterModel(check) then
				return nil
			end
			check = check.Parent
		end
	end

	local current = hitInstance
	local topModel = nil

	while current and current ~= workspace do
		if current:IsA("Model") then
			if not (IgnoreCharacters and isCharacterModel(current)) then
				topModel = current
			end
		end
		current = current.Parent
	end

	if topModel then
		return topModel
	end

	if hitInstance:IsA("BasePart") then
		return hitInstance
	end

	return nil
end

local function inspectModelDetails(target)
	if not target then
		return { parts = 0, meshes = 0, textures = 0, joints = 0, scripts = 0 }
	end

	local parts, meshes, textures, joints, scripts = 0, 0, 0, 0, 0
	local list = target:IsA("Instance") and target:GetDescendants() or {}

	for _, d in ipairs(list) do
		if d:IsA("BasePart") then
			parts += 1
		end
		if d:IsA("MeshPart") or d:IsA("SpecialMesh") or d:IsA("UnionOperation") then
			meshes += 1
		end
		if d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") or d:IsA("ParticleEmitter") or d:IsA("Highlight") then
			textures += 1
		end
		if d:IsA("Weld") or d:IsA("WeldConstraint") or d:IsA("Motor6D") or d:IsA("Attachment") then
			joints += 1
		end
		if d:IsA("LuaSourceContainer") then
			scripts += 1
		end
	end

	return { parts = parts, meshes = meshes, textures = textures, joints = joints, scripts = scripts }
end

local function forceArchivableTree(rootObj)
	if not rootObj then
		return
	end
	pcall(function() rootObj.Archivable = true end)
	for _, d in ipairs(rootObj:GetDescendants()) do
		pcall(function() d.Archivable = true end)
	end
end

local function buildStudioGeneratorCode(target)
	local lines = {
		"local root = Instance.new('Model')",
		string.format("root.Name = %q", tostring(target.Name)),
		"root.Parent = workspace",
		""
	}

	local count = 0
	for _, p in ipairs(target:GetDescendants()) do
		if p:IsA("BasePart") and count < 150 then
			count += 1
			local cf = p.CFrame
			local sz = p.Size
			local col = p.Color
			local className = p:IsA("WedgePart") and "WedgePart" or "Part"
			table.insert(lines, string.format("local p%d = Instance.new(%q)", count, className))
			table.insert(lines, string.format("p%d.Name = %q", count, p.Name))
			table.insert(lines, string.format("p%d.Size = Vector3.new(%.3f, %.3f, %.3f)", count, sz.X, sz.Y, sz.Z))
			table.insert(lines, string.format("p%d.CFrame = CFrame.new(%.3f, %.3f, %.3f)", count, cf.X, cf.Y, cf.Z))
			table.insert(lines, string.format("p%d.Color = Color3.fromRGB(%d, %d, %d)", count, math.floor(col.R * 255), math.floor(col.G * 255), math.floor(col.B * 255)))
			table.insert(lines, string.format("p%d.Material = Enum.Material.%s", count, p.Material.Name))
			table.insert(lines, string.format("p%d.Transparency = %.2f", count, p.Transparency))
			table.insert(lines, string.format("p%d.Anchored = true", count))
			table.insert(lines, string.format("p%d.Parent = root", count))
		end
	end

	return table.concat(lines, "\n")
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ThaiModelCopierUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
safeParentGui(ScreenGui)

local FloatingBtn = Instance.new("TextButton")
FloatingBtn.Size = UDim2.new(0, 125, 0, 34)
FloatingBtn.Position = UDim2.new(0, 16, 0.5, -17)
FloatingBtn.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
FloatingBtn.BorderColor3 = Color3.fromRGB(255, 255, 255)
FloatingBtn.Text = "เปิดเมนูก็อป"
FloatingBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
FloatingBtn.Font = Enum.Font.GothamBold
FloatingBtn.TextSize = 12
FloatingBtn.Visible = false
FloatingBtn.Parent = ScreenGui
Instance.new("UICorner", FloatingBtn).CornerRadius = UDim.new(0, 8)

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 346, 0, 428)
MainFrame.Position = UDim2.new(0.5, -173, 0.5, -214)
MainFrame.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
MainFrame.BorderColor3 = Color3.fromRGB(255, 255, 255)
MainFrame.BorderSizePixel = 1
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0,
