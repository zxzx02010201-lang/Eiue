pcall(function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/zxzx02010201-lang/FTAP111111/10197622dabefc029228ee1aa0370ac39a4c8078/FTAP%20123"))()
end)

local aa = loadstring(game:HttpGet("https://raw.githubusercontent.com/jadpy/suki/refs/heads/main/orion"))()
local aa1 = game:GetService("Players")
local aa2 = game:GetService("ReplicatedStorage")
local aa3 = game:GetService("RunService")
local aa82 = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")

local aa4 = aa1.LocalPlayer
if not aa4 then return end

local aa5 = aa2:WaitForChild("GrabEvents", 10)
local menuToys = aa2:WaitForChild("MenuToys", 10)
local aa10 = menuToys and menuToys:FindFirstChild("SpawnToyRemoteFunction")
local destroyToyRemote = (menuToys and menuToys:FindFirstChild("DestroyToy")) or aa2:FindFirstChild("DestroyToy", true)
local aa11 = aa5 and aa5:FindFirstChild("SetNetworkOwner")

-- 位移抓目標與超強擊殺參數
local TARGET_DRIFT_THRESHOLD = 25      -- 目標離開原位超過幾格觸發瞬移抓人
local GRAB_COOLDOWN = 0.6              -- 同一目標兩次瞬移抓人的最短間隔（秒）
local SUPER_KILL_VOID_Y = -1000000000  -- 超強擊殺傳送目標軀體的下方高度（1000000000 格下）
local SUPER_KILL_COOLDOWN = 0.8        -- 超強擊殺觸發間隔（秒）

local FREEZE_OPTIONS = {
    "1.一般凍結目標動作",
    "2.全方位凍結目標動作",
    "3.超強凍結目標一切動作",
}

local aa6 = false
local aa7_targets = { "", "" }
local selectedMode = "滅世踢 👁"
local infinitePlatformStandToggle = true
local plankOrientationMode = "3. 原本"
local spinKickToggle = false
local spinKickAngle = 0
local spinKickRadius = 10
local spinKickSpeed = 4.5
local targetOriginalPositions = {}
local lastAppliedPlankMode = {}

-- 多選凍結清單狀態
local selectedFreezeOptions = {
    ["1.一般凍結目標動作"] = true,
    ["2.全方位凍結目標動作"] = false,
    ["3.超強凍結目標一切動作"] = false,
}

local destroyGucciActive = false
local antiAntiKickActive = false

local aa12 = { aa13 = false }
local aa14 = { aa15_list = { nil, nil } }
local aa16 = {}
local frozenTargets = {}

local voidTimeTracker = {}
local removeGrabLineTimers = {}
local lastTeleportTimes = {}
local lastSuperKillTimes = {}
local lastControlUpdateTimes = {}
local spawningPalettes = {}
local lastPaletteRefreshTimes = {}
local anchorPositions = {}
local platformStandTrackedPlayers = {}
local isGrabbingNow = false

local lastPaletteScanTime = 0
local lastPlayerRefreshTime = 0

local aa72_palettes = {}
local aa72_rainbowToggle = false
local CONFIG_FILE = "Orion_DestructionScript_Red_Optimized.json"

local ALLOWED_BODY_MOVERS = {
    SuctionBodyVelocity = true,
    FaceGyro = true,
}

local DISABLED_HUMANOID_STATES = {
    Enum.HumanoidStateType.Running,
    Enum.HumanoidStateType.RunningNoPhysics,
    Enum.HumanoidStateType.Jumping,
    Enum.HumanoidStateType.Freefall,
    Enum.HumanoidStateType.GettingUp,
    Enum.HumanoidStateType.Swimming,
    Enum.HumanoidStateType.Climbing,
    Enum.HumanoidStateType.Ragdoll,
    Enum.HumanoidStateType.FallingDown,
    Enum.HumanoidStateType.StrafingNoPhysics,
}

local function getFreezeLevel()
    if selectedFreezeOptions["3.超強凍結目標一切動作"] then
        return 3
    elseif selectedFreezeOptions["2.全方位凍結目標動作"] then
        return 2
    elseif selectedFreezeOptions["1.一般凍結目標動作"] then
        return 1
    end
    return 1
end

local function waitForChildSafe(parent, name, timeout)
    if not parent or not name then return nil end
    return parent:FindFirstChild(name) or parent:WaitForChild(name, timeout or 5)
end

local function isTargetInActiveList(targetName)
    if not targetName or targetName == "" then return false end
    for _, name in ipairs(aa14.aa15_list) do
        if name == targetName then
            return true
        end
    end
    return false
end

local function isTargetValid(target)
    if not target or not target.Parent then return false end
    local char = target.Character
    if not char or not char.Parent then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    return hum ~= nil and hum.Health > 0 and hrp ~= nil and hrp:IsA("BasePart")
end

local function claimPartOwner(part)
    if aa11 and part and part:IsA("BasePart") and part:IsDescendantOf(workspace) then
        pcall(function()
            aa11:FireServer(part, part.CFrame)
        end)
    end
end

local function hasPartOwner(part)
    if not part or not part.Parent then return false end
    local po = part:FindFirstChild("PartOwner")
    if not po then return false end
    if po:IsA("ObjectValue") then
        return po.Value == aa4
    elseif po:IsA("StringValue") then
        return po.Value == aa4.Name
    end
    return true
end

local function aa18()
    local aa19 = {}
    for _, aa20 in ipairs(aa1:GetPlayers()) do
        if aa20 and aa20 ~= aa4 then
            table.insert(aa19, aa20.DisplayName .. " (@" .. aa20.Name .. ")")
        end
    end
    return aa19
end

local function aa21(aa22)
    if type(aa22) ~= "string" or aa22 == "" then return nil end
    for _, aa23 in ipairs(aa1:GetPlayers()) do
        if aa23 and aa23 ~= aa4 then
            local fullLabel = aa23.DisplayName .. " (@" .. aa23.Name .. ")"
            if fullLabel == aa22 or aa23.Name == aa22 or aa22:find("@" .. aa23.Name, 1, true) then
                return aa23
            end
        end
    end
    return nil
end

local function safeDestroyPalette(palette)
    if not palette then return end
    pcall(function()
        if destroyToyRemote and palette:IsDescendantOf(workspace) then
            if destroyToyRemote:IsA("RemoteFunction") then
                destroyToyRemote:InvokeServer("PalletLightBrown")
            elseif destroyToyRemote:IsA("RemoteEvent") then
                destroyToyRemote:FireServer("PalletLightBrown")
            end
        end
    end)
    pcall(function()
        if palette.Parent then
            palette:Destroy()
        end
    end)
end

local function setHumanoidStatesEnabled(humanoid, enabled)
    if not humanoid then return end
    pcall(function()
        for _, stateType in ipairs(DISABLED_HUMANOID_STATES) do
            humanoid:SetStateEnabled(stateType, enabled)
        end
    end)
end

local function stopAnimatorTracks(animator, adjustSpeed)
    if not animator then return end
    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
        pcall(function()
            if adjustSpeed ~= nil then
                track:AdjustSpeed(adjustSpeed)
            end
            if adjustSpeed == 0 or adjustSpeed == nil then
                track:Stop(0)
            end
        end)
    end
end

local function sanitizeCharacterDescendant(desc, zeroLinear, zeroAngular, disableCollide, resetMotor)
    if resetMotor and desc:IsA("Motor6D") then
        pcall(function() desc.Transform = CFrame.identity end)
    elseif desc:IsA("AnimationController") then
        stopAnimatorTracks(desc:FindFirstChildOfClass("Animator"), 0)
    elseif desc:IsA("BasePart") then
        pcall(function()
            if disableCollide then
                desc.CanCollide = false
            end
            if zeroLinear then
                desc.AssemblyLinearVelocity = Vector3.zero
            end
            if zeroAngular then
                desc.AssemblyAngularVelocity = Vector3.zero
            end
        end)
    elseif not ALLOWED_BODY_MOVERS[desc.Name] and (
        desc:IsA("BodyVelocity") or
        desc:IsA("BodyAngularVelocity") or
        desc:IsA("BodyGyro") or
        desc:IsA("BodyPosition") or
        desc:IsA("LinearVelocity") or
        desc:IsA("AngularVelocity") or
        desc:IsA("AlignPosition") or
        desc:IsA("AlignOrientation")
    ) then
        pcall(function() desc:Destroy() end)
    end
end

local function getOrCreateBodyVelocity(parent, name)
    local bv = parent:FindFirstChild(name)
    if not bv then
        bv = Instance.new("BodyVelocity")
        bv.Name = name
        bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bv.Parent = parent
    end
    return bv:IsA("BodyVelocity") and bv or nil
end

local function getOrCreateFaceGyro(parent, lookPos)
    local gyro = parent:FindFirstChild("FaceGyro")
    if not gyro then
        gyro = Instance.new("BodyGyro")
        gyro.Name = "FaceGyro"
        gyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
        gyro.P = 20000
        gyro.Parent = parent
    end
    if gyro:IsA("BodyGyro") then
        pcall(function()
            gyro.CFrame = CFrame.lookAt(parent.Position, lookPos)
            parent.AssemblyAngularVelocity = Vector3.zero
        end)
    end
end

local function cleanCharacterLines(model)
    if not model then return end
    for _, desc in ipairs(model:GetDescendants()) do
        if desc:IsA("Beam") or tostring(desc.Name):find("GrabLine") or tostring(desc.Name):find("Line") then
            pcall(function() desc:Destroy() end)
        end
    end
end

-- 快速刪除目標與自身的抓線/連線
local function removeGrabLines(character)
    if not character or not aa5 then return end
    for _, remoteName in ipairs({ "DestroyGrabLine", "DestroyGrabLineOther" }) do
        local remote = aa5:FindFirstChild(remoteName)
        if remote then
            pcall(function() remote:FireServer(character) end)
        end
    end
    if character.Parent then cleanCharacterLines(character.Parent) end
    if aa4.Character then cleanCharacterLines(aa4.Character) end
end

local function rapidClearGrabLines(targetChar)
    for _ = 1, 3 do
        if targetChar then
            removeGrabLines(targetChar)
            local hrp = targetChar:FindFirstChild("HumanoidRootPart")
            if hrp then removeGrabLines(hrp) end
        end
        task.wait(0.015)
    end
end

-- 依目前勾選的凍結等級套用目標狀態
local function applyFreezeLevelToTarget(target, level)
    if not target then return end
    local char = target.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local data = frozenTargets[target]
    if not data then return end

    if hum and hum.Health > 0 then
        if level >= 2 then
            setHumanoidStatesEnabled(hum, false)
        end

        pcall(function()
            hum.WalkSpeed = 0
            hum.JumpPower = 0
            hum.JumpHeight = 0
            hum.AutoRotate = false
            if infinitePlatformStandToggle then
                hum.PlatformStand = true
            end
            hum.Sit = true
            if level >= 2 then
                hum:ChangeState(Enum.HumanoidStateType.Physics)
            end
        end)

        if level >= 2 and data.boundStateHum ~= hum then
            data.boundStateHum = hum
            local stateConn = hum.StateChanged:Connect(function(_, newState)
                if frozenTargets[target] and aa6 then
                    local curLevel = getFreezeLevel()
                    if curLevel >= 2 and newState ~= Enum.HumanoidStateType.Physics and newState ~= Enum.HumanoidStateType.PlatformStand and newState ~= Enum.HumanoidStateType.Dead then
                        pcall(function()
                            if infinitePlatformStandToggle then
                                hum.PlatformStand = true
                            end
                            hum.Sit = true
                            hum:ChangeState(Enum.HumanoidStateType.Physics)
                        end)
                    end
                end
            end)
            table.insert(data.connections, stateConn)
        end

        local animator = hum:FindFirstChildOfClass("Animator")
        if animator then
            stopAnimatorTracks(animator, 0)
            if level >= 2 and data.boundAnimator ~= animator then
                data.boundAnimator = animator
                local conn = animator.AnimationPlayed:Connect(function(track)
                    if frozenTargets[target] and aa6 and getFreezeLevel() >= 2 then
                        pcall(function()
                            track:AdjustSpeed(0)
                            track:Stop(0)
                        end)
                    end
                end)
                table.insert(data.connections, conn)
            end
        end
    end

    if char then
        if level >= 2 then
            local animateScript = char:FindFirstChild("Animate")
            if animateScript and (animateScript:IsA("LocalScript") or animateScript:IsA("Script")) and not animateScript.Disabled then
                pcall(function() animateScript.Disabled = true end)
                table.insert(data.disabledScripts, animateScript)
            end
        end

        if level >= 3 then
            for _, desc in ipairs(char:GetDescendants()) do
                sanitizeCharacterDescendant(desc, true, true, true, true)
            end
        elseif level >= 2 then
            for _, desc in ipairs(char:GetDescendants()) do
                sanitizeCharacterDescendant(desc, false, true, true, true)
            end
        end
    end
end

-- 🔒 深度強化凍結 / 恢復目標動作與關節姿態
local function setTargetFrozenState(target, freeze)
    if not target then return end
    local char = target.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")

    if freeze then
        local data = frozenTargets[target]
        if not data then
            data = {
                WalkSpeed = (hum and hum.WalkSpeed > 0) and hum.WalkSpeed or 16,
                JumpPower = (hum and hum.JumpPower > 0) and hum.JumpPower or 50,
                JumpHeight = (hum and hum.JumpHeight > 0) and hum.JumpHeight or 7.2,
                AutoRotate = hum and hum.AutoRotate or true,
                connections = {},
                disabledScripts = {},
                boundAnimator = nil,
                boundStateHum = nil,
            }
            frozenTargets[target] = data
        end

        applyFreezeLevelToTarget(target, getFreezeLevel())
    else
        local saved = frozenTargets[target]
        frozenTargets[target] = nil
        if saved then
            for _, conn in ipairs(saved.connections) do
                pcall(function() conn:Disconnect() end)
            end
            for _, scr in ipairs(saved.disabledScripts) do
                pcall(function()
                    if scr and scr.Parent then
                        scr.Disabled = false
                    end
                end)
            end
        end

        if char then
            local animateScript = char:FindFirstChild("Animate")
            if animateScript and (animateScript:IsA("LocalScript") or animateScript:IsA("Script")) then
                pcall(function() animateScript.Disabled = false end)
            end

            for _, desc in ipairs(char:GetDescendants()) do
                if desc:IsA("BasePart") then
                    pcall(function()
                        if desc.Name ~= "HumanoidRootPart" then
                            desc.CanCollide = true
                        end
                        desc.AssemblyLinearVelocity = Vector3.zero
                        desc.AssemblyAngularVelocity = Vector3.zero
                    end)
                end
            end

            local hrp = char:FindFirstChild("HumanoidRootPart")
            if hrp and hrp:IsA("BasePart") then
                for _, forceName in ipairs({ "SuctionBodyVelocity", "FaceGyro" }) do
                    local f = hrp:FindFirstChild(forceName)
                    if f then pcall(function() f:Destroy() end) end
                end
            end
        end

        if hum and hum.Parent then
            setHumanoidStatesEnabled(hum, true)
            pcall(function()
                hum.PlatformStand = false
                hum.Sit = false
                hum.AutoRotate = saved and saved.AutoRotate or true
                if hum.Health > 0 then
                    hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                end
                hum.WalkSpeed = saved and saved.WalkSpeed or 16
                if hum.UseJumpPower then
                    hum.JumpPower = saved and saved.JumpPower or 50
                else
                    hum.JumpHeight = saved and saved.JumpHeight or 7.2
                end
            end)
            stopAnimatorTracks(hum:FindFirstChildOfClass("Animator"), 1)
        end
    end
end

local function refreshAllFrozenTargets()
    local level = getFreezeLevel()
    for target in pairs(frozenTargets) do
        if isTargetValid(target) then
            applyFreezeLevelToTarget(target, level)
        end
    end
end

local function unfreezeAllTargets()
    local toUnfreeze = {}
    for target in pairs(frozenTargets) do
        table.insert(toUnfreeze, target)
    end
    for _, target in ipairs(toUnfreeze) do
        setTargetFrozenState(target, false)
    end
    table.clear(frozenTargets)
end

local function syncPlatformStandWithTargetList()
    local activeSet = {}
    for _, name in ipairs(aa14.aa15_list) do
        if name and name ~= "" then
            activeSet[name] = true
        end
    end

    for trackedName in pairs(platformStandTrackedPlayers) do
        if not activeSet[trackedName] or not aa6 then
            platformStandTrackedPlayers[trackedName] = nil
            local p = aa1:FindFirstChild(trackedName)
            if p then
                setTargetFrozenState(p, false)
            end
        end
    end

    if not aa6 then return end

    for name in pairs(activeSet) do
        platformStandTrackedPlayers[name] = true
        local player = aa1:FindFirstChild(name)
        if player then
            setTargetFrozenState(player, true)
        end
    end
end

-- ⚡ 瞬移至目標身後抓目標一下後立即返回原位
local function goToTargetAndGrab(targetPlayer, slotIdx)
    if isGrabbingNow or not aa6 or not targetPlayer or not targetPlayer.Character then return end
    if not isTargetInActiveList(targetPlayer.Name) then return end

    local myChar = aa4.Character
    local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    local targetHRP = targetPlayer.Character:FindFirstChild("HumanoidRootPart")

    if not myHRP or not targetHRP or not myHRP:IsA("BasePart") or not targetHRP:IsA("BasePart") then return end

    isGrabbingNow = true
    local returnCFrame = myHRP.CFrame
    local wasPlatformStand = (myHum and myHum.PlatformStand) or false

    pcall(function()
        if not targetOriginalPositions[targetPlayer.Name] then
            targetOriginalPositions[targetPlayer.Name] = targetHRP.Position
        end

        platformStandTrackedPlayers[targetPlayer.Name] = true
        setTargetFrozenState(targetPlayer, true)

        if myHum then
            myHum.PlatformStand = true
        end

        -- 瞬移到目標身後（在目標 LookVector 反方向後方 3 格），面向目標
        local behindPos = targetHRP.Position - (targetHRP.CFrame.LookVector * 3)
        myHRP.AssemblyLinearVelocity = Vector3.zero
        myHRP.AssemblyAngularVelocity = Vector3.zero
        myHRP.CFrame = CFrame.lookAt(behindPos, Vector3.new(targetHRP.Position.X, behindPos.Y, targetHRP.Position.Z))

        -- 抓目標一下（連續請求網路擁有權）
        for _ = 1, 5 do
            if not aa6 or not targetHRP.Parent or not myHRP.Parent then break end
            if aa11 then
                aa11:FireServer(targetHRP, targetHRP.CFrame)
            end
            task.wait(0.02)
        end

        -- 立即回到原位
        for _ = 1, 3 do
            if myHRP.Parent then
                myHRP.AssemblyLinearVelocity = Vector3.zero
                myHRP.AssemblyAngularVelocity = Vector3.zero
                myHRP.CFrame = returnCFrame
            end
            task.wait(0.02)
        end

        if slotIdx then
            anchorPositions[slotIdx] = returnCFrame.Position
        end

        if myHum and myHum.Parent then
            myHum.PlatformStand = wasPlatformStand
        end
    end)

    isGrabbingNow = false
end

