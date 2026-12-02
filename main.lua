-- Luau | boroda_v94.luau | Roblox executor | RO-CAM | offline key: borodacheat
local BORODA_ACCESS_KEY = "borodacheat"
local boroda_gate_env = getgenv and getgenv() or _G

local function start_boroda()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local env = getgenv and getgenv() or _G
for _, key in ipairs({"BorodaV91", "BorodaV92", "BorodaV94"}) do
    if env[key] and env[key].shutdown then
        pcall(env[key].shutdown)
    end
end

local cfg = {
    Silent = false,
    FOV = 150,
    ESP = true,
    Boxes = true,
    Lines = true,
    Name = true,
    Health = true,
    Dist = true,
    NoSpread = false,
    NoRecoil = false,
    Chams = false,
    ChamsColor = Color3.fromRGB(145, 217, 255),
    ChamsOpacity = 55,
    EnemyColor = Color3.fromRGB(255, 130, 130),
    TeamColor = Color3.fromRGB(150, 200, 255),
    EnemyLineColor = Color3.fromRGB(255, 130, 130),
    TeamLineColor = Color3.fromRGB(150, 200, 255),
    AccentColor = Color3.fromRGB(145, 217, 255)
}

local runtime_connections = {}
local ui_connections = {}
local esp_data = {}
local player_list = {}
local friend_cache = {}
local my_team_texture = nil
local silent_target = nil
local alive = true
local ui_alive = true

local function connect(list, signal, fn)
    local connection = signal:Connect(fn)
    table.insert(list, connection)
    return connection
end

local function disconnect_all(list)
    for _, connection in ipairs(list) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(list)
end

local function normalize(value)
    local stripped = string.gsub(value, "[^%w]", "")
    return string.lower(stripped)
end

-- ================= TEAM / ESP =================
local function get_band_texture(char)
    if not char then return nil end
    local armband = char:FindFirstChild("TF_TeamArmband")
    if not armband then return nil end
    local handle = armband:FindFirstChild("Handle")
    if not handle then return nil end
    local mesh = handle:FindFirstChildOfClass("SpecialMesh")
    if mesh and mesh.TextureId ~= "" then
        return mesh.TextureId
    end
    return nil
end

local function refresh_teams()
    my_team_texture = get_band_texture(LocalPlayer.Character)
    for _, player in ipairs(player_list) do
        if player ~= LocalPlayer then
            local texture = get_band_texture(player.Character)
            friend_cache[player] = my_team_texture ~= nil
                and texture ~= nil
                and texture == my_team_texture
        end
    end
end

local function is_friend(player)
    return friend_cache[player] == true
end

local function w2s(position)
    local screen, on_screen = Camera:WorldToViewportPoint(position)
    if on_screen and screen.Z > 0 then
        return Vector2.new(screen.X, screen.Y)
    end
    return nil
end

local fov_circle = Drawing.new("Circle")
fov_circle.Thickness = 1
fov_circle.Color = Color3.fromRGB(145, 217, 255)
fov_circle.Transparency = 0.35
fov_circle.NumSides = 64
fov_circle.Visible = false

local function create_esp(player)
    if player == LocalPlayer or esp_data[player] then return end
    local objects = {
        name = Drawing.new("Text"),
        hp_bg = Drawing.new("Square"),
        hp_bar = Drawing.new("Square"),
        dist = Drawing.new("Text"),
        line = Drawing.new("Line"),
        box = Drawing.new("Square")
    }
    objects.name.Size = 14
    objects.name.Center = true
    objects.name.Outline = true
    objects.name.Visible = false
    objects.hp_bg.Thickness = 1
    objects.hp_bg.Filled = true
    objects.hp_bg.Visible = false
    objects.hp_bar.Thickness = 1
    objects.hp_bar.Filled = true
    objects.hp_bar.Visible = false
    objects.dist.Size = 12
    objects.dist.Center = true
    objects.dist.Outline = true
    objects.dist.Visible = false
    objects.line.Thickness = 1
    objects.line.Visible = false
    objects.box.Thickness = 1
    objects.box.Filled = false
    objects.box.Visible = false
    esp_data[player] = objects
end

local function remove_esp(player)
    local objects = esp_data[player]
    if objects then
        for _, drawing in pairs(objects) do
            pcall(function() drawing:Remove() end)
        end
    end
    esp_data[player] = nil
    friend_cache[player] = nil
end

local function hide_esp(objects)
    objects.name.Visible = false
    objects.hp_bg.Visible = false
    objects.hp_bar.Visible = false
    objects.dist.Visible = false
    objects.line.Visible = false
    objects.box.Visible = false
end

local function update_esp(player)
    local objects = esp_data[player]
    if not objects then return end
    hide_esp(objects)
    if not cfg.ESP then return end

    local char = player.Character
    if not char then return end
    local head = char:FindFirstChild("Head")
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not head or not humanoid or not root or humanoid.Health <= 0 then return end

    local distance = (Camera.CFrame.Position - root.Position).Magnitude
    if distance > 1000 then return end

    local head_screen = w2s(head.Position + Vector3.new(0, 0.5, 0))
    local feet_screen = w2s(root.Position - Vector3.new(0, 3, 0))
    if not head_screen or not feet_screen then return end

    local friendly = my_team_texture ~= nil and is_friend(player)
    local color = my_team_texture
        and (friendly and cfg.TeamColor or cfg.EnemyColor)
        or Color3.fromRGB(255, 255, 255)
    local line_color = my_team_texture
        and (friendly and cfg.TeamLineColor or cfg.EnemyLineColor)
        or color

    if cfg.Boxes then
        local top = math.min(head_screen.Y, feet_screen.Y)
        local bottom = math.max(head_screen.Y, feet_screen.Y)
        local height = math.max(bottom - top, 8)
        local width = height * 0.55
        local center_x = (head_screen.X + feet_screen.X) / 2
        objects.box.Size = Vector2.new(width, height)
        objects.box.Position = Vector2.new(center_x - width / 2, top)
        objects.box.Color = color
        objects.box.Visible = true
    end

    if cfg.Lines then
        objects.line.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
        objects.line.To = head_screen
        objects.line.Color = line_color
        objects.line.Visible = true
    end

    if cfg.Name then
        objects.name.Text = player.Name
        objects.name.Position = Vector2.new(head_screen.X, head_screen.Y - 18)
        objects.name.Color = color
        objects.name.Visible = true
    end

    if cfg.Health then
        local fraction = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
        objects.hp_bg.Size = Vector2.new(2, 15)
        objects.hp_bg.Position = Vector2.new(head_screen.X - 40, head_screen.Y)
        objects.hp_bg.Color = Color3.fromRGB(20, 28, 34)
        objects.hp_bg.Visible = true
        objects.hp_bar.Size = Vector2.new(2, 15 * fraction)
        objects.hp_bar.Position = Vector2.new(head_screen.X - 40, head_screen.Y + 15 - 15 * fraction)
        objects.hp_bar.Color = color
        objects.hp_bar.Visible = true
    end

    if cfg.Dist then
        objects.dist.Text = string.format("[%d]", math.floor(distance))
        objects.dist.Position = Vector2.new(head_screen.X, head_screen.Y + 18)
        objects.dist.Color = color
        objects.dist.Visible = true
    end
end

local function get_target()
    local closest = nil
    local closest_distance = math.huge
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

    for _, player in ipairs(player_list) do
        if player ~= LocalPlayer and not is_friend(player) then
            local char = player.Character
            local head = char and char:FindFirstChild("Head")
            local humanoid = char and char:FindFirstChildOfClass("Humanoid")
            if head and humanoid and humanoid.Health > 0 then
                local screen = w2s(head.Position)
                if screen then
                    local distance = (screen - center).Magnitude
                    if distance < cfg.FOV / 2 and distance < closest_distance then
                        closest_distance = distance
                        closest = head
                    end
                end
            end
        end
    end
    return closest
end

-- ================= DIRECT FIRE / CAMERA / CHAMS =================
local ballistic_reference = nil
local ballistic_dumped = false
local recoil_anchor = nil
local recoil_until = 0
local camera_raw_previous = nil
local camera_stable_rotation = nil
local camera_step_name = "BorodaV94Camera"

