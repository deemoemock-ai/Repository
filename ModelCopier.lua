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
local SelectedTarget = nil
local HoveredTarget = nil
local HideKey = Enum.KeyCode.RightShift
local WaitingForKey = false

local OldGui = CoreGui:FindFirstChild("ThaiModelCopierUI") or (LocalPlayer:FindFirstChildOfClass("PlayerGui") and LocalPlayer:FindFirstChildOfClass("PlayerGui"):FindFirstChild("ThaiModelCopierUI"))
if OldGui then
	OldGui:Destroy()
end

local HoverBox = Instance.new("SelectionBox")
HoverBox.Name = "HoverModelBox"
HoverBox.Color3 = Color3.fromRGB(90, 200, 255)
HoverBox.LineThickness = 0.04
HoverBox.SurfaceTransparency = 0.85
HoverBox.SurfaceColor3 = Color3.fromRGB(90, 200, 255)
HoverBox.Parent = CoreGui

local SelectBox = Instance.new("SelectionBox")
SelectBox.Name = "SelectedModelBox"
SelectBox.Color3 = Color3.fromRGB(110, 255, 140)
SelectBox.LineThickness = 0.07
SelectBox.SurfaceTransparency = 0.75
SelectBox.SurfaceColor3 = Color3.fromRGB(110, 255, 140)
SelectBox.Parent = CoreGui

local function getGuiParent()
	local ok, res = pcall(function()
		return gethui and gethui()
	end)
	if ok and res then
		return res
	end
	local cgOk = pcall(function()
		return CoreGui:GetChildren()
	end)
	if cgOk then
		return CoreGui
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local function resolveWholeModel(hitInstance)
	if not hitInstance then
		return nil
	end

	local current = hitInstance
	local topModel = nil

	while current and current ~= workspace do
		if current:IsA("Model") then
			topModel = current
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
		return {
			parts = 0,
			meshes = 0,
			textures = 0,
			joints = 0,
			scripts = 0
		}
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

	return {
		parts = parts,
		meshes = meshes,
		textures = textures,
		joints = joints,
		scripts = scripts
	}
end

local function forceArchivableTree(rootObj)
	if not rootObj then
		return
	end
	pcall(function()
		rootObj.Archivable = true
	end)
	for _, d in ipairs(rootObj:GetDescendants()) do
		pcall(function()
			d.Archivable = true
		end)
	end
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ThaiModelCopierUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = getGuiParent()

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
MainFrame.Size = UDim2.new(0, 340, 0, 345)
MainFrame.Position = UDim2.new(0.5, -170, 0.5, -172)
MainFrame.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
MainFrame.BorderColor3 = Color3.fromRGB(255, 255, 255)
MainFrame.BorderSizePixel = 1
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 42)
TopBar.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
TopBar.BorderSizePixel = 0
TopBar.Parent = MainFrame
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 10)

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -50, 1, 0)
TitleLabel.Position = UDim2.new(0, 12, 0, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "ก็อปโมเดล | " .. GameTitle
TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 13
TitleLabel.Parent = TopBar

local HideBtn = Instance.new("TextButton")
HideBtn.Size = UDim2.new(0, 34, 0, 26)
HideBtn.Position = UDim2.new(1, -42, 0.5, -13)
HideBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 58)
HideBtn.Text = "ซ่อน"
HideBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
HideBtn.Font = Enum.Font.GothamBold
HideBtn.TextSize = 12
HideBtn.Parent = TopBar
Instance.new("UICorner", HideBtn).CornerRadius = UDim.new(0, 6)

local Body = Instance.new("Frame")
Body.Size = UDim2.new(1, -24, 1, -54)
Body.Position = UDim2.new(0, 12, 0, 48)
Body.BackgroundTransparency = 1
Body.Parent = MainFrame

local function makeBtn(text, yPos, bgColor, txtColor)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 38)
	b.Position = UDim2.new(0, 0, 0, yPos)
	b.BackgroundColor3 = bgColor
	b.Text = text
	b.TextColor3 = txtColor
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.Parent = Body
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	return b
end