-- 💀 超強擊殺：過去抓目標玩家 → 將目標軀體傳送到 1000000000 格下方 → 快速刪除線
local function executeSuperKillSequence(targetPlayer, slotIdx)
    if isGrabbingNow or not aa6 or not targetPlayer or not targetPlayer.Character then return end
    if not isTargetInActiveList(targetPlayer.Name) then return end

    local targetChar = targetPlayer.Character
    local targetHRP = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
    local myChar = aa4.Character
    local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")

    if not targetHRP or not targetHRP:IsA("BasePart") or not myHRP or not myHRP:IsA("BasePart") then return end

    isGrabbingNow = true
    local returnCFrame = myHRP.CFrame
    local wasPlatformStand = (myHum and myHum.PlatformStand) or false

    pcall(function()
        platformStandTrackedPlayers[targetPlayer.Name] = true
        setTargetFrozenState(targetPlayer, true)

        if myHum then
            myHum.PlatformStand = true
        end

        -- 1. 過去抓目標玩家（瞬移至目標身後並取得網路擁有權）
        local behindPos = targetHRP.Position - (targetHRP.CFrame.LookVector * 3)
        myHRP.AssemblyLinearVelocity = Vector3.zero
        myHRP.AssemblyAngularVelocity = Vector3.zero
        myHRP.CFrame = CFrame.lookAt(behindPos, Vector3.new(targetHRP.Position.X, behindPos.Y, targetHRP.Position.Z))

        for _ = 1, 5 do
            if not aa6 or not targetHRP.Parent or not myHRP.Parent then break end
            if aa11 then
                aa11:FireServer(targetHRP, targetHRP.CFrame)
            end
            task.wait(0.015)
        end

        -- 2. 將目標軀體傳送到 1000000000 格下方
        local voidCFrame = CFrame.new(targetHRP.Position.X, SUPER_KILL_VOID_Y, targetHRP.Position.Z)
        for _ = 1, 4 do
            if not targetHRP.Parent then break end
            if aa11 then
                aa11:FireServer(targetHRP, voidCFrame)
            end
            for _, part in ipairs(targetChar:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.AssemblyLinearVelocity = Vector3.zero
                    part.AssemblyAngularVelocity = Vector3.zero
                    local offset = part.Position - targetHRP.Position
                    part.CFrame = voidCFrame + offset
                end
            end
            targetHRP.CFrame = voidCFrame
            task.wait(0.015)
        end

        -- 3. 快速刪除線
        rapidClearGrabLines(targetChar)

        -- 回到原位
        for _ = 1, 3 do
            if myHRP.Parent then
                myHRP.AssemblyLinearVelocity = Vector3.zero
                myHRP.AssemblyAngularVelocity = Vector3.zero
                myHRP.CFrame = returnCFrame
            end
            task.wait(0.015)
        end

        if slotIdx then
            anchorPositions[slotIdx] = returnCFrame.Position
        end

        if myHum and myHum.Parent then
            myHum.PlatformStand = wasPlatformStand
        end
    end)

    isGrabbingNow = false
end

-- 持續檢查目標是否偏離原位，若超出閾值則觸發瞬移抓人並回原位
local function checkTargetDriftAndGrab(targetPlayer, targetHRP, slotIdx, currentTime)
    if not aa6 or isGrabbingNow or not targetPlayer or not targetHRP then return end
    local targetName = targetPlayer.Name
    if not targetOriginalPositions[targetName] then
        targetOriginalPositions[targetName] = targetHRP.Position
        return
    end

    local origPos = targetOriginalPositions[targetName]
    local driftDist = (targetHRP.Position - origPos).Magnitude
    if driftDist > TARGET_DRIFT_THRESHOLD then
        local lastTp = lastTeleportTimes[targetName] or 0
        if (currentTime - lastTp) >= GRAB_COOLDOWN then
            lastTeleportTimes[targetName] = currentTime
            targetOriginalPositions[targetName] = targetHRP.Position
            task.spawn(goToTargetAndGrab, targetPlayer, slotIdx)
        end
    end
end

local function spawnToy(toyName)
    if not aa10 or not toyName then return nil end

    local char = aa4.Character or aa4.CharacterAdded:Wait()
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp or not hrp:IsA("BasePart") then return nil end

    local inPlot = aa4:FindFirstChild("InPlot")
    local inOwnedPlot = aa4:FindFirstChild("InOwnedPlot")
    local canSpawnToy = aa4:FindFirstChild("CanSpawnToy")

    local waitCount = 0
    while (inPlot and inOwnedPlot and inPlot.Value and not inOwnedPlot.Value) and waitCount < 50 do
        task.wait(0.1)
        waitCount = waitCount + 1
    end

    waitCount = 0
    while (canSpawnToy and not canSpawnToy.Value) and waitCount < 50 do
        task.wait(0.1)
        waitCount = waitCount + 1
    end

    local spawnCF = hrp.CFrame * CFrame.new(0, 14, 20)
    local plotItems = workspace:FindFirstChild("PlotItems")
    local toyFolder = workspace:FindFirstChild(aa4.Name .. "SpawnedInToys")
        or (plotItems and plotItems:FindFirstChild("Plot1"))
        or workspace

    local spawnedObj = nil
    local conn = toyFolder.ChildAdded:Connect(function(child)
        if child and child.Name == toyName then
            spawnedObj = child
        end
    end)

    task.spawn(function()
        pcall(function()
            aa10:InvokeServer(toyName, spawnCF, Vector3.zero)
        end)
    end)

    local startTime = tick()
    repeat
        task.wait(0.05)
    until spawnedObj or (tick() - startTime) > 5

    if conn then conn:Disconnect() end
    return spawnedObj
end

local function ensurePaletteBodyVelocity(soundPart)
    if not soundPart or not soundPart:IsA("BasePart") then return end
    local bv = getOrCreateBodyVelocity(soundPart, "KickRagdollBV")
    if bv then
        pcall(function()
            bv.MaxForce = Vector3.new(0, math.huge, 0)
            bv.Velocity = Vector3.new(0, 1e9, 0)
        end)
    end
end

local function spawnKickPalette(idx)
    if not idx or spawningPalettes[idx] then return nil end
    spawningPalettes[idx] = true

    local palette = spawnToy("PalletLightBrown")
    if not palette then
        spawningPalettes[idx] = false
        return nil
    end

    local soundPart = waitForChildSafe(palette, "SoundPart", 5)
    if not soundPart or not soundPart:IsA("BasePart") then
        safeDestroyPalette(palette)
        spawningPalettes[idx] = false
        return nil
    end

    local retry = 0
    repeat
        claimPartOwner(soundPart)
        task.wait(0.05)
        retry = retry + 1
    until hasPartOwner(soundPart) or not aa12.aa13 or retry > 80 or not soundPart.Parent

    if not aa12.aa13 or not hasPartOwner(soundPart) then
        safeDestroyPalette(palette)
        spawningPalettes[idx] = false
        return nil
    end

    for _, v in ipairs(palette:GetDescendants()) do
        if v:IsA("BasePart") then
            pcall(function()
                v.CanCollide = false
                v.Transparency = 0.8
            end)
        end
    end

    pcall(function() palette.Name = "RagdollPalete" end)
    ensurePaletteBodyVelocity(soundPart)

    spawningPalettes[idx] = false
    return palette
end

local function applyPaletteRagdollPulse(idx, palette, targetRoot, targetHum, currentTime)
    if not palette or not palette:IsDescendantOf(workspace) or not targetRoot then return end
    local soundPart = palette:FindFirstChild("SoundPart")
    if not soundPart or not soundPart:IsA("BasePart") then return end

    for _, v in ipairs(palette:GetDescendants()) do
        if v:IsA("BasePart") then
            pcall(function() v.CanCollide = false end)
        end
    end
    ensurePaletteBodyVelocity(soundPart)
    claimPartOwner(soundPart)

    local ragdolled = targetHum and targetHum:FindFirstChild("Ragdolled")
    local isRagdolled = (ragdolled and ragdolled:IsA("BoolValue") and ragdolled.Value) or false
    local lastRefresh = lastPaletteRefreshTimes[idx] or 0
    local modeChanged = lastAppliedPlankMode[idx] ~= plankOrientationMode

    if modeChanged or (not isRagdolled) or ((currentTime - lastRefresh) >= 0.06) then
        pcall(function()
            local baseCF = targetRoot.CFrame * CFrame.new(0, -1.5, 0)
            if plankOrientationMode == "1. 直式" then
                soundPart.CFrame = baseCF * CFrame.Angles(math.rad(90), 0, 0)
            elseif plankOrientationMode == "2. 橫式" then
                soundPart.CFrame = baseCF * CFrame.Angles(0, math.rad(90), 0)
            else
                soundPart.CFrame = baseCF
            end
            soundPart.AssemblyLinearVelocity = Vector3.zero
            soundPart.AssemblyAngularVelocity = Vector3.zero
            claimPartOwner(soundPart)
        end)
        lastAppliedPlankMode[idx] = plankOrientationMode
        lastPaletteRefreshTimes[idx] = currentTime
    end
end

local function setPlankModeInternal(mode)
    plankOrientationMode = mode
    lastAppliedPlankMode[1] = nil
    lastAppliedPlankMode[2] = nil
end

local function cleanupSingleTarget(targetName)
    if not targetName then return end
    voidTimeTracker[targetName] = nil
    removeGrabLineTimers[targetName] = nil
    lastTeleportTimes[targetName] = nil
    lastSuperKillTimes[targetName] = nil
    lastControlUpdateTimes[targetName] = nil
    targetOriginalPositions[targetName] = nil

    if not isTargetInActiveList(targetName) then
        platformStandTrackedPlayers[targetName] = nil
        local p = aa1:FindFirstChild(targetName)
        if p then
            setTargetFrozenState(p, false)
        end
    end

    for idx, name in ipairs(aa14.aa15_list) do
        if name == targetName then
            lastPaletteRefreshTimes[idx] = nil
            lastAppliedPlankMode[idx] = nil
            anchorPositions[idx] = nil
            if aa72_palettes[idx] then
                safeDestroyPalette(aa72_palettes[idx])
                aa72_palettes[idx] = nil
            end
        end
    end
end

local function cleanupTargetPhysics()
    for idx, palette in pairs(aa72_palettes) do
        if palette then safeDestroyPalette(palette) end
        aa72_palettes[idx] = nil
    end

    unfreezeAllTargets()

    spawningPalettes = {}
    lastPaletteRefreshTimes = {}
    lastAppliedPlankMode = {}
    anchorPositions = {}
    targetOriginalPositions = {}
    voidTimeTracker = {}
    removeGrabLineTimers = {}
    lastTeleportTimes = {}
    lastSuperKillTimes = {}
    lastControlUpdateTimes = {}
    lastPaletteScanTime = 0
    isGrabbingNow = false

    local playersToRelease = {}
    for trackedName in pairs(platformStandTrackedPlayers) do
        playersToRelease[trackedName] = true
    end
    for _, targetName in ipairs(aa14.aa15_list) do
        if targetName then playersToRelease[targetName] = true end
    end

    for targetName in pairs(playersToRelease) do
        platformStandTrackedPlayers[targetName] = nil
        local p = aa1:FindFirstChild(targetName)
        if p then setTargetFrozenState(p, false) end
    end
end

local function destroyPlayerGucci(targetPlayer)
    if not targetPlayer or targetPlayer == aa4 then return false end
    local toysFolder = aa82:FindFirstChild(targetPlayer.Name .. "SpawnedInToys")
    if not toysFolder then return false end

    for _, obj in ipairs(toysFolder:GetChildren()) do
        if obj and obj.Name == "CreatureBlobman" then
            local seat = obj:FindFirstChild("VehicleSeat") or obj:FindFirstChildWhichIsA("VehicleSeat", true)
            local myChar = aa4.Character
            local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
            local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
            if seat and seat:IsA("VehicleSeat") and myHum and myRoot and myRoot:IsA("BasePart") then
                local safeSpot = myRoot.CFrame
                pcall(function()
                    myRoot.CFrame = seat.CFrame
                    myRoot.AssemblyLinearVelocity = Vector3.zero
                    seat:Sit(myHum)
                end)
                task.wait(0.3)

                if myHum.SeatPart == seat then
                    pcall(function() myHum.Sit = false end)
                    task.wait(0.1)
                    pcall(function()
                        if myRoot.Parent then myRoot.CFrame = safeSpot end
                    end)
                    task.wait(0.5)
                    pcall(function()
                        if obj.Parent then obj:Destroy() end
                    end)
                    return true
                else
                    pcall(function()
                        if myRoot.Parent then myRoot.CFrame = safeSpot end
                    end)
                end
            end
        end
    end
    return false
end

local function StartDestroyGucciLoop()
    while destroyGucciActive do
        for _, targetName in ipairs(aa14.aa15_list) do
            if targetName then
                local player = aa1:FindFirstChild(targetName)
                if player and player.Character then
                    destroyPlayerGucci(player)
                end
            end
        end
        task.wait(2)
    end
end

local function RemoveAntiKickFunction()
    local toyNames = { "NinjaKunai", "SpookyCandle1", "ClockAlarm", "FoodDonut", "FoodPlate", "NinjaShuriken", "AntiKick" }
    local setOwner = aa11

    while antiAntiKickActive do
        if not setOwner or not setOwner.Parent then
            local grabEvents = aa2:FindFirstChild("GrabEvents")
            setOwner = grabEvents and grabEvents:FindFirstChild("SetNetworkOwner")
        end

        if not setOwner then
            task.wait(0.15)
        else
            for _, targetName in ipairs(aa14.aa15_list) do
                if targetName then
                    local target = aa1:FindFirstChild(targetName)
                    local spawned = target and aa82:FindFirstChild(target.Name .. "SpawnedInToys")
                    if spawned then
                        for _, toyName in ipairs(toyNames) do
                            local toy = spawned:FindFirstChild(toyName)
                            local part = toy and toy:FindFirstChild("SoundPart")
                            if part and part:IsA("BasePart") then
                                pcall(function() setOwner:FireServer(part, part.CFrame) end)
                                pcall(function()
                                    if hasPartOwner(part) and part.Parent then
                                        part.CFrame = CFrame.new(0, 1000, 0)
                                    end
                                end)
                            end
                        end
                    end
                end
            end
            task.wait(0.05)
        end
    end
end

local aa56 = aa:MakeWindow({ Name = "滅_世腳本👁", HidePremium = true, SaveConfig = false })
local aa57 = aa56:MakeTab({ Name = "功能主頁😈", Icon = "rbxassetid://4483345998" })

aa57:AddDropdown({
    Name = "選擇模式（Mode）",
    Default = "滅世踢 👁",
    Options = { "滅世踢 👁", "擊殺模式 (推至10000格下)" },
    Callback = function(val)
        if val then selectedMode = val end
        cleanupTargetPhysics()
        syncPlatformStandWithTargetList()
    end
})

aa57:AddToggle({
    Name = "無限癱軟 (Infinity PlatformStand)",
    Default = true,
    Callback = function(state)
        infinitePlatformStandToggle = state
        syncPlatformStandWithTargetList()
    end
})

-- 更多列表（支援多選）
local freezeDropdown = aa57:AddDropdown({
    Name = "更多列表（可以多選）",
    Default = "1.一般凍結目標動作",
    Options = FREEZE_OPTIONS,
    MultiSelect = true,
    Callback = function(val)
        for _, opt in ipairs(FREEZE_OPTIONS) do
            selectedFreezeOptions[opt] = false
        end

        if type(val) == "table" then
            for k, v in pairs(val) do
                if type(k) == "string" and selectedFreezeOptions[k] ~= nil then
                    selectedFreezeOptions[k] = (v == true)
                elseif type(v) == "string" and selectedFreezeOptions[v] ~= nil then
                    selectedFreezeOptions[v] = true
                end
            end
        elseif type(val) == "string" and selectedFreezeOptions[val] ~= nil then
            selectedFreezeOptions[val] = true
        end

        if aa6 then
            refreshAllFrozenTargets()
        end
    end
})

aa57:AddDropdown({
    Name = "木板狀態 (Plank Orientation)",
    Default = "3. 原本",
    Options = { "1. 直式", "2. 橫式", "3. 原本" },
    Callback = function(val)
        if val then setPlankModeInternal(val) end
    end
})

aa57:AddToggle({
    Name = "旋轉踢",
    Default = false,
    Callback = function(state)
        spinKickToggle = state
        if spinKickToggle then
            for _, targetName in ipairs(aa14.aa15_list) do
                if targetName and not targetOriginalPositions[targetName] then
                    local tp = aa1:FindFirstChild(targetName)
                    local tr = tp and tp.Character and tp.Character:FindFirstChild("HumanoidRootPart")
                    if tr and tr:IsA("BasePart") then
                        targetOriginalPositions[targetName] = tr.Position
                    end
                end
            end
        end
    end
})

aa57:AddSlider({
    Name = "旋轉範圍",
    Min = 2,
    Max = 50,
    Default = spinKickRadius,
    Color = Color3.fromRGB(220, 40, 40),
    Increment = 1,
    ValueName = "格",
    Callback = function(val) spinKickRadius = val end
})

aa57:AddSlider({
    Name = "旋轉速度",
    Min = 1,
    Max = 25,
    Default = spinKickSpeed,
    Color = Color3.fromRGB(220, 40, 40),
    Increment = 0.5,
    ValueName = "速",
    Callback = function(val) spinKickSpeed = val end
})

aa57:AddToggle({
    Name = "☆ 刪除目標超級防抓 (Anti-Grab / Clear Toys)",
    Default = false,
    Callback = function(state)
        destroyGucciActive = state
        if destroyGucciActive then task.spawn(StartDestroyGucciLoop) end
    end
})

aa57:AddToggle({
    Name = "☆ 刪除目標防踢/食物道具 (Remove Anti-Kick)",
    Default = false,
    Callback = function(state)
        antiAntiKickActive = state
        if antiAntiKickActive then task.spawn(RemoveAntiKickFunction) end
    end
})

local targetDropdowns = {}

local function clearTargetSlot(slotIdx)
    local previousTargetName = aa14.aa15_list[slotIdx]
    aa7_targets[slotIdx] = ""
    aa14.aa15_list[slotIdx] = nil
    if previousTargetName then
        cleanupSingleTarget(previousTargetName)
    end
    syncPlatformStandWithTargetList()
end

for i = 1, 2 do
    targetDropdowns[i] = aa57:AddDropdown({
        Name = "Target Player " .. i,
        Default = "",
        Options = aa18(),
        Callback = function(aa59)
            local previousTargetName = aa14.aa15_list[i]

            if not aa59 or aa59 == "" then
                clearTargetSlot(i)
                return
            end

            if aa7_targets[i] == aa59 then
                if targetDropdowns[i] then
                    pcall(function() targetDropdowns[i]:SetValue("") end)
                end
                clearTargetSlot(i)
                return
            end

            aa7_targets[i] = aa59
            local aa60 = aa21(aa59)
            if aa60 then
                aa14.aa15_list[i] = aa60.Name
                if previousTargetName and previousTargetName ~= aa60.Name then
                    cleanupSingleTarget(previousTargetName)
                end

                local myHRP = aa4.Character and aa4.Character:FindFirstChild("HumanoidRootPart")
                if myHRP and myHRP:IsA("BasePart") then
                    anchorPositions[i] = myHRP.Position
                end

                local tHRP = aa60.Character and aa60.Character:FindFirstChild("HumanoidRootPart")
                if tHRP and tHRP:IsA("BasePart") then
                    targetOriginalPositions[aa60.Name] = tHRP.Position
                end

                syncPlatformStandWithTargetList()

                aa60.CharacterAdded:Connect(function(newChar)
                    cleanupSingleTarget(aa60.Name)
                    task.wait(0.2)
                    local newHRP = newChar and newChar:FindFirstChild("HumanoidRootPart")
                    if newHRP and newHRP:IsA("BasePart") then
                        targetOriginalPositions[aa60.Name] = newHRP.Position
                    end
                    if aa6 and isTargetInActiveList(aa60.Name) then
                        setTargetFrozenState(aa60, true)
                    end
                    task.wait(0.3)
                    if aa6 and aa14.aa15_list[i] == aa60.Name then
                        task.spawn(goToTargetAndGrab, aa60, i)
                    end
                end)
            else
                clearTargetSlot(i)
            end
        end
    })
end

aa57:AddToggle({
    Name = "開啟功能 (Execute)",
    Default = false,
    Callback = function(aa61)
        aa6 = aa61
        aa12.aa13 = aa61

        cleanupTargetPhysics()

        if aa6 then
            syncPlatformStandWithTargetList()

            local initHRP = aa4.Character and aa4.Character:FindFirstChild("HumanoidRootPart")
            if initHRP and initHRP:IsA("BasePart") then
                anchorPositions[1] = initHRP.Position
                anchorPositions[2] = initHRP.Position
            end

            for _, tName in ipairs(aa14.aa15_list) do
                if tName then
                    local tp = aa1:FindFirstChild(tName)
                    local tr = tp and tp.Character and tp.Character:FindFirstChild("HumanoidRootPart")
                    if tr and tr:IsA("BasePart") then
                        targetOriginalPositions[tName] = tr.Position
                    end
                end
            end

            if aa16["MainLoop"] then
                aa16["MainLoop"]:Disconnect()
                aa16["MainLoop"] = nil
            end

            aa16["MainLoop"] = aa3.RenderStepped:Connect(function(dt)
                if not aa6 then return end

                local aa63 = aa4.Character
                local aa64 = aa63 and aa63:FindFirstChild("HumanoidRootPart")
                if not aa64 or not aa64:IsA("BasePart") then return end

                local currentTime = tick()
                local freezeLevel = getFreezeLevel()

                -- 單一迴圈依勾選的凍結等級同步狀態與關節/速度鎖定
                for target in pairs(frozenTargets) do
                    if isTargetValid(target) then
                        local char = target.Character
                        local hum = char and char:FindFirstChildOfClass("Humanoid")
                        if hum then
                            pcall(function()
                                if infinitePlatformStandToggle then
                                    hum.PlatformStand = true
                                end
                                hum.Sit = true
                                hum.WalkSpeed = 0
                                hum.JumpPower = 0
                                hum.JumpHeight = 0
                                hum.AutoRotate = false
                            end)
                            stopAnimatorTracks(hum:FindFirstChildOfClass("Animator"), 0)
                        end
                        if char and freezeLevel >= 2 then
                            for _, desc in ipairs(char:GetDescendants()) do
                                sanitizeCharacterDescendant(desc, freezeLevel >= 3, true, true, freezeLevel >= 2)
                            end
                        end
                    else
                        setTargetFrozenState(target, false)
                    end
                end

                for idx, targetName in ipairs(aa14.aa15_list) do
                    if targetName then
                        if not isGrabbingNow and not anchorPositions[idx] then
                            anchorPositions[idx] = aa64.Position
                        end

                        local targetPlayer = aa1:FindFirstChild(targetName)
                        local targetChar = targetPlayer and targetPlayer.Character
                        local aa66 = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
                        local targetHum = targetChar and targetChar:FindFirstChildOfClass("Humanoid")

                        if aa66 and aa66:IsA("BasePart") and targetHum and targetHum.Health > 0 then
                            if not targetOriginalPositions[targetName] then
                                targetOriginalPositions[targetName] = aa66.Position
                            end

                            if not frozenTargets[targetPlayer] then
                                setTargetFrozenState(targetPlayer, true)
                            end
                            claimPartOwner(aa66)

                            -- 持續檢測目標是否遠離原位，遠離則瞬移至身後抓一下再回原位
                            checkTargetDriftAndGrab(targetPlayer, aa66, idx, currentTime)

                            if not removeGrabLineTimers[targetName] or (currentTime - removeGrabLineTimers[targetName] >= 0.05) then
                                removeGrabLines(targetChar)
                                removeGrabLineTimers[targetName] = currentTime
                            end

                            local lastCtrl = lastControlUpdateTimes[targetName] or 0
                            if (currentTime - lastCtrl) >= 0.02 then
                                lastControlUpdateTimes[targetName] = currentTime

                                if spinKickToggle then
                                    local origPos = targetOriginalPositions[targetName] or aa66.Position
                                    local nearOriginal = ((Vector3.new(aa66.Position.X, origPos.Y, aa66.Position.Z) - Vector3.new(origPos.X, origPos.Y, origPos.Z)).Magnitude <= 25)
                                        and (math.abs(aa66.Position.Y - origPos.Y) <= 20)

                                    if nearOriginal then
                                        local aboveOrigPos = Vector3.new(origPos.X, origPos.Y + 12, origPos.Z)
                                        local bv = getOrCreateBodyVelocity(aa66, "SuctionBodyVelocity")
                                        if bv then
                                            pcall(function() bv.Velocity = (aboveOrigPos - aa66.Position) * 12 end)
                                        end
                                        getOrCreateFaceGyro(aa66, aa66.Position + aa64.CFrame.LookVector)

                                        local horizDist = (Vector3.new(aa66.Position.X, aboveOrigPos.Y, aa66.Position.Z) - Vector3.new(aboveOrigPos.X, aboveOrigPos.Y, aboveOrigPos.Z)).Magnitude
                                        if horizDist <= 2.5 and math.abs(aa66.Position.Y - aboveOrigPos.Y) <= 2.5 then
                                            spinKickAngle = (spinKickAngle + spinKickSpeed * (dt or 0.016)) % (math.pi * 2)
                                            local orbitPos = aboveOrigPos + Vector3.new(
                                                math.cos(spinKickAngle) * spinKickRadius,
                                                0,
                                                math.sin(spinKickAngle) * spinKickRadius
                                            )
                                            pcall(function()
                                                aa64.AssemblyLinearVelocity = Vector3.zero
                                                aa64.AssemblyAngularVelocity = Vector3.zero
                                                aa64.CFrame = CFrame.lookAt(orbitPos, Vector3.new(aboveOrigPos.X, orbitPos.Y, aboveOrigPos.Z))
                                            end)
                                        end
                                    end
                                elseif selectedMode == "擊殺模式 (推至10000格下)" then
                                    local gyro = aa66:FindFirstChild("FaceGyro")
                                    if gyro then pcall(function() gyro:Destroy() end) end
                                    local bv = aa66:FindFirstChild("SuctionBodyVelocity")
                                    if bv then pcall(function() bv:Destroy() end) end

                                    if aa66.Position.Y > (SUPER_KILL_VOID_Y / 2) then
                                        local lastKill = lastSuperKillTimes[targetName] or 0
                                        if not isGrabbingNow and (currentTime - lastKill) >= SUPER_KILL_COOLDOWN then
                                            lastSuperKillTimes[targetName] = currentTime
                                            task.spawn(executeSuperKillSequence, targetPlayer, idx)
                                        end
                                    else
                                        -- 目標已在下方時快速刪線並保持速度歸零
                                        removeGrabLines(targetChar)
                                        pcall(function()
                                            aa66.AssemblyLinearVelocity = Vector3.zero
                                            aa66.AssemblyAngularVelocity = Vector3.zero
                                        end)
                                    end
                                else
                                    voidTimeTracker[targetName] = nil
                                    local bv = getOrCreateBodyVelocity(aa66, "SuctionBodyVelocity")
                                    local offset = Vector3.new(0, 20, 0)
                                    if plankOrientationMode == "1. 直式" then
                                        offset = (idx == 1) and Vector3.new(2, 20, 0) or Vector3.new(-2, 20, 0)
                                    elseif plankOrientationMode == "2. 橫式" then
                                        offset = (idx == 1) and Vector3.new(0, 20, 2) or Vector3.new(0, 20, -2)
                                    end
                                    if bv then
                                        pcall(function() bv.Velocity = ((aa64.Position + offset) - aa66.Position) * 10 end)
                                    end
                                    getOrCreateFaceGyro(aa66, aa66.Position + aa64.CFrame.LookVector)
                                end
                            end
                        end
                    end
                end
            end)

            if aa16["aa73"] then
                aa16["aa73"]:Disconnect()
                aa16["aa73"] = nil
            end

            aa16["aa73"] = aa3.RenderStepped:Connect(function()
                if not aa12.aa13 then return end
                local currentTime = tick()
                if (currentTime - lastPaletteScanTime) < 0.03 then return end
                lastPaletteScanTime = currentTime

                for idx, targetName in ipairs(aa14.aa15_list) do
                    local targetPlayer = targetName and aa1:FindFirstChild(targetName)
                    local targetChar = targetPlayer and targetPlayer.Character
                    local hrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
                    local hum = targetChar and targetChar:FindFirstChildOfClass("Humanoid")

                    if not targetName or not hrp or not hrp:IsA("BasePart") or not hum or hum.Health <= 0 then
                        lastPaletteRefreshTimes[idx] = nil
                        lastAppliedPlankMode[idx] = nil
                        if aa72_palettes[idx] then
                            safeDestroyPalette(aa72_palettes[idx])
                            aa72_palettes[idx] = nil
                        end
                    else
                        local palette = aa72_palettes[idx]
                        if not spawningPalettes[idx] and (not palette or not palette:IsDescendantOf(workspace)) then
                            task.spawn(function()
                                local newPalette = spawnKickPalette(idx)
                                if newPalette then aa72_palettes[idx] = newPalette end
                            end)
                        end
                        applyPaletteRagdollPulse(idx, aa72_palettes[idx], hrp, hum, currentTime)
                    end
                end
            end)
        else
            spinKickToggle = false
            setPlankModeInternal("3. 原本")
            for key, conn in pairs(aa16) do
                if conn then pcall(function() conn:Disconnect() end) end
                aa16[key] = nil
            end
            cleanupTargetPhysics()
        end
    end
})

aa57:AddToggle({
    Name = "召喚的木板漸變色",
    Default = false,
    Callback = function(state)
        aa72_rainbowToggle = state
        if aa72_rainbowToggle then
            task.spawn(function()
                local hue = 0
                while aa72_rainbowToggle do
                    hue = (hue + 0.01) % 1
                    local rainbowColor = Color3.fromHSV(hue, 1, 1)
                    for _, palette in pairs(aa72_palettes) do
                        if palette and palette:IsDescendantOf(workspace) then
                            for _, part in ipairs(palette:GetDescendants()) do
                                if part:IsA("BasePart") then
                                    pcall(function() part.Color = rainbowColor end)
                                end
                            end
                        end
                    end
                    task.wait(0.05)
                end
            end)
        end
    end
})

aa57:AddButton({
    Name = "保存數據 (Save Config)",
    Callback = function()
        pcall(function()
            local configData = {
                Targets = aa7_targets,
                Rainbow = aa72_rainbowToggle,
                Mode = selectedMode,
                InfiniteStand = infinitePlatformStandToggle,
                FreezeOptions = selectedFreezeOptions,
                AntiGrab = destroyGucciActive,
                AntiKick = antiAntiKickActive,
                PlankOrientation = plankOrientationMode,
                SpinKick = spinKickToggle,
                SpinRadius = spinKickRadius,
                SpinSpeed = spinKickSpeed
            }
            if type(writefile) == "function" then
                writefile(CONFIG_FILE, HttpService:JSONEncode(configData))
                aa:MakeNotification({
                    Name = "保存成功",
                    Content = "已成功將設定儲存至本地檔案！",
                    Image = "rbxassetid://4483345998",
                    Time = 3
                })
            else
                aa:MakeNotification({
                    Name = "無法保存",
                    Content = "目前執行器不支援 writefile。",
                    Image = "rbxassetid://4483345998",
                    Time = 3
                })
            end
        end)
    end
})

local function aa79()
    local now = tick()
    if (now - lastPlayerRefreshTime) < 0.5 then return end
    lastPlayerRefreshTime = now

    local options = aa18()
    for i = 1, 2 do
        if targetDropdowns[i] then
            pcall(function() targetDropdowns[i]:Refresh(options, true) end)
        end
        if aa14.aa15_list[i] and not aa1:FindFirstChild(aa14.aa15_list[i]) then
            clearTargetSlot(i)
            if targetDropdowns[i] then
                pcall(function() targetDropdowns[i]:SetValue("") end)
            end
        end
    end
    syncPlatformStandWithTargetList()
end

aa1.PlayerAdded:Connect(function(newPlayer)
    if not newPlayer then return end
    task.wait(0.5)
    aa79()
    newPlayer.CharacterAdded:Connect(function()
        task.wait(0.5)
        aa79()
    end)
end)

for _, p in ipairs(aa1:GetPlayers()) do
    if p then
        p.CharacterAdded:Connect(function()
            task.wait(0.5)
            aa79()
        end)
    end
end

aa1.PlayerRemoving:Connect(function(removingPlayer)
    if removingPlayer then cleanupSingleTarget(removingPlayer.Name) end
    task.wait(0.2)
    aa79()
end)

aa:Init()

-- 立即套用血紅主題
task.spawn(function()
    pcall(function()
        local coreGui = game:GetService("CoreGui")
        if not coreGui then return end
        for _, gui in ipairs(coreGui:GetChildren()) do
            if gui:IsA("ScreenGui") then
                for _, obj in ipairs(gui:GetDescendants()) do
                    if obj:IsA("Frame") or obj:IsA("ScrollingFrame") then
                        obj.BackgroundColor3 = (obj.AbsoluteSize.X > 300)
                            and Color3.fromRGB(20, 8, 8)
                            or Color3.fromRGB(35, 12, 12)
                    elseif obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
                        obj.TextColor3 = Color3.fromRGB(255, 230, 230)
                    elseif obj:IsA("UIStroke") then
                        obj.Color = Color3.fromRGB(180, 30, 30)
                    end
                end
            end
        end
    end)
end)
-- =========================================================================
-- 【角色設定分頁】模組化封包重構 + 踢出檢測 + 多重黑洞特效 (後續選項複用前4個特效ID + 獨特色彩配置)
-- 請手動貼在原腳本 aa:Init() 的上方
-- =========================================================================

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local LogService = game:GetService("LogService")

local localPlayer = Players.LocalPlayer

-- 創建單一分頁：角色設定
local tabCharacter = aa56:MakeTab({Name = "角色設定 👤", Icon = "rbxassetid://4483345998"})

-- 預設定義與數值變數
local fileName = "CharacterSettingsConfig.json"

local config = {
    speedValue = 16,
    speedType = "直接改",
    speedActive = false,
    
    jumpValue = 50,
    jumpActive = false,
    
    multiJumpActive = false,
    multiJumpType = "普通連跳",
    
    noclipActive = false,
    
    unlockCameraActive = false,
    maxZoomDistance = 400,
    
    glideActive = false,
    glideSpeed = 50,
    glideMode = "一般斜飛",
    
    ragdollActive = false,
    
    spinActive = false,
    spinSpeed = 50,
    
    autoLoad = false,
    
    -- 黑洞特效設定
    bhVisualsActive = true,
    bhSelectedAsset = "rbxassetid://15601115261",
    bhGlow = 5,
    bhSpin = 100,
    bhOpacity = 0.5
}

-- 讀取保存檔案
local function loadConfig()
    if isfile and isfile(fileName) then
        pcall(function()
            local raw = readfile(fileName)
            local data = HttpService:JSONDecode(raw)
            for k, v in pairs(data) do
                config[k] = v
            end
        end)
    end
end

-- 寫入保存檔案
local function saveConfig()
    if writefile then
        pcall(function()
            writefile(fileName, HttpService:JSONEncode(config))
        end)
    end
end

-- 初始化讀取設定
loadConfig()

-- 執行與連接控制變數
local flyConnection
local noclipConnection
local cameraConnection
local spinConnection
local ragdollConnection

-- 癱軟備份儲存表
local ragdollConstraints = {}

local function applyRagdoll(enable)
    local char = localPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    
    if enable then
        if hum then
            hum.RequiresNeck = false
            hum:ChangeState(Enum.HumanoidStateType.Physics)
        end
        
        for _, desc in ipairs(char:GetDescendants()) do
            if desc:IsA("Motor6D") and desc.Name ~= "Neck" and desc.Name ~= "RootJoint" then
                local socket = Instance.new("BallSocketConstraint")
                local a0 = Instance.new("Attachment")
                local a1 = Instance.new("Attachment")
                
                a0.CFrame = desc.C0
                a1.CFrame = desc.C1
                a0.Parent = desc.Part0
                a1.Parent = desc.Part1
                
                socket.Attachment0 = a0
                socket.Attachment1 = a1
                socket.LimitsEnabled = true
                socket.TwistLimitsEnabled = true
                socket.Parent = desc.Part0
                
                desc.Enabled = false
                
                table.insert(ragdollConstraints, {motor = desc, a0 = a0, a1 = a1, socket = socket})
            end
        end
        
        ragdollConnection = RunService.Stepped:Connect(function()
            if not config.ragdollActive then
                if ragdollConnection then ragdollConnection:Disconnect() end
                return
            end
            if hum and hum:GetState() ~= Enum.HumanoidStateType.Physics then
                hum:ChangeState(Enum.HumanoidStateType.Physics)
            end
        end)
    else
        if ragdollConnection then
            ragdollConnection:Disconnect()
            ragdollConnection = nil
        end
        
        for _, item in ipairs(ragdollConstraints) do
            if item.motor then item.motor.Enabled = true end
            if item.a0 then item.a0:Destroy() end
            if item.a1 then item.a1:Destroy() end
            if item.socket then item.socket:Destroy() end
        end
        ragdollConstraints = {}
        
        if hum then
            hum.RequiresNeck = true
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
    end
end

-- ==================== 0. 設定保存/自動載入模組 ====================

tabCharacter:AddToggle({
    Name = "開啟自動載入數值與開關 (Auto Load)",
    Default = config.autoLoad,
    Callback = function(state)
        config.autoLoad = state
        saveConfig()
    end
})

tabCharacter:AddButton({
    Name = "💾 保存當前設定與開關狀態",
    Callback = function()
        saveConfig()
    end
})

-- ==================== 1. 速度功能 ====================

tabCharacter:AddToggle({
    Name = "開啟自定義速度",
    Default = config.autoLoad and config.speedActive or false,
    Callback = function(state)
        config.speedActive = state
        task.spawn(function()
            while config.speedActive do
                local char = localPlayer.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                
                if hum and hrp then
                    if config.speedType == "直接改" then
                        if hum.WalkSpeed ~= config.speedValue then
                            hum.WalkSpeed = config.speedValue
                        end
                    elseif config.speedType == "定位移動" then
                        if hum.MoveDirection.Magnitude > 0 then
                            hrp.CFrame = hrp.CFrame + (hum.MoveDirection * (config.speedValue / 50))
                        end
                    end
                end
                RunService.Heartbeat:Wait()
            end
            local char = localPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then hum.WalkSpeed = 16 end
        end)
    end
})

tabCharacter:AddTextbox({
    Name = "速度數值",
    Default = tostring(config.speedValue),
    TextDisappear = false,
    Callback = function(value)
        local num = tonumber(value)
        if num then config.speedValue = num end
    end
})

tabCharacter:AddDropdown({
    Name = "速度類型",
    Default = config.speedType,
    Options = {"直接改", "定位移動"},
    Callback = function(option) config.speedType = option end
})

-- ==================== 2. 跳躍功能 ====================

tabCharacter:AddToggle({
    Name = "開啟自定義跳躍",
    Default = config.autoLoad and config.jumpActive or false,
    Callback = function(state)
        config.jumpActive = state
        task.spawn(function()
            while config.jumpActive do
                local char = localPlayer.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hum then
                    hum.UseJumpPower = true
                    if hum.JumpPower ~= config.jumpValue then
                        hum.JumpPower = config.jumpValue
                    end
                end
                RunService.Heartbeat:Wait()
            end
            local char = localPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then hum.JumpPower = 50 end
        end)
    end
})

tabCharacter:AddTextbox({
    Name = "跳躍高度數值",
    Default = tostring(config.jumpValue),
    TextDisappear = false,
    Callback = function(value)
        local num = tonumber(value)
        if num then config.jumpValue = num end
    end
})

-- ==================== 3. 多重跳躍功能 ====================

tabCharacter:AddToggle({
    Name = "開啟多重跳躍",
    Default = config.autoLoad and config.multiJumpActive or false,
    Callback = function(state) config.multiJumpActive = state end
})

tabCharacter:AddDropdown({
    Name = "多重跳躍種類",
    Default = config.multiJumpType,
    Options = {"普通連跳", "帶緩降"},
    Callback = function(option) config.multiJumpType = option end
})

UserInputService.JumpRequest:Connect(function()
    if not config.multiJumpActive then return end
    local char = localPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    
    if hum and hrp then
        if hum:GetState() == Enum.HumanoidStateType.Freefall then
            if config.multiJumpType == "普通連跳" then
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
            elseif config.multiJumpType == "帶緩降" then
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
                hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, 35, hrp.AssemblyLinearVelocity.Z)
            end
        end
    end
end)

-- ==================== 4. 角色癱軟功能 (Ragdoll) ====================

tabCharacter:AddToggle({
    Name = "開啟角色癱軟 (Ragdoll)",
    Default = config.autoLoad and config.ragdollActive or false,
    Callback = function(state)
        config.ragdollActive = state
        applyRagdoll(config.ragdollActive)
    end
})

-- ==================== 5. 角色自轉功能 (Spin) ====================

tabCharacter:AddToggle({
    Name = "開啟角色自轉 (Spin)",
    Default = config.autoLoad and config.spinActive or false,
    Callback = function(state)
        config.spinActive = state
        if config.spinActive then
            spinConnection = RunService.RenderStepped:Connect(function()
                if not config.spinActive then
                    if spinConnection then spinConnection:Disconnect() end
                    return
                end
                local char = localPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hrp then
                    hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(config.spinSpeed), 0)
                end
            end)
        else
            if spinConnection then spinConnection:Disconnect() spinConnection = nil end
        end
    end
})