local chams_data = {}
local chams_accumulator = 0

local function instance_cframe(object)
    if object:IsA("Attachment") then
        return object.WorldCFrame
    end
    if object:IsA("BasePart") then
        return object.CFrame
    end
    return nil
end

local function closest_barrel_axis(cframe, direction)
    local axes = {
        cframe.LookVector,
        -cframe.LookVector,
        cframe.RightVector,
        -cframe.RightVector,
        cframe.UpVector,
        -cframe.UpVector
    }
    local best_axis = axes[1]
    local best_dot = -math.huge
    local unit_direction = direction.Unit
    for _, axis in ipairs(axes) do
        local dot = axis:Dot(unit_direction)
        if dot > best_dot then
            best_dot = dot
            best_axis = axis
        end
    end
    return best_axis.Unit, best_dot
end

local function ballistic_score(cframe, origin, direction, bonus)
    local distance = (cframe.Position - origin).Magnitude
    if distance > 1.75 then return nil end
    local axis, alignment = closest_barrel_axis(cframe, direction)
    if alignment < 0.45 then return nil end
    return distance - bonus, axis
end

local function get_ballistic_direction(origin, direction, args, argument_count)
    if ballistic_reference and ballistic_reference.Parent then
        local cframe = instance_cframe(ballistic_reference)
        if cframe then
            local score, axis = ballistic_score(cframe, origin, direction, 0.2)
            if score then return axis end
        end
    end
    ballistic_reference = nil

    local best_score = math.huge
    local best_axis = nil
    local best_reference = nil

    local function consider(object, cframe, bonus)
        local score, axis = ballistic_score(cframe, origin, direction, bonus)
        if score and score < best_score then
            best_score = score
            best_axis = axis
            best_reference = object
        end
    end

    for index = 3, argument_count do
        local value = args[index]
        local value_type = typeof(value)
        if value_type == "CFrame" then
            consider(nil, value, 0.8)
        elseif value_type == "Instance" then
            local cframe = instance_cframe(value)
            if cframe then consider(value, cframe, 0.6) end
        end
    end

    if best_axis and best_score < 0.25 then
        ballistic_reference = best_reference
        return best_axis
    end

    local roots = {Camera, LocalPlayer.Character}
    for _, child in ipairs(workspace:GetChildren()) do
        local name = normalize(child.Name)
        if string.find(name, "viewmodel", 1, true)
            or string.find(name, "weapon", 1, true)
            or name == "arms" then
            table.insert(roots, child)
        end
    end

    for _, root in ipairs(roots) do
        if root then
            for _, object in ipairs(root:GetDescendants()) do
                local cframe = instance_cframe(object)
                if cframe then
                    local name = normalize(object.Name)
                    local bonus = 0
                    if string.find(name, "muzzle", 1, true)
                        or string.find(name, "firepoint", 1, true)
                        or string.find(name, "barrel", 1, true) then
                        bonus = 0.45
                    end
                    if object:IsA("Attachment") then bonus += 0.1 end
                    consider(object, cframe, bonus)
                end
            end
        end
    end

    ballistic_reference = best_reference
    if best_axis then return best_axis end

    if not ballistic_dumped then
        ballistic_dumped = true
        print("[BORODA] No Spread: muzzle reference not found; Fire arguments:")
        for index = 1, argument_count do
            print(index, typeof(args[index]), tostring(args[index]))
        end
    end
    return nil
end

local function arm_recoil_suppression()
    if not cfg.NoRecoil then return end
    local now = os.clock()
    if now >= recoil_until or not recoil_anchor then
        recoil_anchor = camera_raw_previous or Camera.CFrame.Rotation
    end
    recoil_until = now + 0.32
end

local namecall_mt = nil
local namecall_original = nil
local namecall_replacement = nil

local function setup_fire_hook()
    local tactical_net = ReplicatedStorage:WaitForChild("TacticalFpNet", 10)
    local fire_remote = tactical_net and tactical_net:WaitForChild("Fire", 10)
    if not fire_remote then
        warn("[BORODA] TacticalFpNet.Fire not found")
        return
    end

    namecall_mt = getrawmetatable(game)
    namecall_original = namecall_mt.__namecall
    setreadonly(namecall_mt, false)

    namecall_replacement = newcclosure(function(self, ...)
        if self == fire_remote and getnamecallmethod() == "FireServer" then
            local argument_count = select("#", ...)
            local args = {...}
            local origin = args[1]
            local old_direction = args[2]

            if typeof(origin) == "Vector3" and typeof(old_direction) == "Vector3" then
                local direction_length = old_direction.Magnitude
                if direction_length > 0.001 then
                    arm_recoil_suppression()
                    local target = silent_target
                    if cfg.Silent and target and target.Parent then
                        local delta = target.Position - origin
                        if delta.Magnitude > 0.001 then
                            args[2] = delta.Unit * direction_length
                        end
                    elseif cfg.NoSpread then
                        local direction = get_ballistic_direction(origin, old_direction, args, argument_count)
                        if direction then
                            args[2] = direction * direction_length
                        end
                    end
                end
            end

            return namecall_original(self, table.unpack(args, 1, argument_count))
        end
        return namecall_original(self, ...)
    end)

    namecall_mt.__namecall = namecall_replacement
    setreadonly(namecall_mt, true)
end

local function update_camera()
    if not alive then return end
    local raw_cframe = Camera.CFrame
    local raw_rotation = raw_cframe.Rotation
    if not cfg.NoRecoil then
        camera_raw_previous = raw_rotation
        return
    end

    local mouse_delta = UserInputService:GetMouseDelta()
    local has_mouse_input = math.abs(mouse_delta.X) + math.abs(mouse_delta.Y) > 0.01
    local now = os.clock()

    if now < recoil_until and recoil_anchor then
        if has_mouse_input and camera_raw_previous then
            local input_delta = raw_rotation * camera_raw_previous:Inverse()
            recoil_anchor = input_delta * recoil_anchor
        end
        Camera.CFrame = CFrame.new(raw_cframe.Position) * recoil_anchor
    end
    camera_raw_previous = raw_rotation
end

RunService:BindToRenderStep(camera_step_name, Enum.RenderPriority.Last.Value, update_camera)

local function reset_camera_modifiers()
    recoil_anchor = nil
    recoil_until = 0
    camera_raw_previous = nil
end

local function set_weapon_option(option, enabled)
    cfg[option] = enabled
    if option == "NoSpread" then
        ballistic_reference = nil
        ballistic_dumped = false
    elseif option == "NoRecoil" then
        reset_camera_modifiers()
    end
end

local VISIBLE_ENEMY_COLOR = Color3.fromRGB(255, 170, 205)

local function remove_chams(player)
    local data = chams_data[player]
    if data then
        if data.visible_highlight then pcall(function() data.visible_highlight:Destroy() end) end
        if data.hidden_highlight then pcall(function() data.hidden_highlight:Destroy() end) end
        if data.model then pcall(function() data.model:Destroy() end) end
    end
    chams_data[player] = nil
end

local function clone_occlusion_part(part, model)
    local clone = part:Clone()
    for _, child in ipairs(clone:GetChildren()) do
        if not child:IsA("SpecialMesh") then child:Destroy() end
    end
    if clone:IsA("MeshPart") then clone.TextureID = "" end
    clone.Size = clone.Size * 0.99
    clone.CanCollide = false
    clone.CanQuery = false
    clone.CanTouch = false
    clone.CastShadow = false
    clone.Massless = true
    clone.Anchored = false
    clone.Parent = model

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = clone
    weld.Part1 = part
    weld.Parent = clone
end