local PickToggleBtn = makeBtn("โหมดคลิกเลือกทั้งโมเดล : เปิดอยู่", 0, Color3.fromRGB(32, 46, 38), Color3.fromRGB(110, 255, 140))
local SaveModelBtn = makeBtn("เซฟโมเดลที่คลุมเป็นไฟล์ (.rbxm)", 44, Color3.fromRGB(34, 42, 62), Color3.fromRGB(145, 210, 255))
local ClonePreviewBtn = makeBtn("สร้างก๊อปปี้จำลองข้างตัว (เช็กความครบ)", 88, Color3.fromRGB(38, 34, 54), Color3.fromRGB(220, 180, 255))
local KeybindBtn = makeBtn("ปุ่มซ่อน UI : " .. HideKey.Name .. " (คลิกเพื่อตั้ง)", 132, Color3.fromRGB(28, 28, 36), Color3.fromRGB(255, 255, 255))

local InfoBox = Instance.new("TextLabel")
InfoBox.Size = UDim2.new(1, 0, 0, 108)
InfoBox.Position = UDim2.new(0, 0, 0, 176)
InfoBox.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
InfoBox.TextColor3 = Color3.fromRGB(225, 225, 235)
InfoBox.TextXAlignment = Enum.TextXAlignment.Left
InfoBox.TextYAlignment = Enum.TextYAlignment.Top
InfoBox.TextWrapped = true
InfoBox.Font = Enum.Font.Code
InfoBox.TextSize = 11
InfoBox.Text = "ยังไม่ได้คลิกเลือกโมเดล\nคำแนะนำ: เปิดโหมดคลิก แล้วคลิกที่ชิ้นส่วนใดก็ได้ของโมเดล ระบบจะคลุมทั้งโมเดลให้อัตโนมัติ"
InfoBox.Parent = Body
Instance.new("UICorner", InfoBox).CornerRadius = UDim.new(0, 8)

local function setUiVisible(vis)
	MainFrame.Visible = vis
	FloatingBtn.Visible = not vis
end

HideBtn.MouseButton1Click:Connect(function()
	setUiVisible(false)
end)

FloatingBtn.MouseButton1Click:Connect(function()
	setUiVisible(true)
end)

PickToggleBtn.MouseButton1Click:Connect(function()
	PickModeEnabled = not PickModeEnabled
	if PickModeEnabled then
		PickToggleBtn.Text = "โหมดคลิกเลือกทั้งโมเดล : เปิดอยู่"
		PickToggleBtn.TextColor3 = Color3.fromRGB(110, 255, 140)
		PickToggleBtn.BackgroundColor3 = Color3.fromRGB(32, 46, 38)
	else
		PickToggleBtn.Text = "โหมดคลิกเลือกทั้งโมเดล : ปิดอยู่"
		PickToggleBtn.TextColor3 = Color3.fromRGB(255, 110, 110)
		PickToggleBtn.BackgroundColor3 = Color3.fromRGB(48, 30, 34)
		HoverBox.Adornee = nil
	end
end)

KeybindBtn.MouseButton1Click:Connect(function()
	if WaitingForKey then
		return
	end
	WaitingForKey = true
	KeybindBtn.Text = "กดปุ่มคีย์ที่ต้องการ..."
	KeybindBtn.TextColor3 = Color3.fromRGB(255, 220, 90)
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if WaitingForKey then
		if input.UserInputType == Enum.UserInputType.Keyboard then
			HideKey = input.KeyCode
			WaitingForKey = false
			KeybindBtn.Text = "ปุ่มซ่อน UI : " .. HideKey.Name .. " (คลิกเพื่อตั้ง)"
			KeybindBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		end
		return
	end

	if not gameProcessed and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == HideKey then
		setUiVisible(not MainFrame.Visible)
	end
end)

local function raycastTargetModel()
	local cam = workspace.CurrentCamera
	if not cam then
		return nil
	end
	local mousePos = UserInputService:GetMouseLocation()
	local ray = cam:ViewportPointToRay(mousePos.X, mousePos.Y)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignoreList = {HoverBox, SelectBox}
	if LocalPlayer.Character then
		table.insert(ignoreList, LocalPlayer.Character)
	end
	local previewFolder = workspace:FindFirstChild("CopiedModelPreviews")
	if previewFolder then
		table.insert(ignoreList, previewFolder)
	end
	params.FilterDescendantsInstances = ignoreList

	local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	if result and result.Instance then
		return resolveWholeModel(result.Instance)
	end
	return nil
end