tabCharacter:AddTextbox({
    Name = "自轉速度數值",
    Default = tostring(config.spinSpeed),
    TextDisappear = false,
    Callback = function(value)
        local num = tonumber(value)
        if num then config.spinSpeed = num end
    end
})

-- ==================== 6. 穿牆功能 (Noclip) ====================

tabCharacter:AddToggle({
    Name = "開啟穿牆 (Noclip)",
    Default = config.autoLoad and config.noclipActive or false,
    Callback = function(state)
        config.noclipActive = state
        if config.noclipActive then
            noclipConnection = RunService.Stepped:Connect(function()
                if not config.noclipActive then
                    if noclipConnection then noclipConnection:Disconnect() end
                    return
                end
                local char = localPlayer.Character
                if char then
                    for _, part in ipairs(char:GetDescendants()) do
                        if part:IsA("BasePart") and part.CanCollide then
                            part.CanCollide = false
                        end
                    end
                end
            end)
        else
            if noclipConnection then noclipConnection:Disconnect() noclipConnection = nil end
        end
    end
})

-- ==================== 7. 第三視角強行解鎖 ====================

tabCharacter:AddToggle({
    Name = "第三視角強行解鎖 (Unlock Third Person)",
    Default = config.autoLoad and config.unlockCameraActive or false,
    Callback = function(state)
        config.unlockCameraActive = state
        if config.unlockCameraActive then
            cameraConnection = RunService.RenderStepped:Connect(function()
                if not config.unlockCameraActive then
                    if cameraConnection then cameraConnection:Disconnect() end
                    return
                end
                localPlayer.CameraMaxZoomDistance = config.maxZoomDistance
                localPlayer.CameraMinZoomDistance = 0.5
                if localPlayer.CameraMode == Enum.CameraMode.LockFirstPerson then
                    localPlayer.CameraMode = Enum.CameraMode.Classic
                end
            end)
        else
            if cameraConnection then cameraConnection:Disconnect() cameraConnection = nil end
            localPlayer.CameraMaxZoomDistance = 128
        end
    end
})

tabCharacter:AddTextbox({
    Name = "解鎖視角最大距離",
    Default = tostring(config.maxZoomDistance),
    TextDisappear = false,
    Callback = function(value)
        local num = tonumber(value)
        if num then 
            config.maxZoomDistance = num
            if config.unlockCameraActive then localPlayer.CameraMaxZoomDistance = config.maxZoomDistance end
        end
    end
})

-- ==================== 8. 完全指向斜飛 (Glide/Fly) ====================

tabCharacter:AddToggle({
    Name = "開啟斜飛 (Glide/Fly)",
    Default = config.autoLoad and config.glideActive or false,
    Callback = function(state)
        config.glideActive = state
        local char = localPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        
        if config.glideActive and hrp and hum then
            if config.glideMode == "一般斜飛" then hum:ChangeState(Enum.HumanoidStateType.Swimming) end
            
            flyConnection = RunService.RenderStepped:Connect(function()
                if not config.glideActive or not hrp or not hum then
                    if flyConnection then flyConnection:Disconnect() end
                    return
                end
                
                local camera = Workspace.CurrentCamera
                local camCF = camera.CFrame
                local relativeMove = Vector3.zero
                
                if UserInputService:IsKeyDown(Enum.KeyCode.W) then relativeMove = relativeMove + Vector3.new(0, 0, -1) end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then relativeMove = relativeMove + Vector3.new(0, 0, 1) end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then relativeMove = relativeMove + Vector3.new(-1, 0, 0) end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then relativeMove = relativeMove + Vector3.new(1, 0, 0) end
                
                if hum.MoveDirection.Magnitude > 0 and relativeMove.Magnitude == 0 then
                    local lookDir = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z).Unit
                    local rightDir = Vector3.new(camCF.RightVector.X, 0, camCF.RightVector.Z).Unit
                    local joystickMove = hum.MoveDirection
                    relativeMove = Vector3.new(joystickMove:Dot(rightDir), 0, -joystickMove:Dot(lookDir))
                end
                
                if relativeMove.Magnitude > 0 then
                    hrp.AssemblyLinearVelocity = camCF:VectorToWorldSpace(relativeMove.Unit) * config.glideSpeed
                else
                    hrp.AssemblyLinearVelocity = Vector3.zero
                end
                
                if config.glideMode == "一般斜飛" then
                    hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + camCF.LookVector)
                elseif config.glideMode == "直立斜飛" then
                    local flatLook = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z)
                    if flatLook.Magnitude > 0 then hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + flatLook.Unit) end
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    hum:ChangeState(Enum.HumanoidStateType.None)
                end
            end)
        else
            if flyConnection then flyConnection:Disconnect() flyConnection = nil end
            if hum then hum:ChangeState(Enum.HumanoidStateType.GettingUp) end
            if hrp then hrp.AssemblyLinearVelocity = Vector3.zero hrp.AssemblyAngularVelocity = Vector3.zero end
        end
    end
})

tabCharacter:AddTextbox({
    Name = "斜飛速度數值",
    Default = tostring(config.glideSpeed),
    TextDisappear = false,
    Callback = function(value)
        local num = tonumber(value)
        if num then config.glideSpeed = num end
    end
})

tabCharacter:AddDropdown({
    Name = "斜飛模式",
    Default = config.glideMode,
    Options = {"一般斜飛", "直立斜飛"},
    Callback = function(option)
        config.glideMode = option
        local char = localPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if config.glideActive and hum and config.glideMode == "一般斜飛" then
            hum:ChangeState(Enum.HumanoidStateType.Swimming)
        end
    end
})

tabCharacter:AddLabel("注意：斜飛需開啟 防抓（巨人版的）")

-- ==================== 9. 踢出檢測與模組化黑洞特效系統 (後續選項複用前4個特效架構與ID，並自定義色彩) ====================

local kickedCount = 0
local lastKickedName = "無"

tabCharacter:AddLabel("--- 踢出檢測系統 ---")
local kickStatusLabel = tabCharacter:AddLabel("累計偵測踢出次數: 0 | 最近被踢玩家: 無")

task.spawn(function()
    while true do
        task.wait(0.5)
        pcall(function()
            kickStatusLabel:Set("累計偵測踢出次數: " .. tostring(kickedCount) .. " | 最近被踢玩家: " .. tostring(lastKickedName))
        end)
    end
end)

-- 封包：統一的黑洞物件目標辨識與踢出判定
local function checkAndRecordKick(objName, obj)
    local nameLower = objName:lower()
    local kickObjectNames = {
        ["blackholekick"] = true,
        ["blackholekicktweens(old)"] = true,
        ["blackholekicktweens"] = true,
        ["jhole"] = true,
        ["blackhole"] = true,
        ["black_hole"] = true,
        ["voidhole"] = true,
        ["singularity"] = true,
    }
    
    if kickObjectNames[nameLower] then
        kickedCount = kickedCount + 1
        
        local creatorValue = obj:FindFirstChild("Target") or obj:FindFirstChild("Player") or obj:FindFirstChildOfClass("ObjectValue")
        if creatorValue and creatorValue:IsA("ObjectValue") and creatorValue.Value then
            lastKickedName = creatorValue.Value.Name
            return true
        end
        
        for _, plr in pairs(Players:GetPlayers()) do
            if plr ~= localPlayer and plr.Character then
                if not plr.Character:FindFirstChild("HumanoidRootPart") or plr.Character.Parent == nil then
                    lastKickedName = plr.Name
                    return true
                end
            end
        end

        local logs = LogService:GetLogHistory()
        for i = #logs, 1, -1 do
            local msg = logs[i].Message:lower()
            if msg:find("kick") or msg:find("disconnect") or msg:find("lost connection") then
                for _, plr in pairs(Players:GetPlayers()) do
                    if msg:find(plr.Name:lower()) and plr ~= localPlayer then
                        lastKickedName = plr.Name
                        return true
                    end
                end
            end
        end
    end
    return false
end

Workspace.ChildAdded:Connect(function(child)
    checkAndRecordKick(child.Name, child)
end)

-- 封包化黑洞特效模組 (後續 7 個選項完整複用前 4 個實測穩定的特效模型 ID，僅配置各自獨特的色彩方案)
do
    local BHVisuals = {
        ActiveClones = {},
        Enabled = config.autoLoad and config.bhVisualsActive or true,
        Assets = {
            ["Void Blackhole"]          = "rbxassetid://15601115261", -- 1. 原版ID
            ["綠光特效"]                = "rbxassetid://13481688755", -- 2. 原版ID
            ["銀河特效"]                = "rbxassetid://76490441012398", -- 3. 原版ID
            ["煙霧特效"]                = "rbxassetid://9528329581",  -- 4. 原版ID
            ["電影黑洞（黑黃色）"]      = "rbxassetid://15601115261",  -- 5. 複用第1個ID
            ["超級曜班"]                = "rbxassetid://13481688755",  -- 6. 複用第2個ID
            ["電影黑洞（白黑色）"]      = "rbxassetid://76490441012398", -- 7. 複用第3個ID
            ["電音黑洞（閃電）"]        = "rbxassetid://9528329581",  -- 8. 複用第4個ID
            ["藍光黑洞"]                = "rbxassetid://15601115261",  -- 9. 複用第1個ID
            ["死亡黑洞"]                = "rbxassetid://13481688755",  -- 10. 複用第2個ID
            ["殺物黑洞"]                = "rbxassetid://76490441012398"   -- 11. 複用第3個ID
        },
        Colors = {
            ["Void Blackhole"]          = Color3.fromRGB(0, 255, 255),
            ["綠光特效"]                = Color3.fromRGB(0, 255, 64),
            ["銀河特效"]                = Color3.fromRGB(180, 0, 255),
            ["煙霧特效"]                = Color3.fromRGB(200, 200, 200),
            ["電影黑洞（黑黃色）"]      = Color3.fromRGB(255, 180, 0),
            ["超級曜班"]                = Color3.fromRGB(255, 80, 0),
            ["電影黑洞（白黑色）"]      = Color3.fromRGB(255, 255, 255),
            ["電音黑洞（閃電）"]        = Color3.fromRGB(0, 240, 255),
            ["藍光黑洞"]                = Color3.fromRGB(0, 80, 255),
            ["死亡黑洞"]                = Color3.fromRGB(120, 0, 220),
            ["殺物黑洞"]                = Color3.fromRGB(255, 0, 30)
        },
        Config = {
            SelectedName = "Void Blackhole",
            SelectedAsset = config.bhSelectedAsset,
            Glow = config.bhGlow,
            Spin = config.bhSpin,
            Opacity = config.bhOpacity,
            CurrentColor = Color3.fromRGB(0, 255, 255)
        }
    }

    function BHVisuals:CleanModel(model)
        for _, v in ipairs(model:GetDescendants()) do
            if v:IsA("Decal") or v:IsA("Texture") or v:IsA("SurfaceGui") then
                v:Destroy()
            elseif v:IsA("BasePart") then
                v.Anchored, v.CanCollide, v.CanTouch, v.CanQuery = true, false, false, false
            end
        end
    end

    function BHVisuals:ApplySettings(clone)
        local color = self.Config.CurrentColor
        
        local seq = ColorSequence.new({
            ColorSequenceKeypoint.new(0, color),
            ColorSequenceKeypoint.new(0.5, color),
            ColorSequenceKeypoint.new(1, Color3.new(color.R * 0.3, color.G * 0.3, color.B * 0.3))
        })

        for _, v in ipairs(clone:GetDescendants()) do
            if v:IsA("ParticleEmitter") then
                v.Color = seq
                v.Brightness = self.Config.Glow * 4
                v.RotSpeed = NumberRange.new(self.Config.Spin * 0.5, self.Config.Spin)
                v.Enabled = true
            elseif v:IsA("BasePart") then
                v.Material = Enum.Material.Neon
                v.Color = color
                v.Transparency = self.Config.Opacity
            elseif v:IsA("Light") or v:IsA("PointLight") or v:IsA("SurfaceLight") then
                v.Color = color
                v.Brightness = 15
            end
        end
    end

    -- 封包核心：特效附加與跟隨
    function BHVisuals:Hook(obj)
        if not self.Enabled or self.ActiveClones[obj] then return end
        local hole = obj:FindFirstChild("Hole") or obj
        if not hole then return end

        if obj:FindFirstChild("Hole") then hole.Transparency = 1 end
        local ok, template = pcall(function() return game:GetObjects(self.Config.SelectedAsset)[1] end)
        if not ok or not template then return end

        local clone = template:Clone()
        self:CleanModel(clone)
        clone.Parent = obj
        self:ApplySettings(clone)
        self.ActiveClones[obj] = clone

        task.spawn(function()
            while obj.Parent and self.Enabled do
                local targetCF = (obj:FindFirstChild("Hole") and obj.Hole.CFrame) or (obj:IsA("BasePart") and obj.CFrame) or CFrame.new()
                if clone:IsA("Model") then 
                    clone:PivotTo(targetCF) 
                elseif clone:IsA("BasePart") then 
                    clone.CFrame = targetCF 
                end
                task.wait()
            end
            if clone then clone:Destroy() end
            self.ActiveClones[obj] = nil
        end)
    end

    function BHVisuals:RefreshAll()
        for obj, oldClone in pairs(self.ActiveClones) do
            pcall(function() oldClone:Destroy() end)
            self.ActiveClones[obj] = nil
            self:Hook(obj)
        end
    end

    -- 前方生成 4 秒黑洞特效實體
    function BHVisuals:SpawnPreviewEffect()
        local char = localPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end

        task.spawn(function()
            local ok, template = pcall(function() return game:GetObjects(self.Config.SelectedAsset)[1] end)
            if not ok or not template then return end

            local previewPart = Instance.new("Part")
            previewPart.Size = Vector3.new(3, 3, 3)
            previewPart.Transparency = 1
            previewPart.Anchored = true
            previewPart.CanCollide = false
            previewPart.CFrame = hrp.CFrame + (hrp.CFrame.LookVector * 8) + Vector3.new(0, 2, 0)
            previewPart.Parent = Workspace

            local clone = template:Clone()
            self:CleanModel(clone)
            clone.Parent = previewPart
            self:ApplySettings(clone)

            local startTime = tick()
            while tick() - startTime < 4 do
                if previewPart and clone then
                    if clone:IsA("Model") then 
                        clone:PivotTo(previewPart.CFrame) 
                    elseif clone:IsA("BasePart") then 
                        clone.CFrame = previewPart.CFrame 
                    end
                end
                task.wait()
            end

            if clone then clone:Destroy() end
            if previewPart then previewPart:Destroy() end
        end)
    end

    -- UI 控制項
    tabCharacter:AddLabel("--- 黑洞特效自定義 ---")
    
    tabCharacter:AddToggle({
        Name = "開啟黑洞炫彩特效",
        Default = BHVisuals.Enabled,
        Callback = function(state)
            BHVisuals.Enabled = state
            config.bhVisualsActive = state
            saveConfig()
            if not state then
                for obj, clone in pairs(BHVisuals.ActiveClones) do
                    if clone then clone:Destroy() end
                end
                BHVisuals.ActiveClones = {}
            end
        end
    })

    tabCharacter:AddDropdown({
        Name = "黑洞特效風格選擇",
        Default = "Void Blackhole",
        Options = {
            "Void Blackhole", 
            "綠光特效", 
            "銀河特效", 
            "煙霧特效",
            "電影黑洞（黑黃色）",
            "超級曜班",
            "電影黑洞（白黑色）",
            "電音黑洞（閃電）",
            "藍光黑洞",
            "死亡黑洞",
            "殺物黑洞"
        },
        Callback = function(option)
            if BHVisuals.Assets[option] then
                BHVisuals.Config.SelectedName = option
                BHVisuals.Config.SelectedAsset = BHVisuals.Assets[option]
                BHVisuals.Config.CurrentColor = BHVisuals.Colors[option] or Color3.fromRGB(0, 255, 255)
                
                config.bhSelectedAsset = BHVisuals.Config.SelectedAsset
                saveConfig()
                BHVisuals:RefreshAll()
            end
        end
    })

    tabCharacter:AddButton({
        Name = "✨ 前方施放特效預覽 (4秒後消除)",
        Callback = function()
            BHVisuals:SpawnPreviewEffect()
        end
    })

    -- 偵測 Workspace 中的黑洞物件
    Workspace.ChildAdded:Connect(function(child)
        local nameLower = child.Name:lower()
        if nameLower:find("blackhole") or nameLower:find("jhole") or nameLower:find("voidhole") or nameLower:find("singularity") then
            task.wait(0.1)
            BHVisuals:Hook(child)
        end
    end)

    for _, obj in ipairs(Workspace:GetChildren()) do
        local nameLower = obj.Name:lower()
        if nameLower:find("blackhole") or nameLower:find("jhole") or nameLower:find("voidhole") or nameLower:find("singularity") then
            BHVisuals:Hook(obj)
        end
    end
end
-- =================================================================
-- 第 11 個分頁：防禦自己 (完全體：全 22+1 個防禦邏輯 + 不癱軟定格防抓)
-- =================================================================

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

-- 確保變數相容性
local LocalPlayer = (typeof(aa4) == "Instance" and aa4) or Players.LocalPlayer
local Player = LocalPlayer

-- 尋找或建立 Orion 視窗與分頁 (確保分頁一定會被創建)
local OrionLib = pcall(function() return loadstring(game:HttpGet(('https://raw.githubusercontent.com/shlexware/Orion/main/source')))() end) and loadstring(game:HttpGet(('https://raw.githubusercontent.com/shlexware/Orion/main/source')))() or nil

local mainWindow = aa56
if not mainWindow and OrionLib then
    mainWindow = OrionLib:MakeWindow({Name = "綜合防禦系統", HidePremium = false, SaveConfig = true, ConfigFolder = "DefenseConfig"})
end

local aa57_defense
if mainWindow and typeof(mainWindow.MakeTab) == "function" then
    pcall(function()
        aa57_defense = mainWindow:MakeTab({
            Name = "11. 防禦自己",
            Icon = "rbxassetid://4483345998",
            PremiumOnly = false
        })
    end)
end

if not aa57_defense then
    warn("[防禦腳本] 無法建立 aa57_defense 分頁，請確認主視窗變數 (aa56) 是否正確！")
    return
end

---------------------------------------------------------
-- 共用封包與工具模組 (Common Defense Module)
---------------------------------------------------------
local DefenseModule = {}

function DefenseModule.FindChildSafe(parent, name, timeout)
    if not parent then return nil end
    return parent:WaitForChild(name, timeout or 5)
end

function DefenseModule.StopPartMotion(part)
    if part and part:IsA("BasePart") then
        part.AssemblyLinearVelocity = Vector3.zero
        part.AssemblyAngularVelocity = Vector3.zero
        pcall(function() part.Velocity = Vector3.zero end)
        pcall(function() part.RotVelocity = Vector3.zero end)
    end
end

function DefenseModule.GetCharacterAndRoot()
    local char = LocalPlayer.Character
    if not char then return nil, nil, nil end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    return char, root, hum
end

function DefenseModule.GetToysFolder()
    return Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
end

function DefenseModule.ClearToyByName(toyName)
    local inv = DefenseModule.GetToysFolder()
    local menuToys = ReplicatedStorage:FindFirstChild("MenuToys")
    local destroyRemote = menuToys and menuToys:FindFirstChild("DestroyToy")
    if inv and destroyRemote then
        for _, v in pairs(inv:GetChildren()) do
            if v.Name == toyName or v.Name == "AntiKick" or v.Name == "Noclipped" then
                pcall(function() destroyRemote:FireServer(v) end)
            end
        end
    end
end

local function GetMagnitude(part1, part2)
    if not part1 or not part2 then return math.huge end
    local pos1 = typeof(part1) == "CFrame" and part1.Position or (part1:IsA("BasePart") and part1.Position or Vector3.zero)
    local pos2 = typeof(part2) == "CFrame" and part2.Position or (part2:IsA("BasePart") and part2.Position or Vector3.zero)
    return (pos1 - pos2).Magnitude
end

local function notify(title, content, timeDuration)
    if OrionLib and OrionLib.MakeNotification then
        OrionLib:MakeNotification({Name = title or "系統通知", Content = content or "", Time = timeDuration or 3})
    end
end

---------------------------------------------------------
-- 全域配置與狀態管理
---------------------------------------------------------
local Config = {
    AntiToyOn = false,
    SelectedToy = "ToolPickaxe",
    AntiSticky = false,
    AntiGrabToggle = false,
    AntiGrabNRD = false,
    AntiGrabNoRagdoll = false, -- 新增：不癱軟抓
    AutoGucciToggle = false,
    AntiBlob = false,
    AntiBlobman = false,
    ShurikenAntiKick = false,
    AntiLag = false,
    AutoAntiLag = false,
    AntiInputLag = false,
    BreakPcld = false,
    beam_count = 0,
    nrd_connections = {},
    grab_defense_nrd_processing = false,
    nrd_walk_lock = false,
    struggle_event_ref = nil,
    is_held_flag = nil,
    AntiExplosion = false,
    FLAG = {},
    AntiBurn = false,
    burn_conn = nil,
    AntiVoid = false,
    originalVoidHeight = nil,
    AntiBananaSit = false,
    banana_conn = nil,
    AntiBlobKill = false,
    blobkill_conn = nil,
    AntiBlobRagdoll = false,
    ragdoll_blob_defense_connections = {},
    ragdoll_seat_flag = false,
    AntiPaint = false,
    paintPartsBackup = {},
    paintConnections = {},
    AntiAFK = false,
    AntiRagdoll = false,
    antiRagdollConnections = {},
    antiRagdollCharAddedConn = nil,
    AntiWater = false,
    AntiInputLagCoroutine = nil,
    AntiBlobConn = nil,
    autoStruggleConn = nil,
    noRagdollGrabConn = nil,
    BreakPcldConn = nil,
}

local ToggleObjects = {}
local TextboxObjects = {}
local DropdownObjects = {}
local fileName = "DefenseConfig.json"

local MyPCLD = nil
local pcldConn = nil

task.spawn(function()
    local cev = ReplicatedStorage:WaitForChild("CharacterEvents", 10)
    if cev then Config.struggle_event_ref = cev:WaitForChild("Struggle", 5) end
    if LocalPlayer then Config.is_held_flag = LocalPlayer:WaitForChild("IsHeld", 10) end
end)

---------------------------------------------------------
-- 數據保存與載入
---------------------------------------------------------
local function SaveData()
    local dataToSave = {}
    for key, _ in pairs(Config) do
        if type(Config[key]) ~= "table" and type(Config[key]) ~= "function" and type(Config[key]) ~= "userdata" and type(Config[key]) ~= "thread" then
            dataToSave[key] = Config[key]
        end
    end
    pcall(function()
        if writefile then
            writefile(fileName, HttpService:JSONEncode(dataToSave))
            notify("配置管理", "數據已成功保存！", 2)
        end
    end)
end

local function LoadData()
    pcall(function()
        if readfile and isfile and isfile(fileName) then
            local decoded = HttpService:JSONDecode(readfile(fileName))
            if decoded then
                for key, value in pairs(decoded) do
                    Config[key] = value
                    if ToggleObjects[key] then ToggleObjects[key]:Set(value)
                    elseif TextboxObjects[key] then TextboxObjects[key]:Set(value)
                    elseif DropdownObjects[key] then DropdownObjects[key]:Set(value) end
                end
                notify("配置管理", "數據載入成功並已套用！", 2)
            end
        end
    end)
end

---------------------------------------------------------
-- 按鈕區段
---------------------------------------------------------
aa57_defense:AddButton({ Name = "💾 保存數據 (Save Config)", Callback = function() SaveData() end })
aa57_defense:AddButton({ Name = "📂 載入數據 (Load Config)", Callback = function() LoadData() end })

---------------------------------------------------------
-- 1. Anti Toy (道具防禦系統整合)
---------------------------------------------------------
do
    local AntiToyConfig = {
        ["ToolPickaxe"] = { Display = "十字鎬", AttachTo = "Torso", Offset = CFrame.new(-0.02, 0.97, 0.67) * CFrame.Angles(math.rad(-88.5), math.rad(-0.4), math.rad(-0.4)), Rename = nil },
        ["ToolPencil"] = { Display = "鉛筆", AttachTo = "Torso", Offset = CFrame.new(0, -1, 0) * CFrame.Angles(0, math.pi, 0), Rename = nil },
        ["NinjaShuriken"] = { Display = "手裡劍", AttachTo = "FirePlayerPart", Offset = CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(90), math.rad(90)), Rename = "AntiKick" },
    }
    local DisplayToName = {}
    local DropdownValues = {}
    for name, cfg in pairs(AntiToyConfig) do
        DisplayToName[cfg.Display] = name
        table.insert(DropdownValues, cfg.Display)
    end
    table.sort(DropdownValues)

    local IsActive = false
    local LoopTask = nil
    local MenuToys = ReplicatedStorage:FindFirstChild("MenuToys")
    local SpawnRemote = MenuToys and MenuToys:FindFirstChild("SpawnToyRemoteFunction")

    local function ClearToys()
        task.spawn(function()
            for _ = 1, 5 do
                for name, _ in pairs(AntiToyConfig) do DefenseModule.ClearToyByName(name) end
                task.wait(0.05)
            end
        end)
    end

    DropdownObjects["SelectedToy"] = aa57_defense:AddDropdown({
        Name = "防禦道具選擇",
        Default = 1,
        Values = DropdownValues,
        Callback = function(v)
            local name = DisplayToName[v]
            if name then Config.SelectedToy = name end
        end,
    })

    ToggleObjects["AntiToyOn"] = aa57_defense:AddToggle({
        Name = "啟用道具防禦 (Anti Toy)",
        Default = false,
        Callback = function(on)
            Config.AntiToyOn = on
            IsActive = on
            if on then
                LoopTask = task.spawn(function()
                    while IsActive do
                        task.wait(0.15)
                        local _, hrp, hum = DefenseModule.GetCharacterAndRoot()
                        if hum and hum.Health > 0 then
                            local inv = DefenseModule.GetToysFolder()
                            local cfg = AntiToyConfig[Config.SelectedToy]
                            local toy = inv and (inv:FindFirstChild(Config.SelectedToy) or (cfg and cfg.Rename and inv:FindFirstChild(cfg.Rename)))
                            if not toy and SpawnRemote and hrp then
                                pcall(function() SpawnRemote:InvokeServer(Config.SelectedToy, hrp.CFrame * CFrame.new(0, 2, 3), Vector3.zero) end)
                            end
                        end
                    end
                    ClearToys()
                end)
            else
                if LoopTask then pcall(function() task.cancel(LoopTask) end); LoopTask = nil end
                ClearToys()
            end
        end,
    })
end

---------------------------------------------------------
-- 2. Anti Sticky (防黏貼/腳踩)
---------------------------------------------------------
ToggleObjects["AntiSticky"] = aa57_defense:AddToggle({
    Name = "Anti Sticky (防黏貼/腳踩)",
    Default = false,
    Callback = function(Value)
        Config.AntiSticky = Value
        pcall(function()
            if LocalPlayer.PlayerScripts:FindFirstChild("StickyPartsTouchDetection") then
                LocalPlayer.PlayerScripts.StickyPartsTouchDetection.Disabled = Value
            end
        end)
    end
})

---------------------------------------------------------
-- 3. Anti Grab (防抓取/自動掙脫)
---------------------------------------------------------
ToggleObjects["AntiGrabToggle"] = aa57_defense:AddToggle({
    Name = "Anti Grab (防抓取/自動掙脫)",
    Default = false,
    Callback = function(Value)
        Config.AntiGrabToggle = Value
        local Struggle = ReplicatedStorage:FindFirstChild("CharacterEvents") and ReplicatedStorage.CharacterEvents:FindFirstChild("Struggle")
        if Value then
            if Config.autoStruggleConn then Config.autoStruggleConn:Disconnect() end
            Config.autoStruggleConn = RunService.Heartbeat:Connect(function()
                local character = LocalPlayer.Character
                if character and character:FindFirstChild("Head") then
                    local head = character.Head
                    if head:FindFirstChild("PartOwner") then
                        task.spawn(function()
                            if Struggle then Struggle:FireServer(LocalPlayer) end
                            pcall(function() ReplicatedStorage.GameCorrectionEvents.StopAllVelocity:FireServer() end)
                            for _, part in pairs(character:GetChildren()) do
                                if part:IsA("BasePart") then part.Anchored = true end
                            end
                            local isHeld = LocalPlayer:FindFirstChild("IsHeld")
                            while isHeld and isHeld.Value do task.wait() end
                            for _, part in pairs(character:GetChildren()) do
                                if part:IsA("BasePart") then part.Anchored = false end
                            end
                        end)
                    end
                end
            end)
        else
            if Config.autoStruggleConn then Config.autoStruggleConn:Disconnect(); Config.autoStruggleConn = nil end
            local char = LocalPlayer.Character
            if char then
                for _, part in pairs(char:GetChildren()) do
                    if part:IsA("BasePart") then part.Anchored = false end
                end
            end
        end
    end
})

---------------------------------------------------------
-- 4. Anti Grab NRD (NRD 檢測防抓)
---------------------------------------------------------
local function PurgeNRDConnections()
    for _, c in ipairs(Config.nrd_connections) do pcall(function() c:Disconnect() end) end
    Config.nrd_connections = {}
end

local function SetupGrabNRD(char)
    if not Config.AntiGrabNRD then return end
    local root = DefenseModule.FindChildSafe(char, "HumanoidRootPart", 5)
    local hum = DefenseModule.FindChildSafe(char, "Humanoid", 5)
    local head = DefenseModule.FindChildSafe(char, "Head", 5)
    if not root or not hum or not head then return end

    local po_conn = head.ChildAdded:Connect(function(obj)
        if not Config.AntiGrabNRD then return end
        if obj and obj.Name == "PartOwner" then
            if not Config.grab_defense_nrd_processing then
                Config.grab_defense_nrd_processing = true
                pcall(function() hum.Sit = false end)
                pcall(function() if Config.struggle_event_ref then Config.struggle_event_ref:FireServer(LocalPlayer) end end)
                task.spawn(function()
                    local ragdollRemote = ReplicatedStorage:FindFirstChild("CharacterEvents") and ReplicatedStorage.CharacterEvents:FindFirstChild("RagdollRemote")
                    while Config.AntiGrabNRD and (head and head:FindFirstChild("PartOwner")) do
                        pcall(function() if Config.struggle_event_ref then Config.struggle_event_ref:FireServer(LocalPlayer) end end)
                        pcall(function() if ragdollRemote then ragdollRemote:FireServer(root, 0) end end)
                        task.wait(0.05)
                    end
                end)
                pcall(function() root.Anchored = true end)
                if not Config.nrd_walk_lock then
                    Config.nrd_walk_lock = true
                    while Config.AntiGrabNRD and task.wait(0.05) do
                        local hf = LocalPlayer:FindFirstChild("IsHeld")
                        if not hf or not hf.Value then break end
                        pcall(function() if hum and hum.MoveDirection then root.CFrame = root.CFrame + hum.MoveDirection * 0.43 end end)
                    end
                    Config.nrd_walk_lock = false
                end
                pcall(function() root.Anchored = false end)
                Config.grab_defense_nrd_processing = false
            end
        end
    end)
    table.insert(Config.nrd_connections, po_conn)
