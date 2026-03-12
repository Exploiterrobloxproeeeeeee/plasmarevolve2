local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local itemsFolder = Workspace:WaitForChild("Items")

-- Configuration
local MODEL_ID = "rbxassetid://96618455713217" 
local MODEL_NAME = "CustomModelAsset"
local TARGET_MODEL_NAME = "Cobra"
local ATTACH_TARGET_NAME = "Hammer" 
local MODEL_SCALE = 0.0322 
local MODEL_OFFSET = CFrame.new(0, -0.145, -0.3365) * CFrame.Angles(0, math.rad(0), 0)

-- Theme Colors
local LIGHT_BLUE = Color3.fromRGB(173, 216, 230)
local BOLT_COLOR = Color3.fromRGB(159, 119, 96)

-- Helper: Strips SurfaceAppearance textures
local function stripTextures(part)
    for _, child in pairs(part:GetChildren()) do
        if child:IsA("SurfaceAppearance") then
            child.ColorMap = ""; child.MetalnessMap = ""; child.NormalMap = ""; child.RoughnessMap = ""
            child.AlphaMode = Enum.AlphaMode.Overlay
        end
    end
end

-- Helper: Welds parts
local function weldModelInternally(model)
    local parts = {}
    for _, v in pairs(model:GetDescendants()) do if v:IsA("BasePart") then table.insert(parts, v) end end
    if #parts > 1 then
        local root = model.PrimaryPart or parts[1]
        for _, part in pairs(parts) do
            if part ~= root then
                local weld = Instance.new("WeldConstraint")
                weld.Part0 = root; weld.Part1 = part; weld.Parent = root
            end
        end
        return root
    end
    return model:IsA("BasePart") and model or model:FindFirstChildWhichIsA("BasePart", true)
end

local function processPythonModel(mainModel)
    task.wait(1.5)
    local targetPart = mainModel:FindFirstChild(ATTACH_TARGET_NAME, true)
    if targetPart and targetPart:IsA("BasePart") then
        targetPart.CanCollide = true
        
        -- 1. BOLT PROTECTION
        local partsFolder = mainModel:FindFirstChild("Parts")
        if partsFolder then
            local bolt = partsFolder:FindFirstChild("Bolt")
            if bolt and bolt:IsA("BasePart") then
                RunService.Heartbeat:Connect(function()
                    if bolt and bolt.Parent then
                        bolt.Color = BOLT_COLOR; bolt.Material = Enum.Material.Metal; stripTextures(bolt)
                    end
                end)
            end
        end
        
        -- 2. CUSTOM MODEL & PARTICLE SETUP
        local customModel = mainModel:FindFirstChild(MODEL_NAME)
        if not customModel then
            local success, objects = pcall(function() return game:GetObjects(MODEL_ID) end)
            if success and objects and #objects > 0 then
                customModel = objects[1]; customModel.Name = MODEL_NAME
                if customModel:IsA("Model") then customModel:ScaleTo(MODEL_SCALE) end
                
                local barrelFolder = customModel:FindFirstChild("Barrel", true)
                if barrelFolder then
                    local barlPart = barrelFolder:FindFirstChild("barl", true)
                    if barlPart and barlPart:IsA("BasePart") then
                        local emitter = Instance.new("ParticleEmitter")
                        emitter.Name = "BarrelEmitter"; emitter.Brightness = 1; emitter.LightEmission = 1
                        emitter.Color = ColorSequence.new(LIGHT_BLUE); emitter.Orientation = Enum.ParticleOrientation.FacingCamera
                        emitter.Size = NumberSequence.new(0.05); emitter.Texture = "rbxassetid://243098098"
                        emitter.Enabled = true; emitter.Rate = 3; emitter.Speed = NumberRange.new(0)
                        emitter.Lifetime = NumberRange.new(0.05); emitter.Parent = barlPart
                    end
                end

                for _, p in pairs(customModel:GetDescendants()) do
                    if p:IsA("BasePart") then 
                        p.Anchored = false; p.CanCollide = false; p.Massless = true 
                        p.Transparency = (p.Name == "ProjectorSight" and p.Parent and p.Parent.Name == "Base") and 1 or 0
                    end
                end
                customModel.Parent = mainModel
                local mainPart = weldModelInternally(customModel)
                if mainPart then
                    customModel:PivotTo(targetPart.CFrame * MODEL_OFFSET)
                    local mainWeld = Instance.new("WeldConstraint"); mainWeld.Part0 = mainPart; mainWeld.Part1 = targetPart; mainWeld.Parent = mainPart
                end
            end
        end
        
        -- 3. BULLETS PROTECTION (Event-Driven)
        for _, item in pairs(mainModel:GetDescendants()) do
            if item:IsA("BasePart") and not item:IsDescendantOf(customModel) and item.Name:lower():find("bullets") then
                local emitter = item:FindFirstChild("BarrelEmitter") or Instance.new("ParticleEmitter")
                emitter.Name = "BarrelEmitter"; emitter.Brightness = 1; emitter.LightEmission = 1; emitter.LightInfluence = 0
                emitter.Color = ColorSequence.new(LIGHT_BLUE); emitter.Orientation = Enum.ParticleOrientation.FacingCamera
                emitter.Size = NumberSequence.new(0.05); emitter.Texture = "rbxassetid://243098098"
                emitter.Lifetime = NumberRange.new(0.05); emitter.Rate = 3; emitter.Speed = NumberRange.new(0)
                emitter.Parent = item
                
                -- Set initial state
                emitter.Enabled = (item.Transparency < 1)
                
                -- Listen for changes only when they occur
                item:GetPropertyChangedSignal("Transparency"):Connect(function()
                    local isVisible = (item.Transparency < 1)
                    emitter.Enabled = isVisible
                    if isVisible then
                        item.Color = LIGHT_BLUE; item.Material = Enum.Material.Neon
                    end
                    stripTextures(item)
                end)
            end
        end
    end
end

itemsFolder.ChildAdded:Connect(function(child) if child.Name == TARGET_MODEL_NAME then processPythonModel(child) end end)
for _, child in pairs(itemsFolder:GetChildren()) do if child.Name == TARGET_MODEL_NAME then processPythonModel(child) end end