local function build_chams(player, char)
    local model = Instance.new("Model")
    model.Name = "BorodaOcclusion_" .. player.Name

    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 1 then
            clone_occlusion_part(part, model)
        end
    end
    model.Parent = workspace

    local hidden_highlight = Instance.new("Highlight")
    hidden_highlight.Name = "BorodaHiddenChams"
    hidden_highlight.Adornee = model
    hidden_highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hidden_highlight.OutlineTransparency = 0.15
    hidden_highlight.Parent = model

    local visible_highlight = Instance.new("Highlight")
    visible_highlight.Name = "BorodaVisibleChams"
    visible_highlight.Adornee = char
    visible_highlight.DepthMode = Enum.HighlightDepthMode.Occluded
    visible_highlight.FillTransparency = 0.25
    visible_highlight.OutlineTransparency = 1
    visible_highlight.Parent = char

    local data = {
        char = char,
        model = model,
        hidden_highlight = hidden_highlight,
        visible_highlight = visible_highlight
    }
    chams_data[player] = data
    return data
end

local function update_chams(player)
    if player == LocalPlayer then return end
    local data = chams_data[player]
    if not cfg.Chams then
        if data then remove_chams(player) end
        return
    end

    local char = player.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if not char or (humanoid and humanoid.Health <= 0) then
        if data then remove_chams(player) end
        return
    end

    if not data or data.char ~= char
        or not data.model or not data.model.Parent
        or not data.visible_highlight or not data.visible_highlight.Parent then
        remove_chams(player)
        data = build_chams(player, char)
    end

    data.hidden_highlight.Enabled = true
    data.hidden_highlight.FillColor = cfg.ChamsColor
    data.hidden_highlight.OutlineColor = cfg.ChamsColor:Lerp(Color3.new(1, 1, 1), 0.25)
    data.hidden_highlight.FillTransparency = 1 - cfg.ChamsOpacity / 100

    data.visible_highlight.Enabled = true
    data.visible_highlight.FillColor = is_friend(player) and cfg.TeamColor or VISIBLE_ENEMY_COLOR
end

local function refresh_chams()
    for _, player in ipairs(player_list) do
        update_chams(player)
    end
end

-- ================= UI =================
local COLOR_BG = Color3.fromRGB(9, 15, 21)
local COLOR_SIDEBAR = Color3.fromRGB(12, 21, 29)
local COLOR_PANEL = Color3.fromRGB(16, 28, 38)
local COLOR_HOVER = Color3.fromRGB(22, 42, 55)
local COLOR_SELECTED = Color3.fromRGB(24, 52, 68)
local COLOR_ACCENT = Color3.fromRGB(145, 217, 255)
local COLOR_ACCENT_DIM = Color3.fromRGB(55, 91, 110)
local COLOR_TEXT = Color3.fromRGB(221, 243, 255)
local COLOR_DIM = Color3.fromRGB(126, 154, 170)
local COLOR_OFF = Color3.fromRGB(45, 62, 73)
local FONT_BOLD = Enum.Font.GothamBold
local FONT_BODY = Enum.Font.Gotham
local theme_registry = {}
local config_controls = {}
local apply_theme = nil

local function instance(class_name, properties, parent)
    local object = Instance.new(class_name)
    for key, value in pairs(properties or {}) do
        object[key] = value
        local role = nil
        if value == COLOR_ACCENT then
            role = "accent"
        elseif value == COLOR_ACCENT_DIM then
            role = "accent_dim"
        elseif value == COLOR_SELECTED then
            role = "selected"
        elseif value == COLOR_HOVER then
            role = "hover"
        end
        if role then
            table.insert(theme_registry, {object = object, property = key, role = role})
        end
    end
    object.Parent = parent
    return object
end

local function add_corner(parent, radius)
    return instance("UICorner", {CornerRadius = UDim.new(0, radius)}, parent)
end

local function add_stroke(parent, color, thickness, transparency)
    return instance("UIStroke", {
        Color = color,
        Thickness = thickness,
        Transparency = transparency
    }, parent)
end

local screen_gui = instance("ScreenGui", {
    Name = "BorodaV94",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999999
}, LocalPlayer:WaitForChild("PlayerGui"))

local main = instance("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(680, 430),
    Position = UDim2.fromOffset(24, 24),
    BackgroundColor3 = COLOR_BG,
    BorderSizePixel = 0,
    ClipsDescendants = true
}, screen_gui)
add_corner(main, 10)
add_stroke(main, COLOR_ACCENT_DIM, 1, 0.25)
local main_scale = instance("UIScale", {Scale = 0.97}, main)

local sidebar = instance("Frame", {
    Size = UDim2.new(0, 154, 1, 0),
    BackgroundColor3 = COLOR_SIDEBAR,
    BorderSizePixel = 0
}, main)
add_corner(sidebar, 10)

instance("Frame", {
    Size = UDim2.new(0, 12, 1, 0),
    Position = UDim2.new(1, -12, 0, 0),
    BackgroundColor3 = COLOR_SIDEBAR,
    BorderSizePixel = 0
}, sidebar)

instance("TextLabel", {
    Position = UDim2.fromOffset(18, 16),
    Size = UDim2.fromOffset(120, 12),
    BackgroundTransparency = 1,
    Font = FONT_BODY,
    Text = "RO-CAM / CONTROL",
    TextColor3 = COLOR_DIM,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left
}, sidebar)

instance("TextLabel", {
    Position = UDim2.fromOffset(18, 31),
    Size = UDim2.fromOffset(120, 27),
    BackgroundTransparency = 1,
    Font = FONT_BOLD,
    Text = "BORODA",
    TextColor3 = COLOR_TEXT,
    TextSize = 21,
    TextXAlignment = Enum.TextXAlignment.Left
}, sidebar)

instance("TextLabel", {
    Position = UDim2.fromOffset(18, 60),
    Size = UDim2.fromOffset(120, 12),
    BackgroundTransparency = 1,
    Font = FONT_BODY,
    Text = "V94 // OCCLUSION CONTROL",
    TextColor3 = COLOR_ACCENT,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left
}, sidebar)

local top_bar = instance("Frame", {
    Position = UDim2.fromOffset(154, 0),
    Size = UDim2.new(1, -154, 0, 58),
    BackgroundTransparency = 1
}, main)

local breadcrumb = instance("TextLabel", {
    Position = UDim2.fromOffset(20, 10),
    Size = UDim2.fromOffset(360, 12),
    BackgroundTransparency = 1,
    Font = FONT_BODY,
    Text = "CONFIGURATION / COMBAT",
    TextColor3 = COLOR_ACCENT,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left
}, top_bar)

local page_title = instance("TextLabel", {
    Position = UDim2.fromOffset(20, 24),
    Size = UDim2.fromOffset(360, 28),
    BackgroundTransparency = 1,
    Font = FONT_BOLD,
    Text = "Combat",
    TextColor3 = COLOR_TEXT,
    TextSize = 21,
    TextXAlignment = Enum.TextXAlignment.Left
}, top_bar)

local function header_button(text, offset)
    local button = instance("TextButton", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(1, offset, 0, 28),
        Size = UDim2.fromOffset(28, 28),
        BackgroundColor3 = COLOR_PANEL,
        AutoButtonColor = false,
        Font = FONT_BODY,
        Text = text,
        TextColor3 = COLOR_DIM,
        TextSize = 16
    }, top_bar)
    add_corner(button, 6)
    return button
end

local close_button = header_button("×", -36)
local collapse_button = header_button("−", -70)

local content_holder = instance("Frame", {
    Position = UDim2.fromOffset(174, 86),
    Size = UDim2.fromOffset(486, 240),
    BackgroundTransparency = 1,
    ClipsDescendants = true
}, main)

local description_panel = instance("Frame", {
    Position = UDim2.fromOffset(174, 340),
    Size = UDim2.fromOffset(486, 58),
    BackgroundColor3 = COLOR_PANEL,
    BorderSizePixel = 0
}, main)
add_corner(description_panel, 7)
add_stroke(description_panel, COLOR_ACCENT_DIM, 1, 0.55)

local description_title = instance("TextLabel", {
    Position = UDim2.fromOffset(13, 8),
    Size = UDim2.fromOffset(460, 15),
    BackgroundTransparency = 1,
    Font = FONT_BOLD,
    Text = "Combat",
    TextColor3 = COLOR_ACCENT,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTransparency = 0
}, description_panel)