end

ToggleObjects["AntiGrabNRD"] = aa57_defense:AddToggle({
    Name = "Anti Grab (NRD 檢測)",
    Default = false,
    Callback = function(Value)
        Config.AntiGrabNRD = Value
        PurgeNRDConnections()
        if Value then
            if LocalPlayer.Character then task.defer(function() SetupGrabNRD(LocalPlayer.Character) end) end
        else
            Config.grab_defense_nrd_processing = false
            Config.nrd_walk_lock = false
        end
    end
})

---------------------------------------------------------
-- 5. Anti Gucci (Blobman 模式 - 更新版核心邏輯)
---------------------------------------------------------
local gucciRunning = false
local GUE = false
local selectedGucciType = "CreatureBlobman"
local itm = nil
local inexistance = {}
local sp, sv
local humconnection = nil

local MenuToys = ReplicatedStorage:FindFirstChild("MenuToys")
local SpawnToyRemoteFunction = MenuToys and MenuToys:FindFirstChild("SpawnToyRemoteFunction")
local DestroyToy = MenuToys and MenuToys:FindFirstChild("DestroyToy")
local CharacterEvents = ReplicatedStorage:FindFirstChild("CharacterEvents")
local RagdollRemote = CharacterEvents and CharacterEvents:FindFirstChild("RagdollRemote")
local GrabEvents = ReplicatedStorage:FindFirstChild("GrabEvents")
local SetNetworkOwner = GrabEvents and GrabEvents:FindFirstChild("SetNetworkOwner")

local function getCharParts()
    local char = LocalPlayer.Character
    if not char then return nil, nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    return hum, hrp
end

local function checkgrab(model)
    for _, child in pairs(model:GetChildren()) do
        if child:IsA("BasePart") and child:FindFirstChild("PartOwner") then
            return true
        end
    end
    return false
end

local function diddle()
    local hum, _ = getCharParts()
    if hum and humconnection == hum then
        hum:GetPropertyChangedSignal('SeatPart'):Once(diddle)
    end
end

local function spawnBlobman()
    local args = {
        [1] = selectedGucciType,
        [2] = CFrame.new(0, 5000000, 0),
        [3] = Vector3.new(0, 60, 0)
    }
    pcall(function()
        if SpawnToyRemoteFunction then
            SpawnToyRemoteFunction:InvokeServer(unpack(args))
        end
    end)
    local folder = Workspace:WaitForChild(Player.Name .. "SpawnedInToys", 5)
    if folder and folder:FindFirstChild(selectedGucciType) then
        local blob = folder[selectedGucciType]
        if blob:FindFirstChild("Head") then
            blob.Head.CFrame = CFrame.new(0, 50000, 0)
            blob.Head.Anchored = true
        end
        notify("Success", "Blobman Spawned!", 3)
    end
end

local function gucciblob()
    if gucciRunning then return end
    gucciRunning = true

    local guccion = false
    local tickyticky = tick()

    while GUE do
        local hum, hrp = getCharParts()
        if hum and hrp then
            local dt = tick() - tickyticky
            tickyticky = tick()

            if itm and itm:FindFirstChild('VehicleSeat') then
                local occupant = itm.VehicleSeat.Occupant
                if occupant and occupant ~= hum then
                    task.spawn(function() if DestroyToy then DestroyToy:FireServer(itm) end end)
                    itm = nil
                    guccion = false
                    inexistance = {}
                    task.wait(0.1)
                    if LocalPlayer.CanSpawnToy and LocalPlayer.CanSpawnToy.Value then
                        task.spawn(function()
                            if SpawnToyRemoteFunction then
                                SpawnToyRemoteFunction:InvokeServer(selectedGucciType, hrp.CFrame * CFrame.new(0, 100000000, 10), Vector3.new(0, 0, 0))
                            end
                        end)
                    end
                    task.wait()
                    continue
                end
            end

            if itm and itm.Parent and not ((itm:FindFirstChild('HumanoidRootPart') or itm:FindFirstChild('SoundPart')) and itm:FindFirstChild('VehicleSeat') and (not itm.VehicleSeat.Occupant or itm.VehicleSeat.Occupant ~= hum) or inexistance[itm] < 1) then
                task.spawn(function() if DestroyToy then DestroyToy:FireServer(itm) end end)
            else
                local toyFolder = Workspace:FindFirstChild(LocalPlayer.Name .. 'SpawnedInToys')
                itm = toyFolder and toyFolder:FindFirstChild(selectedGucciType)
            end

            if not sp or not hum.SeatPart then
                sp = hrp.CFrame
                sv = hrp.AssemblyLinearVelocity
            end

            if humconnection ~= hum then
                humconnection = hum
                hum:GetPropertyChangedSignal('SeatPart'):Once(diddle)
            end

            local wait = true

            if itm then
                inexistance[itm] = (inexistance[itm] or 0) + dt

                if (itm:FindFirstChild('HumanoidRootPart') or itm:FindFirstChild('SoundPart')) and itm:FindFirstChild('VehicleSeat') and (not itm.VehicleSeat.Occupant or itm.VehicleSeat.Occupant == hum) then
                    if not guccion then
                        local mainPart = itm:FindFirstChild('HumanoidRootPart') or itm:FindFirstChild('SoundPart')
                        if mainPart then mainPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0) end
                    end

                    local diddy = itm.VehicleSeat
                    diddy.Parent = nil
                    diddy.Parent = itm

                    if not checkgrab(itm) and (hrp.CFrame.Position - (itm:FindFirstChild('HumanoidRootPart') or itm:FindFirstChild('SoundPart')).CFrame.Position).Magnitude < 28 then
                        for _, prt in pairs(itm:GetChildren()) do
                            if prt:IsA('BasePart') and prt.CanQuery then
                                if SetNetworkOwner then SetNetworkOwner:FireServer(prt, CFrame.lookAt(hrp.CFrame.Position, prt.CFrame.Position)) end
                            end
                        end
                    end

                    if not hum.SeatPart then
                        hum.Sit = false
                    else
                        wait = false
                        task.wait()
                    end

                    if hrp and hum and (itm:FindFirstChild('HumanoidRootPart') or itm:FindFirstChild('SoundPart')) and itm:FindFirstChild('VehicleSeat') and (not itm.VehicleSeat.Occupant or itm.VehicleSeat.Occupant == hum) then
                        local ragdolled = hum:FindFirstChild('Ragdolled')
                        if ragdolled and ragdolled.Value then guccion = false end

                        if itm.VehicleSeat.Occupant == hum then
                            guccion = true
                        elseif not guccion then
                            task.wait()
                            wait = false
                            if (itm:FindFirstChild('HumanoidRootPart') or itm:FindFirstChild('SoundPart')) and itm:FindFirstChild('VehicleSeat') and (not itm.VehicleSeat.Occupant or itm.VehicleSeat.Occupant == hum) then
                                local ragdolled2 = hum:FindFirstChild('Ragdolled')
                                if not ragdolled2 or not ragdolled2.Value then
                                    itm.VehicleSeat:Sit(hum)
                                    if RagdollRemote then RagdollRemote:FireServer(hrp, 0.016) end
                                end
                            end
                        end

                        if guccion then
                            local mainPart = itm:FindFirstChild('HumanoidRootPart') or itm:FindFirstChild('SoundPart')
                            if mainPart then mainPart.AssemblyLinearVelocity = Vector3.new(0, 1e15, 0) end
                        else
                            local ping = 50
                            pcall(function() ping = game.Stats.Network.ServerStatsItem['Data Ping']:GetValue() end)
                            if inexistance[itm] >= ping / 250 then
                                task.spawn(function() if DestroyToy then DestroyToy:FireServer(itm) end end)
                                hum.Sit = true
                            end
                        end
                    end
                else
                    if guccion then hum.Sit = true end
                    guccion = false
                    if inexistance[itm] and inexistance[itm] >= 1 then
                        task.spawn(function() if DestroyToy then DestroyToy:FireServer(itm) end end)
                        if LocalPlayer.CanSpawnToy and LocalPlayer.CanSpawnToy.Value then
                            task.spawn(function()
                                if SpawnToyRemoteFunction then
                                    SpawnToyRemoteFunction:InvokeServer(selectedGucciType, hrp.CFrame * CFrame.new(0, 100000000, 10), Vector3.new(0, 0, 0))
                                end
                            end)
                        end
                    end
                end
            else
                if guccion then
                    guccion = false
                    hum.Sit = true
                end
                if LocalPlayer.CanSpawnToy and LocalPlayer.CanSpawnToy.Value then
                    task.spawn(function()
                        if SpawnToyRemoteFunction then
                            SpawnToyRemoteFunction:InvokeServer(selectedGucciType, hrp.CFrame * CFrame.new(0, 100000000, 10), Vector3.new(0, 0, 0))
                        end
                    end)
                end
            end

            if wait then
                task.wait()
                hum.Sit = false
            end
        else
            task.wait()
        end
    end
    gucciRunning = false
end

ToggleObjects["AutoGucciToggle"] = aa57_defense:AddToggle({
    Name = "Anti Gucci (Blobman)",
    Default = false,
    Callback = function(Value)
        Config.AutoGucciToggle = Value
        GUE = Value
        if Value then
            spawnBlobman()
            task.spawn(gucciblob)
            notify("System", "Anti Gucci Active", 3)
        else
            GUE = false
            local blobFolder = Workspace:FindFirstChild(Player.Name .. "SpawnedInToys")
            if blobFolder and blobFolder:FindFirstChild(selectedGucciType) then
                pcall(function() DestroyToy:FireServer(blobFolder[selectedGucciType]) end)
            end
            notify("System", "Anti Gucci Disabled", 3)
        end
    end
})

---------------------------------------------------------
-- 6. Anti Blob (防泥人關閉關節連結)
---------------------------------------------------------
local function dropFromBlobs()
    local _, hrp = DefenseModule.GetCharacterAndRoot()
    if not hrp then return end
    local plotItems = Workspace:FindFirstChild("PlotItems")
    if plotItems then
        for _, plot in pairs(plotItems:GetChildren()) do
            if plot.Name ~= "PlayersInPlots" then
                for _, itm in pairs(plot:GetChildren()) do
                    if itm.Name == "CreatureBlobman" then
                        pcall(function()
                            local script = itm:FindFirstChild("BlobmanSeatAndOwnerScript")
                            local detector = itm:FindFirstChild("RightDetector")
                            if script and detector then
                                local drop = script:FindFirstChild("CreatureDrop")
                                local weld = detector:FindFirstChild("RightWeld")
                                if drop and weld then
                                    drop:FireServer(weld, hrp)
                                    if Config.struggle_event_ref then Config.struggle_event_ref:FireServer(LocalPlayer) end
                                end
                            end
                        end)
                    end
                end
            end
        end
    end
end

ToggleObjects["AntiBlob"] = aa57_defense:AddToggle({
    Name = "Anti Blob (防泥人關閉關節連結)",
    Default = false,
    Callback = function(Value)
        Config.AntiBlob = Value
        if Config.AntiBlobConn then Config.AntiBlobConn:Disconnect(); Config.AntiBlobConn = nil end
        if Value then
            Config.AntiBlobConn = RunService.Heartbeat:Connect(function()
                if not Config.AntiBlob then return end
                pcall(function()
                    local char = LocalPlayer.Character
                    if char then
                        for _, prt in pairs(char:GetChildren()) do
                            if prt:IsA("BasePart") and prt.Massless then
                                prt.Massless = false
                                dropFromBlobs()
                            end
                        end
                    end
                end)
            end)
        end
    end
})

---------------------------------------------------------
-- 7. Anti Blobman (自動摧毀全場泥人抓手)
---------------------------------------------------------
ToggleObjects["AntiBlobman"] = aa57_defense:AddToggle({
    Name = "Anti Blobman (自動摧毀全場泥人抓手)",
    Default = false,
    Callback = function(on)
        Config.AntiBlobman = on
        if on then
            Workspace.DescendantAdded:Connect(function(toy)
                if toy.Name == "CreatureBlobman" and Config.AntiBlobman then
                    if toy:FindFirstChild("LeftDetector") then toy.LeftDetector:Destroy() end
                    if toy:FindFirstChild("RightDetector") then toy.RightDetector:Destroy() end
                end
            end)
        end
    end
})

---------------------------------------------------------
-- 8. Shuriken Anti Kick (防踢/手裡劍與結界維持)
---------------------------------------------------------
ToggleObjects["ShurikenAntiKick"] = aa57_defense:AddToggle({
    Name = "Shuriken Anti Kick (防踢/手裡劍與結界維持)",
    Default = false,
    Callback = function(Value)
        Config.ShurikenAntiKick = Value
        _G.ShurikenAntiKick = Value

        local function ClearKunai()
            local inv = Workspace:FindFirstChild(Player.Name .. "SpawnedInToys")
            local destroyrem = ReplicatedStorage:FindFirstChild("MenuToys") and ReplicatedStorage.MenuToys:FindFirstChild("DestroyToy")
            if inv and destroyrem then
                for _, v in pairs(inv:GetChildren()) do
                    if v.Name == "AntiKick" or v.Name == "NinjaShuriken" then
                        pcall(function() destroyrem:FireServer(v) end)
                    end
                end
            end
        end

        if Value then
            task.spawn(function()
                local setOwner = ReplicatedStorage:WaitForChild("GrabEvents"):WaitForChild("SetNetworkOwner")
                local stickyEvent = ReplicatedStorage:WaitForChild("PlayerEvents"):WaitForChild("StickyPartEvent")
                local spawnRemote = ReplicatedStorage.MenuToys.SpawnToyRemoteFunction
                local canSpawn = Player:WaitForChild("CanSpawnToy")

                local function getHRP()
                    if Player.Character and Player.Character:FindFirstChild("HumanoidRootPart") then
                        return Player.Character.HumanoidRootPart
                    else
                        local character = Player.CharacterAdded:Wait()
                        return character:WaitForChild("HumanoidRootPart")
                    end
                end

                local function CheckForHome()
                    if not Workspace.PlotItems.PlayersInPlots:FindFirstChild(Player.Name) then return false end
                    for _, v in pairs(Workspace.Plots:GetChildren()) do
                        local sign = v:FindFirstChild("PlotSign")
                        local owners = sign and sign:FindFirstChild("ThisPlotsOwners")
                        if owners then
                            for _, b in pairs(owners:GetChildren()) do
                                if b.Value == Player.Name then
                                    local folder = Workspace.PlotItems:FindFirstChild(v.Name)
                                    if folder then return true, folder end
                                end
                            end
                        end
                    end
                    return false
                end

                local function StickKunai(kunai)
                    if not kunai or not kunai:FindFirstChild("StickyPart") then return end
                    local currentHRP = getHRP()
                    if not currentHRP then return end
                    if kunai:FindFirstChild("SoundPart") then
                        if not kunai.SoundPart:FindFirstChild("PartOwner") or kunai.SoundPart.PartOwner.Value ~= Player.Name then
                            setOwner:FireServer(kunai.SoundPart, kunai.SoundPart.CFrame)
                        end
                    end
                    local firePart = currentHRP:FindFirstChild("FirePlayerPart") or currentHRP:WaitForChild("FirePlayerPart", 5)
                    if firePart then
                        stickyEvent:FireServer(kunai.StickyPart, firePart, CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(90), math.rad(90)))
                    end
                    for _, obj in pairs(kunai:GetChildren()) do
                        if obj.Name == "Pyramid" then
                            obj.CanTouch = false; obj.CanCollide = false; obj.CanQuery = false; obj.Transparency = 0
                            if not obj:FindFirstChild("Highlight") then
                                local high = Instance.new("Highlight", obj)
                                high.FillColor = Color3.fromRGB(0, 0, 0)
                            end
                        elseif obj.Name == "Main" then
                            obj.CanTouch = false; obj.CanCollide = false; obj.CanQuery = false; obj.Transparency = 0
                            if not obj:FindFirstChild("Highlight") then
                                local high = Instance.new("Highlight", obj)
                                high.FillColor = Color3.fromRGB(255, 255, 255)
                            end
                        elseif obj:IsA("BasePart") then
                            obj.CanTouch = false; obj.CanCollide = false; obj.CanQuery = false; obj.Transparency = 1
                        end
                    end
                end

                local function SpawnToy(name)
                    local t = tick()
                    while not canSpawn.Value do
                        if not _G.ShurikenAntiKick or tick() - t > 5 then return nil end
                        task.wait(0.1)
                    end
                    local currentHRP = getHRP()
                    if currentHRP then
                        task.spawn(function()
                            pcall(function() spawnRemote:InvokeServer(name, currentHRP.CFrame * CFrame.new(0, 12, 20), Vector3.new(0, 0, 0)) end)
                        end)
                    end
                    local boolik, house = CheckForHome()
                    local inv = Workspace:FindFirstChild(Player.Name .. "SpawnedInToys")
                    if boolik and house then
                        return house:WaitForChild(name, 2)
                    elseif not Workspace.PlotItems.PlayersInPlots:FindFirstChild(Player.Name) and inv then
                        return inv:WaitForChild(name, 2)
                    end
                    return nil
                end

                while _G.ShurikenAntiKick do
                    task.wait(0.005)
                    if not Player.Character or not Player.Character:FindFirstChild("Humanoid") or Player.Character.Humanoid.Health <= 0 then continue end
                    local inv = Workspace:FindFirstChild(Player.Name .. "SpawnedInToys")
                    local kunai = inv and inv:FindFirstChild("NinjaShuriken")
                    if Workspace.PlotItems.PlayersInPlots:FindFirstChild(Player.Name) then
                        local boolik, house = CheckForHome()
                        if boolik and house and Workspace.Plots:FindFirstChild(house.Name) then
                            local sign = Workspace.Plots[house.Name]:FindFirstChild("PlotSign")
                            if sign and sign.ThisPlotsOwners.Value.TimeRemainingNum.Value > 89 then
                                kunai = SpawnToy("NinjaShuriken")
                                if kunai == nil then continue end
                                kunai.Name = "AntiKick"
                                StickKunai(kunai)
                            end
                        end
                    end
                    if not kunai then
                        if Workspace.PlotItems.PlayersInPlots:FindFirstChild(Player.Name) then continue end
                        kunai = SpawnToy("NinjaShuriken")
                        if kunai == nil then continue end
                        kunai.Name = "AntiKick"
                        if not kunai then continue end
                    end
                    repeat
                        if kunai and kunai:FindFirstChild("StickyPart") and kunai.StickyPart.CanTouch == true then
                            StickKunai(kunai)
                            kunai.Name = "AntiKick"
                        end
                        task.wait(0.3)
                    until not kunai or not _G.ShurikenAntiKick
                            or not kunai:FindFirstChild("StickyPart")
                            or kunai.StickyPart.CanTouch == false 
                            or not Player.Character or not Player.Character:FindFirstChild("HumanoidRootPart") 
                            or not kunai:FindFirstChild("StickyPart") 
                            or (Player.Character.HumanoidRootPart.Position - kunai.StickyPart.Position).Magnitude >= 20
                    if not kunai or not kunai:FindFirstChild("StickyPart") or not Player.Character or not Player.Character:FindFirstChild("HumanoidRootPart") or (Player.Character.HumanoidRootPart.Position - kunai.StickyPart.Position).Magnitude >= 20 then
                        ClearKunai()
                    end
                    pcall(function()
                        repeat task.wait(0.05) until not _G.ShurikenAntiKick or not Player.Character or not Player.Character:FindFirstChild("Humanoid") or not kunai or not kunai:FindFirstChild("StickyPart") or not kunai.StickyPart:FindFirstChild("StickyWeld") or not kunai.StickyPart.StickyWeld.Part1
                        if not kunai or not kunai:FindFirstChild("StickyPart") or (Player.Character and Player.Character:FindFirstChild("Humanoid") and Player.Character.Humanoid.Health <= 0) or not kunai["StickyPart"]:FindFirstChild("StickyWeld").Part1 then
                            ClearKunai()
                        end
                    end)
                end
            end)
        else
            _G.ShurikenAntiKick = false
            ClearKunai()
        end
    end
})

---------------------------------------------------------
-- 9. Anti Lag (防畫面延遲 / 刪除抓取特效與射線)
---------------------------------------------------------
local createGrabLineCopy, extendGrabLineCopy
local grabFolderRef = ReplicatedStorage:FindFirstChild("GrabEvents")
if grabFolderRef then
    if grabFolderRef:FindFirstChild("CreateGrabLine") then createGrabLineCopy = grabFolderRef.CreateGrabLine:Clone() end
    if grabFolderRef:FindFirstChild("ExtendGrabLine") then extendGrabLineCopy = grabFolderRef.ExtendGrabLine:Clone() end
end

ToggleObjects["AntiLag"] = aa57_defense:AddToggle({
    Name = "Anti Lag (防畫面延遲 / 刪除抓取特效與射線)",
    Default = false,
    Callback = function(Value)
        Config.AntiLag = Value
        if Value then
            if grabFolderRef then
                local create = grabFolderRef:FindFirstChild("CreateGrabLine")
                local extend = grabFolderRef:FindFirstChild("ExtendGrabLine")
                if create and create:IsA("RemoteEvent") then create:Destroy() end
                if extend and extend:IsA("RemoteEvent") then extend:Destroy() end
            end
            for _, v in ipairs(Workspace:GetDescendants()) do
                if v:IsA("Beam") or v.Name:lower():find("line") then v:Destroy() end
            end
        else
            if grabFolderRef then
                if createGrabLineCopy and not grabFolderRef:FindFirstChild("CreateGrabLine") then
                    createGrabLineCopy:Clone().Parent = grabFolderRef
                end
                if extendGrabLineCopy and not grabFolderRef:FindFirstChild("ExtendGrabLine") then
                    extendGrabLineCopy:Clone().Parent = grabFolderRef
                end
            end
        end
    end
})

---------------------------------------------------------
-- 10. Auto Anti Lag (自動檢測超量光束並優化)
---------------------------------------------------------
local autoAntiLagThread = nil
ToggleObjects["AutoAntiLag"] = aa57_defense:AddToggle({
    Name = "Auto Anti Lag (自動檢測超量光束並優化)",
    Default = false,
    Callback = function(Value)
        Config.AutoAntiLag = Value
        if autoAntiLagThread then task.cancel(autoAntiLagThread); autoAntiLagThread = nil end
        if Value then
            autoAntiLagThread = task.spawn(function()
                while Config.AutoAntiLag do
                    task.wait(0.5)
                    if Config.beam_count > 100 then
                        pcall(function()
                            if LocalPlayer and LocalPlayer:FindFirstChild("PlayerScripts") and LocalPlayer.PlayerScripts:FindFirstChild("CharacterAndBeamMove") then
                                LocalPlayer.PlayerScripts.CharacterAndBeamMove.Enabled = false
                            end
                        end)
                        Config.beam_count = 0
                    end
                end
            end)
        else
            pcall(function()
                if LocalPlayer and LocalPlayer:FindFirstChild("PlayerScripts") and LocalPlayer.PlayerScripts:FindFirstChild("CharacterAndBeamMove") then
                    LocalPlayer.PlayerScripts.CharacterAndBeamMove.Enabled = true
                end
            end)
        end
    end
})

Workspace.DescendantAdded:Connect(function(obj)
    if obj.Name == "GrabBeam" then Config.beam_count = Config.beam_count + 1 end
end)

---------------------------------------------------------
-- 11. Anti Input Lag (降低輸入延遲)
---------------------------------------------------------
ToggleObjects["AntiInputLag"] = aa57_defense:AddToggle({
    Name = "Anti Input Lag (降低輸入延遲)",
    Default = false,
    Callback = function(Value)
        Config.AntiInputLag = Value
        if Config.AntiInputLagCoroutine then coroutine.close(Config.AntiInputLagCoroutine); Config.AntiInputLagCoroutine = nil end
        if Value then
            Config.AntiInputLagCoroutine = coroutine.create(function()
                local menuToys = ReplicatedStorage:FindFirstChild("MenuToys")
                local spawn_rmt = menuToys and menuToys:FindFirstChild("SpawnToyRemoteFunction")
                if not spawn_rmt then return end
                local _, hrp = DefenseModule.GetCharacterAndRoot()
                while Config.AntiInputLag do
                    local toysFolder = DefenseModule.GetToysFolder()
                    if not toysFolder then task.wait(); continue end
                    local toy = toysFolder:FindFirstChild("NinjaKunai")
                    if not toy then
                        pcall(function() spawn_rmt:InvokeServer("NinjaKunai", hrp.CFrame * CFrame.new(0, 5, 0), Vector3.zero) end)
                        local t0 = tick()
                        repeat
                            RunService.Heartbeat:Wait()
                            toysFolder = DefenseModule.GetToysFolder()
                            toy = toysFolder and toysFolder:FindFirstChild("NinjaKunai")
                        until toy or tick() - t0 > 1 or not Config.AntiInputLag
                        if not toy then continue end
                    end
                    if toy and toy.Parent then
                        local holdPart = toy:FindFirstChild("HoldPart")
                        if holdPart then
                            local hRemote = holdPart:FindFirstChild("HoldItemRemoteFunction")
                            local dRemote = holdPart:FindFirstChild("DropItemRemoteFunction")
                            if hRemote and dRemote then
                                for i = 1, 50000 do
                                    if not Config.AntiInputLag then break end
                                    pcall(function() hRemote:InvokeServer(toy, LocalPlayer.Character) end)
                                    pcall(function() dRemote:InvokeServer(toy, hrp.CFrame * CFrame.new(0, 2000, 0), Vector3.zero) end)
                                end
                            end
                        end
                    end
                    task.wait(0.1)
                end
            end)
            coroutine.resume(Config.AntiInputLagCoroutine)
        end
    end
})

---------------------------------------------------------
-- 12. Anti Explosion (防爆炸)
---------------------------------------------------------
ToggleObjects["AntiExplosion"] = aa57_defense:AddToggle({
    Name = "Anti Explosion (防爆炸力場)",
    Default = false,
    Callback = function(on)
        Config.AntiExplosion = on
        if on then
            local char = LocalPlayer.Character
            if not char then return end
            local hrp = char:WaitForChild("HumanoidRootPart")
            Workspace.ChildAdded:Connect(function(model)
                if model.Name == "Part" and Config.AntiExplosion then
                    local mag = (model.Position - hrp.Position).Magnitude
                    if mag <= 20 then
                        hrp.Anchored = true
                        task.wait(0.01)
                        while char:FindFirstChild("Right Arm") and char["Right Arm"]:FindFirstChild("RagdollLimbPart") and char["Right Arm"].RagdollLimbPart.CanCollide do
                            task.wait(0.001)
                        end
                        hrp.Anchored = false
                    end
                end
            end)
        end
    end
})

---------------------------------------------------------
-- 13. Anti Burn (防火燒/自動滅火)
---------------------------------------------------------
ToggleObjects["AntiBurn"] = aa57_defense:AddToggle({
    Name = "Anti Burn (防火燒/自動滅火)",
    Default = false,
    Callback = function(on)
        Config.AntiBurn = on
        local char = LocalPlayer.Character
        if not char then return end
        local hum = char:WaitForChild("Humanoid", 5)
        local hrp = char:WaitForChild("HumanoidRootPart", 5)
        if not hum or not hrp then return end
        char.PrimaryPart = hrp
        
        if on then
            if Config.burn_conn then Config.burn_conn:Disconnect() end
            Config.burn_conn = hum.FireDebounce.Changed:Connect(function(isBurning)
                if isBurning and Config.AntiBurn then
                    local oldCF = hrp.CFrame
                    local plots = Workspace:FindFirstChild("Plots")
                    if plots and plots:FindFirstChild("Plot2") then
                        local plot2 = plots.Plot2
                        local barrier = plot2:FindFirstChild("Barrier")
                        local pb = barrier and barrier:FindFirstChild("PlotBarrier")
                        if pb and pb:IsA("BasePart") then
                            local safeCF = pb.CFrame * CFrame.new(0, 6, 0)
                            char:SetPrimaryPartCFrame(safeCF)
                            task.wait(0.3)
                            local firePart = char:FindFirstChild("FirePlayerPart", true)
                            if firePart then
                                for _, obj in ipairs(firePart:GetChildren()) do
                                    if obj:IsA("Sound") then obj:Stop() end
                                    if obj:IsA("Light") or obj:IsA("ParticleEmitter") then obj.Enabled = false end
                                end
                                if firePart:FindFirstChild("CanBurn") then firePart.CanBurn.Value = false end
                                if hum:FindFirstChild("FireDebounce") then hum.FireDebounce.Value = false end
                            end
                            task.wait(0.6)
                            if char and char.PrimaryPart then
                                char:SetPrimaryPartCFrame(oldCF)
                            end
                        end
                    end
                end
            end)
        else
            if Config.burn_conn then
                Config.burn_conn:Disconnect()
                Config.burn_conn = nil
            end
        end
    end
})

---------------------------------------------------------
-- 14. Anti Void (防掉落虛空死亡)
---------------------------------------------------------
local VOID_THRESHOLD = -50
local SAFE_HEIGHT = 100

ToggleObjects["AntiVoid"] = aa57_defense:AddToggle({
    Name = "Anti Void (防掉落虛空死亡)",
    Default = false,
    Callback = function(on)
        Config.AntiVoid = on
        if on then
            if Config.antiVoidConn then Config.antiVoidConn:Disconnect() end
            Config.antiVoidConn = RunService.Heartbeat:Connect(function()
                if not Config.AntiVoid then return end
                local char = LocalPlayer.Character
                if char and char.PrimaryPart then
                    local pos = char.PrimaryPart.Position
                    if pos.Y < VOID_THRESHOLD then
                        local safePos = Vector3.new(pos.X, pos.Y + SAFE_HEIGHT, pos.Z)
                        char:SetPrimaryPartCFrame(CFrame.new(safePos))
                        char.PrimaryPart.AssemblyLinearVelocity = Vector3.zero
                    end
                end
            end)
        else
            if Config.antiVoidConn then Config.antiVoidConn:Disconnect(); Config.antiVoidConn = nil end
        end
    end
})

