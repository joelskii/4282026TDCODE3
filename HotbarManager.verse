using { /Fortnite.com/Devices }
using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /Verse.org/Assets }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Fortnite.com/Characters}

# ====================================================================================================
# HOTBAR INVENTORY MANAGER
# ====================================================================================================
#
# Up to 8 fixed-position slots. Hidden when empty, visible when a character is assigned.
#
# INPUT MAP:
#   Left / Right              -> navigate slots
#                                switching TO a filled slot  = begin carrying (prop follows player)
#                                switching AWAY from a slot  = stop carrying (prop disposed), char STAYS in slot
#   Slot1-8 return triggers   -> return THAT slot's character to inventory, clear + hide the slot
#   World placement buttons   -> handled entirely by FarmManager
#                                FarmManager calls HotbarManager.OnCharacterPlaced(Player, SlotIndex) on success
#                                slot is permanently cleared
#   Final spot collect        -> FarmManager calls InventoryManager.AddToInventory, hotbar untouched
#
# ====================================================================================================

S2M<localizes>(InString : string) : message = "{InString}"

GetRarityColor(Rarity : string) : color =
    if (Rarity = "Gold"):
        return color{R := 1.0, G := 0.84, B := 0.0}
    else if (Rarity = "Diamond"):
        return color{R := 0.0, G := 0.9, B := 1.0}
    else if (Rarity = "Galaxy"):
        return color{R := 0.6, G := 0.0, B := 1.0}
    else if (Rarity = "Rainbow"):
        return color{R := 1.0, G := 0.4, B := 0.0}
    return color{R := 1.0, G := 1.0, B := 1.0}  # Common = white

# ====================================================================================================
# HOTBAR CHARACTER SLOT
# All 8 widget trees always exist. Visibility toggled, never rebuilt.
# Layout per slot (vertical stack): NameText / [Border+Image overlay] / IncomeText
# ====================================================================================================

hotbar_character_slot := class:
    NameText        : text_block     # displayed above the icon
    IncomeText      : text_block     # displayed below the icon
    ImageBlock      : texture_block  # character portrait
    BorderBlock     : texture_block  # rarity color border (MasterAssets.SlotBorder)
    BackgroundBlock : color_block    # dark background square

    var SlotData  : ?inventory_slot_data = false
    var CarryProp : ?creative_prop = false  # live world prop when this is the active slot

    UpdateVisual(IsCurrent : logic) : void =
        if (Data := SlotData?):
            # Slot has a character - make everything visible
            BackgroundBlock.SetVisibility(widget_visibility.Visible)
            BorderBlock.SetVisibility(widget_visibility.Visible)
            ImageBlock.SetVisibility(widget_visibility.Visible)
            NameText.SetVisibility(widget_visibility.Visible)
            IncomeText.SetVisibility(widget_visibility.Visible)

            NameText.SetText(S2M(Data.CharacterName))
            IncomeText.SetText(S2M(Data.CharacterIncome))
            ImageBlock.SetImage(Data.CharacterImage)
            BorderBlock.SetTint(GetRarityColor(Data.CharacterRarity))

            if (IsCurrent = true):
                # Selected - full brightness, enlarged
                ImageBlock.SetDesiredSize(vector2{X := 110.0, Y := 110.0})
                BorderBlock.SetDesiredSize(vector2{X := 130.0, Y := 130.0})
                ImageBlock.SetTint(color{R := 1.0, G := 1.0, B := 1.0})
                BackgroundBlock.SetDesiredSize(vector2{X := 130.0, Y := 130.0})
            else:
                # Not selected - dimmed, normal size
                ImageBlock.SetDesiredSize(vector2{X := 90.0, Y := 90.0})
                BorderBlock.SetDesiredSize(vector2{X := 110.0, Y := 110.0})
                ImageBlock.SetTint(color{R := 0.6, G := 0.6, B := 0.6})
                BackgroundBlock.SetDesiredSize(vector2{X := 110.0, Y := 110.0})
        else:
            # Slot empty - hide everything
            BackgroundBlock.SetVisibility(widget_visibility.Hidden)
            BorderBlock.SetVisibility(widget_visibility.Hidden)
            ImageBlock.SetVisibility(widget_visibility.Hidden)
            NameText.SetVisibility(widget_visibility.Hidden)
            IncomeText.SetVisibility(widget_visibility.Hidden)

# ====================================================================================================
# PER-PLAYER HOTBAR STATE
# ====================================================================================================

player_hotbar_inventory := class:
    var CurrentSlot : int = -1
    var Slots       : []hotbar_character_slot = array{}
    var Canvas      : canvas = canvas{}
    var PlayerUI    : ?player_ui = false

inventory_open_handler := class:
    Manager : hotbar_inventory_manager
    Player  : player

    OnPressed(Agent : agent) : void =
        if (AgentPlayer := player[Agent], AgentPlayer = Player):
            if (Hotbar := Manager.PlayerHotbars[Player], Hotbar.CurrentSlot = 0):
                if (InvMgr := Manager.InventoryManagerRef?):
                    InvMgr.OpenInventory(Agent)


index_open_handler := class:
    Manager : hotbar_inventory_manager
    Player  : player

    OnPressed(Agent : agent) : void =
        if (AgentPlayer := player[Agent], AgentPlayer = Player):
            if (Hotbar := Manager.PlayerHotbars[Player], Hotbar.CurrentSlot = 1):
                if (IdxMgr := Manager.IndexManagerRef?):
                    IdxMgr.OnOpenPressed(Agent)

# ====================================================================================================
# SLOT RETURN HANDLER
# One per (player, slot index) - bound at setup time.
# Pressing the return input for slot N returns that character to inventory and clears the slot.
# ====================================================================================================