local description_body = instance("TextLabel", {
    Position = UDim2.fromOffset(13, 25),
    Size = UDim2.fromOffset(460, 27),
    BackgroundTransparency = 1,
    Font = FONT_BODY,
    Text = "Наведи курсор на функцию.",
    TextColor3 = COLOR_DIM,
    TextSize = 11,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    TextTransparency = 0
}, description_panel)

local engine_status = instance("TextLabel", {
    Position = UDim2.fromOffset(174, 407),
    Size = UDim2.fromOffset(360, 12),
    BackgroundTransparency = 1,
    Font = FONT_BODY,
    Text = "ENGINE // SCANNING",
    TextColor3 = COLOR_DIM,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left
}, main)

instance("TextLabel", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -20, 0, 407),
    Size = UDim2.fromOffset(150, 12),
    BackgroundTransparency = 1,
    Font = FONT_BODY,
    Text = "RIGHT SHIFT // COLLAPSE",
    TextColor3 = COLOR_ACCENT,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Right
}, main)

instance("TextLabel", {
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.new(0, 18, 1, -39),
    Size = UDim2.fromOffset(120, 12),
    BackgroundTransparency = 1,
    Font = FONT_BODY,
    Text = "SESSION ACTIVE",
    TextColor3 = COLOR_ACCENT,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left
}, sidebar)

instance("TextLabel", {
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.new(0, 18, 1, -20),
    Size = UDim2.fromOffset(120, 12),
    BackgroundTransparency = 1,
    Font = FONT_BODY,
    Text = "ESP // 30 HZ",
    TextColor3 = COLOR_DIM,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left
}, sidebar)

engine_status.Text = "DIRECT FIRE // POST-CAMERA"

local pages = {}
local nav_buttons = {}
local nav_indicators = {}
local page_descriptions = {
    Combat = {"Combat", "Проверенный сайлент из v90. Наведи курсор на функцию, чтобы увидеть описание."},
    Visuals = {"Visuals", "Общий нежно-голубой стиль. ESP обновляется отдельным ограниченным тиком."},
    Weapon = {"Weapon", "Прямая коррекция Fire и стабилизация после обновления камеры. Без GC-сканера."},
    Configs = {"Configs", "Сохранение в Boroda/configs. Файл default.json загружается автоматически при запуске."}
}
local active_page = "Combat"
local description_generation = 0

local function show_description(title, body)
    description_generation += 1
    local generation = description_generation
    local fade_out = TweenService:Create(description_title, TweenInfo.new(0.06), {TextTransparency = 1})
    local body_out = TweenService:Create(description_body, TweenInfo.new(0.06), {TextTransparency = 1})
    fade_out:Play()
    body_out:Play()
    fade_out.Completed:Connect(function()
        if generation ~= description_generation or not ui_alive then return end
        description_title.Text = title
        description_body.Text = body
        TweenService:Create(description_title, TweenInfo.new(0.14), {TextTransparency = 0}):Play()
        TweenService:Create(description_body, TweenInfo.new(0.14), {TextTransparency = 0}):Play()
    end)
end

local function attach_description(row, title, body)
    connect(ui_connections, row.MouseEnter, function()
        TweenService:Create(row, TweenInfo.new(0.12), {BackgroundColor3 = COLOR_HOVER}):Play()
        show_description(title, body)
    end)
    connect(ui_connections, row.MouseLeave, function()
        TweenService:Create(row, TweenInfo.new(0.12), {BackgroundColor3 = COLOR_PANEL}):Play()
        local default = page_descriptions[active_page]
        show_description(default[1], default[2])
    end)
end

local function make_page(name)
    local page = instance("ScrollingFrame", {
        Name = name,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = COLOR_ACCENT,
        Visible = name == active_page
    }, content_holder)
    instance("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder
    }, page)
    pages[name] = page
    return page
end

local combat_page = make_page("Combat")
local visuals_page = make_page("Visuals")
local weapon_page = make_page("Weapon")
local configs_page = make_page("Configs")

local function create_toggle(parent, text, default, callback, description, config_key)
    local row = instance("Frame", {
        Size = UDim2.new(1, -4, 0, 44),
        BackgroundColor3 = COLOR_PANEL,
        BorderSizePixel = 0
    }, parent)
    add_corner(row, 6)

    instance("TextLabel", {
        Position = UDim2.fromOffset(13, 0),
        Size = UDim2.new(1, -78, 1, 0),
        BackgroundTransparency = 1,
        Font = FONT_BODY,
        Text = text,
        TextColor3 = COLOR_TEXT,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left
    }, row)

    local track = instance("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -13, 0.5, 0),
        Size = UDim2.fromOffset(38, 20),
        BackgroundColor3 = default and COLOR_ACCENT or COLOR_OFF,
        Text = "",
        AutoButtonColor = false
    }, row)
    add_corner(track, 10)

    local knob = instance("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = default and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
        Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = default and COLOR_BG or COLOR_TEXT,
        BorderSizePixel = 0
    }, track)
    add_corner(knob, 8)

    local state = default
    local function set_state(value, fire_callback)
        state = value
        local track_color = state and COLOR_ACCENT or COLOR_OFF
        local knob_position = state and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
        local knob_color = state and COLOR_BG or COLOR_TEXT
        if fire_callback then
            TweenService:Create(track, TweenInfo.new(0.16), {BackgroundColor3 = track_color}):Play()
            TweenService:Create(knob, TweenInfo.new(0.16), {
                Position = knob_position,
                BackgroundColor3 = knob_color
            }):Play()
            callback(state)
        else
            track.BackgroundColor3 = track_color
            knob.Position = knob_position
            knob.BackgroundColor3 = knob_color
        end
    end
    connect(ui_connections, track.MouseButton1Click, function()
        set_state(not state, true)
    end)
    if config_key then
        config_controls[config_key] = function(value)
            set_state(value, false)
        end
    end
    attach_description(row, text, description)
    return row
end