---------------------------------------------------------
-- 15. Anti Banana Sit (防香蕉坐下)
---------------------------------------------------------
ToggleObjects["AntiBananaSit"] = aa57_defense:AddToggle({
    Name = "Anti Banana Sit (防香蕉坐下)",
    Default = false,
    Callback = function(Value)
        Config.AntiBananaSit = Value
        if Config.banana_conn then Config.banana_conn:Disconnect(); Config.banana_conn = nil end
        if Value then
            Config.banana_conn = RunService.Heartbeat:Connect(function()
                if not Config.AntiBananaSit then return end
                local _, _, hum = DefenseModule.GetCharacterAndRoot()
                if hum and hum.Sit and hum.SeatPart and (hum.SeatPart.Name:lower():find("banana") or hum.SeatPart.Parent.Name:lower():find("banana")) then
                    hum.Sit = false
                    hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                end
            end)
        end
    end
})

---------------------------------------------------------
-- 16. Anti Blob Kill (防泥人秒殺防護)
---------------------------------------------------------
ToggleObjects["AntiBlobKill"] = aa57_defense:AddToggle({
    Name = "Anti Blob Kill (防泥人秒殺防護)",
    Default = false,
    Callback = function(Value)
        Config.AntiBlobKill = Value
        if Config.blobkill_conn then Config.blobkill_conn:Disconnect(); Config.blobkill_conn = nil end
        if Value then
            Config.blobkill_conn = RunService.Heartbeat:Connect(function()
                if not Config.AntiBlobKill then return end
                local _, root, hum = DefenseModule.GetCharacterAndRoot()
                if hum and root and hum.Health > 0 then
                    if hum.Sit and hum.SeatPart and hum.SeatPart.Parent and hum.SeatPart.Parent.Name == "CreatureBlobman" then
                        hum.Sit = false
                        root.CFrame = root.CFrame + Vector3.new(0, 3, 0)
                    end
                end
            end)
        end
    end
})

---------------------------------------------------------
-- 17. Anti Blob Ragdoll (防泥人布娃娃狀態)
---------------------------------------------------------
local function CleanRagBlobConnection(key)
    if Config.ragdoll_blob_defense_connections[key] then
        Config.ragdoll_blob_defense_connections[key]:Disconnect()
        Config.ragdoll_blob_defense_connections[key] = nil
    end
end

local function SetupRagBlobCharacter(char)
    local hum = DefenseModule.FindChildSafe(char, "Humanoid", 5)
    local root = DefenseModule.FindChildSafe(char, "HumanoidRootPart", 5)
    local ragdollRemote = ReplicatedStorage:FindFirstChild("CharacterEvents") and ReplicatedStorage.CharacterEvents:FindFirstChild("RagdollRemote")
    if hum and root and ragdollRemote then
        CleanRagBlobConnection("SeatWatch")
        Config.ragdoll_blob_defense_connections["SeatWatch"] = hum:GetPropertyChangedSignal("SeatPart"):Connect(function()
            if Config.AntiBlobRagdoll and hum.SeatPart and hum.SeatPart.Parent and hum.SeatPart.Parent.Name == "CreatureBlobman" then
                if not Config.ragdoll_seat_flag then
                    Config.ragdoll_seat_flag = true
                    local seat = hum.SeatPart
                    while not hum.Sit do task.wait() end
                    ragdollRemote:FireServer(root, 3)
                    while not (hum:FindFirstChild("Ragdolled") and hum.Ragdolled.Value) and not hum.Sit do task.wait() end
                    task.wait(0.4); hum.Sit = false
                    if seat and seat:IsA("Part") then seat:Sit(hum) end
                    task.delay(0.25, function()
                        while hum and hum.SeatPart do
                            local _, r = DefenseModule.GetCharacterAndRoot()
                            if r then ragdollRemote:FireServer(r, 1) end
                            task.wait(0.05)
                        end
                        Config.ragdoll_seat_flag = false
                    end)
                end
            end
        end)
    end
end

ToggleObjects["AntiBlobRagdoll"] = aa57_defense:AddToggle({
    Name = "Anti Blob Ragdoll (防泥人布娃娃狀態)",
    Default = false,
    Callback = function(Value)
        Config.AntiBlobRagdoll = Value
        if Value then
            SetupRagBlobCharacter(LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait())
            CleanRagBlobConnection("CharWatch")
            Config.ragdoll_blob_defense_connections["CharWatch"] = LocalPlayer.CharacterAdded:Connect(function(newChar)
                task.wait(0.5); SetupRagBlobCharacter(newChar)
            end)
        else
            for _, c in pairs(Config.ragdoll_blob_defense_connections) do if c then c:Disconnect() end end
            Config.ragdoll_blob_defense_connections = {}
        end
    end
})

---------------------------------------------------------
-- 18. Anti Paint (防油漆染料與備份還原)
---------------------------------------------------------
local function setTouchQueryState(state)
    local char = Workspace:FindFirstChild(LocalPlayer.Name)
    if not char then return end
    for _, v in ipairs(char:GetChildren()) do
        if v:IsA("Part") or v:IsA("BasePart") then
            v.CanTouch = state
            v.CanQuery = state
        end
    end
end

ToggleObjects["AntiPaint"] = aa57_defense:AddToggle({
    Name = "Anti Paint (防油漆染料)",
    Default = false,
    Callback = function(Value)
        Config.AntiPaint = Value
        if Value then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("BasePart") and obj.Name == "PaintPlayerPart" then
                    local clone = obj:Clone()
                    clone.Archivable = true
                    Config.paintPartsBackup[obj:GetDebugId()] = { clone = clone, parent = obj.Parent }
                    obj:Destroy()
                end
            end
            table.insert(Config.paintConnections, Workspace.DescendantAdded:Connect(function(obj)
                if Config.AntiPaint and obj:IsA("BasePart") and obj.Name == "PaintPlayerPart" then
                    task.defer(function()
                        if obj and obj.Parent then
                            local clone = obj:Clone()
                            clone.Archivable = true
                            Config.paintPartsBackup[obj:GetDebugId()] = { clone = clone, parent = obj.Parent }
                            obj:Destroy()
                        end
                    end)
                end
            end))
            setTouchQueryState(false)
        else
            for _, data in pairs(Config.paintPartsBackup) do
                if data.clone and data.parent then
                    data.clone.Parent = data.parent
                end
            end
            Config.paintPartsBackup = {}
            for _, conn in ipairs(Config.paintConnections) do
                if conn.Connected then conn:Disconnect() end
            end
            Config.paintConnections = {}
            setTouchQueryState(true)
        end
    end
})

---------------------------------------------------------
-- 19. Anti AFK (防掛機斷線)
---------------------------------------------------------
local antiAfkConn = nil
local antiAfkThread = nil

ToggleObjects["AntiAFK"] = aa57_defense:AddToggle({
    Name = "Anti AFK (防掛機斷線)",
    Default = false,
    Callback = function(Value)
        Config.AntiAFK = Value
        if Value then
            if antiAfkConn then antiAfkConn:Disconnect() end
            antiAfkConn = LocalPlayer.Idled:Connect(function()
                if Config.AntiAFK then
                    UserInputService:CaptureController()
                    UserInputService:ClickButton2(Vector2.new())
                end
            end)
            antiAfkThread = task.spawn(function()
                while Config.AntiAFK do
                    UserInputService:CaptureController()
                    UserInputService:Button1Down(Vector2.new(0,0))
                    task.wait(0.1)
                    UserInputService:Button1Up(Vector2.new(0,0))
                    task.wait(600)
                end
            end)
        else
            if antiAfkConn then antiAfkConn:Disconnect(); antiAfkConn = nil end
            if antiAfkThread then task.cancel(antiAfkThread); antiAfkThread = nil end
        end
    end
})

---------------------------------------------------------
-- 20. Anti Ragdoll (防倒地/防擊倒)
---------------------------------------------------------
ToggleObjects["AntiRagdoll"] = aa57_defense:AddToggle({
    Name = "Anti Ragdoll (防倒地/防擊倒)",
    Default = false,
    Callback = function(Value)
        Config.AntiRagdoll = Value
        local function clearConnections()
            for _, conn in ipairs(Config.antiRagdollConnections) do if conn then conn:Disconnect() end end
            Config.antiRagdollConnections = {}
        end

        local function protectHumanoid(humanoid)
            humanoid.BreakJointsOnDeath = false; humanoid.AutoRotate = true; humanoid.PlatformStand = false
            table.insert(Config.antiRagdollConnections, humanoid.HealthChanged:Connect(function(health)
                if Config.AntiRagdoll and health <= 0 then humanoid.Health = 1 end
            end))
            table.insert(Config.antiRagdollConnections, humanoid:GetPropertyChangedSignal("AutoRotate"):Connect(function()
                if Config.AntiRagdoll and not humanoid.AutoRotate then humanoid.AutoRotate = true end
            end))
            table.insert(Config.antiRagdollConnections, humanoid:GetPropertyChangedSignal("PlatformStand"):Connect(function()
                if Config.AntiRagdoll and humanoid.PlatformStand then humanoid.PlatformStand = false end
            end))
            table.insert(Config.antiRagdollConnections, RunService.RenderStepped:Connect(function()
                if Config.AntiRagdoll and humanoid.Sit and humanoid.SeatPart == nil then humanoid.Sit = false end
            end))
        end

        if Value then
            clearConnections()
            local function onCharacter(char)
                local humanoid = char:WaitForChild("Humanoid", 5)
                if humanoid and Config.AntiRagdoll then protectHumanoid(humanoid) end
            end
            local character = LocalPlayer.Character
            if character then onCharacter(character) end
            if Config.antiRagdollCharAddedConn then Config.antiRagdollCharAddedConn:Disconnect() end
            Config.antiRagdollCharAddedConn = LocalPlayer.CharacterAdded:Connect(onCharacter)
        else
            clearConnections()
            if Config.antiRagdollCharAddedConn then Config.antiRagdollCharAddedConn:Disconnect(); Config.antiRagdollCharAddedConn = nil end
        end
    end
})

---------------------------------------------------------
-- 21. Anti Water (防落水/水面踩踏)
---------------------------------------------------------
ToggleObjects["AntiWater"] = aa57_defense:AddToggle({
    Name = "Anti Water (防落水/水面踩踏)",
    Default = false,
    Callback = function(Value)
        Config.AntiWater = Value
        local map = Workspace:FindFirstChild("Map")
        local alwaysHere = map and map:FindFirstChild("AlwaysHereTweenedObjects")
        local ocean = alwaysHere and alwaysHere:FindFirstChild("Ocean")
        local oceanObject = ocean and ocean:FindFirstChild("Object")
        local oceanModel = oceanObject and oceanObject:FindFirstChild("ObjectModel")
        
        if oceanModel then
            for _, part in pairs(oceanModel:GetChildren()) do
                if part:IsA("BasePart") and part.Name == "Ocean" then
                    part.CanCollide = Value
                end
            end
        end
    end
})

---------------------------------------------------------
-- 22. Break Pcld (破壞軀體防踢模組)
---------------------------------------------------------
local function FindPCLD(hrp)
    if pcldConn then pcldConn:Disconnect() end
    MyPCLD = nil
    pcldConn = RunService.Heartbeat:Connect(function()
        if MyPCLD or not hrp or not hrp.Parent then 
            if pcldConn then pcldConn:Disconnect() pcldConn = nil end
            return
        end
        for _, v in pairs(Workspace:GetChildren()) do 
            if v.Name == "PlayerCharacterLocationDetector" and v:IsA("BasePart") then
                if GetMagnitude(v, hrp) <= 2 then 
                    MyPCLD = v
                    break
                end
            end
        end
    end)
end

ToggleObjects["BreakPcld"] = aa57_defense:AddToggle({
    Name = "Break Pcld (破壞軀體防踢)",
    Default = false,
    Callback = function(Value)
        Config.BreakPcld = Value
        local hkExpectDeath = false
        local hkSalmonList = {}
        hkSalmonList[LocalPlayer.UserId] = true
        
        local function hkApplySalmon(char)
            if not char then return end
            local newHum = char:WaitForChild("Humanoid", 5)
            if not newHum then return end
            local hrp = char:WaitForChild("HumanoidRootPart", 5)
            if hrp then
                FindPCLD(hrp)
            end
            
            if hkSalmonList[LocalPlayer.UserId] and not hkExpectDeath then
                hkExpectDeath = true
                newHum:ChangeState(Enum.HumanoidStateType.Dead)
            else
                hkExpectDeath = false
            end
        end
        
        if Config.BreakPcldConn then Config.BreakPcldConn:Disconnect() end
        if Value then
            Config.BreakPcldConn = LocalPlayer.CharacterAdded:Connect(function(char)
                hkApplySalmon(char)
            end)
            hkSalmonList[LocalPlayer.UserId] = true
            hkExpectDeath = false
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then hum.Health = 0 end
        else
            hkSalmonList[LocalPlayer.UserId] = nil
        end
    end
})

---------------------------------------------------------
-- 23. 不癱軟抓 (被抓立刻掙脫 + 定位回原位 + 動作定格)
---------------------------------------------------------
local isFreezeGrabProcessing = false

local function setCharFrozenState(char, frozen, savedTracks)
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    
    -- 1. 凍結/恢復所有肢體物理狀態
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            part.Anchored = frozen
            if frozen then
                DefenseModule.StopPartMotion(part)
                part.Massless = false
            end
        end
    end

    -- 2. 強制關閉癱軟與定格動畫
    if hum then
        if frozen then
            hum.PlatformStand = false
            hum.Sit = false
            hum.AutoRotate = true
            if hum:GetState() == Enum.HumanoidStateType.Ragdoll or hum:GetState() == Enum.HumanoidStateType.FallingDown then
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            end
            local ragVal = hum:FindFirstChild("Ragdolled")
            if ragVal and ragVal:IsA("BoolValue") then
                ragVal.Value = false
            end

            -- 暫停當前動畫軌道，將動作定格在被抓瞬間
            local animator = hum:FindFirstChildOfClass("Animator")
            if animator and savedTracks then
                for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                    if not savedTracks[track] then
                        savedTracks[track] = track.Speed
                        track:AdjustSpeed(0)
                    end
                end
            end
        else
            -- 恢復動畫原本播放速度
            if savedTracks then
                for track, origSpeed in pairs(savedTracks) do
                    pcall(function()
                        if track and track.IsPlaying then
                            track:AdjustSpeed(origSpeed or 1)
                        end
                    end)
                end
            end
        end
    end
end

ToggleObjects["AntiGrabNoRagdoll"] = aa57_defense:AddToggle({
    Name = "不癱軟抓 (掙脫定格回原位)",
    Default = false,
    Callback = function(Value)
        Config.AntiGrabNoRagdoll = Value
        if Config.noRagdollGrabConn then
            Config.noRagdollGrabConn:Disconnect()
            Config.noRagdollGrabConn = nil
        end

        local Struggle = ReplicatedStorage:FindFirstChild("CharacterEvents") and ReplicatedStorage.CharacterEvents:FindFirstChild("Struggle")
        local StopVel = ReplicatedStorage:FindFirstChild("GameCorrectionEvents") and ReplicatedStorage.GameCorrectionEvents:FindFirstChild("StopAllVelocity")
        local RagdollRemote = ReplicatedStorage:FindFirstChild("CharacterEvents") and ReplicatedStorage.CharacterEvents:FindFirstChild("RagdollRemote")

        if Value then
            Config.noRagdollGrabConn = RunService.Heartbeat:Connect(function()
                if not Config.AntiGrabNoRagdoll or isFreezeGrabProcessing then return end

                local char, root, hum = DefenseModule.GetCharacterAndRoot()
                local head = char and char:FindFirstChild("Head")
                if head and head:FindFirstChild("PartOwner") and root then
                    isFreezeGrabProcessing = true
                    
                    -- 紀錄被抓瞬間的原始位置與朝向
                    local grabbedCFrame = root.CFrame
                    local savedTracks = {}

                    task.spawn(function()
                        -- 立刻發送掙脫與歸零速度封包
                        if Struggle then pcall(function() Struggle:FireServer(LocalPlayer) end) end
                        if StopVel then pcall(function() StopVel:FireServer() end) end
                        if RagdollRemote then pcall(function() RagdollRemote:FireServer(root, 0) end) end

                        -- 立即定位回原位、關閉癱軟並定格動作
                        root.CFrame = grabbedCFrame
                        setCharFrozenState(char, true, savedTracks)

                        local isHeld = LocalPlayer:FindFirstChild("IsHeld")
                        local startTime = tick()

                        -- 持續維持原位與定格狀態直到掙脫（最多保護 4 秒避免卡死）
                        while Config.AntiGrabNoRagdoll and char and char.Parent and (tick() - startTime < 4) do
                            local stillGrabbed = (isHeld and isHeld.Value) or (head and head:FindFirstChild("PartOwner"))
                            if not stillGrabbed then break end

                            if Struggle then pcall(function() Struggle:FireServer(LocalPlayer) end) end
                            if StopVel then pcall(function() StopVel:FireServer() end) end

                            root.CFrame = grabbedCFrame
                            setCharFrozenState(char, true, savedTracks)
                            RunService.Heartbeat:Wait()
                        end

                        -- 掙脫完成後短暫穩住位置再恢復行動與動畫
                        if char and char.Parent and root then
                            root.CFrame = grabbedCFrame
                            DefenseModule.StopPartMotion(root)
                        end
                        task.wait(0.2)
                        setCharFrozenState(char, false, savedTracks)
                        isFreezeGrabProcessing = false
                    end)
                end
            end)
        else
            isFreezeGrabProcessing = false
            setCharFrozenState(LocalPlayer.Character, false, nil)
        end
    end
})

---------------------------------------------------------
-- 初始化 Orion UI 與配置載入
---------------------------------------------------------
if OrionLib and typeof(OrionLib.Init) == "function" then
    pcall(function() OrionLib:Init() end)
end

task.defer(function()
    LoadData()
end)
-- ====== 傳送／拉人／推動／查看視角／房屋傳送／結界破壞與強制刪除 綜合模組（完整分頁與鎖定防誤觸版）====
-- 【🌀】傳送與拉人模組 (獨立變數，完全不覆蓋任何模組)
-- =======================================================

-- 設定全域變數與基礎服務
local playersService = game:GetService("Players")
local runService = game:GetService("RunService")
local userInputService = game:GetService("UserInputService")
local workspaceService = game:GetService("Workspace")
local localPlayer = playersService.LocalPlayer
local currentCamera = workspaceService.CurrentCamera

-- 檢查 OrionLib (aa56) 是否存在，若無則嘗試獲取或提示
local OrionLib = aa56 or getgenv and getgenv().OrionLib
if not OrionLib then
    warn("⚠️ [提示] aa56 (OrionLib) 尚未載入，請確保在載入 OrionLib 後再執行此腳本！")
end

-- 1. 獨立變數定義
local tp_selectedTpPlayer = ""
local tp_selectedTpName = nil
local tp_tpMode = "傳送過去目標"
local tp_trackingEnabled = false
local tp_viewingEnabled = false

local tp_selectedPullPlayer = ""
local tp_selectedPullName = nil
local tp_pullMode = "1. 拉回身前"
local tp_isPulling = false

-- 房屋專屬變數
local tp_houseListMap = {} -- 紀錄 ["選單名稱"] = HouseInstance
local tp_selectedHouseDisplayName = ""
local MIN_HOUSE_DISTANCE = 30 -- 距離去重 (格)

local tp_connections = {}

-- 前方物體選中專屬變數 (新增鎖定機制)
local tp_targetRaycastEnabled = false
local tp_highlightedPart = nil
local tp_lockedPart = nil -- 已鎖定的物體
local tp_selectionBox = nil

-- 2. 輔助函數：取得玩家清單與搜尋
local function tp_GetPlayerList()
    local list = {}
    local localPlr = (rawget(_G, "aa4") and _G.aa4) or aa4 or playersService.LocalPlayer
    local playersTable = (rawget(_G, "aa1") and _G.aa1) or aa1
    local players = (playersTable and playersTable:GetPlayers()) or playersService:GetPlayers()
    for _, p in ipairs(players) do
        if p ~= localPlr then
            table.insert(list, p.DisplayName .. " (@" .. p.Name .. ")")
        end
    end
    if #list == 0 then
        table.insert(list, "無其他玩家")
    end
    return list
end

local function tp_FindPlayerByFormat(fmt)
    local playersTable = (rawget(_G, "aa1") and _G.aa1) or aa1
    local players = (playersTable and playersTable:GetPlayers()) or playersService:GetPlayers()
    for _, p in ipairs(players) do
        if (p.DisplayName .. " (@" .. p.Name .. ")") == fmt then
            return p
        end
    end
    return nil
end

-- 還原相機視角回自己
local function tp_ResetCamera()
    local localPlr = (rawget(_G, "aa4") and _G.aa4) or aa4 or playersService.LocalPlayer
    local myChar = localPlr and localPlr.Character
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    local camera = workspace.CurrentCamera
    if camera and myHum then
        camera.CameraSubject = myHum
    end
end

-- 取得物件中心位置 Position
local function tp_GetObjectPosition(obj)
    if obj:IsA("Model") then
        if obj.PrimaryPart then
            return obj.PrimaryPart.Position
        else
            local cf, _ = obj:GetBoundingBox()
            return cf.Position
        end
    elseif obj:IsA("BasePart") then
        return obj.Position
    end
    return nil
end

-- 🏠 自動搜尋房屋
local function tp_ScanHouses()
    tp_houseListMap = {}
    local options = {}
    local savedPositions = {}
    local seenDisplayNames = {}

    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Model") or obj:IsA("Folder") or obj:IsA("BasePart") then
            local rawName = obj.Name
            local nameLower = string.lower(rawName)

            if string.match(nameLower, ".*house%d*$") then
                local pos = tp_GetObjectPosition(obj)
                if pos then
                    local isTooClose = false
                    for _, savedPos in ipairs(savedPositions) do
                        if (pos - savedPos).Magnitude < MIN_HOUSE_DISTANCE then
                            isTooClose = true
                            break
                        end
                    end

                    if not isTooClose then
                        local ownerName = "無人占領"
                        local ownerVal = obj:FindFirstChild("Owner") or obj:FindFirstChild("Player") or obj:FindFirstChild("HouseOwner")
                        if ownerVal then
                            if ownerVal:IsA("StringValue") and ownerVal.Value ~= "" then
                                ownerName = ownerVal.Value
                            elseif ownerVal:IsA("ObjectValue") and ownerVal.Value then
                                ownerName = ownerVal.Value.Name
                            end
                        end

                        local displayName = rawName .. " (房主: " .. ownerName .. ")"

                        if not seenDisplayNames[displayName] then
                            seenDisplayNames[displayName] = true
                            table.insert(savedPositions, pos)
                            tp_houseListMap[displayName] = obj
                            table.insert(options, displayName)
                        end
                    end
                end
            end
        end
    end

    if #options == 0 then
        table.insert(options, "未搜尋到房屋")
    end

    return options
end

-- 🥷 核心邏輯：使用 NinjaShuriken 機制破壞指定 TargetPart
local function tp_BreakTargetWithShuriken(targetPart)
    local LocalPlayer = (rawget(_G, "aa4") and _G.aa4) or aa4 or playersService.LocalPlayer
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Workspace = game:GetService("Workspace")

    local inv = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
    if not inv then
        local lib = aa56 or OrionLib
        if lib and lib.MakeNotification then
            lib:MakeNotification({Name = "⚠️ 錯誤", Content = "找不到 SpawnedInToys 資料夾！", Time = 3})
        end
        return false
    end

    local currentHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not currentHRP then return false end

    local shur = nil
    local conn = inv.ChildAdded:Connect(function(child)
        if child.Name == "NinjaShuriken" then
            shur = child
            conn:Disconnect()
        end
    end)

    -- 生成 NinjaShuriken
    local menuToys = ReplicatedStorage:FindFirstChild("MenuToys")
    if menuToys and menuToys:FindFirstChild("SpawnToyRemoteFunction") then
        menuToys.SpawnToyRemoteFunction:InvokeServer("NinjaShuriken", currentHRP.CFrame * CFrame.new(5, 8, 20), Vector3.new(0, 0, 0))
    end

    local startTime = tick()
    repeat
        if shur and shur:FindFirstChild("StickyPart") and shur:FindFirstChild("SoundPart") then break end
        task.wait(0.01)
    until tick() - startTime > 0.5

    shur = shur or inv:FindFirstChild("NinjaShuriken")
    if shur then
        local soundPart = shur:FindFirstChild("SoundPart")
        local stickyPart = shur:FindFirstChild("StickyPart")

        if soundPart and stickyPart then
            -- 奪取 Network Owner
            local grabEvents = ReplicatedStorage:FindFirstChild("GrabEvents")
            local setOwner = grabEvents and grabEvents:FindFirstChild("SetNetworkOwner")
            if setOwner then
                for j = 1, 15 do
                    setOwner:FireServer(soundPart, soundPart.CFrame)
                    if soundPart:FindFirstChild("PartOwner") and soundPart.PartOwner.Value == LocalPlayer.Name then break end
                end
            end

            -- 將手裏劍設為無碰撞與透明
            for _, obj in pairs(shur:GetChildren()) do
                if obj:IsA("BasePart") then
                    obj.CanTouch = false
                    obj.CanCollide = false
                    obj.Transparency = 1
                end
            end
            shur.Name = "Noclipped"

            -- 將選中的物體透過 StickyPartEvent 移動至無窮遠破壞
            local playerEvents = ReplicatedStorage:FindFirstChild("PlayerEvents")
            local stickyEvent = playerEvents and playerEvents:FindFirstChild("StickyPartEvent")
            if stickyEvent then
                stickyEvent:FireServer(stickyPart, targetPart, CFrame.new(1e12, 1e12, 1e12))
                return true
            end
        end
    end
    return false
end

-- ==================== [ UI 分頁建立 (防呆保護) ] ====================
local activeLib = aa56 or OrionLib
if not activeLib or not activeLib.MakeTab then
    warn("⚠️ OrionLib 未就緒，無法建立分頁。請確認介面庫已正確載入。")
    return
end

local tp_Tab = activeLib:MakeTab({Name = "傳送與拉人 🌀", Icon = "rbxassetid://4483345998"})

-- ==================== [ 區塊一：傳送／跟蹤／查看視角 ] ====================
tp_Tab:AddSection({ Name = "🌀 傳送／跟蹤／查看視角" })

local tp_Dropdown_TpTarget
local tp_Dropdown_TpMode

tp_Dropdown_TpTarget = tp_Tab:AddDropdown({
    Name = "選擇目標玩家",
    Default = "",
    Options = tp_GetPlayerList(),
    Callback = function(val)
        tp_selectedTpPlayer = val
        local p = tp_FindPlayerByFormat(val)
        tp_selectedTpName = p and p.Name or nil

        if tp_viewingEnabled then
            if tp_selectedTpName then
                local playersTable = (rawget(_G, "aa1") and _G.aa1) or aa1
                local targetPlr = (playersTable and playersTable:FindFirstChild(tp_selectedTpName)) or playersService:FindFirstChild(tp_selectedTpName)
                local tHum = targetPlr and targetPlr.Character and targetPlr.Character:FindFirstChildOfClass("Humanoid")
                if tHum then
                    workspace.CurrentCamera.CameraSubject = tHum
                end
            else
                tp_ResetCamera()
            end
        end
    end
})

tp_Dropdown_TpMode = tp_Tab:AddDropdown({
    Name = "選擇傳送模式",
    Default = "傳送過去目標",
    Options = {"傳送過去目標", "持續傳送跟蹤目標"},
    Callback = function(val)
        tp_tpMode = val
        if val ~= "持續傳送跟蹤目標" and tp_trackingEnabled then
            tp_trackingEnabled = false
        end
    end
})

tp_Tab:AddButton({
    Name = "🚀 執行單次傳送",
    Callback = function()
        if not tp_selectedTpName then
            local lib = aa56 or OrionLib
            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "提示", Content = "請先選擇傳送目標玩家！", Time = 3})
            end
            return
        end

        local playersTable = (rawget(_G, "aa1") and _G.aa1) or aa1
        local targetPlr = (playersTable and playersTable:FindFirstChild(tp_selectedTpName)) or playersService:FindFirstChild(tp_selectedTpName)
        local localPlr = (rawget(_G, "aa4") and _G.aa4) or aa4 or playersService.LocalPlayer
        local myChar = localPlr and localPlr.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")

        if not targetPlr or not targetPlr.Character or not myHRP then return end
        local targetHRP = targetPlr.Character:FindFirstChild("HumanoidRootPart")
        if not targetHRP then return end

        if tp_tpMode == "傳送過去目標" then
            myHRP.CFrame = targetHRP.CFrame * CFrame.new(0, 0, 1)
            
            local lib = aa56 or OrionLib
            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "傳送成功", Content = "已傳送至 " .. targetPlr.DisplayName, Time = 3})
            end
        end
    end
})

tp_Tab:AddToggle({
    Name = "👁️ 開啟/停止 持續跟蹤目標",
    Default = false,
    Callback = function(state)
        tp_trackingEnabled = state
        local lib = aa56 or OrionLib

        if tp_trackingEnabled then
            if not tp_selectedTpName then
                if lib and lib.MakeNotification then
                    lib:MakeNotification({Name = "提示", Content = "請先選擇跟蹤目標玩家！", Time = 3})
                end
                tp_trackingEnabled = false
                return
            end

            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "跟蹤中", Content = "已啟動持續跟蹤！", Time = 3})
            end

            task.spawn(function()
                while tp_trackingEnabled do
                    local playersTable = (rawget(_G, "aa1") and _G.aa1) or aa1
                    local targetPlr = (playersTable and playersTable:FindFirstChild(tp_selectedTpName)) or playersService:FindFirstChild(tp_selectedTpName)
                    if targetPlr and targetPlr.Character and targetPlr.Character:FindFirstChild("HumanoidRootPart") then
                        local localPlr = (rawget(_G, "aa4") and _G.aa4) or aa4 or playersService.LocalPlayer
                        local myChar = localPlr and localPlr.Character
                        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
                        if myHRP then
                            myHRP.CFrame = targetPlr.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 1)
                        end
                    end
                    task.wait(0.05)
                end
            end)
        else
            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "停止跟蹤", Content = "已成功停止持續跟蹤。", Time = 3})
            end
        end
    end
})