slot_return_handler := class:
    Manager   : hotbar_inventory_manager
    Player    : player
    SlotIndex : int

    OnReturnPressed(Agent : agent) : void =
        if (AgentPlayer := player[Agent]):
            if (AgentPlayer = Player):
                if (Hotbar := Manager.PlayerHotbars[Player], Hotbar.CurrentSlot = SlotIndex):
                    Manager.ReturnSlotToInventory(Player, SlotIndex)

# ====================================================================================================
# HOTBAR INVENTORY MANAGER - MAIN DEVICE
# ====================================================================================================

hotbar_inventory_manager := class(creative_device):

    # --- References (set in editor) ---
    @editable
    FarmManagerRef : ?TD_Farm_Manager = false

    @editable
    InventoryManagerRef : ?InventoryManager = false

    @editable
    IndexManagerRef : ?CharacterIndexManager = false

    @editable
    InventorySlotTexture : texture = MasterAssets.Placeholder

    @editable
    IndexSlotTexture : texture = MasterAssets.Placeholder

    # --- Navigation inputs ---
    @editable
    SlotLeftInput : input_trigger_device = input_trigger_device{}
    @editable
    SlotRightInput : input_trigger_device = input_trigger_device{}

    # --- Per-slot return inputs (pressing sends character back to inventory) ---
    @editable
    Slot1ReturnInput : input_trigger_device = input_trigger_device{}
    @editable
    Slot2ReturnInput : input_trigger_device = input_trigger_device{}
    @editable
    Slot3ReturnInput : input_trigger_device = input_trigger_device{}
    @editable
    Slot4ReturnInput : input_trigger_device = input_trigger_device{}
    @editable
    Slot5ReturnInput : input_trigger_device = input_trigger_device{}
    @editable
    Slot6ReturnInput : input_trigger_device = input_trigger_device{}
    @editable
    Slot7ReturnInput : input_trigger_device = input_trigger_device{}
    @editable
    Slot8ReturnInput : input_trigger_device = input_trigger_device{}

    # --- Assets ---
    @editable
    EmptySlotTexture : texture = MasterAssets.Placeholder

    # --- Tuning ---
    @editable
    SwitchCooldownSeconds : float = 0.12

    # --- State ---
    var PlayerHotbars : [player]player_hotbar_inventory = map{}
    var SwitchLocked  : [player]logic = map{}
    var ReturnInputsBound : [player]logic = map{}

    # ====================================================================================================
    # LIFECYCLE
    # ====================================================================================================

    OnBegin<override>()<suspends> : void =
        Print("HotbarInventoryManager: Starting...")

        SlotLeftInput.Enable()
        SlotRightInput.Enable()
        Slot1ReturnInput.Enable()
        Slot2ReturnInput.Enable()
        Slot3ReturnInput.Enable()
        Slot4ReturnInput.Enable()
        Slot5ReturnInput.Enable()
        Slot6ReturnInput.Enable()
        Slot7ReturnInput.Enable()
        Slot8ReturnInput.Enable()

        SlotLeftInput.PressedEvent.Subscribe(OnSlotLeft)
        SlotRightInput.PressedEvent.Subscribe(OnSlotRight)

        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerAdded)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)

        Sleep(0.1)

        for (Player : GetPlayspace().GetPlayers()):
            Print("HotbarInventoryManager: Waiting for plot assignment before setup")

        Print("HotbarInventoryManager: Ready!")

    OnPlayerAdded(Player : player) : void =
        Print("HotbarInventoryManager: Player joined, awaiting plot assignment before setup")

    OnPlayerRemoved(Player : player) : void =
        if (Hotbar := PlayerHotbars[Player]):
            # Persist hotbar contents by returning any slotted characters to inventory on leave.
            PersistHotbarToInventory(Player)
            StopCarryForPlayer(Player, Hotbar)
            if (UI := Hotbar.PlayerUI?):
                UI.RemoveWidget(Hotbar.Canvas)

        if (Agent := agent[Player]):
            SlotLeftInput.Unregister(Agent)
            SlotRightInput.Unregister(Agent)
            Slot1ReturnInput.Unregister(Agent)
            Slot2ReturnInput.Unregister(Agent)
            Slot3ReturnInput.Unregister(Agent)
            Slot4ReturnInput.Unregister(Agent)
            Slot5ReturnInput.Unregister(Agent)
            Slot6ReturnInput.Unregister(Agent)
            Slot7ReturnInput.Unregister(Agent)
            Slot8ReturnInput.Unregister(Agent)

        var CleanedHotbars : [player]player_hotbar_inventory = map{}
        for (K -> V : PlayerHotbars, K <> Player):
            if (set CleanedHotbars[K] = V) {}
        set PlayerHotbars = CleanedHotbars

        var NewBoundMap : [player]logic = map{}
        for (K -> V : ReturnInputsBound, K <> Player):
            if (set NewBoundMap[K] = V) {}
        set ReturnInputsBound = NewBoundMap

        var NewSwitchLocked : [player]logic = map{}
        for (K -> V : SwitchLocked, K <> Player):
            if (set NewSwitchLocked[K] = V) {}
        set SwitchLocked = NewSwitchLocked


    PersistHotbarToInventory(Player : player) : void =
            if (Hotbar := PlayerHotbars[Player]):
                for (Idx := 1..Hotbar.Slots.Length - 1):
                    if (Slot := Hotbar.Slots[Idx]):
                        if (Slot.SlotData?):
                            ReturnSlotToInventory(Player, Idx)
                if (InvMgr := InventoryManagerRef?):
                    InvMgr.SaveInventoryToPersistenceFromStoredState(Player)

    GetTowerHotbarSnapshot(Player : player)<transacts> : []inventory_slot_data =
        var Result : []inventory_slot_data = array{}
        if (Hotbar := PlayerHotbars[Player]):
            for (Idx := 1..Hotbar.Slots.Length - 1):
                if (Slot := Hotbar.Slots[Idx]):
                    if (Data := Slot.SlotData?, Data.SlotType = "tower"):
                        set Result += array{Data}
        return Result


    # ====================================================================================================
    # PLAYER SETUP
    # ====================================================================================================

    SetupPlayer(Player : player) : void =
        if (not Player.IsActive[]):
            return
        Print("HotbarInventoryManager: Setting up player")
        NewHotbar := player_hotbar_inventory{}
        BuildHotbarUI(NewHotbar)
        if (set PlayerHotbars[Player] = NewHotbar):
            if (PlayerUI := GetPlayerUI[Player]):
                PlayerUI.AddWidget(NewHotbar.Canvas)
                set NewHotbar.PlayerUI = option{PlayerUI}
            if (Agent := agent[Player]):
                BindReturnInputs(Player, Agent)
            UpdateAllSlots(NewHotbar)
            UpdateReturnInputRegistration(Player, NewHotbar)

    EnsurePlayerInitialized(Player : player) : void =
        if (not Player.IsActive[]):
            return
        if (not PlayerHotbars[Player]):
            SetupPlayer(Player)
        if (Agent := agent[Player]):
            SlotLeftInput.Register(Agent)
            SlotRightInput.Register(Agent)
            
    BindReturnInputs(Player : player, Agent : agent) : void =
        if (Bound := ReturnInputsBound[Player], Bound?):
            Slot1ReturnInput.Register(Agent)
            Slot2ReturnInput.Register(Agent)
            return

        # ✅ Slot 1 return input now opens inventory instead
        InvHandler := inventory_open_handler{
            Manager := Self,
            Player  := Player
        }
        Slot1ReturnInput.PressedEvent.Subscribe(InvHandler.OnPressed)
        Slot1ReturnInput.Register(Agent)

        # ✅ Slot 2 return input opens Index Manager
        IndexHandler := index_open_handler{
            Manager := Self,
            Player  := Player
        }
        Slot2ReturnInput.PressedEvent.Subscribe(IndexHandler.OnPressed)
        Slot2ReturnInput.Register(Agent)

        # Slots 3-8 still return to inventory as normal
        ReturnInputs := array{
            Slot3ReturnInput,
            Slot4ReturnInput,
            Slot5ReturnInput,
            Slot6ReturnInput,
            Slot7ReturnInput,
            Slot8ReturnInput
        }
        for (Index -> Input : ReturnInputs):
            Handler := slot_return_handler{
                Manager   := Self,
                Player    := Player,
                SlotIndex := Index + 2  # slot 2 input maps to hotbar slot index 2 (third slot)
            }
            Input.PressedEvent.Subscribe(Handler.OnReturnPressed)
            Input.Register(Agent)
        if (set ReturnInputsBound[Player] = true) {}


    # ====================================================================================================
    # UI CONSTRUCTION
    # Builds all 8 slot widget trees. Empty slots start hidden.
    # Per-slot vertical layout: NameText (above) / icon overlay / IncomeText (below)
    # ====================================================================================================

    BuildHotbarUI(Hotbar : player_hotbar_inventory) : void =
        MainContainer := stack_box{
            Orientation := orientation.Horizontal,
            Slots        := array{}
        }

        set Hotbar.Slots = for (i := 0..8):
            NameText := text_block{
                DefaultText          := if (i = 0) then S2M("Inventory") else S2M(""),
                DefaultTextColor     := NamedColors.White,
                DefaultShadowColor   := NamedColors.Black,
                DefaultShadowOffset  := option{vector2{X := 1.0, Y := 1.0}},
                DefaultShadowOpacity := 1.0,
                DefaultTextOpacity   := 1.0,
                DefaultTextSize      := 16.0
            }
            IncomeText := text_block{
                DefaultText          := S2M(""),
                DefaultTextColor     := NamedColors.Yellow,
                DefaultShadowColor   := NamedColors.Black,
                DefaultShadowOffset  := option{vector2{X := 1.0, Y := 1.0}},
                DefaultShadowOpacity := 1.0,
                DefaultTextOpacity   := 1.0,
                DefaultTextSize      := 14.0
            }
            ImageBlock := texture_block{
                DefaultImage       := if (i = 0) then InventorySlotTexture else EmptySlotTexture,
                DefaultDesiredSize := vector2{X := 90.0, Y := 90.0}
            }
            BorderBlock := texture_block{
                DefaultImage       := MasterAssets.SlotBorder,
                DefaultDesiredSize := vector2{X := 110.0, Y := 110.0}
            }
            BackgroundBlock := color_block{
                DefaultColor       := NamedColors.Black,
                DefaultOpacity     := 0.6,
                DefaultDesiredSize := vector2{X := 110.0, Y := 110.0}
            }

            NewSlot := hotbar_character_slot{
                NameText        := NameText,
                IncomeText      := IncomeText,
                ImageBlock      := ImageBlock,
                BorderBlock     := BorderBlock,
                BackgroundBlock := BackgroundBlock
            }

            # Slot 0 = inventory, always visible. Others hidden until filled.
            if (i = 0):
                set NewSlot.SlotData = option{inventory_slot_data{
                    CharacterName    := "Inventory",
                    CharacterRarity  := "",
                    CharacterIncome  := "",
                    CharacterIncomeInt := 0,
                    CharacterImage   := InventorySlotTexture
                }}
                NameText.SetVisibility(widget_visibility.Visible)
                ImageBlock.SetVisibility(widget_visibility.Visible)
                BorderBlock.SetVisibility(widget_visibility.Visible)
                BackgroundBlock.SetVisibility(widget_visibility.Visible)
                IncomeText.SetVisibility(widget_visibility.Hidden)
            else if (i = 1):
                set NewSlot.SlotData = option{inventory_slot_data{
                    CharacterName    := "Index",
                    CharacterRarity  := "",
                    CharacterIncome  := "",
                    CharacterIncomeInt := 0,
                    CharacterImage   := IndexSlotTexture
                }}
                NameText.SetVisibility(widget_visibility.Visible)
                ImageBlock.SetVisibility(widget_visibility.Visible)
                BorderBlock.SetVisibility(widget_visibility.Visible)
                BackgroundBlock.SetVisibility(widget_visibility.Visible)
                IncomeText.SetVisibility(widget_visibility.Hidden)
            else:
                NameText.SetVisibility(widget_visibility.Hidden)
                IncomeText.SetVisibility(widget_visibility.Hidden)
                ImageBlock.SetVisibility(widget_visibility.Hidden)
                BorderBlock.SetVisibility(widget_visibility.Hidden)
                BackgroundBlock.SetVisibility(widget_visibility.Hidden)

            # Icon layer: background / border / image stacked
            IconOverlay := overlay{
                Slots := array{
                    overlay_slot{
                        Widget              := BackgroundBlock,
                        HorizontalAlignment := horizontal_alignment.Fill,
                        VerticalAlignment   := vertical_alignment.Fill
                    },
                    overlay_slot{
                        Widget              := BorderBlock,
                        HorizontalAlignment := horizontal_alignment.Center,
                        VerticalAlignment   := vertical_alignment.Center
                    },
                    overlay_slot{
                        Widget              := ImageBlock,
                        HorizontalAlignment := horizontal_alignment.Center,
                        VerticalAlignment   := vertical_alignment.Center
                    }
                }
            }

            # Full slot stack: name / icon / income
            SlotStack := stack_box{
                Orientation := orientation.Vertical,
                Slots := array{
                    stack_box_slot{
                        Widget              := NameText,
                        HorizontalAlignment := horizontal_alignment.Center,
                        Padding             := margin{Bottom := 2.0}
                    },
                    stack_box_slot{
                        Widget              := IconOverlay,
                        HorizontalAlignment := horizontal_alignment.Center
                    },
                    stack_box_slot{
                        Widget              := IncomeText,
                        HorizontalAlignment := horizontal_alignment.Center,
                        Padding             := margin{Top := 2.0}
                    }
                }
            }

            MainContainer.AddWidget(stack_box_slot{
                Widget              := SlotStack,
                HorizontalAlignment := horizontal_alignment.Center,
                VerticalAlignment   := vertical_alignment.Center,
                Padding             := margin{Left := 5.0, Right := 5.0}
            })

            NewSlot

        set Hotbar.Canvas = canvas{
            Slots := array{
                canvas_slot{
                    Widget  := MainContainer,
                    Anchors := anchors{
                        Minimum := vector2{X := 0.5, Y := 0.9},
                        Maximum := vector2{X := 0.5, Y := 0.9}
                    },
                    Alignment := vector2{X := 0.5, Y := 0.5},
                    ZOrder    := 100
                }
            }
        }

    # ====================================================================================================
    # SLOT NAVIGATION
    # ====================================================================================================

    OnSlotLeft(Agent : agent) : void =
        if (Player := player[Agent], Hotbar := PlayerHotbars[Player]):
            if (L := SwitchLocked[Player], L = true):
                return
            LockSwitch(Player)
            OldSlot := Hotbar.CurrentSlot
            NextSlot := FindNextFilledLeft(Hotbar, OldSlot)
            if (NextSlot = OldSlot):
                return
            HandleSlotSwitch(Player, Hotbar, OldSlot, NextSlot)

    OnSlotRight(Agent : agent) : void =
        if (Player := player[Agent], Hotbar := PlayerHotbars[Player]):
            if (L := SwitchLocked[Player], L = true):
                return
            LockSwitch(Player)
            OldSlot := Hotbar.CurrentSlot
            NextSlot := FindNextFilledRight(Hotbar, OldSlot)
            if (NextSlot = OldSlot):
                return
            HandleSlotSwitch(Player, Hotbar, OldSlot, NextSlot)

    HandleSlotSwitch(Player : player, Hotbar : player_hotbar_inventory, OldSlot : int, NewSlot : int) : void =
        # Stop carrying old slot's prop (character stays in its slot)
        if (OldSlot >= 0 and OldSlot < Hotbar.Slots.Length):
            if (OldSlotRef := Hotbar.Slots[OldSlot]):
                if (OldSlotRef.SlotData?):
                    StopCarryForSlot(Player, OldSlotRef)

        set Hotbar.CurrentSlot = NewSlot
        UpdateAllSlots(Hotbar)
        UpdateReturnInputRegistration(Player, Hotbar)

        # Begin carrying new slot's character (skip slot 0 = inventory)
        if (NewSlot > 0 and NewSlot < Hotbar.Slots.Length):
            if (NewSlotRef := Hotbar.Slots[NewSlot]):
                if (NewSlotRef.SlotData?):
                    spawn{BeginCarryForSlot(Player, NewSlotRef)}

    # ====================================================================================================
    # CARRY LOGIC
    # Spawns a world prop using the matching TD_CropType.GrowingPropAsset from FarmManager
    # and hands the follow loop off to FarmManager.FollowPlayerWithCrop
    # ====================================================================================================

    BeginCarryForSlot(Player : player, Slot : hotbar_character_slot)<suspends> : void =
        if (Data := Slot.SlotData?):
            if (Data.SlotType = "tower"):
                if (InvMgr := InventoryManagerRef?, TDCtrl := InvMgr.TDControllerRef?):
                    if (Agent := agent[Player]):
                        if (State := TDCtrl.States[Agent]):
                            Cfg := State.Config
                            var FoundDefenderIndex : int = -1
                            for (DefIdx := 0..Cfg.Defenders.Length - 1):
                                if (Def := Cfg.Defenders[DefIdx]):
                                    if (Def.DefenderName = Data.CharacterName):
                                        set FoundDefenderIndex = DefIdx
                            
                            if (FoundDefenderIndex >= 0, Def := Cfg.Defenders[FoundDefenderIndex]):
                                if (State.GameRunning = true):
                                    Cfg.MessageSettings.CannotPlaceDuringRoundMessage.Show(Agent)
                                    return
                                
                                var AlreadyCarrying : logic = false
                                for (Carried : TDCtrl.CarriedDefenders):
                                    if (Carried.CarryingAgent = Agent):
                                        set AlreadyCarrying = true
                                if (AlreadyCarrying?):
                                    return
                                
                                if (Character := Agent.GetFortCharacter[]):
                                    ViewRot := Character.GetViewRotation()
                                    Forward := ViewRot.GetLocalForward()
                                    SpawnPos := Character.GetTransform().Translation + Forward * 300.0
                                    
                                    DefRot := MakeRotation(vector3{X:=0.0,Y:=0.0,Z:=1.0}, DegreesToRadians(Def.InitialRotationOffset))
                                    var PreviewAsset : creative_prop_asset = Def.PropAsset
                                    if (Def.PlacementSettings.UseCarryPreviewProp?):
                                        set PreviewAsset = Def.PlacementSettings.CarryPreviewPropAsset
                                    
                                    Result := SpawnProp(PreviewAsset, SpawnPos, DefRot)
                                    if (SpawnedProp := Result(0)?):
                                        NewCarried := carried_defender{
                                            Prop := SpawnedProp,
                                            DefenderIndex := FoundDefenderIndex,
                                            CurrentVariantLevel := Data.CharacterUpgradeLevel,
                                            CarryingAgent := Agent,
                                            CountsAsShopPurchase := false
                                        }
                                        set TDCtrl.CarriedDefenders += array{NewCarried}
                                        set Slot.CarryProp = option{SpawnedProp}
                                        
                                        Cfg.PlacementSettings.ConfirmPlacementInput.Disable()
                                        Cfg.PlacementSettings.CancelPlacementInput.Disable()
                                        Cfg.PlacementSettings.ConfirmPlacementInput.Enable()
                                        Cfg.PlacementSettings.CancelPlacementInput.Enable()
                                        Cfg.PlacementSettings.ConfirmPlacementInput.Register(Agent)
                                        Cfg.PlacementSettings.CancelPlacementInput.Register(Agent)
                                        
                                        spawn{TDCtrl.FollowPlayerWithPreview(SpawnedProp, Agent, FoundDefenderIndex, Cfg)}
                                        spawn{TDCtrl.HandlePlacementInputs(Agent, SpawnedProp, FoundDefenderIndex, Cfg)}
                return
    
            if (FM := FarmManagerRef?):
                if (Agent := agent[Player]):
                    var ExistingProp : ?creative_prop = false
                    for (Carried : FM.CarriedCrops):
                        if (Carried.CarryingAgent = Agent):
                            set ExistingProp = option{Carried.Prop}
    
                    if (Prop := ExistingProp?):
                        set Slot.CarryProp = option{Prop}
                        for (Carried : FM.CarriedCrops):
                            if (Carried.CarryingAgent = Agent):
                                spawn{FM.FollowPlayerWithCrop(Prop, Agent, Carried.CropProp.CropIdx)}
                        Print("HotbarInventoryManager: Reusing existing carry prop for {Data.CharacterName}")
                    else:
                        var FoundCropType : ?TD_CropType = false
                        DesiredVariant := GetDesiredVariantFromRarity(Data.CharacterRarity)

                        # Check GlobalSharedCropPool first (mirrors GetPoolForCropSet priority)
                        if (FM.GlobalSharedCropPool.Length > 0):
                            for (CT : FM.GlobalSharedCropPool):
                                if (CT.CropName = Data.CharacterName):
                                    if (DesiredVariant = "None"):
                                        set FoundCropType = option{CT}
                                    else if (CropTypeHasVariant(CT, DesiredVariant) = true):
                                        set FoundCropType = option{CT}
                        else:
                            for (CS : FM.CropSets):
                                for (CT : CS.SharedCropPool):
                                    if (CT.CropName = Data.CharacterName):
                                        if (DesiredVariant = "None"):
                                            set FoundCropType = option{CT}
                                        else if (CropTypeHasVariant(CT, DesiredVariant) = true):
                                            set FoundCropType = option{CT}

                        if (CropType := FoundCropType?):
                            if (Character := Agent.GetFortCharacter[]):
                                PlayerTransform := Character.GetTransform()
                                SpawnPos := PlayerTransform.Translation + vector3{X := 100.0, Y := 0.0, Z := 50.0}
                                SpawnResult := SpawnProp(CropType.ReturnBlueprint(false, false, DesiredVariant), SpawnPos, PlayerTransform.Rotation)
                                if (CarryProp := SpawnResult(0)?):
                                    CarryProp.Show()
                                    set Slot.CarryProp = option{CarryProp}
                                    Print(">>> Trying GetFirstCropOfType for: {Data.CharacterName}")
                                    if (FoundCrop := FM.GetFirstAvailableCropForType[Data.CharacterName]):
                                        if (FM.GlobalSharedCropPool.Length > 0):
                                            for (TypeIdx -> CT : FM.GlobalSharedCropPool):
                                                if (CT.CropName = Data.CharacterName):
                                                    if (DesiredVariant = "None"):
                                                        set FoundCrop.TheCropTypeIndex = TypeIdx
                                                        set FoundCrop.TheCropType = option{CT}
                                                    else if (CropTypeHasVariant(CT, DesiredVariant) = true):
                                                        set FoundCrop.TheCropTypeIndex = TypeIdx
                                                        set FoundCrop.TheCropType = option{CT}
                                        else:
                                            for (CS : FM.CropSets):
                                                for (TypeIdx -> CT : CS.SharedCropPool):
                                                    if (CT.CropName = Data.CharacterName):
                                                        if (DesiredVariant = "None"):
                                                            set FoundCrop.TheCropTypeIndex = TypeIdx
                                                            set FoundCrop.TheCropType = option{CT}
                                                        else if (CropTypeHasVariant(CT, DesiredVariant) = true):
                                                            set FoundCrop.TheCropTypeIndex = TypeIdx
                                                            set FoundCrop.TheCropType = option{CT}
                                        set FoundCrop.VariantName = DesiredVariant
                                        FoundCrop.RefreshFinalSpotStaticInfoIfPresent()
                                        NewCarried := carried_crop{Prop := CarryProp, CropProp := FoundCrop, CarryingAgent := Agent}
                                        set FM.CarriedCrops += array{NewCarried}
                                        set FoundCrop.CurrentCropProp = option{CarryProp}
                                        set FoundCrop.IsGrown = true
                                        set FoundCrop.IsPlaced = true
                                        spawn{FM.FollowPlayerWithCrop(CarryProp, Agent, FoundCrop.CropIdx)}
                                        Print("HotbarInventoryManager: Spawned new carry prop for {Data.CharacterName}")
                                    else:
                                        Print(">>> GetFirstCropOfType FAILED for: {Data.CharacterName}")
                        else:
                            Print("HotbarInventoryManager: WARNING - No crop type found matching '{Data.CharacterName}'")
                            Print(">>> FoundCropType is FALSE for: {Data.CharacterName}")  # ADD

    StopCarryForSlot(Player : player, Slot : hotbar_character_slot) : void =
        if (Data := Slot.SlotData?):
            if (Data.SlotType = "tower"):
                if (InvMgr := InventoryManagerRef?, TDCtrl := InvMgr.TDControllerRef?):
                    if (Agent := agent[Player]):
                        var NewList : []carried_defender = array{}
                        for (Carried : TDCtrl.CarriedDefenders):
                            if (Carried.CarryingAgent <> Agent):
                                set NewList += array{Carried}
                            else:
                                if (Carried.Prop.IsValid[]):
                                    Carried.Prop.Dispose()
                        set TDCtrl.CarriedDefenders = NewList
                set Slot.CarryProp = false
                Print("HotbarInventoryManager: Stopped tower carry")
                return
    
        var SlotCarry : ?creative_prop = false
        if (CP := Slot.CarryProp?):
            set SlotCarry = option{CP}
            if (CP.IsValid[]):
                CP.Hide()
                CP.Dispose()
            set Slot.CarryProp = false
                
        if (FM := FarmManagerRef?):
            if (Agent := agent[Player]):
                var NewList : []carried_crop = array{}
                var ClearedCarryForAgent : logic = false
                for (Carried : FM.CarriedCrops):
                    if (Carried.CarryingAgent <> Agent):
                        set NewList += array{Carried}
                    else:
                        set Carried.CropProp.CurrentCropProp = false
                        set Carried.CropProp.IsGrown = false
                        set Carried.CropProp.IsPlaced = false
                        set ClearedCarryForAgent = true
                set FM.CarriedCrops = NewList
                if (not ClearedCarryForAgent?):
                    if (Data := Slot.SlotData?, Data.CharacterName <> "Inventory"):
                        if (FoundCrop := FM.GetFirstAvailableCropForType[Data.CharacterName]):
                            set FoundCrop.CurrentCropProp = false
                            set FoundCrop.IsGrown = false
                            set FoundCrop.IsPlaced = false
        
        Print("HotbarInventoryManager: Stopped carry prop")

    StopCarryForPlayer(Player : player, Hotbar : player_hotbar_inventory) : void =
        if (Hotbar.CurrentSlot >= 0 and Hotbar.CurrentSlot < Hotbar.Slots.Length):
            if (ActiveSlot := Hotbar.Slots[Hotbar.CurrentSlot]):
                StopCarryForSlot(Player, ActiveSlot)

    OnDefenderPlaced(Player : player) : void =
        if (Hotbar := PlayerHotbars[Player]):
            SlotIndex := Hotbar.CurrentSlot
            if (SlotIndex >= 0 and SlotIndex < Hotbar.Slots.Length):
                if (Slot := Hotbar.Slots[SlotIndex]):
                    if (Data := Slot.SlotData?, Data.SlotType = "tower"):
                        set Slot.CarryProp = false
                        set Slot.SlotData = false
    
                        NextSlot := FindNextFilledRight(Hotbar, SlotIndex)
                        if (NextSlot <> SlotIndex):
                            set Hotbar.CurrentSlot = NextSlot
                            if (NextSlot >= 0 and NextSlot < Hotbar.Slots.Length):
                                if (NextSlotRef := Hotbar.Slots[NextSlot]):
                                    if (NextSlotRef.SlotData?):
                                        spawn{BeginCarryForSlot(Player, NextSlotRef)}
                        else:
                            set Hotbar.CurrentSlot = -1
    
                        UpdateAllSlots(Hotbar)
                        UpdateReturnInputRegistration(Player, Hotbar)
                        Print("HotbarInventoryManager: Defender placed, slot {SlotIndex} cleared")

    # ====================================================================================================
    # RETURN TO INVENTORY
    # Called when player presses a slot's dedicated return input trigger.
    # Disposes carry prop if active, restores character to InventoryManager, clears and hides the slot.
    # ====================================================================================================

    ReturnSlotToInventory(Player : player, SlotIndex : int) : void =
        if (SlotIndex = 0): 
            return
        if (Hotbar := PlayerHotbars[Player]):
            if (SlotIndex < Hotbar.Slots.Length):
                if (Slot := Hotbar.Slots[SlotIndex]):
                    if (Data := Slot.SlotData?):
                        if (Hotbar.CurrentSlot = SlotIndex):
                            StopCarryForSlot(Player, Slot)
                            set Hotbar.CurrentSlot = -1
    
                        if (InvMgr := InventoryManagerRef?):
                            if (Agent := agent[Player]):
                                InvMgr.ReturnToInventorySound.Play(Agent)
                            ParsedIncome := Data.CharacterIncomeInt
                            if (Data.SlotType = "tower"):
                                InvMgr.AddTowerToInventory(Player, Data.CharacterName, Data.CharacterRarity, ParsedIncome, Data.CharacterImage, ?UpgradeLevel := Data.CharacterUpgradeLevel)
                            else:
                                InvMgr.AddToInventory(Player, Data.CharacterName, Data.CharacterRarity, ParsedIncome, Data.CharacterImage)
                            Print("HotbarInventoryManager: Returned {Data.CharacterName} to inventory")
    
                        set Slot.SlotData = false
                        set Slot.CarryProp = false
    
                        if (Hotbar.CurrentSlot = -1):
                            NextSlot := FindNextFilledRight(Hotbar, SlotIndex)
                            if (NextSlot <> SlotIndex):
                                set Hotbar.CurrentSlot = NextSlot
    
                        UpdateAllSlots(Hotbar)
                        UpdateReturnInputRegistration(Player, Hotbar)


    # ====================================================================================================
    # CALLED BY FARM MANAGER on successful placement at a final spot
    # The active carried slot is permanently cleared - no return to inventory
    # FarmManager should call this immediately after PlaceCropAtSpot succeeds
    # ====================================================================================================

    OnCharacterPlaced(Player : player) : void =
        if (Hotbar := PlayerHotbars[Player]):
            SlotIndex := Hotbar.CurrentSlot
            if (SlotIndex >= 0 and SlotIndex < Hotbar.Slots.Length):
                if (Slot := Hotbar.Slots[SlotIndex]):
                    # ✅ FIX: DON'T call StopCarryForSlot here — PlaceCropAtSpot already
                    # disposed the carry prop. Just clear the slot reference to avoid
                    # double-dispose on the now-stale Slot.CarryProp.
                    set Slot.CarryProp = false  # clear reference without disposing
                    set Slot.SlotData = false
    
                    # Also clean up CarriedCrops in FarmManager for this player
                    if (FM := FarmManagerRef?):
                        if (Agent := agent[Player]):
                            var NewList : []carried_crop = array{}
                            for (Carried : FM.CarriedCrops):
                                if (Carried.CarryingAgent <> Agent):
                                    set NewList += array{Carried}
                            set FM.CarriedCrops = NewList
    
                    NextSlot := FindNextFilledRight(Hotbar, SlotIndex)
                    if (NextSlot <> SlotIndex):
                        set Hotbar.CurrentSlot = NextSlot
                        if (NextSlot >= 0 and NextSlot < Hotbar.Slots.Length):
                            if (NextSlotRef := Hotbar.Slots[NextSlot]):
                                if (NextSlotRef.SlotData?):
                                    spawn{BeginCarryForSlot(Player, NextSlotRef)}
                    else:
                        set Hotbar.CurrentSlot = -1
    
                    UpdateAllSlots(Hotbar)
                    UpdateReturnInputRegistration(Player, Hotbar)

    # ====================================================================================================
    # CALLED BY INVENTORY MANAGER to push a character into the hotbar
    # Finds the next empty slot. Returns the slot index used, or -1 if hotbar is full.
    # For the inventory UI, call AssignToHotbarSlot to target a specific slot.
    # ====================================================================================================

    AssignToHotbar(Player : player, Data : inventory_slot_data) : int =
        EnsurePlayerInitialized(Player)
        if (Hotbar := PlayerHotbars[Player]):
            for (Index -> Slot : Hotbar.Slots):
                if (Index > 0):
                    if (not Slot.SlotData?):
                        set Slot.SlotData = option{Data}
                        UpdateAllSlots(Hotbar)
                        UpdateReturnInputRegistration(Player, Hotbar)
                        Print("HotbarInventoryManager: Auto-assigned {Data.CharacterName} to slot {Index}")
                        return Index

            ReplacementSlotIndex := if (Hotbar.CurrentSlot > 0) then Hotbar.CurrentSlot else 1
            if (ReplacementSlot := Hotbar.Slots[ReplacementSlotIndex]):
                if (OldData := ReplacementSlot.SlotData?):
                    StopCarryForSlot(Player, ReplacementSlot)
                    if (InvMgr := InventoryManagerRef?):
                        ParsedIncome := OldData.CharacterIncomeInt
                        if (OldData.SlotType = "tower"):
                            InvMgr.AddTowerToInventory(Player, OldData.CharacterName, OldData.CharacterRarity, ParsedIncome, OldData.CharacterImage)
                        else:
                            InvMgr.AddToInventory(Player, OldData.CharacterName, OldData.CharacterRarity, ParsedIncome, OldData.CharacterImage)

                set ReplacementSlot.SlotData = option{Data}
                set Hotbar.CurrentSlot = ReplacementSlotIndex
                UpdateAllSlots(Hotbar)
                UpdateReturnInputRegistration(Player, Hotbar)
                Print("HotbarInventoryManager: Hotbar full, replaced slot {ReplacementSlotIndex} with {Data.CharacterName}")
                return ReplacementSlotIndex
        return -1

    # Assign to a specific slot. If occupied, old character is returned to inventory first.
    AssignToHotbarSlot(Player : player, Data : inventory_slot_data, SlotIndex : int) : void =
        if (Hotbar := PlayerHotbars[Player]):
            if (SlotIndex >= 0 and SlotIndex < Hotbar.Slots.Length):
                if (Slot := Hotbar.Slots[SlotIndex]):
                    if (OldData := Slot.SlotData?):
                        StopCarryForSlot(Player, Slot)
                        if (InvMgr := InventoryManagerRef?):
                            ParsedIncome := OldData.CharacterIncomeInt
                            if (OldData.SlotType = "tower"):
                                InvMgr.AddTowerToInventory(Player, OldData.CharacterName, OldData.CharacterRarity, ParsedIncome, OldData.CharacterImage, ?UpgradeLevel := OldData.CharacterUpgradeLevel)
                            else:
                                InvMgr.AddToInventory(Player, OldData.CharacterName, OldData.CharacterRarity, ParsedIncome, OldData.CharacterImage)
                    set Slot.SlotData = option{Data}
                    UpdateAllSlots(Hotbar)
                    UpdateReturnInputRegistration(Player, Hotbar)
                    Print("HotbarInventoryManager: Assigned {Data.CharacterName} to slot {SlotIndex}")

    GetDesiredVariantFromRarity(Rarity : string) : string =
        if (Rarity = "Gold") { return "Gold" }
        if (Rarity = "Diamond") { return "Diamond" }
        if (Rarity = "Rainbow") { return "Rainbow" }
        return "None"

    CropTypeHasVariant(CropType : TD_CropType, Variant : string)<transacts> : logic =
        if (Variant = "None"):
            return true
        for (VBP : CropType.VariantPropBlueprints):
            if (VBP.VariantName = Variant):
                return true
        return false

    # ====================================================================================================
    # VISUAL UPDATE
    # ====================================================================================================

    UpdateAllSlots(Hotbar : player_hotbar_inventory) : void =
        for (Index -> Slot : Hotbar.Slots):
            IsCurrent := logic{Index = Hotbar.CurrentSlot}
            Slot.UpdateVisual(IsCurrent)

    # ====================================================================================================
    # NAVIGATION HELPERS - only considers filled slots
    # ====================================================================================================

    FindNextFilledRight(Hotbar : player_hotbar_inventory, StartIndex : int) : int =
        var Checked : int = 0
        var Idx : int = StartIndex
        loop:
            if (Idx < Hotbar.Slots.Length - 1):
                set Idx = Idx + 1
            else:
                set Idx = 0
            if (Checked >= Hotbar.Slots.Length):
                return StartIndex
            if (Slot := Hotbar.Slots[Idx]):
                if (Slot.SlotData?):
                    return Idx
            set Checked = Checked + 1

    FindNextFilledLeft(Hotbar : player_hotbar_inventory, StartIndex : int) : int =
        var Checked : int = 0
        var Idx : int = StartIndex
        loop:
            if (Idx > 0):
                set Idx = Idx - 1
            else:
                set Idx = Hotbar.Slots.Length - 1
            if (Checked >= Hotbar.Slots.Length):
                return StartIndex
            if (Slot := Hotbar.Slots[Idx]):
                if (Slot.SlotData?):
                    return Idx
            set Checked = Checked + 1

    # ====================================================================================================
    # SWITCH DEBOUNCE
    # ====================================================================================================

    LockSwitch(Player : player) : void =
        if (set SwitchLocked[Player] = true) {}
        spawn{UnlockSwitchAfterDelay(Player)}

    UnlockSwitchAfterDelay(Player : player)<suspends> : void =
        Sleep(SwitchCooldownSeconds)
        if (set SwitchLocked[Player] = false) {}

    UpdateReturnInputRegistration(Player : player, Hotbar : player_hotbar_inventory) : void =
        if (Agent := agent[Player]):
            # Slot2ReturnInput is reserved for Index manager opening and should stay registered.
            Slot3ReturnInput.Unregister(Agent)
            Slot4ReturnInput.Unregister(Agent)
            Slot5ReturnInput.Unregister(Agent)
            Slot6ReturnInput.Unregister(Agent)
            Slot7ReturnInput.Unregister(Agent)
            Slot8ReturnInput.Unregister(Agent)
            Slot2ReturnInput.Register(Agent)

            # Register ONLY the current character slot return input (skip slot 0 inventory and slot 1 index).
            if (Hotbar.CurrentSlot > 1 and Hotbar.CurrentSlot < Hotbar.Slots.Length):
                if (Slot := Hotbar.Slots[Hotbar.CurrentSlot]):
                    if (Slot.SlotData?):
                        case (Hotbar.CurrentSlot):
                            2 => Slot3ReturnInput.Register(Agent)
                            3 => Slot4ReturnInput.Register(Agent)
                            4 => Slot5ReturnInput.Register(Agent)
                            5 => Slot6ReturnInput.Register(Agent)
                            6 => Slot7ReturnInput.Register(Agent)
                            7 => Slot8ReturnInput.Register(Agent)
                            _ => {}