local active_slider = nil
local function create_slider(parent, text, minimum, maximum, default, callback, description, config_key)
    local row = instance("Frame", {
        Size = UDim2.new(1, -4, 0, 60),
        BackgroundColor3 = COLOR_PANEL,
        BorderSizePixel = 0
    }, parent)
    add_corner(row, 6)

    instance("TextLabel", {
        Position = UDim2.fromOffset(13, 8),
        Size = UDim2.fromOffset(250, 16),
        BackgroundTransparency = 1,
        Font = FONT_BODY,
        Text = text,
        TextColor3 = COLOR_TEXT,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left
    }, row)

    local value_label = instance("TextLabel", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -13, 0, 8),
        Size = UDim2.fromOffset(50, 16),
        BackgroundTransparency = 1,
        Font = FONT_BODY,
        Text = tostring(default),
        TextColor3 = COLOR_ACCENT,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Right
    }, row)

    local bar = instance("TextButton", {
        Position = UDim2.fromOffset(13, 38),
        Size = UDim2.new(1, -26, 0, 6),
        BackgroundColor3 = COLOR_OFF,
        Text = "",
        AutoButtonColor = false
    }, row)
    add_corner(bar, 3)

    local fill = instance("Frame", {
        Size = UDim2.new((default - minimum) / (maximum - minimum), 0, 1, 0),
        BackgroundColor3 = COLOR_ACCENT,
        BorderSizePixel = 0
    }, bar)
    add_corner(fill, 3)

    local function set_from_alpha(alpha, fire_callback)
        alpha = math.clamp(alpha, 0, 1)
        local value = math.floor(minimum + (maximum - minimum) * alpha + 0.5)
        fill.Size = UDim2.new(alpha, 0, 1, 0)
        value_label.Text = tostring(value)
        if fire_callback ~= false then callback(value) end
    end
    if config_key then
        config_controls[config_key] = function(value)
            set_from_alpha((value - minimum) / (maximum - minimum), false)
        end
    end

    connect(ui_connections, bar.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            active_slider = {bar = bar, setter = set_from_alpha}
            set_from_alpha((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X)
        end
    end)
    attach_description(row, text, description)
    return row
end

local function create_color_picker(parent, text, default, callback, description, config_key)
    local row = instance("Frame", {
        Size = UDim2.new(1, -4, 0, 44),
        BackgroundColor3 = COLOR_PANEL,
        BorderSizePixel = 0,
        ClipsDescendants = true
    }, parent)
    add_corner(row, 6)

    local header = instance("TextButton", {
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false
    }, row)

    instance("TextLabel", {
        Position = UDim2.fromOffset(13, 0),
        Size = UDim2.new(1, -80, 0, 44),
        BackgroundTransparency = 1,
        Font = FONT_BODY,
        Text = text,
        TextColor3 = COLOR_TEXT,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left
    }, header)

    local preview = instance("Frame", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -45, 0, 12),
        Size = UDim2.fromOffset(32, 20),
        BackgroundColor3 = default,
        BorderSizePixel = 0
    }, header)
    add_corner(preview, 5)
    add_stroke(preview, COLOR_ACCENT_DIM, 1, 0.2)

    local channels = {
        R = math.floor(default.R * 255 + 0.5),
        G = math.floor(default.G * 255 + 0.5),
        B = math.floor(default.B * 255 + 0.5)
    }

    local function apply_color()
        local color = Color3.fromRGB(channels.R, channels.G, channels.B)
        preview.BackgroundColor3 = color
        callback(color)
    end

    local channel_updaters = {}
    for index, channel in ipairs({"R", "G", "B"}) do
        local y = 55 + (index - 1) * 29
        instance("TextLabel", {
            Position = UDim2.fromOffset(13, y - 7),
            Size = UDim2.fromOffset(18, 16),
            BackgroundTransparency = 1,
            Font = FONT_BODY,
            Text = channel,
            TextColor3 = COLOR_DIM,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left
        }, row)

        local value_label = instance("TextLabel", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -13, 0, y - 7),
            Size = UDim2.fromOffset(34, 16),
            BackgroundTransparency = 1,
            Font = FONT_BODY,
            Text = tostring(channels[channel]),
            TextColor3 = COLOR_ACCENT,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Right
        }, row)

        local bar = instance("TextButton", {
            Position = UDim2.fromOffset(36, y),
            Size = UDim2.new(1, -91, 0, 6),
            BackgroundColor3 = COLOR_OFF,
            Text = "",
            AutoButtonColor = false
        }, row)
        add_corner(bar, 3)

        local fill = instance("Frame", {
            Size = UDim2.new(channels[channel] / 255, 0, 1, 0),
            BackgroundColor3 = COLOR_ACCENT,
            BorderSizePixel = 0
        }, bar)
        add_corner(fill, 3)

        channel_updaters[channel] = function(value)
            channels[channel] = math.clamp(math.floor(value + 0.5), 0, 255)
            fill.Size = UDim2.new(channels[channel] / 255, 0, 1, 0)
            value_label.Text = tostring(channels[channel])
        end

        local function set_from_alpha(alpha)
            alpha = math.clamp(alpha, 0, 1)
            channel_updaters[channel](alpha * 255)
            apply_color()
        end

        connect(ui_connections, bar.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                active_slider = {bar = bar, setter = set_from_alpha}
                set_from_alpha((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X)
            end
        end)
    end

    if config_key then
        config_controls[config_key] = function(color)
            for _, channel in ipairs({"R", "G", "B"}) do
                channel_updaters[channel](color[channel] * 255)
            end
            preview.BackgroundColor3 = color
        end
    end

    local expanded = false
    connect(ui_connections, header.MouseButton1Click, function()
        expanded = not expanded
        TweenService:Create(row, TweenInfo.new(0.18, Enum.EasingStyle.Quint), {
            Size = UDim2.new(1, -4, 0, expanded and 140 or 44)
        }):Play()
    end)

    attach_description(row, text, description)
    return row
end

local function create_section(parent, text)
    local row = instance("Frame", {
        Size = UDim2.new(1, -4, 0, 22),
        BackgroundTransparency = 1
    }, parent)
    instance("TextLabel", {
        Position = UDim2.fromOffset(4, 2),
        Size = UDim2.new(1, -8, 0, 16),
        BackgroundTransparency = 1,
        Font = FONT_BOLD,
        Text = string.upper(text),
        TextColor3 = COLOR_ACCENT_DIM,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left
    }, row)
    return row
end

local function create_action_button(parent, text, callback, description)
    local button = instance("TextButton", {
        Size = UDim2.new(1, -4, 0, 40),
        BackgroundColor3 = COLOR_PANEL,
        AutoButtonColor = false,
        Font = FONT_BODY,
        Text = text,
        TextColor3 = COLOR_ACCENT,
        TextSize = 13
    }, parent)
    add_corner(button, 6)
    add_stroke(button, COLOR_ACCENT_DIM, 1, 0.45)
    connect(ui_connections, button.MouseButton1Click, callback)
    attach_description(button, text, description)
    return button
end

create_section(combat_page, "Aim assist")
create_toggle(combat_page, "Enable Silent Aim", false, function(value)
    cfg.Silent = value
end, "Подменяет только направление выстрела от штатного ствола. Цель выбирается внутри FOV, тиммейты исключены.", "Silent")

create_slider(combat_page, "Aim FOV", 10, 800, 150, function(value)
    cfg.FOV = value
end, "Диаметр зоны выбора цели в пикселях. Круг обновляется вместе с прицельной логикой.", "FOV")

create_section(visuals_page, "Player ESP")
create_toggle(visuals_page, "ESP Master", true, function(value)
    cfg.ESP = value
end, "Общий выключатель визуальной информации. Отключает все элементы без удаления объектов.", "ESP")

create_toggle(visuals_page, "Boxes", true, function(value)
    cfg.Boxes = value
end, "Контурные боксы. Цвет противника и команды настраивается отдельно ниже.", "Boxes")

create_toggle(visuals_page, "Names", true, function(value)
    cfg.Name = value
end, "Имя игрока над головой. Использует выбранный цвет ESP.", "Name")

create_toggle(visuals_page, "Health", true, function(value)
    cfg.Health = value
end, "Компактный индикатор здоровья рядом с головой.", "Health")

create_toggle(visuals_page, "Distance", true, function(value)
    cfg.Dist = value
end, "Дистанция до HumanoidRootPart в studs.", "Dist")

create_toggle(visuals_page, "Tracers", true, function(value)
    cfg.Lines = value
end, "Линии от нижней середины экрана к цели. Имеют отдельную палитру.", "Lines")

create_section(visuals_page, "ESP colors")
create_color_picker(visuals_page, "ESP Enemy Color", cfg.EnemyColor, function(color)
    cfg.EnemyColor = color
end, "Цвет боксов, имен, здоровья и дистанции противников.", "EnemyColor")

create_color_picker(visuals_page, "ESP Team Color", cfg.TeamColor, function(color)
    cfg.TeamColor = color
end, "Цвет боксов, имен, здоровья и дистанции тиммейтов.", "TeamColor")

create_section(visuals_page, "Tracer colors")
create_color_picker(visuals_page, "Tracer Enemy Color", cfg.EnemyLineColor, function(color)
    cfg.EnemyLineColor = color
end, "Отдельный цвет линий до противников.", "EnemyLineColor")

create_color_picker(visuals_page, "Tracer Team Color", cfg.TeamLineColor, function(color)
    cfg.TeamLineColor = color
end, "Отдельный цвет линий до тиммейтов.", "TeamLineColor")

create_section(visuals_page, "Chams")
create_toggle(visuals_page, "Chams", false, function(value)
    cfg.Chams = value
    refresh_chams()
end, "Скрытая часть использует твой цвет. Видимая часть противника становится нежно-розовой, тиммейта — командной.", "Chams")

create_color_picker(visuals_page, "Hidden Chams Color", cfg.ChamsColor, function(color)
    cfg.ChamsColor = color
    refresh_chams()
end, "RGB-цвет скрытой за препятствиями части. Нежно-розовый для видимых врагов задан отдельно.", "ChamsColor")

create_slider(visuals_page, "Chams Opacity", 10, 100, 55, function(value)
    cfg.ChamsOpacity = value
    refresh_chams()
end, "Непрозрачность заливки Highlight. Контур всегда остается полностью видимым.", "ChamsOpacity")

create_section(weapon_page, "Ballistics & camera")
create_toggle(weapon_page, "No Spread", false, function(value)
    set_weapon_option("NoSpread", value)
end, "Определяет ствол по origin выстрела и выбирает ближайшую локальную ось. Имя оружия и GC-сканер не нужны.", "NoSpread")

create_toggle(weapon_page, "No Recoil", false, function(value)
    set_weapon_option("NoRecoil", value)
end, "Удерживает поворот камеры после выстрела и сохраняет ввод мыши. Серия удерживает одну общую точку стабилизации.", "NoRecoil")

-- ================= CONFIGURATION =================
local CONFIG_FOLDER = "Boroda/configs"
local config_fields = {
    Silent = "boolean", FOV = "number",
    ESP = "boolean", Boxes = "boolean", Lines = "boolean", Name = "boolean",
    Health = "boolean", Dist = "boolean",
    NoSpread = "boolean", NoRecoil = "boolean",
    Chams = "boolean", ChamsColor = "color", ChamsOpacity = "number",
    EnemyColor = "color", TeamColor = "color",
    EnemyLineColor = "color", TeamLineColor = "color",
    AccentColor = "color"
}

local function sync_config_ui()
    for key, control in pairs(config_controls) do
        local value = cfg[key]
        if value ~= nil then control(value) end
    end
end

local function encode_color(color)
    return {
        R = math.floor(color.R * 255 + 0.5),
        G = math.floor(color.G * 255 + 0.5),
        B = math.floor(color.B * 255 + 0.5)
    }
end

local function decode_color(value)
    if type(value) ~= "table" then return nil end
    local red, green, blue = value.R, value.G, value.B
    if type(red) ~= "number" or type(green) ~= "number" or type(blue) ~= "number" then
        return nil
    end
    return Color3.fromRGB(
        math.clamp(red, 0, 255),
        math.clamp(green, 0, 255),
        math.clamp(blue, 0, 255)
    )
end

local function serialize_config()
    local data = {Version = 3}
    for key, kind in pairs(config_fields) do
        if kind == "color" then
            data[key] = encode_color(cfg[key])
        else
            data[key] = cfg[key]
        end
    end
    return HttpService:JSONEncode(data)
end

local function apply_config(data)
    for key, kind in pairs(config_fields) do
        local value = data[key]
        if kind == "boolean" and type(value) == "boolean" then
            cfg[key] = value
        elseif kind == "number" and type(value) == "number" and value == value then
            if key == "FOV" then
                cfg[key] = math.clamp(value, 10, 800)
            elseif key == "ChamsOpacity" then
                cfg[key] = math.clamp(value, 10, 100)
            else
                cfg[key] = value
            end
        elseif kind == "color" then
            local color = decode_color(value)
            if color then cfg[key] = color end
        end
    end

    silent_target = nil
    ballistic_reference = nil
    reset_camera_modifiers()
    if apply_theme then
        apply_theme()
    else
        sync_config_ui()
    end
    refresh_chams()
end

local function sanitize_config_name(name)
    local result = tostring(name or "default")
    result = string.gsub(result, "^%s+", "")
    result = string.gsub(result, "%s+$", "")
    result = string.gsub(result, "[^%w_%-]", "_")
    if result == "" then result = "default" end
    return string.sub(result, 1, 40)
end

local function config_path(name)
    return CONFIG_FOLDER .. "/" .. sanitize_config_name(name) .. ".json"
end

local function ensure_config_folder()
    if not writefile or not readfile then
        return false, "executor file API unavailable"
    end
    if makefolder then
        if not isfolder or not isfolder("Boroda") then pcall(makefolder, "Boroda") end
        if not isfolder or not isfolder(CONFIG_FOLDER) then pcall(makefolder, CONFIG_FOLDER) end
    end
    return true
end

create_section(configs_page, "Interface")
create_color_picker(configs_page, "UI Accent Color", cfg.AccentColor, function(color)
    cfg.AccentColor = color
    if apply_theme then apply_theme() end
end, "Живой цвет интерфейса: кнопки, вкладки, слайдеры, обводка и FOV-круг.", "AccentColor")

create_section(configs_page, "Save / load")
local name_row = instance("Frame", {
    Size = UDim2.new(1, -4, 0, 46),
    BackgroundColor3 = COLOR_PANEL,
    BorderSizePixel = 0
}, configs_page)
add_corner(name_row, 6)

instance("TextLabel", {
    Position = UDim2.fromOffset(13, 0),
    Size = UDim2.fromOffset(110, 46),
    BackgroundTransparency = 1,
    Font = FONT_BODY,
    Text = "Config name",
    TextColor3 = COLOR_TEXT,
    TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left
}, name_row)

local config_name_box = instance("TextBox", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -13, 0.5, 0),
    Size = UDim2.fromOffset(220, 28),
    BackgroundColor3 = COLOR_BG,
    Font = FONT_BODY,
    Text = "default",
    PlaceholderText = "default",
    PlaceholderColor3 = COLOR_DIM,
    TextColor3 = COLOR_ACCENT,
    TextSize = 12,
    ClearTextOnFocus = false,
    BorderSizePixel = 0
}, name_row)
add_corner(config_name_box, 5)
attach_description(name_row, "Config name", "Имя файла без .json. Название default включает автозагрузку конфига.")