tp_Tab:AddToggle({
    Name = "🎥 查看目標玩家視角",
    Default = false,
    Callback = function(state)
        tp_viewingEnabled = state
        local lib = aa56 or OrionLib

        if tp_viewingEnabled then
            if not tp_selectedTpName then
                if lib and lib.MakeNotification then
                    lib:MakeNotification({Name = "提示", Content = "請先選擇目標玩家！", Time = 3})
                end
                tp_viewingEnabled = false
                return
            end

            local playersTable = (rawget(_G, "aa1") and _G.aa1) or aa1
            local targetPlr = (playersTable and playersTable:FindFirstChild(tp_selectedTpName)) or playersService:FindFirstChild(tp_selectedTpName)
            local tHum = targetPlr and targetPlr.Character and targetPlr.Character:FindFirstChildOfClass("Humanoid")

            if tHum then
                workspace.CurrentCamera.CameraSubject = tHum
                if lib and lib.MakeNotification then
                    lib:MakeNotification({Name = "視角已切換", Content = "正在查看 " .. targetPlr.DisplayName .. " 的視角", Time = 3})
                end

                task.spawn(function()
                    while tp_viewingEnabled do
                        local playersTbl = (rawget(_G, "aa1") and _G.aa1) or aa1
                        local curTarget = (playersTbl and playersTbl:FindFirstChild(tp_selectedTpName)) or playersService:FindFirstChild(tp_selectedTpName)
                        local curHum = curTarget and curTarget.Character and curTarget.Character:FindFirstChildOfClass("Humanoid")
                        if curHum then
                            if workspace.CurrentCamera.CameraSubject ~= curHum then
                                workspace.CurrentCamera.CameraSubject = curHum
                            end
                        else
                            tp_ResetCamera()
                        end
                        task.wait(0.2)
                    end
                    tp_ResetCamera()
                end)
            else
                tp_viewingEnabled = false
                if lib and lib.MakeNotification then
                    lib:MakeNotification({Name = "提示", Content = "目標玩家角色尚未載入！", Time = 3})
                end
            end
        else
            tp_ResetCamera()
            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "視角已歸還", Content = "已恢復為自己角色的視角。", Time = 3})
            end
        end
    end
})

-- ==================== [ 區塊二：🏠 房屋列表與傳送 ] ====================
tp_Tab:AddSection({ Name = "🏠 房屋搜尋與傳送" })

local tp_HouseDropdown

tp_HouseDropdown = tp_Tab:AddDropdown({
    Name = "選擇 House 列表",
    Default = "",
    Options = tp_ScanHouses(),
    Callback = function(val)
        tp_selectedHouseDisplayName = val
    end
})

tp_Tab:AddButton({
    Name = "🏠 傳送去選擇的 House",
    Callback = function()
        local lib = aa56 or OrionLib
        if not tp_selectedHouseDisplayName or tp_selectedHouseDisplayName == "" or tp_selectedHouseDisplayName == "未搜尋到房屋" then
            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "提示", Content = "請先選擇有效的 House！", Time = 3})
            end
            return
        end

        local houseObj = tp_houseListMap[tp_selectedHouseDisplayName]
        local localPlr = (rawget(_G, "aa4") and _G.aa4) or aa4 or playersService.LocalPlayer
        local myChar = localPlr and localPlr.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")

        if not myHRP then return end

        if houseObj and houseObj:IsDescendantOf(workspace) then
            local targetPos = nil

            if houseObj:IsA("Model") and houseObj.PrimaryPart then
                targetPos = houseObj.PrimaryPart.CFrame
            elseif houseObj:IsA("Model") then
                local cf, _ = houseObj:GetBoundingBox()
                targetPos = cf
            elseif houseObj:IsA("BasePart") then
                targetPos = houseObj.CFrame
            end

            if targetPos then
                myHRP.CFrame = targetPos * CFrame.new(0, 3, 5)
                if lib and lib.MakeNotification then
                    lib:MakeNotification({Name = "傳送成功", Content = "已成功傳送至 " .. tp_selectedHouseDisplayName, Time = 3})
                end
            end
        else
            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "提示", Content = "找不到該 House 或物件已消失！", Time = 3})
            end
        end
    end
})

tp_Tab:AddButton({
    Name = "🔄 重新搜尋/刷新 House 列表",
    Callback = function()
        local newHouses = tp_ScanHouses()
        if tp_HouseDropdown then
            tp_HouseDropdown:Refresh(newHouses, true)
        end
        local lib = aa56 or OrionLib
        if lib and lib.MakeNotification then
            lib:MakeNotification({Name = "刷新完成", Content = "已成功過濾重複並更新 House 列表！", Time = 3})
        end
    end
})

-- ==================== [ 區塊三：拉人／推動目標控制 ] ====================
tp_Tab:AddSection({ Name = "🧲 拉人／推動目標控制" })

local tp_Dropdown_PullTarget

tp_Dropdown_PullTarget = tp_Tab:AddDropdown({
    Name = "選擇目標玩家",
    Default = "",
    Options = tp_GetPlayerList(),
    Callback = function(val)
        tp_selectedPullPlayer = val
        local p = tp_FindPlayerByFormat(val)
        tp_selectedPullName = p and p.Name or nil
    end
})

tp_Tab:AddDropdown({
    Name = "選擇操作模式",
    Default = "1. 拉回身前",
    Options = {"1. 拉回身前", "2. 推動目標 (向前推)"},
    Callback = function(val)
        tp_pullMode = val
    end
})

tp_Tab:AddButton({
    Name = "⚡ 執行操作 (完整過去·持續發送抓·停留0.5秒)",
    Callback = function()
        local lib = aa56 or OrionLib
        if tp_isPulling then return end
        if not tp_selectedPullName then
            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "提示", Content = "請先選擇目標玩家！", Time = 3})
            end
            return
        end

        local playersTable = (rawget(_G, "aa1") and _G.aa1) or aa1
        local targetPlr = (playersTable and playersTable:FindFirstChild(tp_selectedPullName)) or playersService:FindFirstChild(tp_selectedPullName)
        local localPlr = (rawget(_G, "aa4") and _G.aa4) or aa4 or playersService.LocalPlayer
        local myChar = localPlr and localPlr.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")

        if not targetPlr or not targetPlr.Character or not myHRP then return end
        local targetHRP = targetPlr.Character:FindFirstChild("HumanoidRootPart")
        local targetHum = targetPlr.Character:FindFirstChild("Humanoid")
        if not targetHRP or not targetHum then return end

        tp_isPulling = true

        task.spawn(function()
            local originalCFrame = myHRP.CFrame

            myHRP.CFrame = targetHRP.CFrame * CFrame.new(0, 0, 1)
            task.wait(0.05)

            local grabDuration = 0.5
            local startTime = tick()
            while tick() - startTime < grabDuration do
                if targetHRP and targetHRP.Parent and rawget(_G, "aa11") then
                    _G.aa11:FireServer(targetHRP, targetHRP.CFrame)
                elseif targetHRP and targetHRP.Parent and aa11 then
                    aa11:FireServer(targetHRP, targetHRP.CFrame)
                end
                task.wait(0.05)
            end

            myHRP.CFrame = originalCFrame
            task.wait(0.05)

            if targetHum and targetHRP and targetHRP.Parent then
                targetHum.PlatformStand = true
                
                local att = targetHRP:FindFirstChild("TP_PullAtt") or Instance.new("Attachment")
                att.Name = "TP_PullAtt"
                att.Parent = targetHRP

                local ap = targetHRP:FindFirstChild("TP_PullAP") or Instance.new("AlignPosition")
                ap.Name = "TP_PullAP"
                ap.Mode = Enum.PositionAlignmentMode.OneAttachment
                ap.Attachment0 = att
                ap.MaxForce = math.huge
                ap.MaxVelocity = math.huge
                ap.Responsiveness = 300

                if tp_pullMode == "1. 拉回身前" then
                    ap.Position = originalCFrame.Position + Vector3.new(0, 2, -3)
                else
                    ap.Position = originalCFrame.Position + (originalCFrame.LookVector * 15) + Vector3.new(0, 3, 0)
                end

                ap.Parent = targetHRP

                task.wait(0.3)

                local grabObj = rawget(_G, "aa5") or aa5
                if grabObj and grabObj:FindFirstChild("DestroyGrabLine") then
                    grabObj.DestroyGrabLine:FireServer(targetHRP)
                end

                if ap then ap:Destroy() end
                if att then att:Destroy() end
                targetHum.PlatformStand = false
            end

            tp_isPulling = false

            if lib and lib.MakeNotification then
                local actionName = (tp_pullMode == "1. 拉回身前") and "拉回" or "推動"
                lib:MakeNotification({Name = "操作完成", Content = "已成功" .. actionName .. "目標！", Time = 3})
            end
        end)
    end
})

-- ==================== [ 區塊四：💥 結界破壞與強制刪除 PlotBarrier ] ====================
tp_Tab:AddSection({Name = "結界破壞與強制刪除"})

-- 1. 選中前方固定物體開關
tp_Tab:AddToggle({
    Name = "🎯 開啟/關閉 螢幕中心物體偵測",
    Default = false,
    Callback = function(state)
        tp_targetRaycastEnabled = state
        local lib = aa56 or OrionLib
        
        if state then
            task.spawn(function()
                while tp_targetRaycastEnabled do
                    if not tp_lockedPart then
                        local cam = workspace.CurrentCamera
                        if cam then
                            local viewportSize = cam.ViewportSize
                            local centerRay = cam:ViewportPointToRay(viewportSize.X / 2, viewportSize.Y / 2)
                            
                            local raycastParams = RaycastParams.new()
                            raycastParams.FilterType = Enum.RaycastFilterType.Exclude
                            local localPlr = (rawget(_G, "aa4") and _G.aa4) or aa4 or playersService.LocalPlayer
                            if localPlr and localPlr.Character then
                                raycastParams.FilterDescendantsInstances = {localPlr.Character}
                            end
                            
                            local result = workspace:Raycast(centerRay.Origin, centerRay.Direction * 200, raycastParams)
                            if result and result.Instance then
                                tp_highlightedPart = result.Instance
                                
                                if not tp_selectionBox then
                                    tp_selectionBox = Instance.new("Highlight")
                                    tp_selectionBox.Name = "TP_TargetHighlight"
                                    tp_selectionBox.FillColor = Color3.fromRGB(0, 255, 255)
                                    tp_selectionBox.OutlineColor = Color3.fromRGB(255, 255, 255)
                                    tp_selectionBox.FillTransparency = 0.4
                                    tp_selectionBox.Parent = workspace
                                end
                                tp_selectionBox.Adornee = tp_highlightedPart
                                tp_selectionBox.FillColor = Color3.fromRGB(0, 255, 255)
                            else
                                tp_highlightedPart = nil
                                if tp_selectionBox then
                                    tp_selectionBox.Adornee = nil
                                end
                            end
                        end
                    end
                    task.wait(0.1)
                end
                
                if tp_selectionBox then
                    tp_selectionBox:Destroy()
                    tp_selectionBox = nil
                end
                tp_highlightedPart = nil
                tp_lockedPart = nil
            end)
            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "偵測開啟", Content = "請將畫面中心對準要破壞的目標", Time = 2})
            end
        else
            if tp_selectionBox then
                tp_selectionBox:Destroy()
                tp_selectionBox = nil
            end
            tp_highlightedPart = nil
            tp_lockedPart = nil
        end
    end
})

-- 鎖定按鈕
tp_Tab:AddButton({
    Name = "🔒 鎖定 / 解鎖 當前瞄準物體",
    Callback = function()
        local lib = aa56 or OrionLib
        if tp_lockedPart then
            tp_lockedPart = nil
            if tp_selectionBox then
                tp_selectionBox.FillColor = Color3.fromRGB(0, 255, 255)
            end
            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "🔓 已解鎖", Content = "已解除鎖定，重新開始即時偵測", Time = 2})
            end
        elseif tp_highlightedPart then
            tp_lockedPart = tp_highlightedPart
            if tp_selectionBox then
                tp_selectionBox.FillColor = Color3.fromRGB(255, 0, 0)
            end
            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "🔒 已鎖定", Content = "目標已鎖定（紅框），手指碰螢幕不會更換目標！", Time = 2})
            end
        else
            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "⚠️ 提示", Content = "當前未瞄準任何物體！", Time = 2})
            end
        end
    end
})

-- 2. 套用 NinjaShuriken 邏輯：破壞選中物體
tp_Tab:AddButton({
    Name = "💥 破壞準心指向物體 (拆地板/建築)",
    Callback = function()
        local targetObj = tp_lockedPart or tp_highlightedPart
        local lib = aa56 or OrionLib

        if not targetObj or not targetObj.Parent then
            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "⚠️ 提示", Content = "請先將螢幕中心對準物體或先點擊「鎖定」！", Time = 3})
            end
            return
        end

        local success = tp_BreakTargetWithShuriken(targetObj)

        if success then
            if tp_selectionBox then
                tp_selectionBox.Adornee = nil
            end
            tp_highlightedPart = nil
            tp_lockedPart = nil

            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "✅ 破壞完成", Content = "已成功將物體移除至極遠處！", Time = 3})
            end
        else
            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "❌ 失敗", Content = "破壞失敗，請確認 SpawnedInToys 是否存在！", Time = 3})
            end
        end
    end
})

tp_Tab:AddButton({
    Name = "結界破壞並拆除結界 💥",
    Callback = function()
        local LocalPlayer = (rawget(_G, "aa4") and _G.aa4) or aa4 or playersService.LocalPlayer
        local Workspace = workspace
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local OrionLib = aa56 or OrionLib

        local plotItems = Workspace:FindFirstChild("PlotItems")
        if plotItems then
            local playersInPlots = plotItems:FindFirstChild("PlayersInPlots")
            if playersInPlots and playersInPlots:FindFirstChild(LocalPlayer.Name) then
                if OrionLib and OrionLib.MakeNotification then
                    OrionLib:MakeNotification({Name = "⚠️ 錯誤", Content = "請在房屋外執行此功能", Time = 3})
                end
                return
            end
        end
        if not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
            if OrionLib and OrionLib.MakeNotification then
                OrionLib:MakeNotification({Name = "⚠️ 錯誤", Content = "找不到角色", Time = 3})
            end
            return
        end
        local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if not humanoid then
            if OrionLib and OrionLib.MakeNotification then
                OrionLib:MakeNotification({Name = "⚠️ 錯誤", Content = "找不到 Humanoid", Time = 3})
            end
            return
        end
        if not ReplicatedStorage:FindFirstChild("MenuToys") then
            if OrionLib and OrionLib.MakeNotification then
                OrionLib:MakeNotification({Name = "⚠️ 錯誤", Content = "找不到 MenuToys", Time = 3})
            end
            return
        end
        
        pcall(function()
            local hrp = LocalPlayer.Character.HumanoidRootPart
            local originalPos = hrp.CFrame
            local originalWalkSpeed = humanoid.WalkSpeed
            humanoid.WalkSpeed = 0
            
            ReplicatedStorage.MenuToys.SpawnToyRemoteFunction:InvokeServer("InstrumentWoodwindOcarina", 
                CFrame.new(184.148834, -5.54824972, 498.136749), Vector3.new(0, 34, 0))
            task.wait(0.4)
            
            local toyFolder = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
            local ocarina = toyFolder and toyFolder:FindFirstChild("InstrumentWoodwindOcarina")
            if ocarina and ocarina:FindFirstChild("HoldPart") then
                ocarina.HoldPart.HoldItemRemoteFunction:InvokeServer(ocarina, Workspace[LocalPlayer.Name])
                hrp.CFrame = CFrame.new(304.06, 25.77, 488.54)
                task.wait(0.21)
                ReplicatedStorage.MenuToys.DestroyToy:FireServer(ocarina)
                hrp.CFrame = originalPos
                task.wait(0.7)
                
                ReplicatedStorage.MenuToys.SpawnToyRemoteFunction:InvokeServer("Campfire", 
                    CFrame.new(257.638672, -5.57392979, 450.103638), Vector3.new(0, 161.972))
                humanoid.WalkSpeed = originalWalkSpeed

                local count = 0
                for _, obj in ipairs(Workspace:GetDescendants()) do
                    local nameLower = string.lower(obj.Name)
                    if nameLower == "plotbarrier" or string.find(nameLower, "barrier") or string.find(nameLower, "shield") then
                        pcall(function()
                            obj:Destroy()
                            count = count + 1
                        end)
                    end
                end

                if OrionLib and OrionLib.MakeNotification then
                    OrionLib:MakeNotification({Name = "✅ 成功", Content = "已成功破壞結界並清除 " .. count .. " 個防禦物件！", Time = 3})
                end
            end
        end)
    end
})

tp_Tab:AddButton({
    Name = "🗑️ 強制刪除畫面中的 PlotBarrier 結界",
    Callback = function()
        local count = 0
        for _, obj in ipairs(workspace:GetDescendants()) do
            local nameLower = string.lower(obj.Name)
            if nameLower == "plotbarrier" or string.find(nameLower, "barrier") then
                pcall(function()
                    obj:Destroy()
                    count = count + 1
                end)
            end
        end

        local lib = aa56 or OrionLib
        if lib and lib.MakeNotification then
            lib:MakeNotification({Name = "結界清除", Content = "已成功刪除 " .. count .. " 個結界物件！", Time = 3})
        end
    end
})

-- 破壞 Plot 1 ~ 5
tp_Tab:AddButton({
    Name = "🥷 破壞所有 Plots (Plot 1 ~ 5) 💥",
    Callback = function()
        local LocalPlayer = (rawget(_G, "aa4") and _G.aa4) or aa4 or playersService.LocalPlayer
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local Workspace = game:GetService("Workspace")
        local lib = aa56 or OrionLib

        local inv = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
        if not inv then
            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "⚠️ 錯誤", Content = "SpawnedInToys not found", Time = 3})
            end
            return
        end
        
        local function getHRP()
            if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                return LocalPlayer.Character.HumanoidRootPart
            end
            local character = LocalPlayer.CharacterAdded:Wait()
            return character:WaitForChild("HumanoidRootPart")
        end
        
        local currentHRP = getHRP()
        if not currentHRP then return end

        task.spawn(function()
            for i = 1, 5 do
                local shur = nil
                local conn = inv.ChildAdded:Connect(function(child)
                    if child.Name == "NinjaShuriken" then
                        shur = child
                        conn:Disconnect()
                    end
                end)
                
                local menuToys = ReplicatedStorage:FindFirstChild("MenuToys")
                if menuToys and menuToys:FindFirstChild("SpawnToyRemoteFunction") then
                    menuToys.SpawnToyRemoteFunction:InvokeServer("NinjaShuriken", currentHRP.CFrame * CFrame.new(5, 8, 20), Vector3.new(0, 0, 0))
                end
                
                local startTime = tick()
                repeat
                    if shur and shur:FindFirstChild("StickyPart") and shur:FindFirstChild("SoundPart") then break end
                    task.wait(0.01)
                until tick() - startTime > 0.5
                
                shur = shur or inv:FindFirstChild("NinjaShuriken")
                if shur then
                    local soundPart = shur:FindFirstChild("SoundPart")
                    local stickyPart = shur:FindFirstChild("StickyPart")
                    if soundPart and stickyPart then
                        local grabEvents = ReplicatedStorage:FindFirstChild("GrabEvents")
                        local setOwner = grabEvents and grabEvents:FindFirstChild("SetNetworkOwner")
                        if setOwner then
                            for j = 1, 15 do
                                setOwner:FireServer(soundPart, soundPart.CFrame)
                                if soundPart:FindFirstChild("PartOwner") and soundPart.PartOwner.Value == LocalPlayer.Name then break end
                            end
                        end
                        
                        local bbGui = Instance.new("BillboardGui")
                        bbGui.Name = "HouseNumberTag_" .. i
                        bbGui.Size = UDim2.new(0, 100, 0, 50)
                        bbGui.StudsOffset = Vector3.new(0, 3, 0)
                        bbGui.AlwaysOnTop = true
                        
                        local textLabel = Instance.new("TextLabel")
                        textLabel.Size = UDim2.new(1, 0, 1, 0)
                        textLabel.BackgroundTransparency = 1
                        textLabel.Text = "房屋 " .. i
                        textLabel.TextColor3 = Color3.fromRGB(0, 255, 255)
                        textLabel.TextStrokeTransparency = 0
                        textLabel.TextSize = 22
                        textLabel.Font = Enum.Font.SourceSansBold
                        textLabel.Parent = bbGui
                        
                        bbGui.Parent = soundPart

                        for _, obj in pairs(shur:GetChildren()) do
                            if obj:IsA("BasePart") then
                                obj.CanTouch = false
                                obj.CanCollide = false
                                obj.Transparency = 1
                            end
                        end
                        
                        shur.Name = "Noclipped"
                        local plotsFolder = Workspace:FindFirstChild("Plots")
                        local plot = plotsFolder and plotsFolder:FindFirstChild("Plot" .. i)
                        if plot then
                            local plotArea = plot:FindFirstChild("PlotArea")
                            if plotArea then
                                local playerEvents = ReplicatedStorage:FindFirstChild("PlayerEvents")
                                local stickyEvent = playerEvents and playerEvents:FindFirstChild("StickyPartEvent")
                                if stickyEvent then
                                    stickyEvent:FireServer(stickyPart, plotArea, CFrame.new(1e12, 1e12, 1e12))
                                end
                            end
                        end
                    end
                end
                task.wait(0.1)
            end
            
            if lib and lib.MakeNotification then
                lib:MakeNotification({Name = "✅ 完成", Content = "已成功破壞 Plot 1 ~ 5 並顯示房屋編號！", Time = 3})
            end
        end)
    end
})

tp_Tab:AddParagraph("使用說明", "・開啟「螢幕中心物體偵測」後，預設固定從螢幕正中央發射射線標記（青框）。\n・為避免手碰觸螢幕時誤換目標，對準後可先按「🔒 鎖定」，變為紅框後目標即被鎖定。\n・鎖定後按「破壞」即可精準拆除目標！")

-- ==================== [ 自動刷新下拉選單 ] ====================
local function tp_RefreshAllDropdowns()
    local options = tp_GetPlayerList()
    if tp_Dropdown_TpTarget then tp_Dropdown_TpTarget:Refresh(options, true) end
    if tp_Dropdown_PullTarget then tp_Dropdown_PullTarget:Refresh(options, true) end
    
    local houseOptions = tp_ScanHouses()
    if tp_HouseDropdown then tp_HouseDropdown:Refresh(houseOptions, true) end
end

local playersTable = (rawget(_G, "aa1") and _G.aa1) or aa1
if playersTable and playersTable.PlayerAdded then
    playersTable.PlayerAdded:Connect(function()
        task.wait(0.5)
        tp_RefreshAllDropdowns()
    end)
    playersTable.PlayerRemoving:Connect(tp_RefreshAllDropdowns)
else
    playersService.PlayerAdded:Connect(function()
        task.wait(0.5)
        tp_RefreshAllDropdowns()
    end)
    playersService.PlayerRemoving:Connect(tp_RefreshAllDropdowns)
end
-- =========== 巨人踢 v2.2.8 (即時偵測離開巨人坐姿並立刻重新坐下 + 移除防踢整合) ===========
-- ===========================================================================================================