local function refreshSelectionInfo()
	if not SelectedTarget or not SelectedTarget.Parent then
		SelectedTarget = nil
		SelectBox.Adornee = nil
		InfoBox.Text = "ยังไม่ได้เลือกโมเดล หรือโมเดลถูกลบไปแล้ว"
		return
	end

	SelectBox.Adornee = SelectedTarget
	local info = inspectModelDetails(SelectedTarget)
	InfoBox.Text = string.format(
		"โมเดลที่คลุม: %s (%s)\nชิ้นส่วน Part/Mesh: %d ชิ้น | เมช/ยูเนี่ยน: %d\nเท็กซ์เจอร์/ดีคอล/เอฟเฟกต์: %d\nจุดเชื่อม/Attachment: %d | สคริปต์: %d",
		SelectedTarget.Name,
		SelectedTarget.ClassName,
		info.parts,
		info.meshes,
		info.textures,
		info.joints,
		info.scripts
	)
end

RunService.RenderStepped:Connect(function()
	if not PickModeEnabled or not MainFrame.Visible then
		HoverBox.Adornee = nil
		return
	end
	local found = raycastTargetModel()
	HoveredTarget = found
	HoverBox.Adornee = (found and found ~= SelectedTarget) and found or nil
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or not PickModeEnabled or not MainFrame.Visible then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		local picked = raycastTargetModel()
		if picked then
			SelectedTarget = picked
			forceArchivableTree(SelectedTarget)
			refreshSelectionInfo()
		end
	end
end)

SaveModelBtn.MouseButton1Click:Connect(function()
	if not SelectedTarget or not SelectedTarget.Parent then
		InfoBox.Text = "กรุณาคลิกเลือกโมเดลก่อนกดเซฟครับ"
		return
	end

	forceArchivableTree(SelectedTarget)

	local savedOk = false
	local cleanName = tostring(SelectedTarget.Name):gsub("[^%w%-%_]", "_")
	local fileName = cleanName .. "_Detailed.rbxm"

	if typeof(saveinstance) == "function" then
		pcall(function()
			saveinstance(SelectedTarget, {
				FilePath = fileName,
				Mode = "optimized"
			})
			savedOk = true
		end)

		if not savedOk then
			pcall(function()
				saveinstance(SelectedTarget, fileName)
				savedOk = true
			end)
		end

		if not savedOk then
			pcall(function()
				saveinstance(SelectedTarget)
				savedOk = true
			end)
		end
	end

	if savedOk then
		InfoBox.Text = "เซฟโมเดลสำเร็จ!\nชื่อไฟล์: " .. fileName .. "\nนำไปเปิดหรือลากเข้า Roblox Studio ได้เลย"
	else
		InfoBox.Text = "ตัวรันนี้ไม่รองรับ saveinstance(target) โดยตรง\nให้กดปุ่ม 'สร้างก๊อปปี้จำลองข้างตัว' แล้วเซฟจากใน Studio แทนครับ"
	end
end)

ClonePreviewBtn.MouseButton1Click:Connect(function()
	if not SelectedTarget or not SelectedTarget.Parent then
		InfoBox.Text = "กรุณาคลิกเลือกโมเดลก่อนครับ"
		return
	end

	forceArchivableTree(SelectedTarget)

	local folder = workspace:FindFirstChild("CopiedModelPreviews")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "CopiedModelPreviews"
		folder.Parent = workspace
	end

	local okClone, cloned = pcall(function()
		return SelectedTarget:Clone()
	end)

	if not okClone or not cloned then
		InfoBox.Text = "โมเดลนี้ถูกป้องกันการโคลนโดยตรง (ลองใช้ปุ่มเซฟ .rbxm แทน)"
		return
	end

	cloned.Name = SelectedTarget.Name .. "_Copy"
	cloned.Parent = folder

	local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local targetCFrame = hrp and (hrp.CFrame * CFrame.new(8, 0, -6)) or CFrame.new(0, 10, 0)

	for _, d in ipairs(cloned:GetDescendants()) do
		if d:IsA("BasePart") then
			pcall(function()
				d.Anchored = true
				d.CanCollide = false
			end)
		end
	end

	if cloned:IsA("Model") then
		pcall(function()
			cloned:PivotTo(targetCFrame)
		end)
	elseif cloned:IsA("BasePart") then
		cloned.CFrame = targetCFrame
	end

	InfoBox.Text = "สร้างก๊อปปี้จำลองข้างตัวแล้ว: " .. cloned.Name .. "\nตรวจสอบรายละเอียดชิ้นส่วนและเท็กซ์เจอร์ได้ทันที"
end)