local config_status = instance("TextLabel", {
    Size = UDim2.new(1, -4, 0, 26),
    BackgroundTransparency = 1,
    Font = FONT_BODY,
    Text = "READY // default autoload",
    TextColor3 = COLOR_DIM,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left
}, configs_page)

local function set_config_status(text, is_error)
    config_status.Text = text
    config_status.TextColor3 = is_error and Color3.fromRGB(255, 130, 130) or COLOR_ACCENT
end

local refresh_config_list = nil
local function save_config()
    local ok, error_message = ensure_config_folder()
    if not ok then
        set_config_status("SAVE FAILED // " .. error_message, true)
        return
    end
    local name = sanitize_config_name(config_name_box.Text)
    config_name_box.Text = name
    local encoded = serialize_config()
    local success, result = pcall(writefile, config_path(name), encoded)
    if not success then
        set_config_status("SAVE FAILED // " .. tostring(result), true)
        return
    end
    set_config_status("SAVED // " .. name .. ".json")
    if refresh_config_list then refresh_config_list() end
end

local function load_config(name, silent)
    local ok, error_message = ensure_config_folder()
    if not ok then
        if not silent then set_config_status("LOAD FAILED // " .. error_message, true) end
        return false
    end
    name = sanitize_config_name(name)
    if isfile and not isfile(config_path(name)) then
        if not silent then set_config_status("NOT FOUND // " .. name .. ".json", true) end
        return false
    end
    local success, raw = pcall(readfile, config_path(name))
    if not success then
        if not silent then set_config_status("READ FAILED // " .. tostring(raw), true) end
        return false
    end
    local decoded_ok, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if not decoded_ok or type(data) ~= "table" then
        if not silent then set_config_status("INVALID JSON // " .. name, true) end
        return false
    end
    apply_config(data)
    config_name_box.Text = name
    if not silent then set_config_status("LOADED // " .. name .. ".json") end
    return true
end

create_action_button(configs_page, "Save Config", save_config,
    "Сохраняет функции, FOV, прозрачность и все цвета в Boroda/configs. default загружается автоматически.")

create_action_button(configs_page, "Load Config", function()
    load_config(config_name_box.Text, false)
end, "Загружает указанный JSON и синхронизирует переключатели, слайдеры и палитру с интерфейсом.")

create_section(configs_page, "Saved configs")
local config_list_holder = instance("Frame", {
    Size = UDim2.new(1, -4, 0, 0),
    BackgroundTransparency = 1,
    AutomaticSize = Enum.AutomaticSize.Y
}, configs_page)
instance("UIListLayout", {
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder
}, config_list_holder)