task.spawn(function()
	task.wait(1.0)

	-- 0. 環境服務
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Workspace = game:GetService("Workspace")
	local RunService = game:GetService("RunService")
	local UserInputService = game:GetService("UserInputService")
	local LocalPlayer = Players.LocalPlayer

	-- 嘗試自動對接主視窗
	local gk_MainWindow = nil
	pcall(function()
		gk_MainWindow = aa56 or Window or UI or Rayfield or OrionLib
		if not gk_MainWindow then
			for _, v in pairs(getfenv()) do
				if type(v) == "table" and (rawget(v, "MakeTab") or rawget(v, "CreateTab")) then
					gk_MainWindow = v
					break
				end
			end
		end
	end)

	if not gk_MainWindow then
		warn("[巨人踢模組] ❌ 尚未偵測到主視窗，請確認是否已載入主腳本！")
		return
	end

	-- =========================================================================================
	-- 1. 巨人踢底層核心工具與共用程序打包 (GKLib 封包)
	-- =========================================================================================
	local GKLib = {}
	local frozenTargets = {} -- [Player] = { WalkSpeed = ..., JumpPower = ..., JumpHeight = ... }

	local ANTI_KICK_TOY_NAMES = {
		"NinjaKunai",
		"SpookyCandle1",
		"ClockAlarm",
		"FoodDonut",
		"FoodPlate",
		"NinjaShuriken",
		"AntiKick",
	}

	function GKLib.getChar() return LocalPlayer.Character end
	function GKLib.getRoot()
		local c = GKLib.getChar()
		return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso"))
	end
	function GKLib.getHum()
		local c = GKLib.getChar()
		return c and c:FindFirstChildOfClass("Humanoid")
	end
	function GKLib.getInv()
		return Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
	end

	function GKLib.SetNetworkOwner(part, cf)
		if not part or not part.Parent then return end
		local ge = ReplicatedStorage:FindFirstChild("GrabEvents")
		local root = GKLib.getRoot()
		local targetCF = cf or (root and root.CFrame)
		if ge and ge:FindFirstChild("SetNetworkOwner") and targetCF then
			pcall(function() ge.SetNetworkOwner:FireServer(part, targetCF) end)
		end
	end

	function GKLib.IsTargetValid(target)
		if not target or not target.Parent or not target:IsDescendantOf(Players) then return false end
		local char = target.Character
		if not char or not char.Parent then return false end
		local root = char:FindFirstChild("HumanoidRootPart")
		local hum = char:FindFirstChild("Humanoid")
		return root and hum and hum.Health > 0
	end

	function GKLib.hasPartOwner(part)
		if not part or not part.Parent then return false end
		local po = part:FindFirstChild("PartOwner")
		if not po then return false end
		if po:IsA("ObjectValue") then
			return po.Value == LocalPlayer
		elseif po:IsA("StringValue") then
			return po.Value == LocalPlayer.Name
		end
		return true
	end

	function GKLib.getAntiKickTargets(targetNames)
		if targetNames and #targetNames > 0 then
			local list = {}
			for _, name in ipairs(targetNames) do
				local p = Players:FindFirstChild(name)
				if p and p ~= LocalPlayer then
					table.insert(list, p)
				end
			end
			return list
		end

		local allOthers = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p and p ~= LocalPlayer then
				table.insert(allOthers, p)
			end
		end
		return allOthers
	end

	function GKLib.RemoveAntiKickStep(targetNames)
		local grabEv = ReplicatedStorage:FindFirstChild("GrabEvents")
		local setOwner = grabEv and grabEv:FindFirstChild("SetNetworkOwner")
		if not setOwner then return end

		for _, target in ipairs(GKLib.getAntiKickTargets(targetNames)) do
			local spawned = Workspace:FindFirstChild(target.Name .. "SpawnedInToys")
			if spawned then
				for _, toyName in ipairs(ANTI_KICK_TOY_NAMES) do
					local toy = spawned:FindFirstChild(toyName)
					local part = toy and toy:FindFirstChild("SoundPart")
					if part and part:IsA("BasePart") then
						pcall(function()
							setOwner:FireServer(part, part.CFrame)
						end)
						pcall(function()
							if GKLib.hasPartOwner(part) and part.Parent then
								part.CFrame = CFrame.new(0, 1000, 0)
							end
						end)
					end
				end
			end
		end
	end

	-- 🔒 強制凍結 / 完整恢復目標動作與物理狀態
	function GKLib.FreezeTargetAction(target, freeze)
		if not target then return end
		local char = target.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")

		if freeze then
			if hum and hum.Health > 0 then
				if not frozenTargets[target] then
					frozenTargets[target] = {
						WalkSpeed = hum.WalkSpeed,
						JumpPower = hum.JumpPower,
						JumpHeight = hum.JumpHeight,
					}
				end

				pcall(function()
					hum.WalkSpeed = 0
					hum.JumpPower = 0
					hum.JumpHeight = 0
					hum.PlatformStand = true
					hum.Sit = true
				end)
			end

			if char then
				pcall(function()
					local animator = hum and hum:FindFirstChildOfClass("Animator")
					if animator then
						for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
							track:Stop(0)
						end
					end
					for _, desc in ipairs(char:GetDescendants()) do
						if desc:IsA("AnimationController") then
							local subAnim = desc:FindFirstChildOfClass("Animator")
							if subAnim then
								for _, track in ipairs(subAnim:GetPlayingAnimationTracks()) do
									track:Stop(0)
								end
							end
						elseif desc:IsA("BasePart") then
                            desc.AssemblyLinearVelocity = Vector3.zero
                            desc.AssemblyAngularVelocity = Vector3.zero
                        end
                    end
                end)
            end
        else
            local saved = frozenTargets[target]
            frozenTargets[target] = nil
            if hum and hum.Parent and hum.Health > 0 then
                pcall(function()
                    hum.PlatformStand = false
                    hum.Sit = false
                    if saved then
                        hum.WalkSpeed = (saved.WalkSpeed and saved.WalkSpeed > 0) and saved.WalkSpeed or 16
                        if hum.UseJumpPower then
                            hum.JumpPower = (saved.JumpPower and saved.JumpPower > 0) and saved.JumpPower or 50
                        else
                            hum.JumpHeight = (saved.JumpHeight and saved.JumpHeight > 0) and saved.JumpHeight or 7.2
                        end
                    else
                        hum.WalkSpeed = 16
                        if hum.UseJumpPower then
                            hum.JumpPower = 50
                        else
                            hum.JumpHeight = 7.2
                        end
                    end
                    hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                end)
            end
            if char and char.Parent then
                pcall(function()
                    for _, desc in ipairs(char:GetDescendants()) do
                        if desc:IsA("BasePart") then
                            desc.AssemblyLinearVelocity = Vector3.zero
                            desc.AssemblyAngularVelocity = Vector3.zero
                        end
                    end
                end)
            end
        end
    end

    function GKLib.UnfreezeAllTargets()
        for target in pairs(frozenTargets) do
            GKLib.FreezeTargetAction(target, false)
        end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                if hum and (hum.PlatformStand or hum.Sit or hum.WalkSpeed == 0) then
                    GKLib.FreezeTargetAction(plr, false)
                end
            end
        end
        table.clear(frozenTargets)
    end

    function GKLib.ApplyCFrame(part, cf)
        if not part or not part.Parent then return end
        part.CFrame = cf
        part.Velocity = Vector3.zero
        part.RotVelocity = Vector3.zero
        if part:IsA("BasePart") then
            part.AssemblyLinearVelocity = Vector3.zero
            part.AssemblyAngularVelocity = Vector3.zero
        end
    end

    function GKLib.KeepUpright(part, targetCF)
        if not part or not part.Parent then return end
        local _, yAngle, _ = targetCF:ToOrientation()
        GKLib.ApplyCFrame(part, CFrame.new(targetCF.Position) * CFrame.Angles(0, yAngle, 0))
    end

    function GKLib.getToy(toyName)
        local inv = GKLib.getInv()
        if inv and inv:FindFirstChild(toyName) then return inv[toyName] end
        local plotItems = Workspace:FindFirstChild("PlotItems")
        if plotItems then
            for _, p in pairs(plotItems:GetChildren()) do
                local m = p:FindFirstChild(toyName)
                if m and m:FindFirstChild("PlayerValue") and m.PlayerValue.Value == LocalPlayer.Name then
                    return m
                end
            end
        end
        return nil
    end

    function GKLib.spawnToy(toyName)
        local toy = GKLib.getToy(toyName)
        if toy then return toy end
        local menuToys = ReplicatedStorage:FindFirstChild("MenuToys")
        local root = GKLib.getRoot()
        if menuToys and menuToys:FindFirstChild("SpawnToyRemoteFunction") and root then
            pcall(function()
                menuToys.SpawnToyRemoteFunction:InvokeServer(toyName, root.CFrame, Vector3.zero)
            end)
            task.wait(0.1)
            return GKLib.getToy(toyName)
        end
        return nil
    end

    function GKLib.destroyToy(toyName)
        local toy = GKLib.getToy(toyName)
        local menuToys = ReplicatedStorage:FindFirstChild("MenuToys")
        if toy and menuToys and menuToys:FindFirstChild("DestroyToy") then
            pcall(function() menuToys.DestroyToy:FireServer(toy) end)
        end
    end

    -- 🧹 完整手臂與連接物件重置恢復（含全面解凍目標動作）
    function GKLib.resetHands()
        GKLib.UnfreezeAllTargets()
        local blob = GKLib.getCurrentBlobman()
        pcall(function()
            local GE = ReplicatedStorage:FindFirstChild("GrabEvents")

            -- 1. 銷毀所有玩家身上的 GrabLine
            if GE and GE:FindFirstChild("DestroyGrabLine") then
                for _, p in ipairs(Players:GetPlayers()) do
                    if p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                        GE.DestroyGrabLine:FireServer(p.Character.HumanoidRootPart)
                    end
                end
                if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                    GE.DestroyGrabLine:FireServer(LocalPlayer.Character.HumanoidRootPart)
                end
            end

            -- 2. 透過 CreatureDrop 釋放雙手夾取的目標焊接 (Welds)
            if blob then
                local scriptObj = blob:FindFirstChild("BlobmanSeatAndOwnerScript")
                local CD = scriptObj and scriptObj:FindFirstChild("CreatureDrop")

                for _, detName in ipairs({"RightDetector", "LeftDetector"}) do
                    local det = blob:FindFirstChild(detName)
                    if det then
                        for _, child in pairs(det:GetChildren()) do
                            if child:IsA("Weld") or child.Name:match("Weld") then
                                if CD then CD:FireServer(child) end
                            end
                        end
                    end
                end
            end
        end)
        GKLib.UnfreezeAllTargets()
    end

    function GKLib.getCurrentBlobman()
        local hum = GKLib.getHum()
        if hum and hum.SeatPart then
            local seat = hum.SeatPart
            local model = seat.Parent
            if model and (model.Name == "CreatureBlobman" or model:FindFirstChild("BlobmanSeatAndOwnerScript")) then
                return model
            end
        end
        return GKLib.getToy("CreatureBlobman")
    end

    function GKLib.getBlobmanSeat()
        local blob = GKLib.getCurrentBlobman()
        if not blob then return nil end
        return blob:FindFirstChild("VehicleSeat") or blob:FindFirstChildOfClass("VehicleSeat") or blob:FindFirstChildOfClass("Seat")
    end

    function GKLib.isSittingOnBlobman()
        local hum = GKLib.getHum()
        local seat = GKLib.getBlobmanSeat()
        if not hum or not seat then return false end
        return hum.SeatPart == seat
    end

    function GKLib.ensureSitBlobman()
        local blob = GKLib.getCurrentBlobman() or GKLib.spawnToy("CreatureBlobman")
        if not blob then return false end
        local seat = GKLib.getBlobmanSeat()
        if not seat then return false end

        local occupant = seat.Occupant
        if occupant and occupant ~= GKLib.getHum() then
            local otherChar = occupant.Parent
            local otherPlayer = Players:GetPlayerFromCharacter(otherChar)
            local root = GKLib.getRoot()
            local scriptObj = blob:FindFirstChild("BlobmanSeatAndOwnerScript")
            local CG = scriptObj and scriptObj:FindFirstChild("CreatureGrab")
            local GE = ReplicatedStorage:WaitForChild("GrabEvents", 1)
            local R_Det = blob:FindFirstChild("RightDetector")

            if otherPlayer and GKLib.IsTargetValid(otherPlayer) and root and CG and GE and R_Det then
                local otherRoot = otherChar:FindFirstChild("HumanoidRootPart")
                if otherRoot then
                    pcall(function()
                        local weld = R_Det:FindFirstChild("RightWeld") or R_Det:FindFirstChildWhichIsA("Weld")
                        occupant.Sit = false
                        GKLib.ApplyCFrame(otherRoot, root.CFrame + Vector3.new(0, 10, 0))
                        GE.SetNetworkOwner:FireServer(otherRoot, root.CFrame)
                        CG:FireServer(R_Det, otherRoot, weld)
                    end)
                    task.wait(0.03)
                end
            else
                occupant.Sit = false
            end
            task.wait(0.03)
        end

        local hum = GKLib.getHum()
        if hum and hum.Health > 0 and not GKLib.isSittingOnBlobman() then
            pcall(function()
                hum.Sit = false
                seat:Sit(hum)
            end)
            task.wait(0.03)
        end
        return GKLib.isSittingOnBlobman()
    end

    function GKLib.disableCreatureAnimations(blob)
        pcall(function()
            local ce = ReplicatedStorage:FindFirstChild("CreatureEvents")
            if ce then
                local animRemote = ce:FindFirstChild("PlayCreatureAnimation")
                if animRemote and animRemote:IsA("RemoteEvent") then
                    animRemote.OnClientEvent:Connect(function() return end)
                end
            end
        end)
    end

    function GKLib.EnsureReadyForKick()
        if not GKLib.isSittingOnBlobman() then
            GKLib.ensureSitBlobman()
            task.wait(0.05)
        end
        local seat = GKLib.getBlobmanSeat()
        if not seat then return nil, nil, nil, nil, nil end
        local blob = seat.Parent
        GKLib.disableCreatureAnimations(blob)
        local blobRoot = blob:FindFirstChild("HumanoidRootPart") or blob.PrimaryPart
        local scriptObj = blob:FindFirstChild("BlobmanSeatAndOwnerScript")
        local CG = scriptObj and scriptObj:FindFirstChild("CreatureGrab")
        local CD = scriptObj and scriptObj:FindFirstChild("CreatureDrop")
        local GE = ReplicatedStorage:WaitForChild("GrabEvents")
        return blob, blobRoot, CG, CD, GE
    end

    -- 🛠️ 修正：抓取目標後穩定回原位，並確保巨人能重新抓握與鎖定目標
    function GKLib.ReturnBlobToSavedPos(blobRoot, target, CG, GE, detector, savedPos, checkRunningFunc)
        if not blobRoot or not savedPos then return end
        local returnStart = tick()
        while tick() - returnStart < 0.14 and (not checkRunningFunc or checkRunningFunc()) do
            if not blobRoot or not blobRoot.Parent then break end
            GKLib.ApplyCFrame(blobRoot, savedPos)
            GKLib.SetNetworkOwner(blobRoot, savedPos)
            if target and GKLib.IsTargetValid(target) then
                local tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                if tRoot then
                    GKLib.FreezeTargetAction(target, true)
                    pcall(function()
                        local weld = detector and (detector:FindFirstChild("RightWeld") or detector:FindFirstChild("LeftWeld") or detector:FindFirstChildWhichIsA("Weld"))
                        GE.SetNetworkOwner:FireServer(tRoot, savedPos)
                        if CG and detector then
                            CG:FireServer(detector, tRoot, weld)
                        end
                    end)
                end
            end
            RunService.Heartbeat:Wait()
        end
        if blobRoot and blobRoot.Parent then
            GKLib.ApplyCFrame(blobRoot, savedPos)
        end
    end

    function GKLib.GrabTargetAtPos(blobRoot, target, CG, GE, detector, checkRunningFunc, returnPos)
        local tChar = target and target.Character
        local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
        if not tRoot or not blobRoot then return end

        GKLib.FreezeTargetAction(target, true)
        local weld = detector and (detector:FindFirstChild("RightWeld") or detector:FindFirstChild("LeftWeld") or detector:FindFirstChildWhichIsA("Weld"))
        local bringStart = tick()
        while tick() - bringStart < 0.18 and checkRunningFunc() do
            if not GKLib.IsTargetValid(target) then break end
            tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
            if not tRoot then break end

            GKLib.FreezeTargetAction(target, true)
            GKLib.ApplyCFrame(blobRoot, tRoot.CFrame)
            pcall(function()
                if CG and detector then CG:FireServer(detector, tRoot, weld) end
                GE.CreateGrabLine:FireServer(tRoot, Vector3.zero, tRoot.Position, false)
                GE.SetNetworkOwner:FireServer(tRoot, blobRoot.CFrame)
            end)
            RunService.Heartbeat:Wait()
        end

        if returnPos and checkRunningFunc() then
            GKLib.ReturnBlobToSavedPos(blobRoot, target, CG, GE, detector, returnPos, checkRunningFunc)
        end
    end

    function GKLib.ProcessSingleTargetKick(GE, CG, CD, detector, target, targetCF, humPlatformStand)
        if not GKLib.IsTargetValid(target) then return end
        local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
        local tHum = target.Character:FindFirstChild("Humanoid")
        if not tRoot or not tHum then return end

        GKLib.FreezeTargetAction(target, true)
        GKLib.KeepUpright(tRoot, targetCF)
        pcall(function()
            local weld = detector and (detector:FindFirstChild("RightWeld") or detector:FindFirstChild("LeftWeld") or detector:FindFirstChildWhichIsA("Weld"))
            if humPlatformStand ~= false then
                tHum.PlatformStand, tHum.Sit = true, true
            end
            GE.SetNetworkOwner:FireServer(tRoot, targetCF)
            if detector and weld then CD:FireServer(weld) end
            GE.DestroyGrabLine:FireServer(tRoot)
            if CG and detector then CG:FireServer(detector, tRoot, weld) end
            GE.CreateGrabLine:FireServer(tRoot, Vector3.zero, tRoot.Position, false)
        end)
    end

    -- ==========================================
    -- 2. UI 選單與動態玩家列表更新
    -- ==========================================
    local selectedTargetPlayer = nil
    local selectedLeftTarget = nil
    local selectedRightTarget = nil
    local selectedKickMode = "67踢"
    local autoSitEnabled = false
    local triggerActiveMode = nil

    local function getPlayerListFormatted()
        local list = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                table.insert(list, plr.DisplayName .. " (" .. plr.Name .. ")")
            end
        end
        return list
    end

    local function getPlayerFromSelection(selection)
        if not selection or selection == "" then return nil end
        local username = selection:match("%((.-)%)")
        return username and Players:FindFirstChild(username) or Players:FindFirstChild(selection)
    end

    local function restartCurrentKickMode()
        if autoSitEnabled and triggerActiveMode then
            triggerActiveMode(true)
        end
    end

    local _, KickTab = pcall(function()
        return gk_MainWindow:MakeTab({Name = "巨人踢專區 🦶", Icon = "rbxassetid://7733916988", PremiumOnly = false})
    end)

    KickTab:AddSection({Name = "--- [ 選擇打擊目標與模式 ] ---"})

    local gk_PlayerDropdown = KickTab:AddDropdown({
        Name = "選擇主打擊目標", Default = "", Options = getPlayerListFormatted(),
        Callback = function(val)
            local prevTarget = selectedTargetPlayer
            selectedTargetPlayer = getPlayerFromSelection(val)
            if prevTarget and prevTarget ~= selectedTargetPlayer then
                GKLib.FreezeTargetAction(prevTarget, false)
            end
            restartCurrentKickMode()
        end
    })

    local gk_LeftDropdown = KickTab:AddDropdown({
        Name = "【雙踢】左手抓取目標", Default = "", Options = getPlayerListFormatted(),
        Callback = function(val)
            local prevTarget = selectedLeftTarget
            selectedLeftTarget = getPlayerFromSelection(val)
            if prevTarget and prevTarget ~= selectedLeftTarget and prevTarget ~= selectedRightTarget then
                GKLib.FreezeTargetAction(prevTarget, false)
            end
            restartCurrentKickMode()
        end
    })

    local gk_RightDropdown = KickTab:AddDropdown({
        Name = "【雙踢】右手抓取目標", Default = "", Options = getPlayerListFormatted(),
        Callback = function(val)
            local prevTarget = selectedRightTarget
            selectedRightTarget = getPlayerFromSelection(val)
            if prevTarget and prevTarget ~= selectedRightTarget and prevTarget ~= selectedLeftTarget then
                GKLib.FreezeTargetAction(prevTarget, false)
            end
            restartCurrentKickMode()
        end
    })

    local function refreshAllDropdowns()
        local list = getPlayerListFormatted()
        pcall(function()
            if gk_PlayerDropdown and gk_PlayerDropdown.Refresh then gk_PlayerDropdown:Refresh(list, true) end
            if gk_LeftDropdown and gk_LeftDropdown.Refresh then gk_LeftDropdown:Refresh(list, true) end
            if gk_RightDropdown and gk_RightDropdown.Refresh then gk_RightDropdown:Refresh(list, true) end
        end)
    end

    Players.PlayerAdded:Connect(function()
        task.wait(0.5)
        refreshAllDropdowns()
    end)

    Players.PlayerRemoving:Connect(function(plr)
        frozenTargets[plr] = nil
        task.wait(0.5)
        refreshAllDropdowns()
    end)

    KickTab:AddButton({
        Name = "🔄 手動刷新所有玩家列表",
        Callback = function()
            refreshAllDropdowns()
        end
    })

    KickTab:AddDropdown({
        Name = "選擇自動執行模式", Default = "67踢", Options = {"巨人踢 v1", "67踢", "上下踢", "上下踢（進階版）", "斜踢", "甩尾踢", "360度踢", "背甩踢", "雙踢模式"},
        Callback = function(val)
            selectedKickMode = val
            restartCurrentKickMode()
        end
    })

    KickTab:AddSection({Name = "--- [ 巨人自動化與飛行 ] ---"})
    local autoSpawnEnabled, autoSpawnThread = false, nil
    KickTab:AddToggle({
        Name = "🤖 自動維持召喚巨人 (Auto Spawn)", Default = false,
        Callback = function(state)
            autoSpawnEnabled = state
            if autoSpawnThread then task.cancel(autoSpawnThread) autoSpawnThread = nil end
            if state then
                autoSpawnThread = task.spawn(function()
                    while autoSpawnEnabled do
                        if not GKLib.getToy("CreatureBlobman") then GKLib.spawnToy("CreatureBlobman") end
                        task.wait(0.5)
                    end
                end)
            end
        end
    })

    -- ⚡ 強化：一旦離開巨人坐著狀態立刻執行坐下巨人
    local autoSitThread = nil
    local seatWatcherConn = nil
    local charAddedConn = nil
    local isSittingNow = false
    local lastSitAttempt = 0

    local function enforceSitImmediately()
        if not autoSitEnabled then return end
        if isSittingNow then return end
        if tick() - lastSitAttempt < 0.08 then return end
        if GKLib.isSittingOnBlobman() then return end

        isSittingNow = true
        lastSitAttempt = tick()
        pcall(function()
            GKLib.ensureSitBlobman()
        end)
        isSittingNow = false
    end

    local function bindCharacterSeatWatcher(char)
        if seatWatcherConn then
            seatWatcherConn:Disconnect()
            seatWatcherConn = nil
        end
        if not char then return end

        local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 3)
        if hum then
            seatWatcherConn = hum:GetPropertyChangedSignal("SeatPart"):Connect(function()
                if autoSitEnabled and not GKLib.isSittingOnBlobman() then
                    task.defer(enforceSitImmediately)
                end
            end)
        end
    end

    charAddedConn = LocalPlayer.CharacterAdded:Connect(function(newChar)
        bindCharacterSeatWatcher(newChar)
        if autoSitEnabled then
            task.defer(enforceSitImmediately)
        end
    end)

    if LocalPlayer.Character then
        bindCharacterSeatWatcher(LocalPlayer.Character)
    end

    KickTab:AddToggle({
        Name = "💺 自動保持坐上巨人並啟動踢人 (Auto Sit)", Default = false,
        Callback = function(state)
            autoSitEnabled = state
            if autoSitThread then task.cancel(autoSitThread) autoSitThread = nil end
            if state then
                bindCharacterSeatWatcher(LocalPlayer.Character)
                enforceSitImmediately()
                autoSitThread = task.spawn(function()
                    while autoSitEnabled do
                        if not GKLib.isSittingOnBlobman() then
                            enforceSitImmediately()
                        end
                        RunService.Heartbeat:Wait()
                    end
                end)
                restartCurrentKickMode()
            else
                if triggerActiveMode then triggerActiveMode(false) end
                GKLib.resetHands()
            end
        end
    })

    -- ✈️ 巨人飛行控制與設定
    local flightSpeed = 60
    KickTab:AddSlider({Name = "✈️ 飛行速度", Min = 10, Max = 200, Default = 60, Increment = 5, ValueName = "studs/s", Callback = function(v) flightSpeed = v end})

    local mobileFlyUpState = false
    local mobileFlyDownState = false

    KickTab:AddToggle({
        Name = "🚀 [手機專用] 按住飛行：上昇", Default = false,
        Callback = function(v) mobileFlyUpState = v end
    })

    KickTab:AddToggle({
        Name = "🔻 [手機專用] 按住飛行：下降", Default = false,
        Callback = function(v) mobileFlyDownState = v end
    })

    local giantFlightEnabled, giantFlightThread = false, nil
    local function toggleGiantFlight(on)
        if giantFlightThread then task.cancel(giantFlightThread) giantFlightThread = nil end
        giantFlightEnabled = on
        if not on then return end

        giantFlightThread = task.spawn(function()
            while giantFlightEnabled do
                local dt = RunService.Heartbeat:Wait()
                if GKLib.isSittingOnBlobman() then
                    local blob, blobRoot = GKLib.EnsureReadyForKick()
                    local camera = Workspace.CurrentCamera
                    if blobRoot and camera then
                        local camCF = camera.CFrame
                        local lookVec = camCF.LookVector
                        local rightVec = camCF.RightVector

                        local moveDir = Vector3.zero

                        if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + lookVec end
                        if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - lookVec end
                        if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - rightVec end
                        if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + rightVec end
                        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir = moveDir + Vector3.new(0, 1, 0) end
                        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then moveDir = moveDir - Vector3.new(0, 1, 0) end

                        local hum = GKLib.getHum()
                        if hum and hum.MoveDirection.Magnitude > 0 then
                            local charRoot = GKLib.getRoot()
                            if charRoot then
                                local relMove = charRoot.CFrame:VectorToObjectSpace(hum.MoveDirection)
                                moveDir = moveDir + (lookVec * (-relMove.Z)) + (rightVec * relMove.X)
                            end
                        end

                        if mobileFlyUpState then moveDir = moveDir + Vector3.new(0, 1, 0) end
                        if mobileFlyDownState then moveDir = moveDir - Vector3.new(0, 1, 0) end

                        local currentPos = blobRoot.Position
                        if moveDir.Magnitude > 0 then
                            currentPos = currentPos + (moveDir.Unit * flightSpeed * dt)
                        end

                        GKLib.ApplyCFrame(blobRoot, CFrame.new(currentPos, currentPos + lookVec))
                        GKLib.SetNetworkOwner(blobRoot, CFrame.new(currentPos, currentPos + lookVec))
                    end
                end
            end
        end)
    end

    KickTab:AddToggle({
        Name = "✈️ 開啟巨人飛行 (朝準星方向移動)", Default = false,
        Callback = function(on) toggleGiantFlight(on) end
    })

    KickTab:AddButton({
        Name = "🧹 清理/銷毀 Blobman 載具 (含重製雙手與事件發送)",
        Callback = function()
            GKLib.resetHands()
            GKLib.destroyToy("CreatureBlobman")
        end
    })

    -- ==========================================
    -- 3. 防踢與移除防踢功能
    -- ==========================================
    local sprayAntiKickEnabled, sprayAntiKickThread = false, nil
    local function toggleSprayCanAntiKick(on)
        if sprayAntiKickThread then task.cancel(sprayAntiKickThread) sprayAntiKickThread = nil end
        sprayAntiKickEnabled = on
        if not on then return end

        sprayAntiKickThread = task.spawn(function()
            while sprayAntiKickEnabled do
                local target = selectedTargetPlayer
                if not GKLib.IsTargetValid(target) then
                    task.wait(0.5)
                else
                    local can = GKLib.getToy("SprayCanWD") or GKLib.getToy("SprayCan") or GKLib.spawnToy("SprayCanWD")
                    local canPart = can and (can:IsA("BasePart") and can or can:FindFirstChild("Handle") or can:FindFirstChildWhichIsA("BasePart") or can.PrimaryPart)
                    if canPart then
                        GKLib.SetNetworkOwner(canPart)
                        local pitchSpeed, pitchAngleRange = 10, math.rad(40)
                        while sprayAntiKickEnabled and GKLib.IsTargetValid(selectedTargetPlayer) and selectedTargetPlayer == target and can and can.Parent do
                            local tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                            if not tRoot then break end

                            local backPos = tRoot.Position - (tRoot.CFrame.LookVector * 2.5) + Vector3.new(0, 0.5, 0)
                            local baseCF = CFrame.lookAt(backPos, tRoot.Position)
                            local pitch = math.sin(tick() * pitchSpeed) * pitchAngleRange

                            GKLib.ApplyCFrame(canPart, baseCF * CFrame.Angles(pitch, 0, 0))
                            GKLib.SetNetworkOwner(canPart, baseCF)
                            RunService.Heartbeat:Wait()
                        end
                    else
                        task.wait(0.2)
                    end
                end
            end
        end)
    end

    -- 留空 {} 則預設掃描所有其他玩家；也可填入指定玩家名稱，例如 { "Player1" }
    local removeAntiKickTargetNames = {}
    local removeAntiKickEnabled, removeAntiKickThread = false, nil
    local function toggleRemoveAntiKick(on)
        if removeAntiKickThread then task.cancel(removeAntiKickThread) removeAntiKickThread = nil end
        removeAntiKickEnabled = on
        if not on then return end

        removeAntiKickThread = task.spawn(function()
            while removeAntiKickEnabled do
                GKLib.RemoveAntiKickStep(removeAntiKickTargetNames)
                task.wait(0.05)
            end
        end)
    end

    -- ==========================================
    -- 4. 踢人模式（全模式強制凍結目標動作 & 關閉必定解凍）
    -- ==========================================

    -- 巨人踢 v1
    local kickV1Enabled, kickV1Thread = false, nil
    local function toggleV1Kick(on)
        if kickV1Thread then task.cancel(kickV1Thread) kickV1Thread = nil end
        kickV1Enabled = on
        if not on then
            GKLib.resetHands()
            return
        end

        kickV1Thread = task.spawn(function()
            local GE = ReplicatedStorage:WaitForChild("GrabEvents")
            local REMOTE_DELAY = 0.002
            local lastRemote = 0
            local activeTarget = nil

            while kickV1Enabled and autoSitEnabled do
                local target = selectedTargetPlayer
                if activeTarget and activeTarget ~= target then
                    GKLib.FreezeTargetAction(activeTarget, false)
                    activeTarget = nil
                end

                if not GKLib.IsTargetValid(target) then
                    if activeTarget then
                        GKLib.FreezeTargetAction(activeTarget, false)
                        activeTarget = nil
                    end
                    task.wait(0.2)
                else
                    activeTarget = target
                    local blob, blobRoot, CG, CD = GKLib.EnsureReadyForKick()
                    if not blob or not blobRoot then
                        task.wait(0.5)
                    else
                        local savedPos = blobRoot.CFrame
                        local dragging = false
                        local grabStartTime = 0

                        while kickV1Enabled and autoSitEnabled and GKLib.IsTargetValid(target) and selectedTargetPlayer == target do
                            local seat = GKLib.getBlobmanSeat()
                            if not seat then break end
                            blob = seat.Parent
                            blobRoot = blob:FindFirstChild("HumanoidRootPart") or blob.PrimaryPart

                            local tChar = target.Character
                            local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
                            local tHum = tChar and tChar:FindFirstChild("Humanoid")

                            if tRoot and tHum and tHum.Health > 0 and blobRoot then
                                GKLib.FreezeTargetAction(target, true)
                                tRoot.Velocity = Vector3.zero

                                if not dragging then
                                    GKLib.ApplyCFrame(blobRoot, tRoot.CFrame)

                                    if tick() - lastRemote >= REMOTE_DELAY then
                                        lastRemote = tick()
                                        pcall(function()
                                            GE.SetNetworkOwner:FireServer(tRoot, blobRoot.CFrame)
                                            GE.DestroyGrabLine:FireServer(tRoot)
                                        end)
                                    end

                                    if grabStartTime == 0 then
                                        grabStartTime = tick()
                                    end

                                    if tick() - grabStartTime > 0.35 then
                                        dragging = true
                                        grabStartTime = 0
                                        local R_Det = blob:FindFirstChild("RightDetector")
                                        GKLib.ReturnBlobToSavedPos(blobRoot, target, CG, GE, R_Det, savedPos, function()
                                            return kickV1Enabled and autoSitEnabled and GKLib.IsTargetValid(target) and selectedTargetPlayer == target
                                        end)
                                    end
                                else
                                    GKLib.ApplyCFrame(blobRoot, savedPos)
                                    local lockPos = savedPos * CFrame.new(0, 23, 0)
                                    GKLib.KeepUpright(tRoot, lockPos)

                                    if tick() - lastRemote >= REMOTE_DELAY then
                                        lastRemote = tick()
                                        pcall(function()
                                            GE.SetNetworkOwner:FireServer(tRoot, lockPos)
                                            GE.DestroyGrabLine:FireServer(tRoot)

                                            local R_Det = blob:FindFirstChild("RightDetector")
                                            local weld = R_Det and (R_Det:FindFirstChild("RightWeld") or R_Det:FindFirstChildWhichIsA("Weld"))
                                            if R_Det and weld and CD and CG then
                                                CD:FireServer(weld)
                                                CG:FireServer(R_Det, tRoot, weld)
                                            end
                                        end)
                                    end
                                end
                            else
                                dragging = false
                                grabStartTime = 0
                            end

                            RunService.Heartbeat:Wait()
                        end
                        GKLib.FreezeTargetAction(target, false)
                        if blobRoot and savedPos then
                            GKLib.ApplyCFrame(blobRoot, savedPos)
                        end
                    end
                end
                RunService.Heartbeat:Wait()
            end
            GKLib.resetHands()
        end)
    end

    -- 67踢
    local kick67Enabled, kick67Thread = false, nil
    local function toggle67Kick(on)
        if kick67Thread then task.cancel(kick67Thread) kick67Thread = nil end
        kick67Enabled = on
        if not on then
            GKLib.resetHands()
            return
        end

        kick67Thread = task.spawn(function()
            local teleportIndex, packetTimer = 0, 0
            local SavedPos = nil
            local activeTarget = nil

            while kick67Enabled and autoSitEnabled do
                local blob, blobRoot, CG, CD, GE = GKLib.EnsureReadyForKick()
                if not blob or not blobRoot then
                    task.wait(0.5)
                else
                    local target = selectedTargetPlayer
                    if activeTarget and activeTarget ~= target then
                        GKLib.FreezeTargetAction(activeTarget, false)
                        activeTarget = nil
                    end

                    if not GKLib.IsTargetValid(target) then
                        if activeTarget then
                            GKLib.FreezeTargetAction(activeTarget, false)
                            activeTarget = nil
                        end
                        SavedPos = nil
                        task.wait(0.2)
                    else
                        activeTarget = target
                        GKLib.FreezeTargetAction(target, true)
                        if not SavedPos then SavedPos = blobRoot.CFrame end
                        local R_Det, L_Det = blob:FindFirstChild("RightDetector"), blob:FindFirstChild("LeftDetector")
                        local tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")

                        if tRoot and SavedPos and (tRoot.Position - SavedPos.Position).Magnitude > 25 then
                            GKLib.GrabTargetAtPos(blobRoot, target, CG, GE, R_Det, function() return kick67Enabled and autoSitEnabled end, SavedPos)
                        end

                        if GKLib.IsTargetValid(target) and selectedTargetPlayer == target and SavedPos then
                            GKLib.ApplyCFrame(blobRoot, SavedPos)
                            teleportIndex = (teleportIndex + 1) % 2
                            local targetPosCF = (teleportIndex == 0) and (SavedPos * CFrame.new(5, 18, -3)) or (SavedPos * CFrame.new(-5, 18, -3))
                            local currentDet = (teleportIndex == 0) and R_Det or L_Det

                            if tick() - packetTimer > 0.005 then
                                packetTimer = tick()
                                GKLib.ProcessSingleTargetKick(GE, CG, CD, currentDet, target, targetPosCF, true)
                            end
                        elseif blobRoot and SavedPos then
                            GKLib.ApplyCFrame(blobRoot, SavedPos)
                        end
                        RunService.Heartbeat:Wait()
                    end
                end
            end
            GKLib.resetHands()
        end)
    end

    -- 上下踢
    local updownEnabled, updownThread = false, nil
    local function toggleUpDownKick(on)
        if updownThread then task.cancel(updownThread) updownThread = nil end
        updownEnabled = on
        if not on then
            GKLib.resetHands()
            return
        end

        updownThread = task.spawn(function()
            local packetTimer, cycleTime = 0, 0.05
            local SavedPos = nil
            local activeTarget = nil

            while updownEnabled and autoSitEnabled do
                local blob, blobRoot, CG, CD, GE = GKLib.EnsureReadyForKick()
                if not blob or not blobRoot then
                    task.wait(0.5)
                else
                    local target = selectedTargetPlayer
                    if activeTarget and activeTarget ~= target then
                        GKLib.FreezeTargetAction(activeTarget, false)
                        activeTarget = nil
                    end

                    if not GKLib.IsTargetValid(target) then
                        if activeTarget then
                            GKLib.FreezeTargetAction(activeTarget, false)
                            activeTarget = nil
                        end
                        SavedPos = nil
                        task.wait(0.2)
                    else
                        activeTarget = target
                        GKLib.FreezeTargetAction(target, true)
                        if not SavedPos then SavedPos = blobRoot.CFrame end
                        local R_Det = blob:FindFirstChild("RightDetector")
                        local tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")

                        if tRoot and SavedPos and (tRoot.Position - SavedPos.Position).Magnitude > 25 then
                            GKLib.GrabTargetAtPos(blobRoot, target, CG, GE, R_Det, function() return updownEnabled and autoSitEnabled end, SavedPos)
                        end

                        if GKLib.IsTargetValid(target) and selectedTargetPlayer == target and SavedPos then
                            GKLib.ApplyCFrame(blobRoot, SavedPos)
                            local offsetY = ((math.floor(tick() / cycleTime) % 2) == 0) and 18 or -5
                            local lockPosCF = SavedPos * CFrame.new(0, offsetY, -5)

                            if tick() - packetTimer > 0.02 then
                                packetTimer = tick()
                                GKLib.ProcessSingleTargetKick(GE, CG, CD, R_Det, target, lockPosCF, true)
                            end
                        elseif blobRoot and SavedPos then
                            GKLib.ApplyCFrame(blobRoot, SavedPos)
                        end
                        RunService.Heartbeat:Wait()
                    end
                end
            end
            GKLib.resetHands()
        end)
    end

    -- 上下踢（進階版）
    local advUpEnabled, advUpThread = false, nil
    local function toggleAdvUpKick(on)
        if advUpThread then task.cancel(advUpThread) advUpThread = nil end
        advUpEnabled = on
        if not on then
            GKLib.resetHands()
            return
        end

        advUpThread = task.spawn(function()
            local packetTimer = 0
            local SavedPos = nil
            local activeTarget = nil

            while advUpEnabled and autoSitEnabled do
                local blob, blobRoot, CG, CD, GE = GKLib.EnsureReadyForKick()
                if not blob or not blobRoot then
                    task.wait(0.5)
                else
                    local target = selectedTargetPlayer
                    if activeTarget and activeTarget ~= target then
                        GKLib.FreezeTargetAction(activeTarget, false)
                        activeTarget = nil
                    end

                    if not GKLib.IsTargetValid(target) then
                        if activeTarget then
                            GKLib.FreezeTargetAction(activeTarget, false)
                            activeTarget = nil
                        end
                        SavedPos = nil
                        task.wait(0.2)
                    else
                        activeTarget = target
                        GKLib.FreezeTargetAction(target, true)
                        if not SavedPos then SavedPos = blobRoot.CFrame end
                        local R_Det = blob:FindFirstChild("RightDetector")
                        local tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")

                        if tRoot and SavedPos and (tRoot.Position - SavedPos.Position).Magnitude > 20 then
                            GKLib.GrabTargetAtPos(blobRoot, target, CG, GE, R_Det, function() return advUpEnabled and autoSitEnabled end, SavedPos)
                        end

                        if GKLib.IsTargetValid(target) and selectedTargetPlayer == target and SavedPos then
                            GKLib.ApplyCFrame(blobRoot, SavedPos)
                            local lockPosCF = SavedPos * CFrame.new(0, 18, -5)

                            if tick() - packetTimer > 0.02 then
                                packetTimer = tick()
                                GKLib.ProcessSingleTargetKick(GE, CG, CD, R_Det, target, lockPosCF, true)
                            end
                        else
                            if blobRoot and SavedPos then GKLib.ApplyCFrame(blobRoot, SavedPos) end
                        end
                        RunService.Heartbeat:Wait()
                    end
                end
            end
            GKLib.resetHands()
        end)
    end

    -- 斜踢
    local slantKickEnabled, slantKickThread = false, nil
    local function toggleSlantKick(on)
        if slantKickThread then task.cancel(slantKickThread) slantKickThread = nil end
        slantKickEnabled = on
        if not on then
            GKLib.resetHands()
            return
        end

        slantKickThread = task.spawn(function()
            local packetTimer = 0
            local SavedPos = nil
            local activeTarget = nil

            while slantKickEnabled and autoSitEnabled do
                local blob, blobRoot, CG, CD, GE = GKLib.EnsureReadyForKick()
                if not blob or not blobRoot then
                    task.wait(0.5)
                else
                    local target = selectedTargetPlayer
                    if activeTarget and activeTarget ~= target then
                        GKLib.FreezeTargetAction(activeTarget, false)
                        activeTarget = nil
                    end

                    if not GKLib.IsTargetValid(target) then
                        if activeTarget then
                            GKLib.FreezeTargetAction(activeTarget, false)
                            activeTarget = nil
                        end
                        SavedPos = nil
                        task.wait(0.2)
                    else
                        activeTarget = target
                        GKLib.FreezeTargetAction(target, true)
                        if not SavedPos then SavedPos = blobRoot.CFrame end
                        local R_Det = blob:FindFirstChild("RightDetector")
                        local tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")

                        if tRoot and SavedPos and (tRoot.Position - SavedPos.Position).Magnitude > 20 then
                            GKLib.GrabTargetAtPos(blobRoot, target, CG, GE, R_Det, function() return slantKickEnabled and autoSitEnabled end, SavedPos)
                        end

                        if GKLib.IsTargetValid(target) and selectedTargetPlayer == target and SavedPos then
                            GKLib.ApplyCFrame(blobRoot, SavedPos)
                            local pos = (SavedPos * CFrame.new(0, 15, -4)).Position
                            local _, yAngle, _ = SavedPos:ToOrientation()
                            local slantCF = CFrame.new(pos) * CFrame.Angles(math.rad(35), yAngle, math.rad(20))

                            if tick() - packetTimer > 0.02 then
                                packetTimer = tick()
                                GKLib.ProcessSingleTargetKick(GE, CG, CD, R_Det, target, slantCF, true)
                            end
                        else
                            if blobRoot and SavedPos then GKLib.ApplyCFrame(blobRoot, SavedPos) end
                        end
                        RunService.Heartbeat:Wait()
                    end
                end
            end
            GKLib.resetHands()
        end)
    end

    -- 甩尾踢
    local driftKickEnabled, driftKickThread = false, nil
    local orbitRadius, orbitSpeed2, orbitAngle = 15, 2, 0
    KickTab:AddSlider({Name = "繞圈半徑", Min = 5, Max = 30, Default = 15, Increment = 1, ValueName = "m", Callback = function(v) orbitRadius = v end})
    KickTab:AddSlider({Name = "繞圈速度", Min = 1, Max = 100, Default = 2, Increment = 1, ValueName = "速度", Callback = function(v) orbitSpeed2 = v end})

    local function toggleDriftKick(on)
        if driftKickThread then task.cancel(driftKickThread) driftKickThread = nil end
        driftKickEnabled = on
        if not on then
            orbitAngle = 0
            GKLib.resetHands()
            return
        end

        driftKickThread = task.spawn(function()
            local packetTimer = 0
            local SavedPos = nil
            local activeTarget = nil

            while driftKickEnabled and autoSitEnabled do
                local dt = RunService.Heartbeat:Wait()
                local blob, blobRoot, CG, CD, GE = GKLib.EnsureReadyForKick()
                if not blob or not blobRoot then
                    task.wait(0.5)
                else
                    local target = selectedTargetPlayer
                    if activeTarget and activeTarget ~= target then
                        GKLib.FreezeTargetAction(activeTarget, false)
                        activeTarget = nil
                    end

                    if not GKLib.IsTargetValid(target) then
                        if activeTarget then
                            GKLib.FreezeTargetAction(activeTarget, false)
                            activeTarget = nil
                        end
                        SavedPos = nil
                        task.wait(0.2)
                    else
                        activeTarget = target
                        GKLib.FreezeTargetAction(target, true)
                        if not SavedPos then SavedPos = blobRoot.CFrame end
                        local R_Det = blob:FindFirstChild("RightDetector")
                        local tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")

                        if tRoot and SavedPos and (tRoot.Position - SavedPos.Position).Magnitude > 25 then
                            GKLib.GrabTargetAtPos(blobRoot, target, CG, GE, R_Det, function() return driftKickEnabled and autoSitEnabled end, SavedPos)
                        end

                        if GKLib.IsTargetValid(target) and selectedTargetPlayer == target and SavedPos then
                            local lockPos = SavedPos * CFrame.new(0, 23, 0)
                            orbitAngle = (orbitAngle + (dt * orbitSpeed2 * 0.8)) % (math.pi * 2)
                            local offset = Vector3.new(math.cos(orbitAngle) * orbitRadius, 0, math.sin(orbitAngle) * orbitRadius)
                            local orbitCFrame = CFrame.new(lockPos.Position + offset, lockPos.Position)

                            GKLib.ApplyCFrame(blobRoot, orbitCFrame)

                            if tick() - packetTimer > 0.02 then
                                packetTimer = tick()
                                GKLib.ProcessSingleTargetKick(GE, CG, CD, R_Det, target, lockPos, true)
                            end
                        elseif blobRoot and SavedPos then
                            GKLib.ApplyCFrame(blobRoot, SavedPos)
                        end
                    end
                end
            end
            orbitAngle = 0
            GKLib.resetHands()
        end)
    end

    -- 360度踢
    local circle360Enabled, circle360Thread = false, nil
    local circle360Angle = 0

    local function toggle360CircleKick(on)
        if circle360Thread then task.cancel(circle360Thread) circle360Thread = nil end
        circle360Enabled = on
        if not on then
            circle360Angle = 0
            GKLib.resetHands()
            return
        end

        circle360Thread = task.spawn(function()
            local packetTimer = 0
            local SavedPos = nil
            local activeTarget = nil

            while circle360Enabled and autoSitEnabled do
                local dt = RunService.Heartbeat:Wait()
                local blob, blobRoot, CG, CD, GE = GKLib.EnsureReadyForKick()
                if not blob or not blobRoot then
                    task.wait(0.5)
                else
                    local target = selectedTargetPlayer
                    if activeTarget and activeTarget ~= target then
                        GKLib.FreezeTargetAction(activeTarget, false)
                        activeTarget = nil
                    end

                    if not GKLib.IsTargetValid(target) then
                        if activeTarget then
                            GKLib.FreezeTargetAction(activeTarget, false)
                            activeTarget = nil
                        end
                        SavedPos = nil
                        task.wait(0.2)
                    else
                        activeTarget = target
                        GKLib.FreezeTargetAction(target, true)
                        if not SavedPos then SavedPos = blobRoot.CFrame end
                        local R_Det = blob:FindFirstChild("RightDetector")
                        local tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")

                        if tRoot and SavedPos and (tRoot.Position - SavedPos.Position).Magnitude > 25 then
                            GKLib.GrabTargetAtPos(blobRoot, target, CG, GE, R_Det, function() return circle360Enabled and autoSitEnabled end, SavedPos)
                        end

                        if GKLib.IsTargetValid(target) and selectedTargetPlayer == target and SavedPos then
                            circle360Angle = (circle360Angle + (dt * orbitSpeed2 * 1.2)) % (math.pi * 2)
                            local centerPos = SavedPos.Position + Vector3.new(0, 18, 0)
                            local offset = Vector3.new(math.cos(circle360Angle) * orbitRadius, math.sin(circle360Angle * 2) * 4, math.sin(circle360Angle) * orbitRadius)
                            local giantCF = CFrame.new(centerPos + offset, centerPos)

                            GKLib.ApplyCFrame(blobRoot, giantCF)
                            local centerTargetCF = SavedPos * CFrame.new(0, 15, -2)

                            if tick() - packetTimer > 0.015 then
                                packetTimer = tick()
                                GKLib.ProcessSingleTargetKick(GE, CG, CD, R_Det, target, centerTargetCF, true)
                            end
                        elseif blobRoot and SavedPos then
                            GKLib.ApplyCFrame(blobRoot, SavedPos)
                        end
                    end
                end
            end
            circle360Angle = 0
            GKLib.resetHands()
        end)
    end

    -- 背甩踢
    local backDriftEnabled, backDriftThread = false, nil
    local backDriftAngle = 0

    local function toggleBackDriftKick(on)
        if backDriftThread then task.cancel(backDriftThread) backDriftThread = nil end
        backDriftEnabled = on
        if not on then
            backDriftAngle = 0
            GKLib.resetHands()
            return
        end

        backDriftThread = task.spawn(function()
            local packetTimer = 0
            local SavedPos = nil
            local hasReachedHome = false
            local activeTarget = nil

            while backDriftEnabled and autoSitEnabled do
                local dt = RunService.Heartbeat:Wait()
                local blob, blobRoot, CG, CD, GE = GKLib.EnsureReadyForKick()
                if not blob or not blobRoot then
                    task.wait(0.5)
                else
                    local target = selectedTargetPlayer
                    if activeTarget and activeTarget ~= target then
                        GKLib.FreezeTargetAction(activeTarget, false)
                        activeTarget = nil
                    end

                    if not GKLib.IsTargetValid(target) then
                        if activeTarget then
                            GKLib.FreezeTargetAction(activeTarget, false)
                            activeTarget = nil
                        end
                        SavedPos = nil
                        hasReachedHome = false
                        task.wait(0.2)
                    else
                        activeTarget = target
                        GKLib.FreezeTargetAction(target, true)
                        if not SavedPos then
                            SavedPos = blobRoot.CFrame
                            hasReachedHome = false
                        end

                        local R_Det = blob:FindFirstChild("RightDetector")
                        local tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")

                        if tRoot and SavedPos and (tRoot.Position - SavedPos.Position).Magnitude > 25 then
                            hasReachedHome = false
                            GKLib.GrabTargetAtPos(blobRoot, target, CG, GE, R_Det, function() return backDriftEnabled and autoSitEnabled end, SavedPos)
                            hasReachedHome = true
                        else
                            hasReachedHome = true
                        end

                        if GKLib.IsTargetValid(target) and selectedTargetPlayer == target and SavedPos then
                            local centerTargetCF = SavedPos * CFrame.new(0, 15, -2)
                            if not hasReachedHome then
                                GKLib.ApplyCFrame(blobRoot, SavedPos)
                            else
                                local centerPos = SavedPos.Position + Vector3.new(0, 18, 0)
                                backDriftAngle = (backDriftAngle + (dt * orbitSpeed2 * 1.0)) % (math.pi * 2)
                                local offset = Vector3.new(math.cos(backDriftAngle) * orbitRadius, 0, math.sin(backDriftAngle) * orbitRadius)
                                local giantPos = centerPos + offset
                                local giantCF = CFrame.lookAt(giantPos, giantPos + (giantPos - centerPos))
                                GKLib.ApplyCFrame(blobRoot, giantCF)
                            end

                            if tick() - packetTimer > 0.02 then
                                packetTimer = tick()
                                GKLib.ProcessSingleTargetKick(GE, CG, CD, R_Det, target, centerTargetCF, true)
                            end
                        elseif blobRoot and SavedPos then
                            GKLib.ApplyCFrame(blobRoot, SavedPos)
                        end
                    end
                end
            end
            backDriftAngle = 0
            GKLib.resetHands()
        end)
    end

    -- 雙踢模式
    local dualKickEnabled, dualKickThread = false, nil
    local function toggleDualKick(on)
        if dualKickThread then task.cancel(dualKickThread) dualKickThread = nil end
        dualKickEnabled = on
        if not on then
            GKLib.resetHands()
            return
        end

        dualKickThread = task.spawn(function()
            local packetTimer = 0
            local SavedPos = nil
            local hasFetchedBoth = false
            local prevLeft, prevRight = nil, nil

            while dualKickEnabled and autoSitEnabled do
                local blob, blobRoot, CG, CD, GE = GKLib.EnsureReadyForKick()
                if not blob or not blobRoot then
                    task.wait(0.5)
                else
                    local leftTarget = selectedLeftTarget
                    local rightTarget = selectedRightTarget

                    if prevLeft and prevLeft ~= leftTarget and prevLeft ~= rightTarget then
                        GKLib.FreezeTargetAction(prevLeft, false)
                    end
                    if prevRight and prevRight ~= rightTarget and prevRight ~= leftTarget then
                        GKLib.FreezeTargetAction(prevRight, false)
                    end
                    prevLeft = leftTarget
                    prevRight = rightTarget

                    if not GKLib.IsTargetValid(leftTarget) and not GKLib.IsTargetValid(rightTarget) then
                        GKLib.UnfreezeAllTargets()
                        SavedPos = nil
                        hasFetchedBoth = false
                        task.wait(0.2)
                    else
                        if GKLib.IsTargetValid(leftTarget) then GKLib.FreezeTargetAction(leftTarget, true) end
                        if GKLib.IsTargetValid(rightTarget) then GKLib.FreezeTargetAction(rightTarget, true) end

                        if not SavedPos then
                            SavedPos = blobRoot.CFrame
                            hasFetchedBoth = false
                        end

                        local R_Det = blob:FindFirstChild("RightDetector")
                        local L_Det = blob:FindFirstChild("LeftDetector")

                        local leftRoot = GKLib.IsTargetValid(leftTarget) and leftTarget.Character:FindFirstChild("HumanoidRootPart")
                        local rightRoot = GKLib.IsTargetValid(rightTarget) and rightTarget.Character:FindFirstChild("HumanoidRootPart")

                        if not hasFetchedBoth or (leftRoot and (leftRoot.Position - SavedPos.Position).Magnitude > 20) or (rightRoot and (rightRoot.Position - SavedPos.Position).Magnitude > 20) then
                            hasFetchedBoth = false
                            if GKLib.IsTargetValid(leftTarget) then
                                GKLib.GrabTargetAtPos(blobRoot, leftTarget, CG, GE, L_Det, function() return dualKickEnabled and autoSitEnabled end, SavedPos)
                            end
                            if GKLib.IsTargetValid(rightTarget) then
                                GKLib.GrabTargetAtPos(blobRoot, rightTarget, CG, GE, R_Det, function() return dualKickEnabled and autoSitEnabled end, SavedPos)
                            end
                            if blobRoot and SavedPos then
                                GKLib.ReturnBlobToSavedPos(blobRoot, GKLib.IsTargetValid(rightTarget) and rightTarget or leftTarget, CG, GE, R_Det, SavedPos, function()
                                    return dualKickEnabled and autoSitEnabled
                                end)
                            end
                            hasFetchedBoth = true
                            task.wait(0.05)
                        end

                        if blobRoot and SavedPos then GKLib.ApplyCFrame(blobRoot, SavedPos) end

                        local leftCF = SavedPos * CFrame.new(-6, 18, -3)
                        local rightCF = SavedPos * CFrame.new(6, 18, -3)

                        if tick() - packetTimer > 0.015 then
                            packetTimer = tick()
                            GKLib.ProcessSingleTargetKick(GE, CG, CD, L_Det, leftTarget, leftCF, true)
                            GKLib.ProcessSingleTargetKick(GE, CG, CD, R_Det, rightTarget, rightCF, true)
                        end
                        RunService.Heartbeat:Wait()
                    end
                end
            end
            GKLib.resetHands()
        end)
    end

    -- 切換觸發器
    triggerActiveMode = function(on)
        toggleV1Kick(false) toggle67Kick(false) toggleUpDownKick(false) toggleAdvUpKick(false) toggleSlantKick(false) toggleDriftKick(false) toggle360CircleKick(false) toggleBackDriftKick(false) toggleDualKick(false)
        if not on or not autoSitEnabled then
            GKLib.resetHands()
            return
        end
        if selectedKickMode == "巨人踢 v1" then toggleV1Kick(true)
        elseif selectedKickMode == "67踢" then toggle67Kick(true)
        elseif selectedKickMode == "上下踢" then toggleUpDownKick(true)
        elseif selectedKickMode == "上下踢（進階版）" then toggleAdvUpKick(true)
        elseif selectedKickMode == "斜踢" then toggleSlantKick(true)
        elseif selectedKickMode == "甩尾踢" then toggleDriftKick(true)
        elseif selectedKickMode == "360度踢" then toggle360CircleKick(true)
        elseif selectedKickMode == "背甩踢" then toggleBackDriftKick(true)
        elseif selectedKickMode == "雙踢模式" then toggleDualKick(true) end
    end

    -- ==========================================
    -- 5. 高級控制與開關 UI
    -- ==========================================
    KickTab:AddSection({Name = "--- [ 防搶與高級控制 ] ---"})
    KickTab:AddToggle({
        Name = "🛡️ 刪除目標防踢 (SprayCanWD CFrame 精準定位擺頭)", Default = false,
        Callback = function(on) toggleSprayCanAntiKick(on) end
    })
    KickTab:AddToggle({
        Name = "🧹 移除目標防踢 (搶奪 SoundPart 並移至高空)", Default = false,
        Callback = function(on) toggleRemoveAntiKick(on) end
    })

    -- ==========================================
    -- 6. XOCU Lag 與 Line Lag (含強度拉桿與關閉自動清理) 區塊
    -- ==========================================
    KickTab:AddSection({Name = "--- [ 伺服器線卡頓與防 Lag 控制 ] ---"})

    -- 清理 GrabLine 的獨立輔助函數 (遠端事件回收)
    local function purgeAllGrabLines()
        pcall(function()
            local GE = ReplicatedStorage:FindFirstChild("GrabEvents")
            local destroyRemote = GE and GE:FindFirstChild("DestroyGrabLine")
            if destroyRemote then
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
                        destroyRemote:FireServer(plr.Character.HumanoidRootPart)
                    end
                end
                if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                    destroyRemote:FireServer(LocalPlayer.Character.HumanoidRootPart)
                end
            end
        end)
    end

    -- 1. XOCU Lag (關閉時自動清理)
    _G.MonsterLagEnabled = false
    local monsterLagThread = nil

    KickTab:AddToggle({
        Name = "<font color='#8B0000'><b>🔥 XOCU Lag (伺服器負載攻擊)</b></font>",
        Default = false,
        Callback = function(Value)
            _G.MonsterLagEnabled = Value
            if monsterLagThread then
                task.cancel(monsterLagThread)
                monsterLagThread = nil
            end

            if Value then
                monsterLagThread = task.spawn(function()
                    local RepS = ReplicatedStorage
                    local WS = Workspace
                    local LP = LocalPlayer
                    local GrabEvents = RepS:FindFirstChild("GrabEvents")
                    local CreateLine = GrabEvents and GrabEvents:FindFirstChild("CreateGrabLine")

                    while _G.MonsterLagEnabled and CreateLine do
                        local spawnLocation = WS:FindFirstChild("SpawnLocation")
                            or WS:FindFirstChild("Spawn")
                            or (LP.Character and LP.Character:FindFirstChild("HumanoidRootPart"))

                        if spawnLocation then
                            local randomX = math.random(-9e9, 9e9)
                            local randomZ = math.random(-9e9, 9e9)
                            pcall(function()
                                CreateLine:FireServer(spawnLocation, CFrame.new(randomX, 0, randomZ))
                            end)
                        end
                        task.wait()
                    end
                end)
            else
                purgeAllGrabLines()
            end
        end
    })

    -- 2. Line Lag (含可調強度拉桿，關閉時自動清理)
    local lineLagActive = false
    local lineLagTask = nil
    local lineLagMultiplier = 5

    KickTab:AddSlider({
        Name = "⚡ Line Lag 強度 (倍率 1-50)",
        Min = 1,
        Max = 50,
        Default = 5,
        Increment = 1,
        ValueName = "倍",
        Callback = function(v)
            lineLagMultiplier = v
        end
    })

    KickTab:AddToggle({
        Name = "Line Lag",
        Default = false,
        Callback = function(v)
            lineLagActive = v
            if lineLagTask then
                task.cancel(lineLagTask)
                lineLagTask = nil
            end
            if v then
                lineLagTask = task.spawn(function()
                    local GrabEvents = ReplicatedStorage:FindFirstChild("GrabEvents")
                    local CreateGrabLine = GrabEvents and GrabEvents:FindFirstChild("CreateGrabLine")

                    while lineLagActive and CreateGrabLine do
                        local SpawnLocation = Workspace:FindFirstChild("SpawnLocation")
                            or Workspace:FindFirstChild("Spawn")
                            or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart"))

                        if SpawnLocation then
                            local sendAmount = 20 * lineLagMultiplier
                            for _ = 1, sendAmount do
                                if not lineLagActive then break end
                                local randomX = math.random(-1000000000, 1000000000)
                                local randomZ = math.random(-1000000000, 1000000000)

                                pcall(function()
                                    CreateGrabLine:FireServer(SpawnLocation, CFrame.new(randomX, 0, randomZ))
                                end)
                            end
                        end

                        task.wait(0.02)
                    end
                end)
            else
                purgeAllGrabLines()
            end
        end
    })

    local antiLagCleanupThread = nil
    local antiLagCleanupEnabled = false

    KickTab:AddToggle({
        Name = "🛡️ 防 Lag 刪除 (開闢獨立線路清理 GrabLine)",
        Default = false,
        Callback = function(state)
            antiLagCleanupEnabled = state
            if antiLagCleanupThread then
                task.cancel(antiLagCleanupThread)
                antiLagCleanupThread = nil
            end

            if state then
                antiLagCleanupThread = task.spawn(function()
                    while antiLagCleanupEnabled do
                        if not _G.MonsterLagEnabled and not lineLagActive then
                            purgeAllGrabLines()
                        end
                        task.wait(0.1)
                    end
                end)
            else
                purgeAllGrabLines()
            end
        end
    })

    -- ==========================================
    -- 7. 包裹卡頓 (Packet Lag) 獨立區塊
    -- ==========================================
    KickTab:AddSection({Name = "--- [ 包裹卡頓 (Packet Lag) 控制 ] ---"})

    local packetLagActive = false
    local packetLagTask = nil
    local packetLagSize = 1

    local function getPacketSize()
        return packetLagSize * 1000000
    end

    KickTab:AddSlider({
        Name = "📦 Packet Size (MB)",
        Min = 1,
        Max = 20,
        Default = 1,
        Increment = 1,
        ValueName = "MB",
        Callback = function(v)
            packetLagSize = v
        end
    })

    KickTab:AddButton({
        Name = "📦 發送包裹卡頓 (單次)",
        Callback = function()
            local GrabEvents = ReplicatedStorage:FindFirstChild("GrabEvents")
            local ExtendGrabLine = GrabEvents and GrabEvents:FindFirstChild("ExtendGrabLine")
            if not ExtendGrabLine then return end
            local size = getPacketSize()
            pcall(function()
                ExtendGrabLine:FireServer(string.rep("A", size))
            end)
        end
    })

    KickTab:AddToggle({
        Name = "📦 包裹卡頓 (迴圈循環)",
        Default = false,
        Callback = function(Value)
            packetLagActive = Value
            if packetLagTask then
                task.cancel(packetLagTask)
                packetLagTask = nil
            end

            if Value then
                packetLagTask = task.spawn(function()
                    local GrabEvents = ReplicatedStorage:FindFirstChild("GrabEvents")
                    local ExtendGrabLine = GrabEvents and GrabEvents:FindFirstChild("ExtendGrabLine")
                    if not ExtendGrabLine then
                        packetLagActive = false
                        return
                    end
                    local size = getPacketSize()
                    while packetLagActive do
                        task.wait(0.5)
                        pcall(function()
                            ExtendGrabLine:FireServer(string.rep("A", size))
                        end)
                    end
                end)
            else
                pcall(function()
                    local GrabEvents = ReplicatedStorage:FindFirstChild("GrabEvents")
                    local ExtendGrabLine = GrabEvents and GrabEvents:FindFirstChild("ExtendGrabLine")
                    if ExtendGrabLine then
                        ExtendGrabLine:FireServer("")
                    end
                end)
            end
        end
    })

    KickTab:AddSection({Name = "--- [ 各模式獨立開關控制 ] ---"})
    KickTab:AddToggle({Name = "開啟 巨人踢 v1", Default = false, Callback = function(on) if autoSitEnabled then toggleV1Kick(on) else toggleV1Kick(false) end end})
    KickTab:AddToggle({Name = "開啟 67踢", Default = false, Callback = function(on) if autoSitEnabled then toggle67Kick(on) else toggle67Kick(false) end end})
    KickTab:AddToggle({Name = "開啟 上下踢", Default = false, Callback = function(on) if autoSitEnabled then toggleUpDownKick(on) else toggleUpDownKick(false) end end})
    KickTab:AddToggle({Name = "開啟 上下踢（進階版）", Default = false, Callback = function(on) if autoSitEnabled then toggleAdvUpKick(on) else toggleAdvUpKick(false) end end})
    KickTab:AddToggle({Name = "開啟 斜踢", Default = false, Callback = function(on) if autoSitEnabled then toggleSlantKick(on) else toggleSlantKick(false) end end})
    KickTab:AddToggle({Name = "開啟 甩尾踢", Default = false, Callback = function(on) if autoSitEnabled then toggleDriftKick(on) else toggleDriftKick(false) end end})
    KickTab:AddToggle({Name = "開啟 360度踢", Default = false, Callback = function(on) if autoSitEnabled then toggle360CircleKick(on) else toggle360CircleKick(false) end end})
    KickTab:AddToggle({Name = "開啟 背甩踢", Default = false, Callback = function(on) if autoSitEnabled then toggleBackDriftKick(on) else toggleBackDriftKick(false) end end})
    KickTab:AddToggle({Name = "開啟 雙踢模式", Default = false, Callback = function(on) if autoSitEnabled then toggleDualKick(on) else toggleDualKick(false) end end})

end)
-- =========== 巨人踢 v2.2.8 結束 ===========
