-- HoldToSkip - Life is Strange: Double Exposure
-- Manten ESPACIO (o RB en mando) 3 segundos para saltar la cinematica actual.
-- Usa la funcion de salto y los graficos que ya trae el propio juego.

---------------------------------------------------------------- Ajustes
local HOLD_SECONDS = 3.0                                 -- tiempo que hay que mantener
local KEYS         = { "SpaceBar", "Gamepad_RightShoulder" }
local LANGUAGE     = nil                                 -- nil = idioma del juego; o "es", "en"...
----------------------------------------------------------------

local TEXTS = {
    en = { "Hold to skip",              "Skipping in %d" },
    es = { "Mantén para saltar",        "Saltando en %d" },
    fr = { "Maintenir pour passer",     "Passage dans %d" },
    de = { "Zum Überspringen halten",   "Überspringen in %d" },
    it = { "Tieni premuto per saltare", "Salto tra %d" },
    pt = { "Segure para pular",         "Pulando em %d" },
}

local UEHelpers = require("UEHelpers")
local TAG = "[HoldToSkip] "

-- Puente nativo -------------------------------------------------
local dir = debug.getinfo(1, "S").source:match("^@?(.*[/\\])")
local function native(name)
    local fn, err = package.loadlib(dir .. "holdskip.dll", name)
    if not fn then print(TAG .. "holdskip.dll: " .. tostring(err) .. "\n") end
    return fn
end
local nInit, nCan, nSkip = native("hs_init"), native("hs_can"), native("hs_skip")
if not (nInit and nCan and nSkip) then return end
if not nInit(true) then
    print(TAG .. "version del juego no compatible: mod desactivado, no se ha cambiado nada\n")
    return
end

-- Interfaz ------------------------------------------------------
-- Aviso de tecla del juego (BP_InputButton, el mismo de "SPACE Skip") dentro del
-- anillo temporizador del juego. Medidas en unidades de UI (pantalla de 3840x2160).
local VISIBLE, COLLAPSED = 3, 1            -- HitTestInvisible / Collapsed
local RING, MARGIN_X, MARGIN_Y = 240, 210, 220
local PERCENT = "Percent Filled"
local ui, retryAt = nil, 0

local function valid(o) return o ~= nil and o:IsValid() end

local function asset(path)
    local o = StaticFindObject(path)
    if not valid(o) then
        LoadAsset(path)
        o = StaticFindObject(path)
    end
    return valid(o) and o or nil
end

local function texts()
    local lib = StaticFindObject("/Script/Engine.Default__KismetInternationalizationLibrary")
    local code = LANGUAGE or lib:GetCurrentLanguage():ToString()
    return TEXTS[code:sub(1, 2)] or TEXTS.en
end

local function build()
    local bg     = asset("/Game/UI/Images/Menu/Timer_Circle_Background.Timer_Circle_Background")
    local ring   = asset("/Game/UI/Materials/MI_SubgraphDialogueChoiceRadial.MI_SubgraphDialogueChoiceRadial")
    local prompt = asset("/Game/UI/BP/Controls/Buttons/BP_InputButton.BP_InputButton_C")
    local gi, pc = UEHelpers.GetGameInstance(), UEHelpers.GetPlayerController()
    if not (bg and ring and prompt and valid(gi) and valid(pc)) then return nil end

    local function new(class, outer) return StaticConstructObject(StaticFindObject(class), outer) end
    local root = new("/Script/UMG.UserWidget", gi)
    root.WidgetTree = new("/Script/UMG.WidgetTree", root)
    local tree = root.WidgetTree
    local canvas = new("/Script/UMG.CanvasPanel", tree)
    tree.RootWidget = canvas

    local function place(w, alignX, size) -- anclado abajo a la izquierda
        local s = canvas:AddChildToCanvas(w)
        s:SetAnchors({ Minimum = { X = 0, Y = 1 }, Maximum = { X = 0, Y = 1 } })
        s:SetAlignment({ X = alignX, Y = 0.5 })
        s:SetPosition({ X = MARGIN_X, Y = -MARGIN_Y })
        if size then s:SetSize({ X = size, Y = size }) else s:SetAutoSize(true) end
        return s
    end

    local back = new("/Script/UMG.Image", tree)
    back:SetBrushFromTexture(bg, false)
    place(back, 0.5, RING)

    local fill = new("/Script/UMG.Image", tree)
    fill:SetBrushFromMaterial(ring)
    local mid = fill:GetDynamicMaterial()
    mid:SetScalarParameterValue(FName(PERCENT), 0.0)
    place(fill, 0.5, RING)

    -- El juego elige solo el icono (teclado o mando) segun la accion "UISkipSequence".
    local lib = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    local button = lib:Create(UEHelpers.GetWorld(), prompt, pc)
    for _, w in ipairs({ button, button.InputImage, button.Button }) do
        w.m_inputName = "UISkipSequence"
        w.m_inputType = 24 -- kUISkipSequence
    end
    local slot = place(button, 0.0)
    button.Text.Slot:SetPadding({ Left = 64, Top = 0, Right = 0, Bottom = 0 })

    root:AddToViewport(50)
    root:SetVisibility(COLLAPSED)
    return { root = root, mid = mid, label = button.Text, icon = button.InputImage, slot = slot,
             texts = texts(), text = nil, shown = false }
end

local function getUI()
    if ui and valid(ui.root) and ui.root:IsInViewport() then return ui end
    ui = nil
    if os.clock() < retryAt then return nil end
    retryAt = os.clock() + 1
    ui = build()
    return ui
end

local function render(show, held)
    if not show then
        if ui and ui.shown and valid(ui.root) then ui.root:SetVisibility(COLLAPSED) end
        if ui then ui.shown = false end
        return
    end
    local u = getUI()
    if not u then return end
    local text = held > 0 and string.format(u.texts[2], math.ceil(HOLD_SECONDS - held)) or u.texts[1]
    -- Centra el icono en el anillo (su ancho cambia entre teclado y mando).
    u.slot:SetPosition({ X = MARGIN_X - u.icon:GetDesiredSize().X / 2, Y = -MARGIN_Y })
    if text ~= u.text then
        u.label:SetText(FText(text))
        u.text = text
    end
    u.mid:SetScalarParameterValue(FName(PERCENT), math.min(held / HOLD_SECONDS, 1.0))
    if not u.shown then
        u.root:SetVisibility(VISIBLE)
        u.shown = true
    end
end

-- Logica --------------------------------------------------------
local function keyDown()
    local pc = UEHelpers.GetPlayerController()
    if not valid(pc) then return false end
    for _, k in ipairs(KEYS) do
        if pc:IsInputKeyDown({ KeyName = FName(k) }) then return true end
    end
    return false
end

local since, needRelease = nil, true

local function tick()
    if not nCan(true) then
        since, needRelease = nil, true
        return render(false)
    end
    local held = 0
    if not keyDown() then
        since, needRelease = nil, false
    elseif not needRelease then          -- hay que soltar entre una escena y la siguiente
        since = since or os.clock()
        held = os.clock() - since
        if held >= HOLD_SECONDS then
            since, needRelease = nil, true
            render(false)
            nSkip(true)
            return
        end
    end
    render(true, held)
end

LoopInGameThreadAfterFrames(1, function()
    local ok, err = pcall(tick)
    if not ok then print(TAG .. tostring(err) .. "\n") end
end)

print(TAG .. "listo\n")