refresh_config_list = function()
    for _, child in ipairs(config_list_holder:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    if not listfiles then
        set_config_status("LISTFILES UNSUPPORTED // USE NAME FIELD", true)
        return
    end
    local ok, files = pcall(listfiles, CONFIG_FOLDER)
    if not ok or type(files) ~= "table" then return end
    local names = {}
    for _, file in ipairs(files) do
        local name = string.match(tostring(file), "([^/\\]+)%.json$")
        if name then table.insert(names, name) end
    end
    table.sort(names)
    for _, name in ipairs(names) do
        local button = instance("TextButton", {
            Size = UDim2.new(1, 0, 0, 36),
            BackgroundColor3 = COLOR_PANEL,
            AutoButtonColor = false,
            Font = FONT_BODY,
            Text = "  " .. name .. ".json",
            TextColor3 = COLOR_TEXT,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left
        }, config_list_holder)
        add_corner(button, 6)
        connect(ui_connections, button.MouseButton1Click, function()
            config_name_box.Text = name
            load_config(name, false)
        end)
    end
end

local page_order = {"Combat", "Visuals", "Weapon", "Configs"}
local function set_page(name)
    active_page = name
    for page_name, page in pairs(pages) do
        page.Visible = page_name == name
    end
    for button_name, button in pairs(nav_buttons) do
        local selected = button_name == name
        TweenService:Create(button, TweenInfo.new(0.14), {
            BackgroundColor3 = selected and COLOR_SELECTED or COLOR_SIDEBAR,
            TextColor3 = selected and COLOR_ACCENT or COLOR_DIM
        }):Play()
        nav_indicators[button_name].BackgroundTransparency = selected and 0 or 1
    end
    breadcrumb.Text = "CONFIGURATION / " .. string.upper(name)
    page_title.Text = name
    local default = page_descriptions[name]
    show_description(default[1], default[2])
end

for index, name in ipairs(page_order) do
    local button = instance("TextButton", {
        Position = UDim2.fromOffset(12, 78 + (index - 1) * 46),
        Size = UDim2.fromOffset(130, 38),
        BackgroundColor3 = name == active_page and COLOR_SELECTED or COLOR_SIDEBAR,
        AutoButtonColor = false,
        Font = FONT_BODY,
        Text = "  " .. name,
        TextColor3 = name == active_page and COLOR_ACCENT or COLOR_DIM,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left
    }, sidebar)
    add_corner(button, 6)
    local indicator = instance("Frame", {
        Position = UDim2.fromOffset(0, 9),
        Size = UDim2.fromOffset(2, 20),
        BackgroundColor3 = COLOR_ACCENT,
        BackgroundTransparency = name == active_page and 0 or 1,
        BorderSizePixel = 0
    }, button)
    nav_buttons[name] = button
    nav_indicators[name] = indicator
    connect(ui_connections, button.MouseButton1Click, function()
        set_page(name)
    end)
end

apply_theme = function()
    COLOR_ACCENT = cfg.AccentColor
    COLOR_ACCENT_DIM = COLOR_ACCENT:Lerp(COLOR_BG, 0.62)
    COLOR_SELECTED = COLOR_ACCENT:Lerp(COLOR_BG, 0.84)
    COLOR_HOVER = COLOR_ACCENT:Lerp(COLOR_BG, 0.90)

    for _, item in ipairs(theme_registry) do
        local object = item.object
        if object and object.Parent then
            local color = COLOR_ACCENT
            if item.role == "accent_dim" then
                color = COLOR_ACCENT_DIM
            elseif item.role == "selected" then
                color = COLOR_SELECTED
            elseif item.role == "hover" then
                color = COLOR_HOVER
            end
            object[item.property] = color
        end
    end

    for name, button in pairs(nav_buttons) do
        local selected = name == active_page
        button.BackgroundColor3 = selected and COLOR_SELECTED or COLOR_SIDEBAR
        button.TextColor3 = selected and COLOR_ACCENT or COLOR_DIM
        nav_indicators[name].BackgroundColor3 = COLOR_ACCENT
    end
    fov_circle.Color = COLOR_ACCENT
    sync_config_ui()
end

connect(ui_connections, UserInputService.InputChanged, function(input)
    if active_slider and input.UserInputType == Enum.UserInputType.MouseMovement then
        local bar = active_slider.bar
        active_slider.setter((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X)
    end
end)

connect(ui_connections, UserInputService.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        active_slider = nil
    end
end)

local OPEN_SIZE = UDim2.fromOffset(680, 430)
local COLLAPSED_SIZE = UDim2.fromOffset(680, 58)
local collapsed = false
local function toggle_collapse()
    collapsed = not collapsed
    collapse_button.Text = collapsed and "+" or "−"
    TweenService:Create(main, TweenInfo.new(0.22, Enum.EasingStyle.Quint), {
        Size = collapsed and COLLAPSED_SIZE or OPEN_SIZE
    }):Play()
end

connect(ui_connections, collapse_button.MouseButton1Click, toggle_collapse)
connect(ui_connections, UserInputService.InputBegan, function(input, game_processed)
    if not game_processed and input.KeyCode == Enum.KeyCode.RightShift then
        toggle_collapse()
    end
end)

local function destroy_ui()
    if not ui_alive then return end
    ui_alive = false
    disconnect_all(ui_connections)
    active_slider = nil
    screen_gui:Destroy()
end

connect(ui_connections, close_button.MouseButton1Click, destroy_ui)

do
    local dragging = false
    local drag_start = nil
    local start_position = nil
    connect(ui_connections, top_bar.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            drag_start = input.Position
            start_position = main.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    connect(ui_connections, UserInputService.InputChanged, function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Position - drag_start
            main.Position = UDim2.new(
                start_position.X.Scale,
                start_position.X.Offset + delta.X,
                start_position.Y.Scale,
                start_position.Y.Offset + delta.Y
            )
        end
    end)
end

TweenService:Create(main_scale, TweenInfo.new(0.2, Enum.EasingStyle.Quint), {Scale = 1}):Play()

-- ================= INIT / LOOP =================
local function add_player(player)
    table.insert(player_list, player)
    create_esp(player)
    refresh_teams()
    update_chams(player)
end

local function remove_player(player)
    local index = table.find(player_list, player)
    if index then table.remove(player_list, index) end
    remove_esp(player)
    remove_chams(player)
end

connect(runtime_connections, Players.PlayerAdded, add_player)
connect(runtime_connections, Players.PlayerRemoving, remove_player)
for _, player in ipairs(Players:GetPlayers()) do
    table.insert(player_list, player)
    create_esp(player)
end
refresh_teams()
refresh_chams()

connect(runtime_connections, workspace:GetPropertyChangedSignal("CurrentCamera"), function()
    Camera = workspace.CurrentCamera
    ballistic_reference = nil
    reset_camera_modifiers()
end)

local function invalidate_ballistics()
    ballistic_reference = nil
end

connect(runtime_connections, LocalPlayer.CharacterAdded, function(character)
    ballistic_reference = nil
    reset_camera_modifiers()
    connect(runtime_connections, character.ChildAdded, invalidate_ballistics)
    task.defer(refresh_teams)
end)
if LocalPlayer.Character then
    connect(runtime_connections, LocalPlayer.Character.ChildAdded, invalidate_ballistics)
end
connect(runtime_connections, Camera.ChildAdded, invalidate_ballistics)

local esp_accumulator = 0
local team_accumulator = 0
connect(runtime_connections, RunService.RenderStepped, function(delta_time)
    if not alive then return end

    silent_target = cfg.Silent and get_target() or nil
    fov_circle.Visible = cfg.Silent
    if cfg.Silent then
        fov_circle.Radius = cfg.FOV / 2
        fov_circle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    end

    esp_accumulator += delta_time
    if esp_accumulator >= 1 / 30 then
        esp_accumulator = 0
        for player in pairs(esp_data) do
            update_esp(player)
        end
    end

    team_accumulator += delta_time
    if team_accumulator >= 0.5 then
        team_accumulator = 0
        refresh_teams()
    end

    if cfg.Chams then
        chams_accumulator += delta_time
        if chams_accumulator >= 0.15 then
            chams_accumulator = 0
            refresh_chams()
        end
    else
        chams_accumulator = 0
    end
end)

local function shutdown()
    if not alive then return end
    alive = false
    destroy_ui()
    disconnect_all(runtime_connections)
    RunService:UnbindRenderStep(camera_step_name)
    silent_target = nil
    fov_circle:Remove()
    for player in pairs(esp_data) do
        remove_esp(player)
    end
    for player in pairs(chams_data) do
        remove_chams(player)
    end
    reset_camera_modifiers()

    if namecall_mt and namecall_original and namecall_mt.__namecall == namecall_replacement then
        setreadonly(namecall_mt, false)
        namecall_mt.__namecall = namecall_original
        setreadonly(namecall_mt, true)
    end
    if env.BorodaV94 and env.BorodaV94.shutdown == shutdown then
        env.BorodaV94 = nil
    end
end

env.BorodaV94 = {shutdown = shutdown}
apply_theme()

task.spawn(function()
    task.wait(1)
    load_config("default", true)
    refresh_config_list()
    setup_fire_hook()
end)
end

local function show_boroda_key_gate()
    local gate_players = game:GetService("Players")
    local gate_tween = game:GetService("TweenService")
    local gate_input = game:GetService("UserInputService")
    local gate_player = gate_players.LocalPlayer

    local gate_gui = Instance.new("ScreenGui")
    gate_gui.Name = "BorodaAccess"
    gate_gui.ResetOnSpawn = false
    gate_gui.IgnoreGuiInset = true
    gate_gui.DisplayOrder = 1000000
    gate_gui.Parent = gate_player:WaitForChild("PlayerGui")

    local function gate_instance(class_name, properties, parent)
        local object = Instance.new(class_name)
        for key, value in pairs(properties or {}) do object[key] = value end
        object.Parent = parent
        return object
    end

    local bg = Color3.fromRGB(9, 15, 21)
    local panel = Color3.fromRGB(16, 28, 38)
    local accent = Color3.fromRGB(145, 217, 255)
    local text_color = Color3.fromRGB(221, 243, 255)
    local dim = Color3.fromRGB(126, 154, 170)
    local pink = Color3.fromRGB(255, 170, 205)

    local card = gate_instance("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(420, 286),
        BackgroundColor3 = bg,
        BorderSizePixel = 0,
        ClipsDescendants = true
    }, gate_gui)
    gate_instance("UICorner", {CornerRadius = UDim.new(0, 12)}, card)
    local card_stroke = gate_instance("UIStroke", {
        Color = accent,
        Thickness = 1.2,
        Transparency = 0.35
    }, card)
    gate_instance("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(13, 25, 34)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(7, 12, 18))
        }),
        Rotation = 35
    }, card)
    local card_scale = gate_instance("UIScale", {Scale = 0.96}, card)

    local top_line = gate_instance("Frame", {
        Size = UDim2.new(0, 0, 0, 2),
        BackgroundColor3 = accent,
        BorderSizePixel = 0
    }, card)

    gate_instance("TextLabel", {
        Position = UDim2.fromOffset(26, 22),
        Size = UDim2.fromOffset(330, 12),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = "RO-CAM // PRIVATE ACCESS",
        TextColor3 = accent,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left
    }, card)

    gate_instance("TextLabel", {
        Position = UDim2.fromOffset(26, 42),
        Size = UDim2.fromOffset(330, 38),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        Text = "BORODA",
        TextColor3 = text_color,
        TextSize = 30,
        TextXAlignment = Enum.TextXAlignment.Left
    }, card)

    gate_instance("TextLabel", {
        Position = UDim2.fromOffset(26, 84),
        Size = UDim2.fromOffset(340, 18),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = "V94 // OCCLUSION CONTROL",
        TextColor3 = dim,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left
    }, card)

    local close_button = gate_instance("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -18, 0, 18),
        Size = UDim2.fromOffset(28, 28),
        BackgroundColor3 = panel,
        AutoButtonColor = false,
        Font = Enum.Font.Gotham,
        Text = "×",
        TextColor3 = dim,
        TextSize = 17
    }, card)
    gate_instance("UICorner", {CornerRadius = UDim.new(0, 6)}, close_button)

    local key_box = gate_instance("TextBox", {
        Position = UDim2.fromOffset(26, 124),
        Size = UDim2.new(1, -52, 0, 44),
        BackgroundColor3 = panel,
        BorderSizePixel = 0,
        Font = Enum.Font.Gotham,
        Text = "",
        PlaceholderText = "Enter access key",
        PlaceholderColor3 = dim,
        TextColor3 = text_color,
        TextSize = 14,
        ClearTextOnFocus = false
    }, card)
    gate_instance("UICorner", {CornerRadius = UDim.new(0, 7)}, key_box)
    gate_instance("UIStroke", {Color = accent, Thickness = 1, Transparency = 0.62}, key_box)
    gate_instance("UIPadding", {
        PaddingLeft = UDim.new(0, 13),
        PaddingRight = UDim.new(0, 13)
    }, key_box)

    local unlock_button = gate_instance("TextButton", {
        Position = UDim2.fromOffset(26, 180),
        Size = UDim2.new(1, -52, 0, 42),
        BackgroundColor3 = accent,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        Text = "UNLOCK",
        TextColor3 = bg,
        TextSize = 13
    }, card)
    gate_instance("UICorner", {CornerRadius = UDim.new(0, 7)}, unlock_button)

    local status_label = gate_instance("TextLabel", {
        Position = UDim2.fromOffset(26, 232),
        Size = UDim2.new(1, -52, 0, 16),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = "OFFLINE KEY // NO KEY SERVER",
        TextColor3 = dim,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left
    }, card)

    gate_instance("TextLabel", {
        Position = UDim2.fromOffset(26, 254),
        Size = UDim2.new(1, -52, 0, 14),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = "ENTER // CONFIRM",
        TextColor3 = accent,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left
    }, card)

    gate_tween:Create(card_scale, TweenInfo.new(0.2, Enum.EasingStyle.Quint), {Scale = 1}):Play()
    gate_tween:Create(top_line, TweenInfo.new(0.45, Enum.EasingStyle.Quint), {
        Size = UDim2.new(1, 0, 0, 2)
    }):Play()

    local unlocked = false
    local input_connection = nil
    local function close_gate()
        if unlocked then return end
        if input_connection then input_connection:Disconnect() end
        gate_gui:Destroy()
    end
    close_button.MouseButton1Click:Connect(close_gate)

    local function unlock()
        if unlocked then return end
        local value = string.gsub(key_box.Text, "^%s+", "")
        value = string.gsub(value, "%s+$", "")
        if value ~= BORODA_ACCESS_KEY then
            status_label.Text = "ACCESS DENIED // WRONG KEY"
            status_label.TextColor3 = pink
            card_stroke.Color = pink
            task.spawn(function()
                for _, rotation in ipairs({-1.2, 1.2, -0.7, 0.7, 0}) do
                    gate_tween:Create(card, TweenInfo.new(0.045), {Rotation = rotation}):Play()
                    task.wait(0.05)
                end
                task.wait(0.25)
                if gate_gui.Parent and not unlocked then
                    card_stroke.Color = accent
                end
            end)
            return
        end

        unlocked = true
        boroda_gate_env.BorodaKeyAccepted = true
        status_label.Text = "ACCESS GRANTED // WELCOME"
        status_label.TextColor3 = accent
        unlock_button.Active = false
        key_box.TextEditable = false
        if input_connection then input_connection:Disconnect() end
        gate_tween:Create(card_scale, TweenInfo.new(0.16), {Scale = 0.97}):Play()
        task.spawn(function()
            task.wait(0.17)
            gate_gui:Destroy()
            start_boroda()
        end)
    end

    unlock_button.MouseButton1Click:Connect(unlock)
    input_connection = gate_input.InputBegan:Connect(function(input)
        if input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter then
            unlock()
        end
    end)
    key_box:CaptureFocus()
end

if boroda_gate_env.BorodaKeyAccepted then
    start_boroda()
else
    show_boroda_key_gate()
end
