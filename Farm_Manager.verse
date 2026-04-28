using { /Fortnite.com/Devices }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Verse.org/Random }
using { /Verse.org/Simulation }
using { /Verse.org/Assets}
using { /UnrealEngine.com/Temporary/UI}
using { /Fortnite.com/UI}
using { /Verse.org/Colors}
using { /Fortnite.com/Characters}
using { DynamicTextMaterial.text_display_manager }


 
# ====================================================================================================
# TOWER DEFENSE FARM SYSTEM WITH PERSISTENCE
# ====================================================================================================
# This device works as a farm to collect specific resources that regenerate over time.
# Integrated with the tower defense economy and persistence systems.

crop_rarity := enum:
    Common
    Uncommon
    Rare
    Epic
    Legendary
    Mythic
    BrainrotGod
    Secret
    OG

crop_variant_row_setting := class<concrete>():
    @editable VariantName : string = ""
    @editable RowSettings : []DynamicTextMaterial.text_display_manager.RowMaterialSettings = array{}
    @editable GlobalSettings : GlobalMaterialSettings = GlobalMaterialSettings{}
    

TT_FM_CV_Name<localizes>:message = "The name of this variant. Use None for no variant."
TT_FM_CV_Chance<localizes>:message = "Weighted chance for this variant when planting. Higher values are picked more often."
crop_custom_variant := class<concrete>():
    @editable{ToolTip := TT_FM_CV_Name} Name : string = "None"
    @editable{ToolTip := TT_FM_CV_Chance} Chance : type{_X : float where _X >= 0.0, _X <= 1.0} = 1.0
 
# ====================================================================================================
# PERSISTENCE CLASSES
# ====================================================================================================
 
# Persistable crop state data
crop_state_data := class<final><persistable>:
    CropIndex : int = 0
    IsGrown : logic = false
    IsPlaced : logic = false
    TimeRemaining : float = 0.0
    LastWateredEpoch : float = 0.0
    LastOnlineEpoch : float = 0.0
    IsDead : logic = false
    CropTypeIndex : int = -1  # ✅ ADD THIS
    WasInFinalSpot : logic = false
    PlacedSpotIndex : int = -1  # ✅ ADDED
    HeldAmount : float = 0.0    # ✅ ADDED
    VariantName : string = ""

MakeCropStateData<constructor>(OldData : crop_state_data)<transacts> := crop_state_data:
    CropIndex := OldData.CropIndex
    IsGrown := OldData.IsGrown
    IsPlaced := OldData.IsPlaced
    TimeRemaining := OldData.TimeRemaining
    LastWateredEpoch := OldData.LastWateredEpoch
    LastOnlineEpoch := OldData.LastOnlineEpoch
    IsDead := OldData.IsDead
    PlacedSpotIndex := OldData.PlacedSpotIndex  # ✅ ADDED
    HeldAmount := OldData.HeldAmount  # ✅ ADDED
    CropTypeIndex := OldData.CropTypeIndex  # ✅ ADD THIS
    WasInFinalSpot := OldData.WasInFinalSpot  # ✅ ADD THIS
    VariantName := OldData.VariantName
 
# Persistable farm player data
farm_player_data := class<final><persistable>:
    PlayerID : int = 0
    CropStates : []crop_state_data = array{}
 
MakeFarmPlayerData<constructor>(OldData : farm_player_data)<transacts> := farm_player_data:
    PlayerID := OldData.PlayerID
    CropStates := OldData.CropStates
 
# Player class tracking for farm access
farm_class_assignment := class<final><persistable>:
    PlayerID : int = 0
    ClassIndex : int = -1

MakeFarmClassAssignment<constructor>(OldData : farm_class_assignment)<transacts> := farm_class_assignment:
    PlayerID := OldData.PlayerID
    ClassIndex := OldData.ClassIndex

var FarmClassAssignments : weak_map(player, farm_class_assignment) = map{}
 
# ====================================================================================================
# CURRENCY INTEGRATION
# ====================================================================================================
 
# Crop currency reward (integrates with economy_manager)
crop_currency_reward := class<concrete>:
    @editable
    CurrencyName : string = "Gold"
    @editable
    Amount : int = 10
    @editable
    CollectionChance : float = 1.0
    @editable
    ShowPopup : logic = true
 
# Crop currency cost (for placement)
crop_currency_cost := class<concrete>:
    @editable
    CurrencyName : string = "Gold"
    @editable
    Amount : int = 5

    # Time duration struct
time_duration := struct<concrete>:
    @editable
    Days : int = 0
    @editable
    Hours : int = 0
    @editable
    Minutes : int = 0
    @editable
    Seconds : int = 0

# Helper to convert to total seconds
DurationToSeconds(Duration : time_duration) : float =
    (Duration.Days * 86400.0) + (Duration.Hours * 3600.0) + (Duration.Minutes * 60.0) + (Duration.Seconds * 1.0)

# Water resource system
water_resource := class<concrete>:
    @editable
    WaterPercentageHUD : hud_message_device = hud_message_device{}
    
    @editable
    WaterFillButton : button_device = button_device{}
    
    @editable
    TimeToFillWater : time_duration = time_duration{Seconds := 30}
    
    @editable
    WaterCapacity : int = 100
    
    @editable
    WaterPerUse : int = 10
    
    @editable
    FillingWaterText : string = "Filling water..."
    
    @editable
    WaterFullText : string = "Water pail is full!"
    
    @editable
    NotEnoughWaterText : string = "Not enough water! Fill the pail first."

    @editable
    WaterFillSuccessVFXAsset : creative_prop_asset = DefaultCreativePropAsset

    @editable
    WaterFillSuccessVFXDuration : float = 2.0  # How long VFX stays visible

    @editable
    WaterFillSuccessVFXOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 200.0}  # Offset from button location

    @editable
    WaterFillSuccessAudioPlayer : audio_player_device = audio_player_device{}

    @editable
    WaterFillSuccessAccolade : accolades_device = accolades_device{}

    # Class selector handler for farm
farm_class_selector_handler := class:
    Index : int
    Manager : TD_Farm_Manager
    
    HandleClassSwitched(Agent:agent):void =
        Manager.OnFarmClassSwitch(Agent, Index)

# Player config for farm
farm_player_config := class<concrete>:
    @editable
    Selector : class_and_team_selector_device = class_and_team_selector_device{}

    # Display settings for crop info
crop_display_setting := class<concrete>():
    @editable
    ShowCropInfo : logic = true
    
    @editable
    DisplayPropAsset : creative_prop_asset = DefaultCreativePropAsset
    
    @editable
    DisplayOffset : vector3 = vector3{Z := 200.0}
    
    @editable
    InfoLines : []crop_info_line = array{}
    
    @editable
    TextSettings : Text_Banner = Text_Banner{}

    @editable
    GlobalSettings : GlobalMaterialSettings = GlobalMaterialSettings{}
    
    @editable
    RowsFontType : []DynamicTextMaterial.text_display_manager.font_type = array{}
    
    @editable
    BaseRowSettings : []RowMaterialSettings = array{}
    
    @editable
    RarityRowSettings_Common : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_Uncommon : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_Rare : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_Epic : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_Legendary : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_Mythic : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_BrainrotGod : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_Secret : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_OG : []RowMaterialSettings = array{}
    
    @editable
    VariantRowSettings : []crop_variant_row_setting = array{}

# What to show on each line
crop_info_line := class<concrete>:
    @editable
    Line : type{_X : int where _X >= 1, _X <= 5} = 1  # ← change 3 to 5
    
    @editable
    Prefix : string = ""
    
    @editable
    Suffix : string = ""
    
    @editable
    Show : crop_info_type = crop_info_type.Nothing

# Options for what to display
crop_info_type := enum:
    Nothing
    CropName
    CropType
    GrowthProgress
    TimeRemaining
    WaterStatus
    IncomePerSecond
    VariantName


# Crop placement spot (similar to defense_placement_spot)
crop_placement_spot := class<concrete>:
    @editable
    PlacementButton : button_device = button_device{}
    @editable
    Location : transform = transform{}
    @editable
    RotationOffset : float = 0.0
    @editable
    ClaimIncomeTrigger : trigger_device = trigger_device{}  # ✅ NEW - like steal game
    @editable
    FinalSpotIncomeDisplayProp : creative_prop = creative_prop{}  # ✅ ONLY THIS - pre-placed
    @editable
    CollectTrigger : trigger_device = trigger_device{}  # ✅ NEW
    @editable
    CollectButton : button_device = button_device{}  # ✅ NEW
    var IsOccupied : logic = false
    var PlacedCrop : ?TD_Crop = false
    var HeldAmount : float = 0.0  # ✅ NEW - track income like steal game

# ✅ UPDATED - Handler for collecting crops from final spots (TRIGGER - accepts ?agent)
final_spot_collect_trigger_handler := class:
    Manager : TD_Farm_Manager
    Spot : crop_placement_spot
    
    OnTriggered(MAgent : ?agent) : void =
        if (Agent := MAgent?):
            if (Crop := Spot.PlacedCrop?):
                spawn{Manager.CollectCropFromFinalSpot(Agent, Crop, Spot)}

# ✅ NEW - Handler for collect button (BUTTON - accepts agent)
final_spot_collect_button_handler := class:
    Manager : TD_Farm_Manager
    Spot : crop_placement_spot
    
    OnInteracted(Agent : agent) : void =
        if (Crop := Spot.PlacedCrop?):
            spawn{Manager.CollectCropFromFinalSpot(Agent, Crop, Spot)}
# ✅ UPDATED - Selling zone that sells crops when player enters
selling_zone := class(creative_device):
    @editable
    ZoneMutator : mutator_zone_device = mutator_zone_device{}
    
    @editable
    FarmManager : ?TD_Farm_Manager = false
    
    @editable
    EconomyManager : ?economy_manager = false
    
    OnBegin<override>()<suspends>:void =
        ZoneMutator.AgentEntersEvent.Subscribe(OnPlayerEntered)
    
    OnPlayerEntered(Agent : agent) : void =
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
            spawn{SellCarriedCrop(Agent, P)}

    FollowPlayerWithVFX(VFXProp : creative_prop, Agent : agent, Duration : float, Offset : vector3)<suspends> : void =
        StartTime := GetSecondsSinceEpoch()
        
        loop:
            CurrentTime := GetSecondsSinceEpoch()
            if (CurrentTime - StartTime >= Duration):
                break
            
            if (not VFXProp.IsValid[]):
                break
            
            if (Character := Agent.GetFortCharacter[]):
                PlayerTransform := Character.GetTransform()
                NewVFXPos := PlayerTransform.Translation + Offset
                VFXProp.MoveTo(NewVFXPos, PlayerTransform.Rotation, 0.1)
            else:
                break
            
            Sleep(0.1)
        
        if (VFXProp.IsValid[]):
            VFXProp.Hide()
            VFXProp.Dispose()
    
    SellCarriedCrop(Agent : agent, Player : player)<suspends> : void =
        if (not Player.IsActive[]):
            return
        
        if (Manager := FarmManager?, EconManager := EconomyManager?):
            # Find carried crop for this agent
            var FoundCrop : ?TD_Crop = false
            var FoundProp : ?creative_prop = false
            var FoundIndex : int = -1
            
            for (idx -> Carried : Manager.CarriedCrops):
                if (Carried.CarryingAgent = Agent):
                    set FoundCrop = option{Carried.CropProp}
                    set FoundProp = option{Carried.Prop}
                    set FoundIndex = idx
            
            if (Crop := FoundCrop?, Prop := FoundProp?, CropType := Crop.TheCropType?):
                SellValue := Manager.GetScaledSellPrice(CropType, Crop.VariantName)
                # Give currency
                EconManager.AddCurrency(Player, "Gold", SellValue)
                Manager.ShowSuccessHUD(Agent, "Sold {CropType.CropName} for ${SellValue}!")
                Print("💰 SOLD CROP FOR ${SellValue}")
                CropType.SellCropAudioPlayer.Play(Agent)
                Manager.SellCropAccolade.Award(Agent)


                # ✅ SPAWN VFX ON PLAYER WHEN SELLING
                if (Character := Agent.GetFortCharacter[]):
                    PlayerTransform := Character.GetTransform()
                    VFXPos := PlayerTransform.Translation + CropType.SellCropVFXOffset
                    VFXResult := SpawnProp(CropType.SellCropVFXAsset, VFXPos, PlayerTransform.Rotation)
                    
                    if (VFXProp := VFXResult(0)?):
                        VFXProp.Show()
                        spawn{FollowPlayerWithVFX(VFXProp, Agent, CropType.SellCropVFXDuration, CropType.SellCropVFXOffset)}
                
                # ✅ NEW - DISPOSE DISPLAY PROP FROM CARRIED CROP
                if (DP := Crop.CurrentDisplayProp?):
                    if (DP.IsValid[]):
                        if (Manager1 := Manager.EconomyManager?):
                            Manager.TextDisplayManager.DisposePropMaterial(Crop.GrowDisplayID)
                        set Crop.GrowDisplayID = ""
                        DP.Hide()
                        DP.Dispose()
                set Crop.CurrentDisplayProp = false

                if (FinalDP := Crop.CurrentFinalSpotDisplayProp?):
                    if (FinalDP.IsValid[]):
                        Manager.TextDisplayManager.DisposePropMaterial(Crop.FinalSpotDisplayID)
                        set Crop.FinalSpotDisplayID = ""
                        FinalDP.Hide()
                        FinalDP.Dispose()
                set Crop.CurrentFinalSpotDisplayProp = false
                
                # Remove from carried list
                if (FoundIndex >= 0):
                    var NewList : []carried_crop = array{}
                    for (idx -> Carried : Manager.CarriedCrops):
                        if (idx <> FoundIndex):
                            set NewList += array{Carried}
                    set Manager.CarriedCrops = NewList
                
                # Dispose prop
                if (Prop.IsValid[]):
                    Prop.Hide()
                    Prop.Dispose()
                
                # ✅ RESET CROP STATE FOR PERSISTENCE
                set Crop.PlacedInFinalSpot = false
                set Crop.CurrentCropProp = false
                set Crop.CurrentFinalSpotDisplayProp = false
                set Crop.IsPlaced = false
                set Crop.IsGrown = false
                set Crop.TheCropType = false

                # ✅ CLEAR ACTIVE HOTBAR SLOT ON SELL (same behavior as successful placement)
                if (HotbarMgr := Manager.HotbarManagerRef?):
                    HotbarMgr.OnCharacterPlaced(Player)
                
                # ✅ SAVE IMMEDIATELY
                if (Manager.SaveCropsOnCollection?):
                    spawn{Manager.SavePlayerFarmStateDelayed(Player)}

# Handler for placement buttons
crop_placement_button_handler := class:
    Manager : TD_Farm_Manager
    Agent : agent
    SpotIndex : int
    MyCropSet : TD_CropSet  # ✅ ADD THIS LINE
    
    OnInteracted(InteractingAgent : agent) : void =
        if (InteractingAgent = Agent):
            spawn{Manager.PlaceCropAtSpot(Agent, SpotIndex, MyCropSet)}

# Carried crop (like carried_defender)
carried_crop := struct:
    Prop : creative_prop
    CropProp : TD_Crop
    CarryingAgent : agent

FinalSpotDisplaySetting := class<concrete>():
    @editable
    ShowIncomeDisplay : logic = true
    
    @editable
    DisplayPropAsset : creative_prop_asset = DefaultCreativePropAsset

    @editable
    DisplayOffset : vector3 = vector3{Z := 200.0}
    
    @editable
    InfoLines : []crop_info_line = array{}

    @editable
    TextSettings : Text_Banner = Text_Banner{}
    
    @editable
    GlobalSettings : GlobalMaterialSettings = GlobalMaterialSettings{}
    
    @editable
    RowsFontType : []DynamicTextMaterial.text_display_manager.font_type = array{}
    
    @editable
    BaseRowSettings : []RowMaterialSettings = array{}
    
    @editable
    RarityRowSettings_Common : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_Uncommon : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_Rare : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_Epic : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_Legendary : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_Mythic : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_BrainrotGod : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_Secret : []RowMaterialSettings = array{}
    @editable
    RarityRowSettings_OG : []RowMaterialSettings = array{}
    
    @editable
    VariantRowSettings : []crop_variant_row_setting = array{}
 

    # ====================================================================================================
# SEED SELECTION UI CONFIG - NEW
# ====================================================================================================

seed_selection_ui_config := class<concrete>:
    @editable
    BackgroundTexture : texture = UIStuff.Random
    @editable
    BackgroundSize : vector2 = vector2{X := 600.0, Y := 400.0}
    @editable
    QuestionText : string = "Choose Your Seed"
    @editable
    ButtonTextSize : float = 24.0
    @editable
    ExitButtonText : string = "Exit"

# ====================================================================================================
# SEED SELECTION BUTTON HANDLER - NEW
# ====================================================================================================

seed_selection_button_handler := class:
    Manager : TD_Farm_Manager
    Agent : agent
    SelectedRarity : string
    
    OnButtonClicked(Msg:widget_message) : void =
        if (Player := player[Msg.Player], Agent = agent[Player]):
            spawn{Manager.OnSeedSelected(Agent, SelectedRarity)}



# ====================================================================================================
# TOOLTIP MESSAGES
# ====================================================================================================
 
TT_FM_Device_CropSets<localizes>:message = "An array of different collections of crops."
TT_FM_Device_CropTypes<localizes>:message = "An array of different types/presets of crops."
TT_FM_Device_ResetCropsTrigger<localizes>:message = "A trigger device that will reset all crops when triggered."
TT_FM_Device_AddPlayerTrigger<localizes>:message = "A trigger device that will add a player to the farm when triggered allowing them to collect from it."
TT_FM_Device_EconomyManager<localizes>:message = "Reference to the economy manager for currency rewards."
 
# ====================================================================================================
# MAIN FARM MANAGER
# ====================================================================================================
 
TD_Farm_Manager := class(creative_device):
    var GlobalCropIdx : int = 0 
    var TextDisplayManager : text_display_manager_device = text_display_manager_device{}
    
    @editable{ToolTip := TT_FM_Device_EconomyManager} 
    EconomyManager : ?economy_manager = false

    @editable  # ✅ ADD THIS
    PersistenceManager : ?Base_TD_Persistence_Manager = false
    
    @editable{ToolTip := TT_FM_Device_CropSets} 
    CropSets : []TD_CropSet = array{}       
    
    @editable{ToolTip := TT_FM_Device_ResetCropsTrigger} 
    ResetCropsTrigger : trigger_device = trigger_device{}
    
    @editable{ToolTip := TT_FM_Device_AddPlayerTrigger} 
    AddPlayerTrigger : ?trigger_device = false
    
    @editable
    SaveCropsOnCollection : logic = true
    
    @editable
    LoadCropsOnPlayerJoin : logic = true
    
    @editable
    PlayerConfigs : []farm_player_config = array{}

    @editable
    FinalSpotDisplaySettings : ?FinalSpotDisplaySetting = false

    @editable
    GlobalSharedCropPool : []TD_CropType = array{}

    @editable
    CropDisplaySettings : ?crop_display_setting = false  # ✅ ADD THIS

    @editable
    SeedSelectionUIConfig : seed_selection_ui_config = seed_selection_ui_config{}  # ✅ NEW

    @editable
    OfflineIncomeMultiplier : float = 0.5  # 50% of normal income while offline

    @editable
    CharacterInventory : ?InventoryManager = false

    @editable
    HotbarManagerRef : ?hotbar_inventory_manager = false

    @editable
    CropVariants : []crop_custom_variant = array{crop_custom_variant{Name := "None", Chance := 1.0}}
    
    @editable
    var CharacterIndex : ?CharacterIndexManager = false

    @editable
    FailureHUD : hud_message_device = hud_message_device{}

    @editable
    SuccessHUD : hud_message_device = hud_message_device{}

    @editable
    PlantCropAccolade : accolades_device = accolades_device{}

    @editable
    PickUpCropAccolade : accolades_device = accolades_device{}

    @editable
    PlaceInFinalSpotCropAccolade : accolades_device = accolades_device{}

    @editable
    SellCropAccolade : accolades_device = accolades_device{}

    @editable
    CollectIncomeCropAccolade : accolades_device = accolades_device{}

    @editable
    UseCostWeightedSeedPulls : logic = true

    @editable
    CostWeightScale : float = 0.001

    @editable
    MinSelectionWeight : float = 0.01

    var SeedSelectionUICanvas : [agent]?canvas = map{}  # ✅ NEW - track UI per agent
    var WaitingForSeedSelection : [agent]logic = map{}  # ✅ NEW - track if waiting for selection


    var FarmAddedPlayers : []player = array{}
    var PlayerCropData : [player][]crop_state_data = map{}
    var PlayerClassIndex : [player]int = map{}  # NEW - track each player's class
    var CurrentPlantingCrop : [agent]?TD_Crop = map{}
    var PlayerLastOnlineTimes : [player]float = map{}

    StringToMessage<localizes>(InString : string) : message = "{InString}"

    ShowFailureHUD(Agent : agent, Text : string) : void =
        FailureHUD.SetText(StringToMessage(Text))
        FailureHUD.Show(Agent)

    ShowSuccessHUD(Agent : agent, Text : string) : void =
        SuccessHUD.SetText(StringToMessage(Text))
        SuccessHUD.Show(Agent)

    GetVariantMultiplier(Variant : string) : float =
        if (Variant = "Gold") { return 1.25 }
        if (Variant = "Diamond") { return 1.5 }
        if (Variant = "Rainbow") { return 10.0 }
        return 1.0

    ScaleValueByVariant(BaseValue : int, Variant : string) : int =
        Multiplier := GetVariantMultiplier(Variant)
        Scaled := BaseValue * 1.0 * Multiplier
        if (Rounded := Floor[Scaled]):
            if (Rounded < 1):
                return 1
            return Rounded
        return BaseValue

    ClampInt(Value : int, MinValue : int, MaxValue : int) : int =
        if (Value < MinValue):
            return MinValue
        if (Value > MaxValue):
            return MaxValue
        return Value

    GetScaledWateringCost(CropSet : TD_CropSet, Variant : string) : int =
        return ScaleValueByVariant(CropSet.WateringCostPerFill, Variant)

    GetScaledIncomePerSecondTotal(CropType : TD_CropType, Variant : string) : int =
        var Total : int = 0
        for (Reward : CropType.IncomePerSecond):
            set Total += ScaleValueByVariant(Reward.Amount, Variant)
        return Total

    GetDynamicWateringCost(CropSet : TD_CropSet, CropType : ?TD_CropType, Variant : string) : int =
        BaseScaledCost := GetScaledWateringCost(CropSet, Variant)
        if (Type := CropType?):
            ScaledIncomePS := GetScaledIncomePerSecondTotal(Type, Variant)
            IncomeBasedFloat := ScaledIncomePS * 1.0 * CropSet.WateringCostIncomePercent
            var IncomeBasedCost : int = 0
            if (IncomeBasedInt := Floor[IncomeBasedFloat]):
                set IncomeBasedCost = IncomeBasedInt
            if (IncomeBasedCost > BaseScaledCost):
                return ClampInt(IncomeBasedCost, CropSet.WateringCostMin, CropSet.WateringCostMax)
        return ClampInt(BaseScaledCost, CropSet.WateringCostMin, CropSet.WateringCostMax)

    GetScaledSellPrice(CropType : TD_CropType, Variant : string) : int =
        return ScaleValueByVariant(CropType.SellPrice, Variant)

    BuildWaterButtonText(CropSet : TD_CropSet, CropType : ?TD_CropType, Variant : string) : string =
        Cost := GetDynamicWateringCost(CropSet, CropType, Variant)
        return "Water Crop ({Cost} {CropSet.WateringCostCurrency})"

    GetCropEconomicScore(CropType : TD_CropType) : int =
        var Score : int = CropType.SellPrice
        for (Reward : CropType.IncomePerSecond):
            if (Reward.Amount > Score):
                set Score = Reward.Amount
        return Score

    GetCostWeightedRandomCrop(Crops : []TD_CropType) : ?TD_CropType =
        if (Crops.Length <= 0):
            return false
        if (not UseCostWeightedSeedPulls?):
            return option{Crops[GetRandomInt(0, Crops.Length - 1)]}

        var Weights : []float = array{}
        var TotalWeight : float = 0.0
        for (CropType : Crops):
            Score := GetCropEconomicScore(CropType)
            RawWeight := 1.0 / (1.0 + (Score * 1.0 * CostWeightScale))
            Weight := if (RawWeight < MinSelectionWeight) then MinSelectionWeight else RawWeight
            set Weights += array{Weight}
            set TotalWeight += Weight

        if (TotalWeight <= 0.0):
            return option{Crops[GetRandomInt(0, Crops.Length - 1)]}

        Pick := GetRandomFloat(0.0, TotalWeight)
        var Running : float = 0.0
        for (Idx -> Weight : Weights):
            set Running += Weight
            if (Pick <= Running):
                if (Chosen := Crops[Idx]):
                    return option{Chosen}

        return option{Crops[Crops.Length - 1]}

    NotifyCropDiscovered(Agent : agent, CropType : TD_CropType, VariantName : string) : void =
        if (Index := CharacterIndex?):
            SafeVariant := if (VariantName = "") then "None" else VariantName
            Index.OnCropDiscovered(Agent, CropType.CropName, SafeVariant)
 
    OnBegin<override>()<suspends>:void=
        Sleep(1.0)

        Print("=== SUBSCRIBING TO EVENTS ===")
        ResetCropsTrigger.TriggeredEvent.Subscribe(ResetAllCrops)
        if (AddTrigger := AddPlayerTrigger?):
            AddTrigger.TriggeredEvent.Subscribe(AddPlayerToFarm)
        
        # Initialize crop sets
        for (CS : CropSets):              
            set CS.FarmManager = option{Self}
            CS.InitializeCrops()
            CS.EnableTrigger.TriggeredEvent.Subscribe(CS.EnableSet)

        HideAllIncomeDisplays()
        
         # Setup player persistence
        Print("Subscribing to PlayerAddedEvent")
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerAdded)
        Print("Subscribing to PlayerRemovedEvent")
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)

            # ✅ ADD THIS - Initialize all players already in the game (auto-assigned)
        Print("🌾 Initializing existing players...")
        for(Player : GetPlayspace().GetPlayers()):
            if(Player.IsActive[]):
                Print("🌾 INITIALIZING EXISTING PLAYER:")
                OnPlayerAdded(Player)
   
 
    OnPlayerAdded(Player : player) : void =
        if (not Player.IsActive[]):
            return
        
        # ✅ INITIALIZE LAST ONLINE TIME
        CurrentTime := GetSecondsSinceEpoch()
        if (set PlayerLastOnlineTimes[Player] = CurrentTime) {}
        
        # ✅ INITIALIZE PERSISTENCE
        if (PersistMgr := PersistenceManager?):
            PersistMgr.InitializePlayer(Player)

    OnPlayerRemoved(Player : player) : void =
        Print("!!! ONPLAYERREMOVED CALLED !!!")
        
        # ✅ SAVE LAST ONLINE TIME
        CurrentTime := GetSecondsSinceEpoch()
        if (set PlayerLastOnlineTimes[Player] = CurrentTime) {}
        
        Print("PLAYER REMOVED - Saving crops for player")
        spawn{CleanupPlayer(Player)}

    CleanupPlayer(Player : player)<suspends> : void =
        Print("!!! CLEANUP PLAYER !!!")
        
        # Save crops first
        SavePlayerFarmState(Player)
        ClearPlayerFarmRuntimeState(Player)
        for (CropSet : CropSets):
            CropSet.RemoveWaterUIForPlayer(Player)
        
        # Remove from farm added players list
        var NewList : []player = array{}
        for (Existing : FarmAddedPlayers):
            if (Existing <> Player):
                set NewList += array{Existing}
        set FarmAddedPlayers = NewList

        var NewClassIndex : [player]int = map{}
        for (K -> V : PlayerClassIndex, K <> Player):
            if (set NewClassIndex[K] = V) {}
        set PlayerClassIndex = NewClassIndex

        var NewCropData : [player][]crop_state_data = map{}
        for (K -> V : PlayerCropData, K <> Player):
            if (set NewCropData[K] = V) {}
        set PlayerCropData = NewCropData
        
        var NewLastOnline : [player]float = map{}
        for (K -> V : PlayerLastOnlineTimes, K <> Player):
            if (set NewLastOnline[K] = V) {}
        set PlayerLastOnlineTimes = NewLastOnline
        
        Print("!!! CLEANUP COMPLETE !!!")

    ClearPlayerFarmRuntimeState(Player : player) : void =
        var LeavingAgent : ?agent = false
        if (A := agent[Player]):
            set LeavingAgent = option{A}

        # Remove any carried crop props that belong to this player.
        var RemainingCarried : []carried_crop = array{}
        for (CC : CarriedCrops):
            var RemoveCarried : logic = false
            if (A := LeavingAgent?, CC.CarryingAgent = A):
                set RemoveCarried = true
            else if (CP := CC.CropProp.PlacingPlayer?, CP = Player):
                set RemoveCarried = true

            if (RemoveCarried?):
                if (CC.Prop.IsValid[]):
                    CC.Prop.Hide()
                    CC.Prop.Dispose()
                if (CropProp := CC.CropProp.CurrentCropProp?):
                    if (CropProp.IsValid[]):
                        CropProp.Hide()
                        CropProp.Dispose()
                set CC.CropProp.CurrentCropProp = false
                set CC.CropProp.IsPlaced = false
                set CC.CropProp.IsGrown = false
                set CC.CropProp.PlacingAgent = false
            else:
                set RemainingCarried += array{CC}
        set CarriedCrops = RemainingCarried

        # Clear final-spot ownership and visuals for crops owned by this player.
        for (CropSet : CropSets):
            for (Spot : CropSet.CropPlacementSpots):
                if (Crop := Spot.PlacedCrop?):
                    if (Owner := Crop.PlacingPlayer?, Owner = Player):
                        Crop.CancelEvent.Signal()
                        if (RP := Crop.CurrentReadyProp?):
                            if (RP.IsValid[]):
                                RP.Hide()
                                RP.Dispose()
                        if (CP := Crop.CurrentCropProp?):
                            if (CP.IsValid[]):
                                CP.Hide()
                                CP.Dispose()
                        if (DP := Crop.CurrentDisplayProp?):
                            if (DP.IsValid[]):
                                DP.Hide()
                                DP.Dispose()
                        if (FinalDP := Crop.CurrentFinalSpotDisplayProp?):
                            if (FinalDP.IsValid[]):
                                FinalDP.Hide()
                                FinalDP.Dispose()
                        if (Crit := Crop.CurrentCriticalProp?):
                            if (Crit.IsValid[]):
                                Crit.Hide()
                                Crit.Dispose()
                        if (Crop.FinalSpotDisplayID <> ""):
                            TextDisplayManager.DisposePropMaterial(Crop.FinalSpotDisplayID)
                            set Crop.FinalSpotDisplayID = ""
                        if (Crop.GrowDisplayID <> ""):
                            TextDisplayManager.DisposePropMaterial(Crop.GrowDisplayID)
                            set Crop.GrowDisplayID = ""

                        set Crop.CurrentReadyProp = false
                        set Crop.CurrentCropProp = false
                        set Crop.CurrentDisplayProp = false
                        set Crop.CurrentFinalSpotDisplayProp = false
                        set Crop.CurrentCriticalProp = false
                        set Crop.PlacedInFinalSpot = false
                        set Crop.PlacedSpotIndex = -1
                        set Crop.PlacingPlayer = false
                        set Crop.PlacingAgent = false
                        set Crop.TheCropType = false
                        set Crop.TheCropTypeIndex = -1
                        set Crop.IsPlaced = false
                        set Crop.IsGrown = false
                        set Crop.IsDead = false
                        set Crop.VariantName = ""
                        set Crop.CurrentWaterAmount = 0.0

                        set Spot.PlacedCrop = false
                        set Spot.IsOccupied = false
                        set Spot.HeldAmount = 0.0
                        Spot.PlacementButton.Enable()
                        Spot.CollectButton.Disable()

                        MaterialInstanceBlank : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 2)
                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 0)
                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 4)
                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 1)
                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 3)
                        Spot.FinalSpotIncomeDisplayProp.Hide()
        
 
    InitializePlayerFarm(Player : player) : void =
        if (not Player.IsActive[]):
            return
        
        Print("🌾 INITIALIZEPLAYERFARM CALLED FOR PLAYER")
        
        # ✅ INITIALIZE PLACEMENT SPOTS
        if (Agent := agent[Player]):
            Print("🌾 Agent found for player")
            for (CropSet : CropSets):
                CurrentCropSet := CropSet  # ← Copy it
                Print("🌾 Processing CropSet with {CurrentCropSet.CropPlacementSpots.Length} spots")
                for (SpotIdx := 0..CurrentCropSet.CropPlacementSpots.Length-1):
                    if (Spot := CurrentCropSet.CropPlacementSpots[SpotIdx]):
                        Handler := crop_placement_button_handler{
                            Manager := Self,
                            Agent := Agent,
                            SpotIndex := SpotIdx,
                            MyCropSet := CurrentCropSet  # ← Use the copy
                        }
                        Spot.PlacementButton.InteractedWithEvent.Subscribe(Handler.OnInteracted)
                        Print("🌾 Subscribed to placement button {SpotIdx}")
                        spawn{EnablePlacementButtonDelayed(Spot)}
                        
                        # ✅ SUBSCRIBE TO INCOME COLLECTION TRIGGER
                        Spot.ClaimIncomeTrigger.TriggeredEvent.Subscribe(CollectCropIncome)

                        # ✅ NEW - SUBSCRIBE TO COLLECT BUTTON FOR PICKING UP
                        TriggerHandler := final_spot_collect_trigger_handler{
                            Manager := Self,
                            Spot := Spot
                        }
                        ButtonHandler := final_spot_collect_button_handler{
                            Manager := Self,
                            Spot := Spot
                        }
                        Spot.CollectTrigger.TriggeredEvent.Subscribe(TriggerHandler.OnTriggered)
                        Spot.CollectButton.InteractedWithEvent.Subscribe(ButtonHandler.OnInteracted)
                        Spot.CollectButton.Disable()

                        # ✅ NEW - Update button text with sell price
                        if (PlacedCrop := Spot.PlacedCrop?):
                            if (CropType := PlacedCrop.TheCropType?):
                                SellValue := GetScaledSellPrice(CropType, PlacedCrop.VariantName)
                                Spot.CollectButton.SetInteractionText(StringToMessage("Pick Up - Can Sell For ${SellValue}"))

            # ✅ INITIALIZE INCOME DISPLAY PROP MATERIALS (Pre-placed, never move)
            for (CropSet : CropSets):
                for (Spot : CropSet.CropPlacementSpots):
                    if (Spot.FinalSpotIncomeDisplayProp.IsValid[]):
                        MaterialInstanceBlank : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 2)
                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 0)
                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 4)
                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 1)
                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 3)

        else:
            Print("🌾 NO AGENT FOUND FOR PLAYER")

    GetPoolForCropSet(CropSet : TD_CropSet) : []TD_CropType =
        if (GlobalSharedCropPool.Length > 0):
            return GlobalSharedCropPool
        return CropSet.SharedCropPool

    GetWeightedVariantName() : string =
        if (CropVariants.Length <= 0):
            return ""

        var Weights : []float = array{}
        var TotalWeight : float = 0.0
        for (V : CropVariants):
            var W : float = V.Chance
            if (W < 0.0):
                set W = 0.0
            set Weights += array{W}
            set TotalWeight += W

        if (TotalWeight <= 0.0):
            return ""

        Pick := GetRandomFloat(0.0, TotalWeight)
        var Running : float = 0.0
        for (idx -> W : Weights):
            set Running += W
            if (Pick <= Running):
                if (Chosen := CropVariants[idx]):
                    if (Chosen.Name = "None"):
                        return ""
                    return Chosen.Name
        return ""

    FollowPlayerWithVFX(VFXProp : creative_prop, Agent : agent, Duration : float, Offset : vector3)<suspends> : void =
        StartTime := GetSecondsSinceEpoch()
        
        loop:
            CurrentTime := GetSecondsSinceEpoch()
            if (CurrentTime - StartTime >= Duration):
                break
            
            if (not VFXProp.IsValid[]):
                break
            
            if (Character := Agent.GetFortCharacter[]):
                PlayerTransform := Character.GetTransform()
                NewVFXPos := PlayerTransform.Translation + Offset
                VFXProp.MoveTo(NewVFXPos, PlayerTransform.Rotation, 0.1)
            else:
                break
            
            Sleep(0.1)
        
        if (VFXProp.IsValid[]):
            VFXProp.Hide()
            VFXProp.Dispose()

    CollectCropFromFinalSpot(Agent : agent, Crop : TD_Crop, Spot : crop_placement_spot)<suspends> : void =
        var P : ?player = false
        if (CheckPlayer := player[Agent]):
            if (not CheckPlayer.IsActive[]):
                return
            set P = option{CheckPlayer}
    
        Print(">>> COLLECTING CROP FROM FINAL SPOT")
    
        if (CropType := Crop.TheCropType?):
            CropType.PickUpAudioPlayer.Play(Agent)
            PickUpCropAccolade.Award(Agent)
            ShowSuccessHUD(Agent, "Picked up {CropType.CropName}")

        # ✅ STOP INCOME GENERATION
        Crop.CancelEvent.Signal()
    
         # ✅ FIX: Dispose CurrentCropProp (the placement spot prop)
        if (CP := Crop.CurrentCropProp?):
            CP.Hide()
            CP.Dispose()
        set Crop.CurrentCropProp = false

        # ✅ FIX: Also check and dispose CarryProp via CarriedCrops list
        # (in case the same prop is tracked there too)
        var NewCarriedList : []carried_crop = array{}
        for (Carried : CarriedCrops):
            if (Carried.CropProp.CropIdx = Crop.CropIdx):
                if (Carried.Prop.IsValid[]):
                    Carried.Prop.Hide()
                    Carried.Prop.Dispose()
            else:
                set NewCarriedList += array{Carried}
        set CarriedCrops = NewCarriedList

        if (DP := Crop.CurrentFinalSpotDisplayProp?):
            if (Manager := Crop.FarmManager?):
                Manager.TextDisplayManager.DisposePropMaterial(Crop.FinalSpotDisplayID)
            set Crop.FinalSpotDisplayID = ""
            DP.Hide()
            DP.Dispose()
        set Crop.CurrentFinalSpotDisplayProp = false

        # Reset spot
        set Spot.IsOccupied = false
        set Spot.PlacedCrop = false
        CollectedHeldAmount := Spot.HeldAmount
        set Spot.HeldAmount = 0.0
        Spot.PlacementButton.Enable()
        Spot.CollectButton.Disable()
    
        # ✅ CLEAR INCOME DISPLAY
        MaterialInstanceBlank : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 2)
        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 0)
        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 4)
        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 1)
        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 3)
        Spot.FinalSpotIncomeDisplayProp.Hide()
    
        set Crop.PlacedInFinalSpot = false
        set Crop.PlacedSpotIndex = -1
        set Crop.PlacingAgent = false
        set Crop.IsGrown = false
        set Crop.IsPlaced = false
    
        # ✅ ONLY DO CURRENCY/INVENTORY WITH VALID PLAYER
        if (CropType := Crop.TheCropType?, PlayerToReward := P?):
            if (Manager := Crop.FarmManager?, EconManager := Manager.EconomyManager?):
                if (Spot.HeldAmount > 0.0):
                    for (Reward : CropType.IncomePerSecond):
                        if (AmountInt := Floor[Spot.HeldAmount]):
                            EconManager.AddCurrency(PlayerToReward, Reward.CurrencyName, AmountInt)
    
            if (Manager := Crop.FarmManager?):
                if (InvMgr := Manager.CharacterInventory?):
                    var IncomeAmount : int = 0
                    if (CropType.IncomePerSecond.Length > 0):
                        if (FirstReward := CropType.IncomePerSecond[0]):
                            if (AmountInt := Floor[FirstReward.Amount * 1.0]):
                                set IncomeAmount = AmountInt
                    DropVariant := if (Crop.VariantName = "") then "None" else Crop.VariantName
                    DisplayRarity := if (DropVariant <> "None") then DropVariant else GetRarityString(CropType.SeedRarity)
                    InvMgr.AddToInventory(PlayerToReward, CropType.CropName, DisplayRarity, IncomeAmount, CropType.CharacterImage)
    
                if (Manager.SaveCropsOnCollection?):
                    spawn{Manager.SavePlayerFarmStateDelayed(PlayerToReward)}
    
        Print(">>> Crop collected from final spot - sent to inventory")

    EnablePlacementButtonDelayed(Spot : crop_placement_spot)<suspends> : void =
        Sleep(0.2)
        Print("🌾 EnablePlacementButtonDelayed - IsOccupied: {if (Spot.IsOccupied?) then "YES" else "NO"}")
        if (not Spot.IsOccupied?):
            Print("🌾 ENABLING BUTTON")
            Spot.PlacementButton.Enable()
        else:
            Print("🌾 SPOT IS OCCUPIED - NOT ENABLING")

    SavePlayerFarmState(Player : player) : void =
        Print("=== SAVE FARM STATE CALLED ===")
        if (not Player.IsActive[]):
            return
        var CropStates : []crop_state_data = array{}
        CurrentEpoch := GetSecondsSinceEpoch()
        
        Print("=== SAVING CROPS ===")
        
        for (CropSet : CropSets):
            for (Crop : CropSet.Crops):
                # ✅ SKIP CROPS BEING CARRIED
                var IsBeingCarried : logic = false
                for (Carried : CarriedCrops):
                    if (Carried.CropProp.CropIdx = Crop.CropIdx):
                        set IsBeingCarried = true
                
                if (IsBeingCarried?):
                    Print("SKIP: Crop {Crop.CropIdx} is being carried")
                
                # ✅ ADD THIS FLAG
                var ShouldSaveGrowing : logic = true
                
                var HasFinalSpotCrop : logic = false
                var HasGrowingCrop : logic = false
                
                if (PlacedSpot := Crop.PlacedInFinalSpot?):
                    set HasFinalSpotCrop = true
                
                if (Crop.IsPlaced? or Crop.IsGrown?):
                    if (not HasFinalSpotCrop?):
                        set HasGrowingCrop = true
                    else if (Crop.TheCropTypeIndex <> Crop.FinalSpotCropTypeIndex):
                        set HasGrowingCrop = true
                
                # Save final spot state
                if (HasFinalSpotCrop?):
                    if (PlacedSpot := Crop.PlacedInFinalSpot?):
                        FinalState := crop_state_data{
                            CropIndex := Crop.CropIdx
                            IsGrown := true
                            IsPlaced := true
                            TimeRemaining := 0.0
                            LastWateredEpoch := CurrentEpoch
                            LastOnlineEpoch := CurrentEpoch
                            IsDead := false
                            CropTypeIndex := Crop.FinalSpotCropTypeIndex
                            WasInFinalSpot := true
                            PlacedSpotIndex := Crop.PlacedSpotIndex
                            HeldAmount := PlacedSpot.HeldAmount
                            VariantName := Crop.VariantName
                        }
                        set CropStates += array{FinalState}
                        Print("SAVE FINAL: CropIdx={Crop.CropIdx}, TypeIdx={Crop.FinalSpotCropTypeIndex}, SpotIdx={Crop.PlacedSpotIndex}, HeldAmount={PlacedSpot.HeldAmount}")
                        
                        # ✅ ADD THIS - Don't save growing location if crop is at final spot
                        set ShouldSaveGrowing = false
                
                # Save growing location state (only if NOT at final spot AND has valid type)
                if (ShouldSaveGrowing?, HasGrowingCrop?, Crop.TheCropTypeIndex >= 0):
                    # ✅ ADD THIS CHECK - Only save if crop is actually still at growing location
                    if (not Crop.PlacedInFinalSpot?):
                        GrowingState := crop_state_data{
                            CropIndex := Crop.CropIdx
                            IsGrown := Crop.IsGrown
                            IsPlaced := Crop.IsPlaced
                            TimeRemaining := 0.0
                            LastWateredEpoch := Crop.LastWateredTime
                            LastOnlineEpoch := CurrentEpoch
                            IsDead := Crop.IsDead
                            CropTypeIndex := Crop.TheCropTypeIndex
                            WasInFinalSpot := false
                            PlacedSpotIndex := -1
                            HeldAmount := 0.0
                            VariantName := Crop.VariantName
                        }
                        set CropStates += array{GrowingState}
                        Print("SAVE GROWING: CropIdx={Crop.CropIdx}, IsPlaced={if (Crop.IsPlaced?) then "true" else "false"}, IsGrown={if (Crop.IsGrown?) then "true" else "false"}, TypeIdx={Crop.TheCropTypeIndex}")
        Print("Total crops saving: {CropStates.Length}")
        
        if (PersistMgr := PersistenceManager?):
            PersistMgr.SaveCropStates(Player, CropStates)
            Print("Saved to persistence manager")

    # ✅ ADD THIS NEW METHOD RIGHT HERE
    SavePlayerFarmStateDelayed(Player : player)<suspends> : void =
        if (not Player.IsActive[]):
            return
        Sleep(0.5)
        SavePlayerFarmState(Player)

    ShowSeedSelectionUI(Agent:agent, CropSet:TD_CropSet, CropBeingPlanted:TD_Crop)<suspends>:void =
        if (P := player[Agent]):
            if (not P.IsActive[]):  # ← ADD THIS
                return
            if (PlayerUI := GetPlayerUI[P]):
                UIConfig := SeedSelectionUIConfig
                
                # Question text
                QuestionBlock := text_block{
                    DefaultText := StringToMessage(UIConfig.QuestionText),
                    DefaultTextColor := NamedColors.White,
                    DefaultTextSize := 28.0
                }
                
                # Collect unique rarities
                var UniqueRarities : []string = array{}
                Pool := GetPoolForCropSet(CropSet)
                for (CropType : Pool):
                    if (not CropType.IsSpecificSeed?):
                        RarStr := GetRarityString(CropType.SeedRarity)
                        if (not UniqueRarities.Find[RarStr]):
                            set UniqueRarities += array{RarStr}
                
                var SeedButtons : []widget = array{}
                
                # Create button for each RARITY
                for (RarityIdx := 0..UniqueRarities.Length - 1):
                    if (Rarity := UniqueRarities[RarityIdx]):
                        # Get seed count for this rarity
                        var SeedCount : int = 0
                        if (EconManager := EconomyManager?):
                            SeedName := "{Rarity} Seed"
                            set SeedCount = EconManager.GetCurrencyAmount(P, SeedName)
                        
                        # Add button for this rarity
                        ButtonText := "{Rarity} ({SeedCount})"
                        SeedBtn := button_loud{DefaultText := StringToMessage(ButtonText)}
                        
                        BtnHandler := seed_selection_button_handler{
                            Manager := Self,
                            Agent := Agent,
                            SelectedRarity := Rarity  # Use rarity string
                        }
                        SeedBtn.OnClick().Subscribe(BtnHandler.OnButtonClicked)
                        
                        set SeedButtons += array{SeedBtn}
                
                # Create button stack for seeds only
                var ButtonSlots : []stack_box_slot = array{}
                for (Btn : SeedButtons):
                    set ButtonSlots += array{stack_box_slot{
                        Widget := Btn,
                        Padding := margin{Bottom := 10.0}
                    }}
                
                ButtonStack := stack_box{
                    Orientation := orientation.Vertical,
                    Slots := ButtonSlots
                }
                
                # Exit button (separate)
                ExitBtn := button_loud{DefaultText := StringToMessage(UIConfig.ExitButtonText)}
                ExitBtn.OnClick().Subscribe(OnSeedSelectionExitPressed)
                
                # Background
                Background := texture_block{
                    DefaultImage := UIConfig.BackgroundTexture,
                    DefaultDesiredSize := UIConfig.BackgroundSize
                }
                
                # Main panel with exit at bottom
                MainPanel := overlay{
                    Slots := array{
                        overlay_slot{Widget := Background},
                        overlay_slot{
                            Widget := QuestionBlock,
                            HorizontalAlignment := horizontal_alignment.Center,
                            VerticalAlignment := vertical_alignment.Top,
                            Padding := margin{Top := 40.0}
                        },
                        overlay_slot{
                            Widget := ButtonStack,
                            HorizontalAlignment := horizontal_alignment.Center,
                            VerticalAlignment := vertical_alignment.Center
                        },
                        overlay_slot{
                            Widget := ExitBtn,
                            HorizontalAlignment := horizontal_alignment.Center,
                            VerticalAlignment := vertical_alignment.Bottom,
                            Padding := margin{Bottom := 20.0}
                        }
                    }
                }
                
                UICanvas := canvas{
                    Slots := array{
                        canvas_slot{
                            Widget := MainPanel, 
                            Anchors := anchors{Minimum := vector2{X:=0.5, Y:=0.5}, Maximum := vector2{X:=0.5, Y:=0.5}},
                            Alignment := vector2{X := 0.5, Y := 0.5},
                            SizeToContent := true
                        }
                    }
                }

                PlayerUI.AddWidget(UICanvas, player_ui_slot{InputMode := ui_input_mode.All})
                if (set CurrentPlantingCrop[Agent] = option{CropBeingPlanted}) {}
                if (set SeedSelectionUICanvas[Agent] = option{UICanvas}) {}
                if (set WaitingForSeedSelection[Agent] = true) {}

    # ✅ NEW FUNCTION - Hide seed selection UI
    HideSeedSelectionUI(Agent:agent):void =
        if (P := player[Agent]):
            if (not P.IsActive[]):  # ← ADD THIS
                return
            if (PlayerUI := GetPlayerUI[P]):
                if (UI := SeedSelectionUICanvas[Agent]?):
                    PlayerUI.RemoveWidget(UI)
                if (set SeedSelectionUICanvas[Agent] = false) {}
                if (set WaitingForSeedSelection[Agent] = false) {}

    OnSeedSelected(Agent:agent, SelectedRarity:string)<suspends>:void =
        Print(">>> OnSeedSelected called - SelectedRarity: {SelectedRarity}")
        
        if (P := player[Agent]):
            if (not P.IsActive[]):
                Print(">>> Player not active")
                return
            if (EconManager := EconomyManager?):
                Print(">>> EconManager found")
                if (Crop := CurrentPlantingCrop[Agent]?):
                    Print(">>> Found stored crop: {Crop.CropIdx}")
                    if (CropSet := Crop.MyCropSet?):
                        Print(">>> Found CropSet")
                        
                        # ✅ BUILD POOL OF ALL CROPS WITH THIS RARITY
                        Pool := GetPoolForCropSet(CropSet)
                        Print(">>> SharedCropPool length: {Pool.Length}")
                        var RarityCrops : []TD_CropType = array{}
                        for (PoolCropType : Pool):
                            CropRarStr := GetRarityString(PoolCropType.SeedRarity)
                            Print(">>> Checking crop: {PoolCropType.CropName} - Rarity: {CropRarStr} vs {SelectedRarity}")
                            if (CropRarStr = SelectedRarity):
                                set RarityCrops += array{PoolCropType}
                        Print(">>> RarityCrops found: {RarityCrops.Length}")
                        
                        # ✅ RANDOMLY PICK FROM POOL
                        if (RarityCrops.Length > 0):
                            SelectedCropTypeOption := GetCostWeightedRandomCrop(RarityCrops)
                            if (SelectedCropType := SelectedCropTypeOption?):
                                SeedName := "{SelectedRarity} Seed"
                                SeedCount := EconManager.GetCurrencyAmount(P, SeedName)
                                
                                if (SeedCount > 0):
                                    EconManager.AddCurrency(P, SeedName, -1)
                                    set Crop.TheCropType = option{SelectedCropType}
                                    set Crop.VariantName = GetWeightedVariantName()
                                    HideSeedSelectionUI(Agent)
                                    spawn{Crop.PlantSelectedCrop(Agent, SelectedCropType)}
                                else:
                                    Print(">>> No seeds available!")
                                    ShowFailureHUD(Agent, "You need a {SeedName} to plant here")
                        else:
                            Print(">>> No crop types found with rarity {SelectedRarity}")
                            ShowFailureHUD(Agent, "No crops configured for rarity: {SelectedRarity}.")
                    else:
                        Print(">>> CropSet not found")
                else:
                    Print(">>> No stored crop found for agent")
            else:
                Print(">>> EconManager not found")

    OnSeedSelectionExitPressed(Msg:widget_message):void =
        if (Player := player[Msg.Player]):
            if (not Player.IsActive[]):  # ← ADD THIS
                return
            if (Agent := agent[Player]):
                HideSeedSelectionUI(Agent)

    CollectCropIncome(MAgent : ?agent) : void =
        if (Agent := MAgent?, P := player[Agent]):
            if (not P.IsActive[]):  # ← ADD THIS
                return
            if (EconManager := EconomyManager?):
                for (CropSet : CropSets):
                    for (Spot : CropSet.CropPlacementSpots):
                        if (PlacedCrop := Spot.PlacedCrop?):
                            if (Spot.HeldAmount > 0.0, CropType := PlacedCrop.TheCropType?):
                                # Give currency
                                for (Reward : CropType.IncomePerSecond):
                                    if (AmountInt := Floor[Spot.HeldAmount]):
                                        EconManager.AddCurrency(P, Reward.CurrencyName, AmountInt)
                                            if (CropType.IncomePerSecond.Length > 0):
                                                CropType.CollectIncomeAudioPlayer.Play(Agent)
                                                CollectIncomeCropAccolade.Award(Agent)

                                                # ✅ SPAWN VFX ON PLAYER WHEN COLLECTING INCOME
                                                if (Character := Agent.GetFortCharacter[]):
                                                    PlayerTransform := Character.GetTransform()
                                                    VFXPos := PlayerTransform.Translation + CropType.CollectIncomeVFXOffset
                                                    VFXResult := SpawnProp(CropType.CollectIncomeVFXAsset, VFXPos, PlayerTransform.Rotation)
                                                    
                                                    if (VFXProp := VFXResult(0)?):
                                                        VFXProp.Show()
                                                        spawn{FollowPlayerWithVFX(VFXProp, Agent, CropType.CollectIncomeVFXDuration, CropType.CollectIncomeVFXOffset)}
                                
                                # ✅ RESET INCOME AMOUNT (line 1) TO 0, NOT "Collect" (line 2)
                                set Spot.HeldAmount = 0.0
                                if (Manager := PlacedCrop.FarmManager?, FinalDisplaySettings := Manager.FinalSpotDisplaySettings?):
                                    AssignParameters2(PlacedCrop.IncomeMaterialInstance01, "$0", FinalDisplaySettings.TextSettings, 1)
                                    Spot.FinalSpotIncomeDisplayProp.SetMaterial(PlacedCrop.IncomeMaterialInstance01, ?Index := 2)

    OnFarmClassSwitch(Agent:agent, ClassIndex:int):void =
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
            if (set PlayerClassIndex[P] = ClassIndex) {}
            Print("Player assigned to farm class {ClassIndex}")
        
            # ✅ Load crops AFTER class assignment
            if (LoadCropsOnPlayerJoin?):
                LoadPlayerFarmState(P)
            
            # ✅ CREATE WATER UI FOR THIS PLAYER
            for (CropSet : CropSets):
                if (CropSet.RequiresWatering?):
                    if (CropSet.RequiredClassIndex >= 0 and CropSet.RequiredClassIndex <> ClassIndex):
                        CropSet.RemoveWaterUIForPlayer(P)
                    else:
                        spawn{CropSet.CreateWaterUI(P)}

            # ✅ INITIALIZE FARM NOW (after class assigned)
            InitializePlayerFarm(P)
 
    LoadPlayerFarmState(Player : player) : void =
        if (not Player.IsActive[]):
            return
        if (PersistMgr := PersistenceManager?):
            CropStates := PersistMgr.LoadCropStates(Player)
            Print("=== LOADING CROPS ===")
            Print("Total crops loading: {CropStates.Length}")
            
            # ✅ ADD STAGGER
            var DelayIndex : int = 0
            for (CropState : CropStates):
                Print("LOAD: CropIdx={CropState.CropIndex}, IsPlaced={if (CropState.IsPlaced?) then "true" else "false"}, IsGrown={if (CropState.IsGrown?) then "true" else "false"}, IsFinal={if (CropState.WasInFinalSpot?) then "true" else "false"}, TypeIdx={CropState.CropTypeIndex}")
                spawn{RestoreCropDelayed(CropState, Player, DelayIndex)}  # ✅ PASS DELAY INDEX
                set DelayIndex += 1
    
    # ✅ ADD THIS NEW FUNCTION
    RestoreCropDelayed(CropState : crop_state_data, LoadingPlayer : player, DelayIndex : int)<suspends> : void =
        Sleep(DelayIndex * 0.2)  # ✅ 0.2 second stagger per crop
        spawn{RestoreCrop(CropState, LoadingPlayer)}

    var CarriedCrops : []carried_crop = array{}

    HideAllIncomeDisplays() : void =
        for (CropSet : CropSets):
            for (Spot : CropSet.CropPlacementSpots):
                if (Spot.FinalSpotIncomeDisplayProp.IsValid[]):
                    # Apply blank materials to avoid any flicker/placeholder text
                    MaterialInstanceBlank : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
                    Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 2)
                    Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 0)
                    Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 4)
                    Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 1)
                    Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 3)
                    Spot.FinalSpotIncomeDisplayProp.Hide()

    BuildCropDisplayTexts(CropType : TD_CropType, DisplaySettings : crop_display_setting, VariantNameStr : string) : [int]string =
        var Texts : [int]string = map{}

        for (InfoLine : DisplaySettings.InfoLines):
            var LineText : string = ""

            if (InfoLine.Show = crop_info_type.VariantName):
                # Fixed row behavior: variant line stays where configured (usually line 1)
                if (VariantNameStr <> "", VariantNameStr <> "None"):
                    set LineText = VariantNameStr
                else:
                    # Keep a non-empty glyph so text materials don't show placeholder letters (e.g. "AAA")
                    set LineText = " "
            else if (InfoLine.Show = crop_info_type.CropName):
                set LineText = CropType.CropName
            else if (InfoLine.Show = crop_info_type.CropType):
                set LineText = GetRarityString(CropType.SeedRarity)
            else if (InfoLine.Show = crop_info_type.GrowthProgress):
                set LineText = "Growing..."
            else if (InfoLine.Show = crop_info_type.WaterStatus):
                set LineText = "100%"
            else if (InfoLine.Show = crop_info_type.IncomePerSecond):
                if (CropType.IncomePerSecond.Length > 0):
                    if (FirstReward := CropType.IncomePerSecond[0]):
                        ScaledIncome := ScaleValueByVariant(FirstReward.Amount, VariantNameStr)
                        set LineText = "{ScaledIncome}/s"
            else if (InfoLine.Show = crop_info_type.TimeRemaining):
                set LineText = ""

            FinalText := "{InfoLine.Prefix}{LineText}{InfoLine.Suffix}"
            ActualLine := InfoLine.Line - 1
            if (set Texts[ActualLine] = FinalText) {}

        return Texts

    BuildFinalSpotDisplayTexts(CropType : TD_CropType, FinalDisplaySettings : FinalSpotDisplaySetting, VariantNameStr : string) : [int]string =
        var Texts : [int]string = map{}

        for (InfoLine : FinalDisplaySettings.InfoLines):
            var LineText : string = ""

            if (InfoLine.Show = crop_info_type.VariantName):
                # Fixed row behavior: variant line stays where configured (usually line 1)
                if (VariantNameStr <> "", VariantNameStr <> "None"):
                    set LineText = VariantNameStr
                else:
                    # Keep a non-empty glyph so text materials don't show placeholder letters (e.g. "AAA")
                    set LineText = " "
            else if (InfoLine.Show = crop_info_type.CropName):
                set LineText = CropType.CropName
            else if (InfoLine.Show = crop_info_type.CropType):
                set LineText = GetRarityString(CropType.SeedRarity)
            else if (InfoLine.Show = crop_info_type.IncomePerSecond):
                if (CropType.IncomePerSecond.Length > 0):
                    if (FirstReward := CropType.IncomePerSecond[0]):
                        ScaledIncome := ScaleValueByVariant(FirstReward.Amount, VariantNameStr)
                        set LineText = "{ScaledIncome}/s"

            FinalText := "{InfoLine.Prefix}{LineText}{InfoLine.Suffix}"
            ActualLine := InfoLine.Line - 1
            if (set Texts[ActualLine] = FinalText) {}

        return Texts

        # Returns the ACTUAL rendered row index (0-based) for a semantic info type.
    # Handles dynamic row shifting when VariantName is hidden.
    GetActualDisplayRowForInfoType(InfoLines : []crop_info_line, TargetType : crop_info_type, VariantNameStr : string) : ?int =
        for (InfoLine : InfoLines):
            if (InfoLine.Show = TargetType):
                return option{InfoLine.Line - 1}
        return false

    GetRowSettingForSemanticLine(Settings : []RowMaterialSettings, SemanticRow : int) : ?RowMaterialSettings =
        if (SemanticRow >= 0, SemanticRow < Settings.Length):
            if (Setting := Settings[SemanticRow]):
                return option{Setting}

        # Fallback to first configured style if semantic index is not authored.
        if (Settings.Length > 0):
            if (Fallback := Settings[0]):
                return option{Fallback}

        return false

    ApplyCropDisplayStyle(DisplayID : string, CropType : TD_CropType, DisplaySettings : crop_display_setting, VariantName : string) : void =
        var Fonts : [int]DynamicTextMaterial.text_display_manager.font_type = map{}
        for (Index := 0..DisplaySettings.RowsFontType.Length - 1):
            if (FontType := DisplaySettings.RowsFontType[Index], set Fonts[Index] = FontType) {}

        var RowSettingsMap : [int]RowMaterialSettings = map{}
        for (Index -> Setting : DisplaySettings.BaseRowSettings):
            if (set RowSettingsMap[Index] = Setting) {}

        RarityStr := GetRarityString(CropType.SeedRarity)
        var SelectedRaritySettings : []RowMaterialSettings = array{}
        if (RarityStr = "Common") { set SelectedRaritySettings = DisplaySettings.RarityRowSettings_Common }
        else if (RarityStr = "Uncommon") { set SelectedRaritySettings = DisplaySettings.RarityRowSettings_Uncommon }
        else if (RarityStr = "Rare") { set SelectedRaritySettings = DisplaySettings.RarityRowSettings_Rare }
        else if (RarityStr = "Epic") { set SelectedRaritySettings = DisplaySettings.RarityRowSettings_Epic }
        else if (RarityStr = "Legendary") { set SelectedRaritySettings = DisplaySettings.RarityRowSettings_Legendary }
        else if (RarityStr = "Mythic") { set SelectedRaritySettings = DisplaySettings.RarityRowSettings_Mythic }
        else if (RarityStr = "Brainrot God") { set SelectedRaritySettings = DisplaySettings.RarityRowSettings_BrainrotGod }
        else if (RarityStr = "Secret") { set SelectedRaritySettings = DisplaySettings.RarityRowSettings_Secret }
        else if (RarityStr = "OG") { set SelectedRaritySettings = DisplaySettings.RarityRowSettings_OG }

        # Apply rarity style ONLY to the CropType semantic row.
        CropTypeRowOpt := GetActualDisplayRowForInfoType(DisplaySettings.InfoLines, crop_info_type.CropType, VariantName)
        if (CropTypeRow := CropTypeRowOpt?):
            RaritySettingOpt := GetRowSettingForSemanticLine(SelectedRaritySettings, CropTypeRow)
            if (Setting := RaritySettingOpt?):
                if (set RowSettingsMap[CropTypeRow] = Setting) {}

        var MatchedVariantGlobalSettings : ?GlobalMaterialSettings = false
        # Apply variant style ONLY to the VariantName semantic row.
        for (VRS : DisplaySettings.VariantRowSettings):
            if (VRS.VariantName = VariantName):
                VariantRowOpt := GetActualDisplayRowForInfoType(DisplaySettings.InfoLines, crop_info_type.VariantName, VariantName)
                if (VariantRow := VariantRowOpt?):
                    VariantSettingOpt := GetRowSettingForSemanticLine(VRS.RowSettings, VariantRow)
                    if (Setting := VariantSettingOpt?):
                        if (set RowSettingsMap[VariantRow] = Setting) {}
                set MatchedVariantGlobalSettings = option{VRS.GlobalSettings}

        # Lock key semantic rows to base row settings (e.g. Name always white, Income always green)
        NameRowOpt := GetActualDisplayRowForInfoType(DisplaySettings.InfoLines, crop_info_type.CropName, VariantName)
        if (NameRow := NameRowOpt?):
            BaseNameSettingOpt := GetRowSettingForSemanticLine(DisplaySettings.BaseRowSettings, NameRow)
            if (BaseNameSetting := BaseNameSettingOpt?):
                if (set RowSettingsMap[NameRow] = BaseNameSetting) {}

        IncomeRowOpt := GetActualDisplayRowForInfoType(DisplaySettings.InfoLines, crop_info_type.IncomePerSecond, VariantName)
        if (IncomeRow := IncomeRowOpt?):
            BaseIncomeSettingOpt := GetRowSettingForSemanticLine(DisplaySettings.BaseRowSettings, IncomeRow)
            if (BaseIncomeSetting := BaseIncomeSettingOpt?):
                if (set RowSettingsMap[IncomeRow] = BaseIncomeSetting) {}

        # If a variant matched, use its global settings (for dynamic/rainbow materials).
        if (VariantGlobal := MatchedVariantGlobalSettings?):
            AllSettings1 := DynamicTextMaterial.text_display_manager.TextMaterialSettings{
                GlobalSettings := VariantGlobal,
                RowsSettings := RowSettingsMap
            }
            TextDisplayManager.CustomizePropText(DisplayID, AllSettings1)
            return

        # No variant match — use DisplaySettings.GlobalSettings.
        AllSettings := DynamicTextMaterial.text_display_manager.TextMaterialSettings{
            GlobalSettings := DisplaySettings.GlobalSettings,
            RowsSettings := RowSettingsMap
        }
        TextDisplayManager.CustomizePropText(DisplayID, AllSettings)
        return

    ApplyFinalSpotDisplayStyle(DisplayID : string, CropType : TD_CropType, FinalDisplaySettings : FinalSpotDisplaySetting, VariantName : string) : void =
        var Fonts : [int]DynamicTextMaterial.text_display_manager.font_type = map{}
        for (Index := 0..FinalDisplaySettings.RowsFontType.Length - 1):
            if (FontType := FinalDisplaySettings.RowsFontType[Index], set Fonts[Index] = FontType) {}

        var RowSettingsMap : [int]RowMaterialSettings = map{}
        for (Index -> Setting : FinalDisplaySettings.BaseRowSettings):
            if (set RowSettingsMap[Index] = Setting) {}

        RarityStr := GetRarityString(CropType.SeedRarity)
        var SelectedRaritySettings : []RowMaterialSettings = array{}
        if (RarityStr = "Common") { set SelectedRaritySettings = FinalDisplaySettings.RarityRowSettings_Common }
        else if (RarityStr = "Uncommon") { set SelectedRaritySettings = FinalDisplaySettings.RarityRowSettings_Uncommon }
        else if (RarityStr = "Rare") { set SelectedRaritySettings = FinalDisplaySettings.RarityRowSettings_Rare }
        else if (RarityStr = "Epic") { set SelectedRaritySettings = FinalDisplaySettings.RarityRowSettings_Epic }
        else if (RarityStr = "Legendary") { set SelectedRaritySettings = FinalDisplaySettings.RarityRowSettings_Legendary }
        else if (RarityStr = "Mythic") { set SelectedRaritySettings = FinalDisplaySettings.RarityRowSettings_Mythic }
        else if (RarityStr = "Brainrot God") { set SelectedRaritySettings = FinalDisplaySettings.RarityRowSettings_BrainrotGod }
        else if (RarityStr = "Secret") { set SelectedRaritySettings = FinalDisplaySettings.RarityRowSettings_Secret }
        else if (RarityStr = "OG") { set SelectedRaritySettings = FinalDisplaySettings.RarityRowSettings_OG }

        # Apply rarity style ONLY to the CropType semantic row.
        CropTypeRowOpt := GetActualDisplayRowForInfoType(FinalDisplaySettings.InfoLines, crop_info_type.CropType, VariantName)
        if (CropTypeRow := CropTypeRowOpt?):
            RaritySettingOpt := GetRowSettingForSemanticLine(SelectedRaritySettings, CropTypeRow)
            if (Setting := RaritySettingOpt?):
                if (set RowSettingsMap[CropTypeRow] = Setting) {}

        var MatchedVariantGlobalSettings : ?GlobalMaterialSettings = false
        # Apply variant style ONLY to the VariantName semantic row.
        for (VRS : FinalDisplaySettings.VariantRowSettings):
            if (VRS.VariantName = VariantName):
                VariantRowOpt := GetActualDisplayRowForInfoType(FinalDisplaySettings.InfoLines, crop_info_type.VariantName, VariantName)
                if (VariantRow := VariantRowOpt?):
                    VariantSettingOpt := GetRowSettingForSemanticLine(VRS.RowSettings, VariantRow)
                    if (Setting := VariantSettingOpt?):
                        if (set RowSettingsMap[VariantRow] = Setting) {}
                set MatchedVariantGlobalSettings = option{VRS.GlobalSettings}

        # Lock key semantic rows to base row settings (e.g. Name always white, Income always green)
        NameRowOpt := GetActualDisplayRowForInfoType(FinalDisplaySettings.InfoLines, crop_info_type.CropName, VariantName)
        if (NameRow := NameRowOpt?):
            BaseNameSettingOpt := GetRowSettingForSemanticLine(FinalDisplaySettings.BaseRowSettings, NameRow)
            if (BaseNameSetting := BaseNameSettingOpt?):
                if (set RowSettingsMap[NameRow] = BaseNameSetting) {}

        IncomeRowOpt := GetActualDisplayRowForInfoType(FinalDisplaySettings.InfoLines, crop_info_type.IncomePerSecond, VariantName)
        if (IncomeRow := IncomeRowOpt?):
            BaseIncomeSettingOpt := GetRowSettingForSemanticLine(FinalDisplaySettings.BaseRowSettings, IncomeRow)
            if (BaseIncomeSetting := BaseIncomeSettingOpt?):
                if (set RowSettingsMap[IncomeRow] = BaseIncomeSetting) {}

        # If a variant matched, use its global settings (for dynamic/rainbow materials).
        if (VariantGlobal := MatchedVariantGlobalSettings?):
            VariantAllSettings := DynamicTextMaterial.text_display_manager.TextMaterialSettings{
                GlobalSettings := VariantGlobal,
                RowsSettings := RowSettingsMap
            }
            TextDisplayManager.CustomizePropText(DisplayID, VariantAllSettings)
            return

        AllSettings := DynamicTextMaterial.text_display_manager.TextMaterialSettings{
            GlobalSettings := FinalDisplaySettings.GlobalSettings,
            RowsSettings := RowSettingsMap
        }
        TextDisplayManager.CustomizePropText(DisplayID, AllSettings)             

    PlaceCropAtSpot(Agent:agent, SpotIdx:int, TargetCropSet:TD_CropSet)<suspends>:void =
        Print("DEBUG: PlaceCropAtSpot called - SpotIdx: {SpotIdx}")
        if (P := player[Agent]):
            if (not P.IsActive[]):  # ← ADD THIS
                return
    
        var CarriedCrop : ?carried_crop = false
        for (Carried : CarriedCrops):
            if (Carried.CarryingAgent = Agent):
                set CarriedCrop = option{Carried}
    
        if (not CarriedCrop?):
            Print("DEBUG: NO CARRIED CROP FOUND - returning early")
            return
    
        Print("DEBUG: Carried crop found")
    
        if (CC := CarriedCrop?):
            Print("DEBUG: Checking crop properties...")
            
            if (CropType := CC.CropProp.TheCropType?):
                CropTypeName := CropType.CropName
                Print("DEBUG: ✓ TheCropType IS SET - {CropTypeName}")
            else:
                Print("DEBUG: ✗ TheCropType IS FALSE/NOT SET")
            
            Print("DEBUG: Looking for valid CropSet and placement spot...")
            if (SpotIdx >= 0, SpotIdx < TargetCropSet.CropPlacementSpots.Length):
                if (Spot := TargetCropSet.CropPlacementSpots[SpotIdx]):
                    Print("DEBUG: ✓ Found valid CropSet - SpotIdx {SpotIdx} in range")
                        Print("DEBUG: ✓ Found placement spot at index {SpotIdx}")
                        
                        var NewCarriedList : []carried_crop = array{}
                        for (Carried : CarriedCrops):
                            if (Carried.Prop.GetTransform().Translation <> CC.Prop.GetTransform().Translation):
                                set NewCarriedList += array{Carried}
                        set CarriedCrops = NewCarriedList

                        Print("DEBUG: ✓ Removed crop from CarriedCrops - new count: {NewCarriedList.Length}")

                        # ✅ ADD THIS - DISPOSE OLD GROWING DISPLAY PROP
                        if (OldDispProp := CC.CropProp.CurrentDisplayProp?):
                            if (OldDispProp.IsValid[]):
                                OldDispProp.Dispose()
                        set CC.CropProp.CurrentDisplayProp = false

                        # ✅ HIDE THE PROP BUT DON'T DISPOSE YET
                        CC.Prop.Hide()
                        Sleep(0.5)

                        FixedTransform := FixTransform1(Spot.Location)
                        FixedTransformWithScale := transform{
                            Translation := FixedTransform.Translation,
                            Rotation := FixedTransform.Rotation,
                            Scale := FixedTransform.Scale
                        }

                        CC.Prop.Hide()
                        CC.Prop.Dispose()
                        set CC.CropProp.CurrentCropProp = false
                        if (FreshCropType := CC.CropProp.TheCropType?):
                            FreshResult := SpawnProp(FreshCropType.ReturnBlueprint(false, false, CC.CropProp.VariantName), FixedTransformWithScale.Translation, FixedTransformWithScale.Rotation)
                            if (FreshProp := FreshResult(0)?):
                                FreshProp.Show()
                                if (FreshProp.TeleportTo[FixedTransformWithScale]) {}
                                set Spot.IsOccupied = true
                                set Spot.PlacedCrop = option{CC.CropProp}
                                if (CropType := CC.CropProp.TheCropType?):
                                    SellValue := GetScaledSellPrice(CropType, CC.CropProp.VariantName)
                                    Spot.CollectButton.SetInteractionText(StringToMessage("Pick Up - Can Sell For ${SellValue}"))
                                    Spot.CollectButton.Enable()
                                    ShowSuccessHUD(Agent, "Placed {CropType.CropName} in final slot.")
                                Spot.PlacementButton.Disable()
                                set CC.CropProp.PlacedInFinalSpot = option{Spot}
                                set CC.CropProp.PlacedSpotIndex = SpotIdx
                                Print("DEBUG: ✓ PlacedSpotIndex set to {ToString(SpotIdx)} for crop {ToString(CC.CropProp.CropIdx)}")
                                set CC.CropProp.FinalSpotCropTypeIndex = CC.CropProp.TheCropTypeIndex
                                set CC.CropProp.PlacingAgent = option{Agent}
                                set CC.CropProp.CurrentCropProp = option{FreshProp}


                            # ✅ ADD THIS - DISABLE WATERING IMMEDIATELY
                            CC.CropProp.WateringButton.Disable()
                            if (CropSet1 := CC.CropProp.MyCropSet?):
                                CropSet1.CriticalHUD.Hide()
                                CropSet1.CriticalTimer.Reset()

                                CC.CropProp.HideCriticalForPlacer()
                            if (CropSet1 := CC.CropProp.MyCropSet?):
                                CropSet1.CriticalTimer.Reset()
                            if (Crit := CC.CropProp.CurrentCriticalProp?):
                                if (Crit.IsValid[]):
                                    Crit.Hide()
                                    Crit.Dispose()
                            set CC.CropProp.CurrentCriticalProp = false

                            # ✅ DISABLE COLLECT AT ORIGINAL LOCATION
                            CC.CropProp.CollectDevices.TriggerToCollect.Disable()
                            CC.CropProp.CollectDevices.ButtonToCollect.Disable()

                            # ✅ DISPOSE DISPLAY PROP FROM GROWING LOCATION
                            if (DispProp := CC.CropProp.CurrentDisplayProp?):
                                if (DispProp.IsValid[]):
                                    DispProp.Dispose()
                            set CC.CropProp.CurrentDisplayProp = false



                             # ✅ CANCEL GROWING TASKS - they're still running!
                            CC.CropProp.CancelEvent.Signal()
    
                            if (Manager := CC.CropProp.FarmManager?, FinalDisplaySettings := Manager.FinalSpotDisplaySettings?, CropType := CC.CropProp.TheCropType?):
                                Print("DEBUG: ALL CONDITIONS MET - Setting up income and static displays")
                                if (FinalDisplaySettings.ShowIncomeDisplay?):
                                    Print("DEBUG: ShowIncomeDisplay is TRUE")
                                    
                                    # ✅ UPDATE INCOME DISPLAY (pre-placed prop)
                                    if (Spot.FinalSpotIncomeDisplayProp.IsValid[]):
                                        AssignParameters2(CC.CropProp.IncomeMaterialInstance01, "0", FinalDisplaySettings.TextSettings, 1)
                                        AssignParameters2(CC.CropProp.IncomeMaterialInstance02, "Collect", FinalDisplaySettings.TextSettings, 2)
                                        AssignParameters2(CC.CropProp.IncomeMaterialInstance03, "", FinalDisplaySettings.TextSettings, 3)
                                        
                                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(CC.CropProp.IncomeMaterialInstance01, ?Index := 2)
                                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(CC.CropProp.IncomeMaterialInstance02, ?Index := 0)
                                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(CC.CropProp.IncomeMaterialInstance03, ?Index := 4)
                                        
                                        MaterialInstanceBlank : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
                                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 1)
                                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 3)
                                        
                                        Spot.FinalSpotIncomeDisplayProp.Show()
                                        Print("DEBUG: Income display updated and shown")
    
                                    Print("DEBUG: Attempting to spawn static display prop")
                                    FixedSpotTransform := FixTransform1(Spot.Location)
                                    Print("DEBUG: FixedSpotTransform.Translation = {FixedSpotTransform.Translation}")
                                    
                                    MinDisplayOffsetZ := 250.0 * FixedSpotTransform.Scale.Z
                                        EffectiveDisplayOffsetZ := if (FinalDisplaySettings.DisplayOffset.Z < MinDisplayOffsetZ) then MinDisplayOffsetZ else FinalDisplaySettings.DisplayOffset.Z
                                        DisplayPos := vector3{
                                            X := FixedSpotTransform.Translation.X + FinalDisplaySettings.DisplayOffset.X,
                                            Y := FixedSpotTransform.Translation.Y + FinalDisplaySettings.DisplayOffset.Y,
                                            Z := FixedSpotTransform.Translation.Z + EffectiveDisplayOffsetZ
                                        }
                                    DisplayRot := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
                                    Print("DEBUG: DisplayPos = {DisplayPos}")
                                    
                                    DisplayResult := SpawnProp(FinalDisplaySettings.DisplayPropAsset, DisplayPos, DisplayRot)
                                    
                                    if (DispProp := DisplayResult(0)?):
                                        Print("DEBUG: ✓ Static display prop spawned")
                                        set CC.CropProp.CurrentFinalSpotDisplayProp = option{DispProp}
                                        Print("DEBUG: ✓ Stored prop reference")
                                        set CC.CropProp.FinalSpotDisplayID = "finalspot_{CC.CropProp.CropIdx}_{GetRandomInt(1000,9999)}"
                                        Print("DEBUG: Prop initial location = {DispProp.GetTransform().Translation}")
                                        
                                        # ✅ TRY SHOWING IT FIRST BEFORE TELEPORT
                                        DispProp.Show()
                                        Print("DEBUG: ✓ Prop shown (before teleport)")
                                        
                                        FinalTransform := transform{
                                            Translation := DisplayPos,
                                            Rotation := DisplayRot,
                                            Scale := vector3{X := 2.0, Y := 2.0, Z := 2.0}
                                        }
                                        
                                        if (DispProp.TeleportTo[FinalTransform]):
                                            Print("DEBUG: ✓ Teleported to {DisplayPos}")
                                        else:
                                            Print("DEBUG: ✗ Teleport failed")
                                        
                                        Print("DEBUG: Prop location after teleport = {DispProp.GetTransform().Translation}")
                                        if (DispProp.IsValid[]):
                                            Print("DEBUG: ✓ Prop is valid")
                                        else:
                                            Print("DEBUG: ✗ Prop is NOT valid")
                                        
                                        # ✅ SET MATERIALS
                                        CC.CropProp.UpdateFinalSpotStaticInfo(DispProp)
                                        Print("DEBUG: ✓ Materials set")
                                    else:
                                        Print("DEBUG: ✗ Failed to spawn static display prop")


                                    # Hide critical prop if it exists
                                    if (CP := CC.CropProp.CurrentCriticalProp?):
                                        CP.Hide()
                                        CP.Dispose()
                                    set CC.CropProp.CurrentCriticalProp = false
                                    
                                    spawn{CC.CropProp.GenerateIncomeAtFinalSpot(Agent)}
                                    if (CropType1 := CC.CropProp.TheCropType?):
                                        CropType1.PlaceInFinalSpotAudioPlayer.Play(Agent)
                                        PlaceInFinalSpotCropAccolade.Award(Agent)

                                        # ✅ SPAWN VFX PROP AT FINAL SPOT
                                    if (CropType1 := CC.CropProp.TheCropType?):
                                        VFXPos := FixedSpotTransform.Translation + vector3{Z := 100.0}  # Adjust height as needed
                                        VFXResult := SpawnProp(CropType.PlaceInFinalSpotVFXAsset, VFXPos, FixedSpotTransform.Rotation)
                                        
                                        if (VFXProp := VFXResult(0)?):
                                            VFXProp.Show()
                                            spawn{DestroyVFXAfterDelay(VFXProp, CropType.PlaceInFinalSpotVFXDuration)}
                                    spawn{CC.CropProp.RefreshIncomeDisplay()}
                                    

                                    # ✅ ADD THIS - SAVE IMMEDIATELY AFTER PLACEMENT
                                    if (P := player[Agent]):
                                        if (Manager.SaveCropsOnCollection?):
                                            spawn{Manager.SavePlayerFarmStateDelayed(P)}
                                        # Clear hotbar slot and inventory since character is now earning at a spot
                                        if (HotbarMgr := Manager.HotbarManagerRef?):
                                            HotbarMgr.OnCharacterPlaced(P)


                            else:
                                Print("DEBUG: FAILED - One condition is false")

                                # ✅ RESET STATE SO NEW CROP CAN BE PLANTED AT GROWING LOCATION
                            #set CC.CropProp.IsPlaced = false
                            #set CC.CropProp.IsGrown = false
                            set CC.CropProp.CurrentWaterAmount = 0.0


                            # ✅ RE-ENABLE PLACEMENT BUTTON AT ORIGINAL LOCATION
                            if (PDevs := CC.CropProp.PlacementDevices?):
                                PDevs.TriggerToPlace.Enable()
                                PDevs.ButtonToPlace.Enable()
                                PDevs.ButtonToPlace.SetInteractionText(CC.CropProp.StringToMessage("Plant Your Seed"))

    DestroyVFXAfterDelay(VFXProp : creative_prop, Duration : float)<suspends> : void =
        Sleep(Duration)
        if (VFXProp.IsValid[]):
            VFXProp.Hide()
            VFXProp.Dispose()

    FollowPlayerWithCrop(Prop:creative_prop, Agent:agent, CropIndex:int)<suspends>:void =
        Print(">>> FollowPlayerWithCrop START - CropIndex: {CropIndex}")
        Print(">>> CarriedCrops count: {CarriedCrops.Length}")
        for (Carried : CarriedCrops):
            Print(">>> Carried crop idx: {Carried.CropProp.CropIdx}, agent match: {if (Carried.CarryingAgent = Agent) then "YES" else "NO"}")
        
        loop:
            var StillCarried : logic = false
            for (Carried : CarriedCrops):
                if (Carried.CropProp.CropIdx = CropIndex, Carried.CarryingAgent = Agent):
                    set StillCarried = true
            
            if (StillCarried = false):
                Print(">>> stopped carry prop - CropIndex: {CropIndex}, CarriedCrops count: {CarriedCrops.Length}")
                for (Carried : CarriedCrops):
                    Print(">>> Still in list: idx={Carried.CropProp.CropIdx}")
                break
            
            if (Character := Agent.GetFortCharacter[]):
                PlayerTransform := Character.GetTransform()
                NewPropPosition := PlayerTransform.Translation + vector3{X := 100.0, Y := 0.0, Z := 50.0}
                NewTransform := transform{
                    Translation := NewPropPosition,
                    Rotation := PlayerTransform.Rotation,
                    Scale := Prop.GetTransform().Scale
                }
                MoveResult := Prop.MoveTo(NewTransform, 0.1)
                if (MoveResult = move_to_result.DestinationReached):
                    Sleep(0.0)
                else:
                    # Some prop assets may return non-destination states while still movable.
                    # Keep following instead of stopping carry-follow entirely.
                    Sleep(0.0)
            else:
                break

    RestoreCrop(CropState : crop_state_data, LoadingPlayer : player)<suspends> : void =
        Print("=== RESTORE CROP START ===")
        Print("CropIndex: {CropState.CropIndex}, IsPlaced: {if (CropState.IsPlaced?) then "true" else "false"}, IsGrown: {if (CropState.IsGrown?) then "true" else "false"}")
        
        if:
            Crops := GetCropByIndex[CropState.CropIndex]
            Crop := Crops[0]
        then:
            set Crop.IsDead = CropState.IsDead
            
            if (CropTypeIdx := CropState.CropTypeIndex, CropTypeIdx >= 0):
                if (CropSet := Crop.MyCropSet?):
                    Pool := GetPoolForCropSet(CropSet)
                    if (CropTypeIdx < Pool.Length):
                        if (CropType := Pool[CropTypeIdx]):
                            set Crop.TheCropType = option{CropType}
                            set Crop.TheCropTypeIndex = CropTypeIdx
                            set Crop.VariantName = CropState.VariantName
                            Crop.RefreshFinalSpotStaticInfoIfPresent()
                            if (LoadAgent := agent[LoadingPlayer]):
                                NotifyCropDiscovered(LoadAgent, CropType, Crop.VariantName)
                            Print("DEBUG: Restored CropType: {CropType.CropName}")
                        else:
                            return
                    else:
                        return
                else:
                    return
            else:
                return
            
            if (CropSet := Crop.MyCropSet?):
                var ForcePlayerSpotSearch : logic = false
                if (Required := CropSet.RequiredClassIndex, Required >= 0):
                    if (PlayerClass := PlayerClassIndex[LoadingPlayer]):
                        if (PlayerClass <> Required):
                            Print("DEBUG: Class mismatch restore. Using player-scoped fallback spot search.")
                            set ForcePlayerSpotSearch = true
                    else:
                        Print("DEBUG: No player class assignment found yet. Using player-scoped fallback spot search.")
                if (CropSet.RequiresWatering?):
                    CurrentEpoch := GetSecondsSinceEpoch()
                    TimeSinceWater := CurrentEpoch - CropState.LastWateredEpoch
                    TimeUntilDeathSec := DurationToSeconds(CropSet.TimeUntilDeath)
                    CriticalTimeSec := DurationToSeconds(CropSet.CriticalTime)
                    
                    if (TimeSinceWater >= TimeUntilDeathSec - CriticalTimeSec):
                        set Crop.LastWateredTime = CurrentEpoch - (TimeUntilDeathSec - CriticalTimeSec)
                    else:
                        set Crop.LastWateredTime = CropState.LastWateredEpoch
                
                if (CropState.IsDead?):
                    if (PlacementDevs := Crop.PlacementDevices?):
                        PlacementDevs.TriggerToPlace.Enable()
                        PlacementDevs.ButtonToPlace.Enable()
                        PlacementDevs.ButtonToPlace.SetInteractionText(Crop.StringToMessage("Plant Your Seed"))
                    return
                
                # ✅ CHECK IF PLACED FIRST (could still be growing)
                if (not CropState.IsPlaced? and not CropState.WasInFinalSpot?):
                    return
                
                if (CropType := Crop.TheCropType?):
                    if (CropState.WasInFinalSpot?):
                        if (ForcePlayerSpotSearch?):
                            MaybeEmptySpot := GetFirstEmptyFinalSpotForPlayer(LoadingPlayer)
                            if (EmptySpot := MaybeEmptySpot?):
                                spawn{RestoreCropAtFinalSpot(Crop, EmptySpot, CropType, CropSet, LoadingPlayer, CropState.HeldAmount, CropState.LastOnlineEpoch, CropState.VariantName)}
                            else:
                                Print("DEBUG: NO EMPTY FINAL SPOTS IN PLAYER CLASS - Cannot restore")
                        # ✅ FINAL SPOT CROPS - Restore to saved spot index
                        else if (SavedSpotIdx := CropState.PlacedSpotIndex, SavedSpotIdx >= 0, SavedSpotIdx < CropSet.CropPlacementSpots.Length):
                            if (TargetSpot := CropSet.CropPlacementSpots[SavedSpotIdx]):
                                if (not TargetSpot.IsOccupied?):
                                    Print("DEBUG: RESTORING TO SAVED FINAL SPOT INDEX {SavedSpotIdx}")
                                    spawn{RestoreCropAtFinalSpot(Crop, TargetSpot, CropType, CropSet, LoadingPlayer, CropState.HeldAmount, CropState.LastOnlineEpoch, CropState.VariantName)}
                                else:
                                    Print("DEBUG: SAVED SPOT {SavedSpotIdx} IS OCCUPIED - Finding first empty spot")
                                    MaybeEmptySpot := GetFirstEmptyFinalSpotForPlayer(LoadingPlayer)
                                    if (EmptySpot := MaybeEmptySpot?):
                                        spawn{RestoreCropAtFinalSpot(Crop, EmptySpot, CropType, CropSet, LoadingPlayer, CropState.HeldAmount, CropState.LastOnlineEpoch, CropState.VariantName)}
                                    else:
                                        Print("DEBUG: NO EMPTY FINAL SPOTS - Cannot restore")
                            else:
                                Print("DEBUG: INVALID SPOT AT INDEX {SavedSpotIdx}")
                        else:
                            Print("DEBUG: INVALID SAVED SPOT INDEX {CropState.PlacedSpotIndex} - Finding first empty")
                            MaybeEmptySpot := GetFirstEmptyFinalSpotForPlayer(LoadingPlayer)
                            if (EmptySpot := MaybeEmptySpot?):
                                spawn{RestoreCropAtFinalSpot(Crop, EmptySpot, CropType, CropSet, LoadingPlayer, CropState.HeldAmount, CropState.LastOnlineEpoch, CropState.VariantName)}
                    else:
                        # ✅ GROWING LOCATION CROPS
                        Print("DEBUG: RESTORING TO GROWING LOCATION")
                        spawn{RestoreCropAtGrowingLocation(Crop, CropType, CropSet)}

    GetFirstEmptyFinalSpot() : ?crop_placement_spot =
        for (CropSet : CropSets):
            for (Spot : CropSet.CropPlacementSpots):
                if (not Spot.IsOccupied?):
                    return option{Spot}
        return false

    GetFirstEmptyFinalSpotForPlayer(LoadingPlayer : player) : ?crop_placement_spot =
        var TargetClass : int = -1
        if (PlayerClass := PlayerClassIndex[LoadingPlayer]):
            set TargetClass = PlayerClass
        for (CropSet : CropSets):
            var AllowSet : logic = true
            if (CropSet.RequiredClassIndex >= 0):
                if (TargetClass < 0 or CropSet.RequiredClassIndex <> TargetClass):
                    set AllowSet = false
            if (AllowSet?):
                for (Spot : CropSet.CropPlacementSpots):
                    if (not Spot.IsOccupied?):
                        return option{Spot}
        return false

    
    FindSpotIndexInCropSet(Spot : crop_placement_spot, CropSet : TD_CropSet) : int =
        SpotLocation := Spot.Location.Translation
        for (idx -> CheckSpot : CropSet.CropPlacementSpots):
            CheckLocation := CheckSpot.Location.Translation
            if (Distance(SpotLocation, CheckLocation) < 1.0):
                return idx
        return -1

    RestoreCropAtFinalSpot(Crop : TD_Crop, Spot : crop_placement_spot, CropType : TD_CropType, CropSet : TD_CropSet, LoadingPlayer : player, SavedHeldAmount : float, LastOnlineEpoch : float, SavedVariantName : string)<suspends> : void =
        Print(">>> RESTORING TO FINAL SPOT")
        
        set Spot.IsOccupied = true
        set Spot.PlacedCrop = option{Crop}
        set Crop.VariantName = SavedVariantName
        set Crop.FinalSpotCropTypeIndex = Crop.TheCropTypeIndex
        
        # Calculate offline income
        if (Manager := Crop.FarmManager?):
            CurrentTime := GetSecondsSinceEpoch()
            TimeDifference := CurrentTime - LastOnlineEpoch
            
            var OfflineIncome : float = 0.0
            for (Reward : CropType.IncomePerSecond):
                ScaledIncome := Manager.ScaleValueByVariant(Reward.Amount, Crop.VariantName)
                set OfflineIncome += (ScaledIncome * TimeDifference * Manager.OfflineIncomeMultiplier)

            set Spot.HeldAmount = SavedHeldAmount + OfflineIncome
            Print(">>> Offline income calculated: {OfflineIncome} over {TimeDifference} seconds (Total: {Spot.HeldAmount})")
        else:
            set Spot.HeldAmount = SavedHeldAmount
        
        Spot.PlacementButton.Disable()
        
        set Crop.PlacedInFinalSpot = option{Spot}
        set Crop.PlacedSpotIndex = FindSpotIndexInCropSet(Spot, CropSet)
        
        set Crop.PlacingAgent = false
        
        if (PlacementDevs := Crop.PlacementDevices?):
            PlacementDevs.TriggerToPlace.Enable()
            PlacementDevs.ButtonToPlace.Enable()
            PlacementDevs.ButtonToPlace.SetInteractionText(Crop.StringToMessage("Plant Your Seed"))
        
        Crop.CollectDevices.TriggerToCollect.Disable()
        Crop.CollectDevices.ButtonToCollect.Disable()
        Crop.CancelEvent.Signal()
        Crop.HideCriticalForPlacer()
        
        FixedSpotTransform := FixTransform1(Spot.Location)
        
        if (Manager := Crop.FarmManager?, FinalDisplaySettings := Manager.FinalSpotDisplaySettings?):
            # Spawn crop prop
            IdleResult := SpawnProp(CropType.ReturnBlueprint(false, false, Crop.VariantName), FixedSpotTransform.Translation, FixedSpotTransform.Rotation)
            if (IdleProp := IdleResult(0)?):
                set Crop.CurrentCropProp = option{IdleProp}
                IdleProp.Show()
            
            set Crop.CurrentReadyProp = false
            
            # Spawn static display prop
            MinDisplayOffsetZ := 250.0 * FixedSpotTransform.Scale.Z
                EffectiveDisplayOffsetZ := if (FinalDisplaySettings.DisplayOffset.Z < MinDisplayOffsetZ) then MinDisplayOffsetZ else FinalDisplaySettings.DisplayOffset.Z
                DisplayPos := vector3{
                    X := FixedSpotTransform.Translation.X + FinalDisplaySettings.DisplayOffset.X,
                    Y := FixedSpotTransform.Translation.Y + FinalDisplaySettings.DisplayOffset.Y,
                    Z := FixedSpotTransform.Translation.Z + EffectiveDisplayOffsetZ
                }
            DisplayRot := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
            DisplayResult := SpawnProp(FinalDisplaySettings.DisplayPropAsset, DisplayPos, DisplayRot)
            
            if (DispProp := DisplayResult(0)?):
                set Crop.CurrentFinalSpotDisplayProp = option{DispProp}
                FinalDispTransform := transform{
                    Translation := DisplayPos,
                    Rotation := DisplayRot,
                    Scale := vector3{X := 2.0, Y := 2.0, Z := 2.0}
                }
                if (DispProp.TeleportTo[FinalDispTransform]) {}
                DispProp.Show()
                set Crop.FinalSpotDisplayID = "finalspot_{Crop.CropIdx}_{GetRandomInt(1000,9999)}"
                Crop.UpdateFinalSpotStaticInfo(DispProp)
                Print(">>> Display prop set up with text_display_manager")
            
            # ✅ Setup income display on pre-placed prop with saved amount
            if (Spot.FinalSpotIncomeDisplayProp.IsValid[]):
                Print(">>> Setting up pre-placed income display prop with amount: {Spot.HeldAmount}")
                
                # Show the current held amount (saved + offline income)
                if (HeldInt := Int[Spot.HeldAmount]):
                    AssignParameters2(Crop.IncomeMaterialInstance01, "${HeldInt}", FinalDisplaySettings.TextSettings, 1)
                else:
                    AssignParameters2(Crop.IncomeMaterialInstance01, "$0", FinalDisplaySettings.TextSettings, 1)
                
                AssignParameters2(Crop.IncomeMaterialInstance02, "Collect", FinalDisplaySettings.TextSettings, 2)
                AssignParameters2(Crop.IncomeMaterialInstance03, "", FinalDisplaySettings.TextSettings, 3)
    
                Spot.FinalSpotIncomeDisplayProp.SetMaterial(Crop.IncomeMaterialInstance01, ?Index := 2)
                Spot.FinalSpotIncomeDisplayProp.SetMaterial(Crop.IncomeMaterialInstance02, ?Index := 0)
                Spot.FinalSpotIncomeDisplayProp.SetMaterial(Crop.IncomeMaterialInstance03, ?Index := 4)
                
                MaterialInstanceBlank : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
                Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 1)
                Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 3)
    
                Spot.FinalSpotIncomeDisplayProp.Show()
                Print(">>> Income display prop shown with offline earnings")
    
            # ✅ ENABLE COLLECT BUTTON
            SellValue := GetScaledSellPrice(CropType, Crop.VariantName)
            Spot.CollectButton.SetInteractionText(StringToMessage("Pick Up - Can Sell For ${SellValue}"))
            Spot.CollectButton.Enable()

            # Start generating income (will continue from offline amount)
            if (LoadingPlayer.IsActive[]):
                if (Agent := agent[LoadingPlayer]):
                    set Crop.PlacingAgent = option{Agent}
                    set Crop.PlacingPlayer = option{LoadingPlayer}
                    Print(">>> Starting income generation - Starting with offline income: {Spot.HeldAmount}")
                    spawn{Crop.GenerateIncomeAtFinalSpot(Agent)}
                    spawn{Crop.RefreshIncomeDisplay()}
    
    RestoreCropAtGrowingLocation(Crop : TD_Crop, CropType : TD_CropType, CropSet : TD_CropSet)<suspends> : void =
        Print(">>> RESTORING TO GROWING LOCATION")
        
        set Crop.IsPlaced = true
        set Crop.IsGrown = false
        set Crop.TheCropType = option{CropType}
        set Crop.CurrentWaterAmount = 100.0
        set Crop.LastWateredTime = GetSecondsSinceEpoch()
        set Crop.GrowthStartTime = GetSecondsSinceEpoch()
        
        FixedTransform := FixTransform1(Crop.Location)
        
        GrowResult := SpawnProp(CropType.ReturnBlueprint(false, false, Crop.VariantName), FixedTransform.Translation, FixedTransform.Rotation)
        if (GrowProp := GrowResult(0)?):
            set Crop.CurrentCropProp = option{GrowProp}
            if (GrowProp.TeleportTo[transform{
                Translation := FixedTransform.Translation,
                Rotation := FixedTransform.Rotation,
                Scale := FixedTransform.Scale
            }]) {}
            GrowProp.Show()
            Print(">>> Growing prop spawned")
        
        set Crop.CurrentReadyProp = false
        
        Crop.CollectDevices.TriggerToCollect.Disable()
        Crop.CollectDevices.ButtonToCollect.Disable()
        
        if (PlacementDevs := Crop.PlacementDevices?):
            PlacementDevs.TriggerToPlace.Disable()
            PlacementDevs.ButtonToPlace.Disable()
        
        if (Manager := Crop.FarmManager?, DisplaySettings := Manager.CropDisplaySettings?):
            if (DisplaySettings.ShowCropInfo?):
                EffectiveOffsetZ := if (DisplaySettings.DisplayOffset.Z < 250.0) then 250.0 else DisplaySettings.DisplayOffset.Z
                DisplayPos := vector3{
                    X := FixedTransform.Translation.X + DisplaySettings.DisplayOffset.X,
                    Y := FixedTransform.Translation.Y + DisplaySettings.DisplayOffset.Y,
                    Z := FixedTransform.Translation.Z + EffectiveOffsetZ
                }
                DisplayRot := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
                DisplayResult := SpawnProp(DisplaySettings.DisplayPropAsset, DisplayPos, DisplayRot)
                
                if (DispProp := DisplayResult(0)?):
                    set Crop.CurrentDisplayProp = option{DispProp}
                    FinalDispTransform := transform{
                        Translation := DisplayPos,
                        Rotation := DisplayRot,
                        Scale := vector3{X := 2.0, Y := 2.0, Z := 2.0}
                    }
                    if (DispProp.TeleportTo[FinalDispTransform]) {}
                    DispProp.Show()
                    
                    # ✅ FIRST LOOP - SET ALL TEXT
                    set Crop.GrowDisplayID = "grow_{Crop.CropIdx}_{GetRandomInt(1000,9999)}"
                    Texts := BuildCropDisplayTexts(CropType, DisplaySettings, Crop.VariantName)
                    RowCount := DisplaySettings.InfoLines.Length
                    var Fonts : [int]DynamicTextMaterial.text_display_manager.font_type = map{}
                    for (Index := 0..DisplaySettings.RowsFontType.Length - 1):
                        if (FontType := DisplaySettings.RowsFontType[Index], set Fonts[Index] = FontType) {}
                    TextDisplayManager.SetPropText(DispProp, Crop.GrowDisplayID, Texts, option{Fonts}, option{RowCount})
                    ApplyCropDisplayStyle(Crop.GrowDisplayID, CropType, DisplaySettings, Crop.VariantName)

                    Print(">>> Display prop set up with text_display_manager")
        
        spawn{Crop.HandleGrowAnimation()}
        spawn{Crop.HandleCropTimer()}
        spawn{Crop.UpdateDisplayInfo()}
        spawn{Crop.FollowCropWithDisplay()}
        
        Print(">>> Crop fully restored at growing location")
                            

    GetCropByIndex(Idx : int)<decides><transacts> : []TD_Crop =
        for:
            CS : CropSets
            C : CS.Crops
            C.CropIdx = Idx
        do:
            C

    GetFirstAvailableCropForType(CropName : string)<decides><transacts> : TD_Crop =
        Crops := for:
            CS : CropSets
            C : CS.Crops
            not C.IsPlaced?
            not C.PlacedInFinalSpot?
        do:
            C
        Crops[0]
 
    AddPlayerToFarm(MAgent : ?agent) : void =
        if (Agent := MAgent?, Player := player[Agent]):
            if (not Player.IsActive[]):  # ← ADD THIS
                return
            if (not FarmAddedPlayers.Find[Player]):
                set FarmAddedPlayers += array{Player}
    
    ResetAllCrops(MAgent : ?agent) : void =
        for (CS : CropSets):
            spawn{CS.ResetCrops()}
        set FarmAddedPlayers = array{}

        HideAllIncomeDisplays()
        
        # ✅ CLEAR PERSISTENCE FOR ALL PLAYERS
        for (Player : GetPlayspace().GetPlayers()):
            if (PersistMgr := PersistenceManager?):
                PersistMgr.ClearAllCropStates(Player)
 
# ====================================================================================================
# CROP CLASS
# ====================================================================================================
 
TT_FM_Crop_CollectDevices<localizes>:message = "Controls how crops are able to be collected."
TT_FM_Crop_CropProp<localizes>:message = "The actual prop of the crop that will grow."
TT_FM_Crop_CropReadyProp<localizes>:message = "A prop that will appear when the crop is ready to be collected."
TT_FM_Crop_PlacementDevices<localizes>:message = "If enabled, the crop must be placed before it grows. Introduces different options for how a crop is placed."
TT_FM_Crop_OverrideCropType<localizes>:message = "If set, this crop will use the crop type with this name instead of the one assigned by the crop set."
 
TD_Crop := class<concrete>:
    var CropIdx : int = 0
    var FarmManager : ?TD_Farm_Manager = false
    var TheCropType : ?TD_CropType = false
    var TheCropTypeIndex : int = -1  # ✅ ADD THIS - track which type
    var PlacedSpotIndex : int = -1  # ✅ ADD THIS - track which spot
    var FinalSpotCropTypeIndex : int = -1  # ✅ ADDED - tracks type at final spot
    var IsGrown : logic = false
    var IsPlaced : logic = false
    var GrowthStartTime : float = 0.0
    var LastWateredTime : float = 0.0
    var IsDead : logic = false
    var MyCropSet : ?TD_CropSet = false
    var CurrentCropProp : ?creative_prop = false
    var CurrentReadyProp : ?creative_prop = false
    var CurrentDisplayProp : ?creative_prop = false
    var GrowDisplayID : string = ""
    var FinalSpotDisplayID : string = ""
    var VariantName : string = ""
    var CurrentFinalSpotDisplayProp : ?creative_prop = false
    var PlacedInFinalSpot : ?crop_placement_spot = false
    var CurrentCriticalProp : ?creative_prop = false  # ✅ NEW - for critical prop
    var PlacingAgent : ?agent = false
    var CurrentWaterAmount : float = 0.0  # ✅ ADD THIS
    var PlacingPlayer : ?player = false
    var LastNeedsWaterWarningEpoch : float = 0.0


    
    
    # ✅ ONLY ONE MATERIAL FOR INCOME TEXT UPDATES
    var IncomeMaterialInstance01 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters2 = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters2{}
    var IncomeMaterialInstance02 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters2 = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters2{}
    var IncomeMaterialInstance03 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters2 = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters2{}
    
    CropPlacedEvent : event() = event(){}
    CancelEvent : event() = event(){}
    
    @editable OverrideWithName : logic = false
    
    @editable
    Location : transform = transform{}

    @editable
    WateringButton : button_device = button_device{}
    
    @editable
    CollectDevices : TD_CollectDevice = TD_CollectDevice{}
    
    @editable
    PlacementDevices : ?TD_PlacementDevice = false
    
    StringToMessage<localizes>(InString : string) : message = "{InString}"

    var CurrentFinalSpotIncomeProp : ?creative_prop = false  # ✅ NEW - separate income display

    # Add these methods to TD_Crop
    ShowCriticalForPlacer() : void =
        if (CropSet := MyCropSet?):
            if (P := PlacingPlayer?):
                CropSet.CriticalHUD.Show(P)
                CropSet.CriticalTimer.Start()

    HideCriticalForPlacer() : void =
        if (CropSet := MyCropSet?):
            if (P := PlacingPlayer?):
                CropSet.CriticalHUD.Hide(P)
                CropSet.CriticalTimer.Reset()

    OnWateringButtonPressed(Agent : agent) : void =
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
        if (CropSet := MyCropSet?):
            CropSet.OnWateringButtonPressed(Agent, Self)  # ✅ PASS THE CROP (Self)

    SetInitialIncomeDisplay()<suspends> : void =
        if (Manager := FarmManager?, FinalDisplaySettings := Manager.FinalSpotDisplaySettings?, Spot := PlacedInFinalSpot?):
            var LineText : string = "0"
            if (CropType := TheCropType?):
                if (CropType.IncomePerSecond.Length > 0):
                    if (FirstReward := CropType.IncomePerSecond[0]):
                        set LineText = "0"
            
            # ✅ SET INITIAL TEXT IMMEDIATELY
            AssignParameters2(IncomeMaterialInstance01, LineText, FinalDisplaySettings.TextSettings, 1)
            Spot.FinalSpotIncomeDisplayProp.SetMaterial(IncomeMaterialInstance01, ?Index := 2)

    UpdateFinalSpotStaticInfo(DispProp : creative_prop) : void =
        if (CropType := TheCropType?, Manager := FarmManager?, FinalDisplaySettings := Manager.FinalSpotDisplaySettings?):
            Texts := Manager.BuildFinalSpotDisplayTexts(CropType, FinalDisplaySettings, VariantName)
            RowCount := FinalDisplaySettings.InfoLines.Length
            var Fonts : [int]DynamicTextMaterial.text_display_manager.font_type = map{}
            for (Index := 0..FinalDisplaySettings.RowsFontType.Length - 1):
                if (FontType := FinalDisplaySettings.RowsFontType[Index], set Fonts[Index] = FontType) {}
            Manager.TextDisplayManager.SetPropText(DispProp, FinalSpotDisplayID, Texts, option{Fonts}, option{RowCount})
            Manager.ApplyFinalSpotDisplayStyle(FinalSpotDisplayID, CropType, FinalDisplaySettings, VariantName)

    RefreshFinalSpotStaticInfoIfPresent() : void =
        if (DispProp := CurrentFinalSpotDisplayProp?):
            if (DispProp.IsValid[]):
                UpdateFinalSpotStaticInfo(DispProp)
                
    FollowCropWithReadyProp()<suspends> : void =
        ReadyRot := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
        loop:
            if (RP := CurrentReadyProp?):
                if (not RP.IsValid[]):
                    break
                if (CP := CurrentCropProp?):
                    if (not CP.IsValid[]):
                        break
                    RP.MoveTo(CP.GetTransform().Translation + vector3{Z := 300.0}, ReadyRot, 0.1)
                else:
                    break
            else:
                break
            Sleep(0.1)

    FollowCropWithCriticalProp()<suspends> : void =
        CriticalRot := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
        loop:
            if (CP := CurrentCriticalProp?):
                if (not CP.IsValid[]):
                    break
                if (CropProp := CurrentCropProp?):
                    if (not CropProp.IsValid[]):
                        break
                    CP.MoveTo(CropProp.GetTransform().Translation + vector3{Z := 375.0}, CriticalRot, 0.1)
                else:
                    break
            else:
                break
            Sleep(0.1)
    
    # In RefreshIncomeDisplay() - REWRITE to start immediately
    

    RefreshIncomeDisplayDelayed()<suspends> : void =
        Sleep(0.1)
        spawn{RefreshIncomeDisplay()}

    RefreshIncomeDisplay()<suspends> : void =
        if (Manager := FarmManager?, FinalDisplaySettings := Manager.FinalSpotDisplaySettings?, Spot := PlacedInFinalSpot?):
            DispProp := Spot.FinalSpotIncomeDisplayProp
            
            if (not DispProp.IsValid[]):
                return
            
            # ✅ SET MATERIAL ONCE HERE, OUTSIDE THE LOOP
            DispProp.SetMaterial(IncomeMaterialInstance01, ?Index := 2)
            DispProp.SetMaterial(IncomeMaterialInstance02, ?Index := 0)
            DispProp.SetMaterial(IncomeMaterialInstance03, ?Index := 4)
            
            loop:
                if (not PlacedInFinalSpot?):
                    break
                if (not DispProp.IsValid[]):
                    break
                
                var LineText : string = "0"
                if (CropType := TheCropType?):
                    if (CropType.IncomePerSecond.Length > 0):
                        if (FirstReward := CropType.IncomePerSecond[0]):
                            if (HeldInt := Int[Spot.HeldAmount]):
                                set LineText = "{HeldInt}"
                            else:
                                set LineText = "0"
                
                # ✅ ONLY AssignParameters2 IN THE LOOP - no SetMaterial
                AssignParameters2(IncomeMaterialInstance01, "${LineText}", FinalDisplaySettings.TextSettings, 1)
                AssignParameters2(IncomeMaterialInstance02, "Collect", FinalDisplaySettings.TextSettings, 2)
                AssignParameters2(IncomeMaterialInstance03, "", FinalDisplaySettings.TextSettings, 3)
                
                Sleep(0.1)
        
                                

    GenerateIncomeAtFinalSpot(Agent:agent)<suspends>:void =
        if (CropType := TheCropType?, Manager := FarmManager?, Spot := PlacedInFinalSpot?):
            spawn{RefreshIncomeDisplay()}  # ✅ MOVE HERE - only spawn once
            
            loop:
                Sleep(1.0)
                
                for (Reward : CropType.IncomePerSecond):
                    ScaledIncome := Manager.ScaleValueByVariant(Reward.Amount, VariantName)
                    set Spot.HeldAmount += (ScaledIncome * 1.0)


    # ✅ NEW - Watering function
    WaterCrop(Agent : agent) : void =
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
        if (not IsDead?):
            if (CropSet := MyCropSet?):
                set CurrentWaterAmount += 10.0
                if (CurrentWaterAmount > 100.0):
                    set CurrentWaterAmount = 100.0
                set LastNeedsWaterWarningEpoch = 0.0

                HideCriticalForPlacer()

                if (IsGrown?):
                    CollectDevices.TriggerToCollect.Enable()
                    CollectDevices.ButtonToCollect.Enable()
                    CollectDevices.ButtonToCollect.SetInteractionText(StringToMessage("Collect Crop"))
    
                if (CritProp := CurrentCriticalProp?):
                    if (CritProp.IsValid[]):
                        CritProp.Hide()
                        CritProp.Dispose()
                    set CurrentCriticalProp = false

    InitializeCrop() : void =
        Print(">>> INITIALIZECROP called for crop {CropIdx}")
        CollectDevices.TriggerToCollect.TriggeredEvent.Subscribe(CollectCrop)
        CollectDevices.ButtonToCollect.InteractedWithEvent.Subscribe(CollectCropButton)
        CollectDevices.TriggerToCollect.Disable()
        CollectDevices.ButtonToCollect.Disable()
        
        if (PlacementDevs := PlacementDevices?):
            Print(">>> PlacementDevices found - subscribing buttons")
            PlacementDevs.TriggerToPlace.Disable()
            PlacementDevs.ButtonToPlace.Disable()
            PlacementDevs.TriggerToPlace.TriggeredEvent.Subscribe(PlaceCropTrigger)
            PlacementDevs.ButtonToPlace.InteractedWithEvent.Subscribe(PlaceCrop)
        else:
            Print(">>> NO PLACEMENTDEVICES - buttons NOT subscribed!")

        # ✅ SUBSCRIBE TO WATER FILL AND WATERING BUTTONS
        if (CropSet := MyCropSet?):
            if (CropSet.RequiresWatering?):
                WateringButton.InteractedWithEvent.Subscribe(OnWateringButtonPressed)
                WateringButton.Disable()
                if (Manager := FarmManager?):
                    WateringButton.SetInteractionText(StringToMessage(Manager.BuildWaterButtonText(CropSet, TheCropType, VariantName)))
                else:
                    WateringButton.SetInteractionText(StringToMessage("Water Brainrot!"))

    PlaceCropTrigger(MAgent : ?agent) : void = 
        if (Agent := MAgent?):
            PlaceCrop(Agent)

    PlaceCrop(Agent : agent) : void =
        Print(">>> PLACECROP CALLED on crop {CropIdx}")
        if (Player := player[Agent]):
            Print(">>> Player found")
            if (not Player.IsActive[]):
                Print(">>> Player not active - returning")
                return
            Print(">>> IsGrown: {if (IsGrown?) then "true" else "false"}")
            Print(">>> IsPlaced: {if (IsPlaced?) then "true" else "false"}")
            Print(">>> FarmManager: {if (FarmManager?) then "SET" else "FALSE"}")
            Print(">>> EconomyManager: {if (FarmManager?, Manager := FarmManager?, Manager.EconomyManager?) then "SET" else "FALSE"}")
            Print(">>> MyCropSet: {if (MyCropSet?) then "SET" else "FALSE"}")
            if:
                not IsGrown?
                not IsPlaced?
                Manager := FarmManager?
                EconManager := Manager.EconomyManager?
                CropSet := MyCropSet?
            then:
                Print(">>> ALL CONDITIONS PASSED")

                # ✅ EXPIRED CROPS MUST BE ABLE TO START A FRESH PLANT FLOW
                if (IsDead?):
                    set IsDead = false
                    set IsGrown = false
                    set TheCropType = false
                    set TheCropTypeIndex = -1
                    set CurrentWaterAmount = 0.0

                if (not PlacedInFinalSpot?):  # ← Only do this if NOT at final spot
                    CancelEvent.Signal()
                    set CurrentWaterAmount = 0.0
                    set IsGrown = false
                    set IsPlaced = false
                    set TheCropType = false
                    set TheCropTypeIndex = -1


                CollectDevices.TriggerToCollect.Disable()
                CollectDevices.ButtonToCollect.Disable()
                
                # Check if player is authorized AND matches crop's class requirement
                var IsAuthorized : logic = true
                if (Manager.AddPlayerTrigger?):
                    set IsAuthorized = if (Manager.FarmAddedPlayers.Find[Player]) then true else false
                
                # Check class index match
                if (IsAuthorized?):
                    if (CropSet.RequiredClassIndex >= 0):
                        if (PlayerClass := Manager.PlayerClassIndex[Player]):
                            if (PlayerClass <> CropSet.RequiredClassIndex):
                                set IsAuthorized = false
                
                if (IsAuthorized?):
                    # ✅ SHOW SEED SELECTION UI INSTEAD OF AUTO-PLANT
                    spawn{Manager.ShowSeedSelectionUI(Agent, CropSet, Self)}
 
    AutoSelectAndPlantCrop(Agent : agent, EconManager : economy_manager, CropSet : TD_CropSet)<suspends> : void =
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
            if (Manager := FarmManager?):
                var Pool : []TD_CropType = CropSet.SharedCropPool
                if (Manager.GlobalSharedCropPool.Length > 0):
                    set Pool = Manager.GlobalSharedCropPool

                var SelectedCropType : ?TD_CropType = false
                
                # PRIORITY 1: specific seeds
                for (CropType : Pool):
                    if (CropType.IsSpecificSeed?):
                        SeedName := "{CropType.CropName} Seed"
                        SeedCount := EconManager.GetCurrencyAmount(P, SeedName)
                        if (SeedCount > 0):
                            set SelectedCropType = option{CropType}
                            EconManager.AddCurrency(P, SeedName, -1)
                
                # PRIORITY 2: rarity seeds
                if (not SelectedCropType?):
                    var AvailableRarities : []string = array{}

                    for (CropType : Pool):
                        if (not CropType.IsSpecificSeed?):
                            CropRarStr := GetRarityString(CropType.SeedRarity)
                            SeedName := "{CropRarStr} Seed"

                    if (AvailableRarities.Length > 0):
                        RandomRarityIdx := GetRandomInt(0, AvailableRarities.Length - 1)
                        if (ChosenRarity := AvailableRarities[RandomRarityIdx]):
                            var RarityCrops : []TD_CropType = array{}
                            for (CropType : Pool):
                                CropRarStr2 := GetRarityString(CropType.SeedRarity)
                                if (CropRarStr2 = ChosenRarity, not CropType.IsSpecificSeed?):
                                    set RarityCrops += array{CropType}
                            
                            if (RarityCrops.Length > 0):
                                set SelectedCropType = Manager.GetCostWeightedRandomCrop(RarityCrops)
                                SeedName := "{ChosenRarity} Seed"
                                EconManager.AddCurrency(P, SeedName, -1)
                
                if (SelectedType := SelectedCropType?):
                    Sleep(0.1)
                    spawn{PlantSelectedCrop(Agent, SelectedType)}
                else:
                    Print("No seeds available to plant!")
                    Manager.ShowFailureHUD(Agent, "No seeds available to plant!")

    PlantSelectedCrop(Agent : agent, SelectedCropType : TD_CropType)<suspends> : void =
        if (Player := player[Agent]):
            if (not Player.IsActive[]):
                return
        if:
            Manager := FarmManager?
            Player := player[Agent]
            EconManager := Manager.EconomyManager?
            PlacementDevs := PlacementDevices?
            CropSet := MyCropSet?
        then:
            set TheCropType = option{SelectedCropType}
            if (VariantName = ""):
                set VariantName = Manager.GetWeightedVariantName()
            set PlacingAgent = option{Agent}
            if (P := player[Agent]):
                if (P.IsActive[]):
                    set PlacingPlayer = option{P}
            
            var Pool : []TD_CropType = CropSet.SharedCropPool
            if (Manager.GlobalSharedCropPool.Length > 0):
                set Pool = Manager.GlobalSharedCropPool

            for (TypeIdx -> CT : Pool):
                if (CT.CropName = SelectedCropType.CropName):
                    set TheCropTypeIndex = TypeIdx
            
            # Handle RequirePlacement optionally
            if (PlacementSettings := SelectedCropType.RequirePlacement?):
                PlacementSettings.CropPlacedTrigger.Trigger(Agent)
                if (NewText := PlacementSettings.SetButtonCollectText?):
                    CollectDevices.ButtonToCollect.SetInteractionText(StringToMessage(NewText))
            
            PlacementDevs.TriggerToPlace.Disable()
            PlacementDevs.ButtonToPlace.Disable()
            set IsPlaced = true
            
            if (CropType := TheCropType?):
                CropType.PlantAudioPlayer.Play(Agent)
                Manager.PlantCropAccolade.Award(Agent)
                PopupVariant := if (VariantName = "") then "None" else VariantName
                Manager.ShowSuccessHUD(Agent, "Planted {CropType.CropName} ({PopupVariant})")
            CropPlacedEvent.Signal()
            
            if (Manager.SaveCropsOnCollection?):
                spawn{Manager.SavePlayerFarmStateDelayed(Player)}
            
            spawn{SpawnCropProp()}
            Print(">>> Crop planted successfully!")
 
    SpawnCropProp()<suspends> : void =
        if (CropType := TheCropType?, Manager := FarmManager?):
            FixedTransform := FixTransform1(Location)
            
            SmallTransform := transform{
                Translation := FixedTransform.Translation,
                Rotation := FixedTransform.Rotation,
                Scale := vector3{X := 0.01, Y := 0.01, Z := 0.01}
            }
            
            GrowResult := SpawnProp(CropType.ReturnBlueprint(false, false, VariantName), SmallTransform.Translation, SmallTransform.Rotation)
            if (GrowProp := GrowResult(0)?):
                set CurrentCropProp = option{GrowProp}
                if (GrowProp.TeleportTo[SmallTransform]) {}
                Sleep(0.05)
                GrowProp.Show()
    
                set CurrentWaterAmount = 100.0
                set IsDead = false
    
                if (CropSet := MyCropSet?):
                    if (CropSet.RequiresWatering?):
                        WateringButton.Enable()
                        if (Manager1 := FarmManager?):
                            WateringButton.SetInteractionText(StringToMessage(Manager1.BuildWaterButtonText(CropSet, TheCropType, VariantName)))
                        else:
                            WateringButton.SetInteractionText(StringToMessage("Water Crop"))

                if (DisplaySettings := Manager.CropDisplaySettings?):
                    if (DisplaySettings.ShowCropInfo?):
                        EffectiveOffsetZ := if (DisplaySettings.DisplayOffset.Z < 250.0) then 250.0 else DisplaySettings.DisplayOffset.Z
                        DisplayPos := vector3{
                            X := FixedTransform.Translation.X + DisplaySettings.DisplayOffset.X,
                            Y := FixedTransform.Translation.Y + DisplaySettings.DisplayOffset.Y,
                            Z := FixedTransform.Translation.Z + EffectiveOffsetZ
                        }
                        DisplayRot := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
                        DisplayResult := SpawnProp(DisplaySettings.DisplayPropAsset, DisplayPos, DisplayRot)
                        if (DispProp := DisplayResult(0)?):
                            set CurrentDisplayProp = option{DispProp}
                            if (DispProp.TeleportTo[transform{Translation := DisplayPos, Rotation := DisplayRot, Scale := vector3{X := 2.0, Y := 2.0, Z := 2.0}}]) {}
                            
                            set GrowDisplayID = "grow_{CropIdx}_{GetRandomInt(1000,9999)}"
                            Texts := Manager.BuildCropDisplayTexts(CropType, DisplaySettings, VariantName)
                            RowCount := DisplaySettings.InfoLines.Length
                            var Fonts : [int]DynamicTextMaterial.text_display_manager.font_type = map{}
                            for (Index := 0..DisplaySettings.RowsFontType.Length - 1):
                                if (FontType := DisplaySettings.RowsFontType[Index], set Fonts[Index] = FontType) {}
                            Manager.TextDisplayManager.SetPropText(DispProp, GrowDisplayID, Texts, option{Fonts}, option{RowCount})
                            Manager.ApplyCropDisplayStyle(GrowDisplayID, CropType, DisplaySettings, VariantName)
                            
                            DispProp.Show()
                            set LastWateredTime = GetSecondsSinceEpoch()
                            spawn{UpdateDisplayInfo()}
                            spawn{FollowCropWithDisplay()}
                
                spawn{HandleGrowAnimation()}
                spawn{HandleCropTimer()}
 
    EnableCrop()<suspends> : void =
        if (PlacementDevs := PlacementDevices?):
            Sleep(0.1)
            PlacementDevs.TriggerToPlace.Enable()
            PlacementDevs.ButtonToPlace.Enable()
            
            race:
                block:
                    CancelEvent.Await()
                    return
                block:
                    CropPlacedEvent.Await()
 
    HandleCropTimer()<suspends> : void =
        set GrowthStartTime = GetSecondsSinceEpoch()
        set LastWateredTime = GetSecondsSinceEpoch()
        
        if (CropSet := MyCropSet?, CropType := TheCropType?):
            # ✅ CHECK FOR OVERRIDES FIRST
            GrowTimeSeconds := if (Override := CropType.OverrideGrowTime?):
                DurationToSeconds(Override)
            else:
                DurationToSeconds(CropSet.GrowTime)
            
            TimeUntilDeathSec := if (Override := CropType.OverrideTimeUntilDeath?):
                DurationToSeconds(Override)
            else:
                DurationToSeconds(CropSet.TimeUntilDeath)
            
            CriticalTimeSec := if (Override := CropType.OverrideCriticalTime?):
                DurationToSeconds(Override)
            else:
                DurationToSeconds(CropSet.CriticalTime)
            
            # ✅ START WATERING LOOP IMMEDIATELY (in parallel)
            if (CropSet.RequiresWatering?):
                spawn{WateringLoop(CropSet, CropType, TimeUntilDeathSec, CriticalTimeSec)}
            
            # ✅ GROW TIMER (runs in parallel with watering)
            race:
                block:
                    CancelEvent.Await()
                    return
                block:
                    Sleep(GrowTimeSeconds)
            
            # ✅ CROP GREW
            if (not IsDead?):
                FixedTransform := FixTransform1(Location)
                ReadyPos := FixedTransform.Translation + vector3{Z := 150.0}
                ReadyResult := SpawnProp(CropType.ReturnBlueprint(true, false, VariantName), FixedTransform.Translation, FixedTransform.Rotation)
                if (ReadyProp := ReadyResult(0)?):
                    set CurrentReadyProp = option{ReadyProp}
                    ReadyProp.Show()
                    spawn{FollowCropWithReadyProp()}
                set IsGrown = true
    
    
    WateringLoop(CropSet:TD_CropSet, CropType:TD_CropType, TimeUntilDeathSec:float, CriticalTimeSec:float)<suspends>:void =
        loop:
            if (PlacedInFinalSpot?):
                HideCriticalForPlacer()
                if (Crit := CurrentCriticalProp?):
                    if (Crit.IsValid[]):
                        Crit.Hide()
                        Crit.Dispose()
                set CurrentCriticalProp = false
                break

            if (IsDead?):
                HideCriticalForPlacer()
                if (Crit := CurrentCriticalProp?):
                    if (Crit.IsValid[]):
                        Crit.Hide()
                        Crit.Dispose()
                set CurrentCriticalProp = false
                break

            if (not IsPlaced?):
                HideCriticalForPlacer()
                if (Crit := CurrentCriticalProp?):
                    if (Crit.IsValid[]):
                        Crit.Hide()
                        Crit.Dispose()
                set CurrentCriticalProp = false
                WateringButton.Disable()
                break
    
            if (IsDead?):
                HideCriticalForPlacer()
                if (Crit := CurrentCriticalProp?):
                    if (Crit.IsValid[]):
                        Crit.Hide()
                        Crit.Dispose()
                set CurrentCriticalProp = false
                break
    
            DrainPerSecond := 100.0 / TimeUntilDeathSec
            set CurrentWaterAmount -= DrainPerSecond
            if (CurrentWaterAmount < 0.0):
                set CurrentWaterAmount = 0.0
    
            TimeRemaining := (CurrentWaterAmount / 100.0) * TimeUntilDeathSec
    
            if (CurrentWaterAmount <= 0.0):
                # DEATH: mark dead and fully clean up critical UI/prop
                set IsDead = true
                HideCriticalForPlacer()

                # dispose growing/ready/display
                if (CP := CurrentCropProp?):
                    CP.Hide()
                    CP.Dispose()
                if (RP := CurrentReadyProp?):
                    RP.Hide()
                    RP.Dispose()
                if (DP := CurrentDisplayProp?):
                    DP.Dispose()

                set CurrentCropProp = false
                set CurrentReadyProp = false
                set CurrentDisplayProp = false

                # ensure CRITICAL PROP IS REMOVED ON DEATH
                if (Crit := CurrentCriticalProp?):
                    if (Crit.IsValid[]):
                        Crit.Hide()
                        Crit.Dispose()
                set CurrentCriticalProp = false

                # reset interactions so plot can be replanted
                CollectDevices.TriggerToCollect.Disable()
                CollectDevices.ButtonToCollect.Disable()
                set IsGrown = false
                set IsPlaced = false
                set TheCropType = false
                set VariantName = ""
                set TheCropTypeIndex = -1
                WateringButton.Disable()

                if (PlacementDevs := PlacementDevices?):
                    PlacementDevs.TriggerToPlace.Enable()
                    PlacementDevs.ButtonToPlace.Enable()
                    PlacementDevs.ButtonToPlace.SetInteractionText(StringToMessage("Plant Your Seed"))

                spawn{EnableCrop()}
                break
    
            else if (TimeRemaining <= CriticalTimeSec):
                # CRITICAL STATE
                ShowCriticalForPlacer()

                if (P := PlacingPlayer?):
                    CurrentEpoch := GetSecondsSinceEpoch()
                    if (CurrentEpoch - LastNeedsWaterWarningEpoch >= 30.0):
                        set LastNeedsWaterWarningEpoch = CurrentEpoch
                        if (Manager := FarmManager?, CropType1 := TheCropType?):
                            if (A := PlacingAgent?):
                                Manager.ShowFailureHUD(A, "{CropType1.CropName} needs water soon!")
                            if (Index := Manager.CharacterIndex?):
                                spawn{Index.ShowCropAlertPopup(P, CropType.CropName, VariantName, "Needs Water!")}

                if (not PlacedInFinalSpot?):
                    WateringButton.Enable()
                    if (Manager := FarmManager?):
                        WateringButton.SetInteractionText(StringToMessage("WATER NOW! {Manager.BuildWaterButtonText(CropSet, option{CropType}, VariantName)}"))
                    else:
                        WateringButton.SetInteractionText(StringToMessage("WATER NOW!"))

                CollectDevices.TriggerToCollect.Disable()
                CollectDevices.ButtonToCollect.Disable()
    
                if (not CurrentCriticalProp?):
                    FixedCriticalTransform := FixTransform1(Location)
                    CriticalResult := SpawnProp(CropType.ReturnBlueprint(false, true, VariantName), FixedCriticalTransform.Translation, FixedCriticalTransform.Rotation)
                    if (CriticalProp := CriticalResult(0)?):
                        set CurrentCriticalProp = option{CriticalProp}
                        CriticalProp.Show()
                        spawn{FollowCropWithCriticalProp()}
    
            else:
                # SAFE STATE
                HideCriticalForPlacer()
    
                if (CurrentCriticalProp?):
                    if (CritProp := CurrentCriticalProp?):
                        CritProp.Hide()
                        CritProp.Dispose()
                    set CurrentCriticalProp = false
    
                if (IsGrown?):
                    var IsBeingCarried : logic = false
                    if (Manager := FarmManager?):
                        for (Carried : Manager.CarriedCrops):
                            if (Carried.CropProp.CropIdx = Self.CropIdx):
                                set IsBeingCarried = true
    
                    if (not IsBeingCarried?):
                        CollectDevices.TriggerToCollect.Enable()
                        CollectDevices.ButtonToCollect.Enable()
                        CollectDevices.ButtonToCollect.SetInteractionText(StringToMessage("Collect Crop"))
    
                    WateringButton.Disable()
                else:
                    WateringButton.Enable()
                    if (Manager := FarmManager?):
                        WateringButton.SetInteractionText(StringToMessage(Manager.BuildWaterButtonText(CropSet, option{CropType}, VariantName)))
                    else:
                        WateringButton.SetInteractionText(StringToMessage("Water Crop"))
                    CollectDevices.TriggerToCollect.Disable()
                    CollectDevices.ButtonToCollect.Disable()
    
            Sleep(1.0)
 
    HandleGrowAnimation()<suspends> : void =
        if (CropSet := MyCropSet?, CropType := TheCropType?):
            GrowTimeSeconds := if (Override := CropType.OverrideGrowTime?):
                DurationToSeconds(Override)
            else:
                DurationToSeconds(CropSet.GrowTime)
            
            race:
                block:
                    CancelEvent.Await()
                    return
                block:
                    if (SmoothAnim := CropType.AnimationType.SmoothAnimation?):
                        FixedTransform := FixTransform1(Location)
                        MinTransform := AddTransforms(FixedTransform, SmoothAnim.CropMinPosition)
                        GrownTransform := AddTransforms(FixedTransform, SmoothAnim.CropMaxPosition)
                        
                        if (CP := CurrentCropProp?):
                            if (CP.TeleportTo[MinTransform]) {}
                            CP.ACMoveTo(GrownTransform.Translation, GrownTransform.Rotation, GrownTransform.Scale, GrowTimeSeconds, CustomInterpTypes.InterpLinear)
                    else if (StepAnim := CropType.AnimationType.StepAnimation?):
                        FixedTransform := FixTransform1(Location)
                        TimeForEachStep := GrowTimeSeconds / ((StepAnim.CropSteps.Length - 1) * 1.0)
                        
                        if (CP := CurrentCropProp?):
                            for (idx -> Step : StepAnim.CropSteps):
                                if (idx = 0):
                                    MinTransform := AddTransforms(FixedTransform, Step)
                                    if (CP.TeleportTo[MinTransform]) {}
                                else:
                                    Sleep(TimeForEachStep)
                                    NewTransform := AddTransforms(FixedTransform, Step)
                                    if (StepAnim.AnimateBetweenSteps?):
                                        spawn{CP.ACMoveTo(NewTransform.Translation, NewTransform.Rotation, NewTransform.Scale, 0.2, CustomInterpTypes.InterpLinear)}
                                    else:
                                        if (CP.TeleportTo[NewTransform]) {}

    UpdateDisplayInfo()<suspends> : void =
        loop:
            if (not CurrentDisplayProp?):
                break
            
            if (CropType := TheCropType?, Manager := FarmManager?, DisplaySettings := Manager.CropDisplaySettings?, CropSet := MyCropSet?):
                GrowTimeSeconds := if (Override := CropType.OverrideGrowTime?):
                    DurationToSeconds(Override)
                else:
                    DurationToSeconds(CropSet.GrowTime)

                for (InfoLine : DisplaySettings.InfoLines):
                    # ✅ ONLY UPDATE LINES THAT ACTUALLY CHANGE PER SECOND
                    # ✅ Fixed-row behavior: use InfoLine.Line - 1 directly (no shifting logic)
                    if (InfoLine.Show = crop_info_type.TimeRemaining):
                        TimeRemaining := GrowTimeSeconds - (GetSecondsSinceEpoch() - GrowthStartTime)
                        if (TimeRemainingInt := Int[Clamp(TimeRemaining, 0.0, GrowTimeSeconds)]):
                            Manager.TextDisplayManager.UpdateSingleRow(GrowDisplayID, InfoLine.Line - 1, "{InfoLine.Prefix}{TimeRemainingInt}s{InfoLine.Suffix}")
                    
                    else if (InfoLine.Show = crop_info_type.GrowthProgress):
                        LineText := if (IsGrown?) then "Ready!" else "Growing..."
                        Manager.TextDisplayManager.UpdateSingleRow(GrowDisplayID, InfoLine.Line - 1, "{InfoLine.Prefix}{LineText}{InfoLine.Suffix}")
                    
                    else if (InfoLine.Show = crop_info_type.WaterStatus):
                        if (CropSet.RequiresWatering?):
                            if (WaterPercent := Int[Clamp(CurrentWaterAmount, 0.0, 100.0)]):
                                LineText := if (IsDead?) then "0%" else "{WaterPercent}%"
                                Manager.TextDisplayManager.UpdateSingleRow(GrowDisplayID, InfoLine.Line - 1, "{InfoLine.Prefix}{LineText}{InfoLine.Suffix}")
                            else:
                                Manager.TextDisplayManager.UpdateSingleRow(GrowDisplayID, InfoLine.Line - 1, "{InfoLine.Prefix}0%{InfoLine.Suffix}")
                    # ✅ STATIC LINES (CropName, CropType, VariantName, IncomePerSecond) - DO NOT UPDATE EVERY SECOND
                    # They are set once in SpawnCropProp/RestoreCropAtGrowingLocation and never need updating
            
            Sleep(1.0)
            
    FollowCropWithDisplay()<suspends> : void =
        if (Manager := FarmManager?, DisplaySettings := Manager.CropDisplaySettings?):
            if (DispProp := CurrentDisplayProp?):
                if (not DispProp.IsValid[]):
                    return
                if (CP := CurrentCropProp?):
                    if (not CP.IsValid[]):
                        return

                    DisplayRotation := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
                    loop:
                        if (not DispProp.IsValid[] or not CP.IsValid[]):
                            break

                        CropPos := CP.GetTransform().Translation
                        EffectiveOffsetZ := if (DisplaySettings.DisplayOffset.Z < 250.0) then 250.0 else DisplaySettings.DisplayOffset.Z
                        TargetTransform := transform{
                            Translation := vector3{
                                X := CropPos.X + DisplaySettings.DisplayOffset.X,
                                Y := CropPos.Y + DisplaySettings.DisplayOffset.Y,
                                Z := CropPos.Z + EffectiveOffsetZ
                            },
                            Rotation := DisplayRotation,
                            Scale := DispProp.GetTransform().Scale
                        }
                        if (DispProp.TeleportTo[TargetTransform]) {}
                        Sleep(0.05)
 
    CollectCropButton(Agent : agent) : void = 
        if (P := player[Agent]):
            if (not P.IsActive[]):  # ← ADD THIS
                return
        CollectCrop(option{Agent})
    
    CollectCrop(MAgent : ?agent) : void =    
        if (Agent := MAgent?, Player := player[Agent]):
            if (not Player.IsActive[]):
                return
            if:
                IsGrown = true
                Manager := FarmManager?
                EconManager := Manager.EconomyManager?
                CropType := TheCropType?
            then:
                # Check if player is authorized AND matches crop's class requirement
                var IsAuthorized : logic = true
                if (Manager.AddPlayerTrigger?):
                    set IsAuthorized = if (Manager.FarmAddedPlayers.Find[Player]) then true else false
                
                # Check class index match
                if (IsAuthorized?, CropSet := MyCropSet?):
                    if (CropSet.RequiredClassIndex >= 0):
                        if (PlayerClass := Manager.PlayerClassIndex[Player]):
                            if (PlayerClass <> CropSet.RequiredClassIndex):
                                set IsAuthorized = false
                
                if (IsAuthorized?):
                    CropType.CropCollectedTrigger.Trigger(Agent)
                    CropType.PickUpAudioPlayer.Play(Agent)
                    Manager.PickUpCropAccolade.Award(Agent)
    
                    HideCriticalForPlacer()
                    
                    # ✅ DISABLE BUTTONS IMMEDIATELY
                    CollectDevices.TriggerToCollect.Disable()
                    CollectDevices.ButtonToCollect.Disable()
                    WateringButton.Disable()
                    
                    # ✅ STOP THE WATERING LOOP
                    CancelEvent.Signal()
    
                    # Give currency rewards
                    for (Reward : CropType.CropGainCurrency):
                        if (GetRandomFloat(0.0, 1.0) <= Reward.CollectionChance):
                            EconManager.AddCurrency(Player, Reward.CurrencyName, Reward.Amount)
        
                    # ✅ HIDE READY PROP WHEN COLLECTED
                    if (RP := CurrentReadyProp?):
                        RP.Hide()
                        RP.Dispose()
        
                    # ✅ RE-ENABLE PLACEMENT SPOT BUTTON (if at final spot)
                    if (Spot := PlacedInFinalSpot?):
                        set Spot.IsOccupied = false
                        set Spot.PlacedCrop = false
                        Spot.PlacementButton.Enable()
    
                        # ✅ RESET FINAL SPOT STATE
                        set PlacedInFinalSpot = false
                        set PlacedSpotIndex = -1
    
                    # ✅ DISABLE WATERING - Crop is being carried, not at growing location
                    #WateringButton.Disable()
                    
                    # ✅ HIDE CRITICAL PROP IF IT EXISTS
                    if (CritProp := CurrentCriticalProp?):
                        if (CritProp.IsValid[]):
                            CritProp.Hide()
                            CritProp.Dispose()
                    set CurrentCriticalProp = false
    
        
                    # ✅ PICK UP THE CROP
                    if (CP := CurrentCropProp?):
                        if (CropTypeRef := Self.TheCropType?):
                            WateringButton.Disable()
                            # Dispose the carry prop - character goes to inventory, not world
                            CP.Hide()
                            CP.Dispose()
                            set CurrentCropProp = false
                            CollectDevices.TriggerToCollect.Disable()
                            CollectDevices.ButtonToCollect.Disable()
                            if (PlacementDevs := PlacementDevices?):
                                PlacementDevs.TriggerToPlace.Enable()
                                PlacementDevs.ButtonToPlace.Enable()
                                PlacementDevs.ButtonToPlace.SetInteractionText(StringToMessage("Plant Your Seed"))
                            set IsPlaced = false
                            set IsGrown = false

                    if (DP := CurrentDisplayProp?):
                        if (DP.IsValid[]):
                            if (Manager1 := FarmManager?):
                                Manager1.TextDisplayManager.DisposePropMaterial(GrowDisplayID)
                            set GrowDisplayID = ""
                            DP.Hide()
                            DP.Dispose()
                    set CurrentDisplayProp = false
    
                    # ✅ SAVE CROP STATE AFTER COLLECTION
                    if (Manager.SaveCropsOnCollection?):
                        spawn{Manager.SavePlayerFarmStateDelayed(Player)}

                    if (Inventory := Manager.CharacterInventory?, CropTypeRef := TheCropType?):
                        Manager.NotifyCropDiscovered(Agent, CropTypeRef, VariantName)
                        var IncomeAmount : int = 0
                        DisplayRarity := if (VariantName = "") then GetRarityString(CropTypeRef.SeedRarity) else if (VariantName = "None") then GetRarityString(CropTypeRef.SeedRarity) else VariantName
                        if (CropTypeRef.IncomePerSecond.Length > 0):
                            if (FirstReward := CropTypeRef.IncomePerSecond[0]):
                                ScaledIncome := Manager.ScaleValueByVariant(FirstReward.Amount, VariantName)
                                if (AmountInt := Floor[ScaledIncome * 1.0]):
                                    set IncomeAmount = AmountInt
                                    Inventory.AddToInventory(Player, CropTypeRef.CropName, DisplayRarity, IncomeAmount, CropTypeRef.CharacterImage)
                                    
                    set TheCropType = false
                    set VariantName = ""
                    set TheCropTypeIndex = -1
                    set IsPlaced = false
                    set IsGrown = false

                    if (PlacementDevs := PlacementDevices?):
                        PlacementDevs.TriggerToPlace.Enable()
                        PlacementDevs.ButtonToPlace.Enable()
                        PlacementDevs.ButtonToPlace.SetInteractionText(StringToMessage("Plant Your Seed"))

    FollowCarriedCropWithDisplay(CropProp:creative_prop, DisplayProp:creative_prop)<suspends>:void =
        if (Manager := FarmManager?, DisplaySettings := Manager.CropDisplaySettings?):
            DisplayRotation := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
            loop:
                if (not DisplayProp.IsValid[] or not CropProp.IsValid[]):
                    break
                
                CropPos := CropProp.GetTransform().Translation
                EffectiveOffsetZ := if (DisplaySettings.DisplayOffset.Z < 250.0) then 250.0 else DisplaySettings.DisplayOffset.Z
                TargetPos := vector3{
                    X := CropPos.X + DisplaySettings.DisplayOffset.X,
                    Y := CropPos.Y + DisplaySettings.DisplayOffset.Y,
                    Z := CropPos.Z + EffectiveOffsetZ
                }
                DisplayProp.MoveTo(TargetPos, DisplayRotation, 0.1)
                Sleep(0.1)
 
    ResetTheCrop()<suspends> : void =
        # Hide and dispose all props
        if (RP := CurrentReadyProp?):
            if (RP.IsValid[]):
                RP.Hide()
                RP.Dispose()
        
        if (CP := CurrentCropProp?):
            if (CP.IsValid[]):
                CP.Hide()
                CP.Dispose()
        
        if (CritProp := CurrentCriticalProp?):
            if (CritProp.IsValid[]):
                CritProp.Hide()
                CritProp.Dispose()
        
        if (DP := CurrentDisplayProp?):
            if (DP.IsValid[]):
                DP.Dispose()
        
        # ✅ DISABLE WATERING BUTTON AND CRITICAL UI
        WateringButton.Disable()
        if (CropSet := MyCropSet?):
            CropSet.CriticalHUD.Hide()
        
        # Reset all prop references
        set CurrentCropProp = false
        set CurrentReadyProp = false
        set CurrentCriticalProp = false
        set CurrentDisplayProp = false
        set IsGrown = false
        set IsPlaced = false
        set TheCropType = false
        set VariantName = ""
        
        
        spawn{EnableCrop()}
 
# ====================================================================================================
# CROP SET CLASS
# ====================================================================================================
 
TT_FM_CropSet_CropName<localizes>:message = "The name of the crop type assigned to this set."
TT_FM_CropSet_Crops<localizes>:message = "An array of crops."
TT_FM_CropSet_EnableTrigger<localizes>:message = "A trigger device which enables/start the growth of the crops."
 
TD_CropSet := class<concrete>:          
    var FarmManager : ?TD_Farm_Manager = false
    var CurrentWaterLevel : int = 0
    var IsFillingWater : logic = false
    var IsWaterFillSubscribed : logic = false
    var WaterUIWidgets : [player]color_block = map{}
    var WaterTextWidgets : [player]text_block = map{}
    var WaterCanvasWidgets : [player]canvas = map{}

    @editable{ToolTip := TT_FM_CropSet_Crops} 
    Crops : []TD_Crop = array{}            
    
    @editable{ToolTip := TT_FM_CropSet_EnableTrigger} 
    EnableTrigger : trigger_device = trigger_device{}

    @editable
    CropPlacementSpots : []crop_placement_spot = array{}
    
    # WATERING MECHANICS
    @editable
    RequiresWatering : logic = false
    
    @editable
    TimeUntilDeath : time_duration = time_duration{Days := 1}
    
    @editable
    CriticalTime : time_duration = time_duration{Hours := 1}
    
    @editable
    GrowTime : time_duration = time_duration{Hours := 2}
    
    
    @editable
    CriticalTimer : timer_device = timer_device{}
    
    @editable
    CriticalHUD : hud_message_device = hud_message_device{}
    
    @editable
    WaterResource : water_resource = water_resource{}

    @editable
    WateringCostCurrency : string = "Gold"  # ✅ WHICH RESOURCE TO COST
    
    @editable
    WateringCostPerFill : int = 10  # ✅ HOW MUCH IT COSTS

    @editable
    WateringCostIncomePercent : float = 0.02  # 2% of income/sec as dynamic watering cost floor

    @editable
    WateringCostMin : int = 10

    @editable
    WateringCostMax : int = 2000000000
    
    @editable
    WaterFillAmountPerPress : int = 10  # ✅ HOW MUCH WATER PER PRESS

    @editable
    WaterCropSuccessAudioPlayer : audio_player_device = audio_player_device{}

    @editable
    WaterCropSuccessAccolade : accolades_device = accolades_device{}


    @editable
    RequiredClassIndex : int = -1  # -1 = any class, 0+ = specific class only

    @editable
    AllowAnyCropType : logic = false  # NEW - if true, any crop type can be placed here
    
    @editable
    SharedCropPool : []TD_CropType = array{}  # NEW - pool of crop types that can be placed anywhere

    StringToMessage<localizes>(InString : string) : message = "{InString}"

    InitializeCrops() : void =     
        if (Manager := FarmManager?):
            for (C : Crops):
                set C.CropIdx = Manager.GlobalCropIdx
                set C.FarmManager = option{Manager}
                set C.MyCropSet = option{Self}
                C.InitializeCrop()
                set Manager.GlobalCropIdx += 1
                
                # Enable placement buttons at start
                if (PlacementDevs := C.PlacementDevices?):
                    PlacementDevs.TriggerToPlace.Enable()
                    PlacementDevs.ButtonToPlace.Enable()
                    PlacementDevs.ButtonToPlace.SetInteractionText(Manager.StringToMessage("Plant Your Seed"))
        


    CreateWaterUI(Player:player)<suspends>:void =
        if (Manager := FarmManager?, RequiredClassIndex >= 0):
            if (PlayerClass := Manager.PlayerClassIndex[Player]):
                if (PlayerClass <> RequiredClassIndex):
                    RemoveWaterUIForPlayer(Player)
                    return
            else:
                return

        # ✅ INITIALIZE WATER STATUS DISPLAY
        if (CurrentWaterLevel = 0):
            set CurrentWaterLevel = 0
        else:
            PercentVal := (CurrentWaterLevel * 100.0) / (WaterResource.WaterCapacity * 1.0)
            if (PercentInt := Int[PercentVal]):
                Print("Initial water percent: {PercentInt}%")
        if (PlayerUI := GetPlayerUI[Player]):
            # Background bar
            BackgroundBar := color_block{
                DefaultColor := NamedColors.Black, 
                DefaultDesiredSize := vector2{X := 200.0, Y := 30.0}
            }
            
            # Water bar (blue)
            var WaterBarWidth : float = 190.0
            if (WaterResource.WaterCapacity > 0):
                set WaterBarWidth = 190.0 * Clamp((CurrentWaterLevel * 1.0) / (WaterResource.WaterCapacity * 1.0), 0.0, 1.0)
    
            WaterBar := color_block{
                DefaultColor := NamedColors.Blue, 
                DefaultDesiredSize := vector2{X := WaterBarWidth, Y := 20.0}
            }
            
            # Store reference
            if (set WaterUIWidgets[Player] = WaterBar) {}
            
            # Water text
            WaterText := text_block{
                DefaultText := StringToMessage("Water: {CurrentWaterLevel}%"), 
                DefaultTextColor := NamedColors.White,
                DefaultTextSize := 18.0
            }
            
            # Store reference
            if (set WaterTextWidgets[Player] = WaterText) {}
            
            # Overlay bars
            BarOverlay := overlay:
                Slots := array:
                    overlay_slot{Widget := BackgroundBar}
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Left
                        VerticalAlignment := vertical_alignment.Center
                        Padding := margin{Left := 5.0}
                        Widget := WaterBar
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Center
                        Widget := WaterText
            
            # ✅ ADD ICON ABOVE BAR
            WaterIcon := texture_block{
                DefaultImage := UIStuff.WaterPail,  # ✅ CHANGE THIS TO YOUR WATER ICON TEXTURE
                DefaultDesiredSize := vector2{X := 160.0, Y := 160.0}
            }
    
            # Stack icon above bar
            WaterStack := stack_box:
                Orientation := orientation.Vertical
                Slots := array:
                    stack_box_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        Padding := margin{Bottom := 5.0}
                        Widget := WaterIcon
                    stack_box_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        Widget := BarOverlay
    
            # ✅ CANVAS - RIGHT SIDE WITH PROPER ANCHORS (FIXED)
            WaterCanvas := canvas:
                Slots := array:
                    canvas_slot:
                        # ✅ RIGHT SIDE ANCHORS - Both Min and Max at (1.0, 0.5)
                        Anchors := anchors{Minimum := vector2{X := 1.0, Y := 0.5}, Maximum := vector2{X := 1.0, Y := 0.5}}
                        # ✅ NEGATIVE LEFT MARGIN TO PULL FROM RIGHT EDGE
                        Offsets := margin{Left := -35.0, Top := 0.0, Right := -20.0, Bottom := 0.0}
                        # ✅ ALIGN TO RIGHT (1.0 = right side)
                        Alignment := vector2{X := 1.0, Y := 0.5}
                        SizeToContent := true
                        Widget := WaterStack

            PlayerUI.AddWidget(WaterCanvas)
            if (set WaterCanvasWidgets[Player] = WaterCanvas) {}

            if (not IsWaterFillSubscribed?):
                WaterResource.WaterFillButton.InteractedWithEvent.Subscribe(OnFillWaterPressed)
                set IsWaterFillSubscribed = true
            WaterResource.WaterFillButton.SetInteractionText(StringToMessage("Fill Water ({WateringCostPerFill} {WateringCostCurrency})"))
    
    OnWateringButtonPressed(Agent : agent, CropToWater : TD_Crop) : void =
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
        if (Manager := FarmManager?, EconManager := Manager.EconomyManager?, P := player[Agent]):
            EffectiveCost := Manager.GetDynamicWateringCost(Self, CropToWater.TheCropType, CropToWater.VariantName)
            CurrentAmount := EconManager.GetCurrencyAmount(P, WateringCostCurrency)

            if (CurrentWaterLevel < WaterFillAmountPerPress):
                Manager.BuildWaterButtonText(Self, CropToWater.TheCropType, CropToWater.VariantName)
                Manager.ShowFailureHUD(Agent, WaterResource.NotEnoughWaterText)
                return

            if (CurrentAmount < EffectiveCost):
                Manager.BuildWaterButtonText(Self, CropToWater.TheCropType, CropToWater.VariantName)
                Manager.ShowFailureHUD(Agent, "Need {EffectiveCost} {WateringCostCurrency} to water!")
                return

            EconManager.AddCurrency(P, WateringCostCurrency, -EffectiveCost)

            set CurrentWaterLevel -= WaterFillAmountPerPress
            if (CurrentWaterLevel < 0):
                set CurrentWaterLevel = 0

            spawn{UpdateWaterUI()}

            Manager.BuildWaterButtonText(Self, CropToWater.TheCropType, CropToWater.VariantName)

            # ✅ ONLY WATER THIS SPECIFIC CROP
            if (not CropToWater.IsDead?):
                CropToWater.WaterCrop(Agent)
                WaterCropSuccessAudioPlayer.Play(Agent)
                WaterCropSuccessAccolade.Award(Agent)
                var WateredCropName : string = "crop"
                if (WateredType := CropToWater.TheCropType?):
                    set WateredCropName = WateredType.CropName
                Manager.ShowSuccessHUD(Agent, "Watered {WateredCropName}")

    OnFillWaterPressed(Agent : agent) : void =
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
        Print("FILL WATER PRESSED - Current Level: {CurrentWaterLevel}")
        if (CurrentWaterLevel >= WaterResource.WaterCapacity):
            WaterResource.WaterFillButton.SetInteractionText(StringToMessage("Water is Full!"))
            if (Manager := FarmManager?):
                Manager.ShowFailureHUD(Agent, WaterResource.WaterFullText)
            return

        if (Manager := FarmManager?, EconManager := Manager.EconomyManager?, P := player[Agent]):
            CurrentAmount := EconManager.GetCurrencyAmount(P, WateringCostCurrency)

            if (CurrentAmount < WateringCostPerFill):
                WaterResource.WaterFillButton.SetInteractionText(StringToMessage("Need {WateringCostPerFill}!"))
                Manager.ShowFailureHUD(Agent, "Need {WateringCostPerFill} {WateringCostCurrency} to fill water!")
                return

            
            EconManager.AddCurrency(P, WateringCostCurrency, -WateringCostPerFill)
            
            set CurrentWaterLevel += WaterFillAmountPerPress
            if (CurrentWaterLevel > WaterResource.WaterCapacity):
                set CurrentWaterLevel = WaterResource.WaterCapacity
            
            spawn{UpdateWaterUI()}
            Manager.ShowSuccessHUD(Agent, "Water refilled (+{WaterFillAmountPerPress})")

            # ✅ SPAWN VFX PROP AT WATER FILL BUTTON
            if (Manager1 := FarmManager?):
                # Get button location
                ButtonTransform := WaterResource.WaterFillButton.GetTransform()
                VFXPos := ButtonTransform.Translation + WaterResource.WaterFillSuccessVFXOffset
                VFXResult := SpawnProp(WaterResource.WaterFillSuccessVFXAsset, VFXPos, ButtonTransform.Rotation)
                
                if (VFXProp := VFXResult(0)?):
                    VFXProp.Show()
                    spawn{Manager1.DestroyVFXAfterDelay(VFXProp, WaterResource.WaterFillSuccessVFXDuration)}

                    # ✅ PLAY WATER FILL AUDIO AND AWARD ACCOLADE
                    WaterResource.WaterFillSuccessAudioPlayer.Play(Agent)
                    WaterResource.WaterFillSuccessAccolade.Award(Agent)
            
            # ✅ ADD THIS - Reset to normal text if not full
            if (CurrentWaterLevel >= WaterResource.WaterCapacity):
                WaterResource.WaterFillButton.SetInteractionText(StringToMessage("Water is Full!"))
            else:
                WaterResource.WaterFillButton.SetInteractionText(StringToMessage("Fill Water ({WateringCostPerFill} {WateringCostCurrency})"))

    FillWaterAsync()<suspends> : void =
        Print("FILL WATER ASYNC STARTED")
        set IsFillingWater = true
        WaterResource.WaterFillButton.Disable()
        
        FillTime := DurationToSeconds(WaterResource.TimeToFillWater)
        StartLevel := CurrentWaterLevel
        TargetLevel := WaterResource.WaterCapacity
        
        # ✅ SMOOTH FILL - Update every 0.1 seconds
        var Elapsed : float = 0.0
        UpdateInterval := 0.1
        
        loop:
            if (Elapsed >= FillTime):
                break
            
            # Calculate current water level based on progress
            Progress := Elapsed / FillTime
            CalculatedLevel := StartLevel * 1.0 + ((TargetLevel - StartLevel) * 1.0 * Progress)
            if (FlooredLevel := Floor[CalculatedLevel]):
                set CurrentWaterLevel = FlooredLevel
            
            spawn{UpdateWaterUI()}
            
            Sleep(UpdateInterval)
            set Elapsed += UpdateInterval
        
        # Ensure we hit 100%
        set CurrentWaterLevel = WaterResource.WaterCapacity
        spawn{UpdateWaterUI()}
        set IsFillingWater = false
        
        WaterResource.WaterFillButton.Enable()
        WaterResource.WaterFillButton.SetInteractionText(StringToMessage("Water is Full!"))

    RemoveWaterUIForPlayer(Player : player) : void =
        if (PlayerUI := GetPlayerUI[Player], ExistingCanvas := WaterCanvasWidgets[Player]):
            PlayerUI.RemoveWidget(ExistingCanvas)

        var NewBars : [player]color_block = map{}
        for (P -> Bar : WaterUIWidgets, P <> Player):
            if (set NewBars[P] = Bar) {}
        set WaterUIWidgets = NewBars

        var NewTexts : [player]text_block = map{}
        for (P -> Txt : WaterTextWidgets, P <> Player):
            if (set NewTexts[P] = Txt) {}
        set WaterTextWidgets = NewTexts

        var NewCanvases : [player]canvas = map{}
        for (P -> Cv : WaterCanvasWidgets, P <> Player):
            if (set NewCanvases[P] = Cv) {}
        set WaterCanvasWidgets = NewCanvases

    UpdateWaterUI()<suspends>:void =
        var ActiveBars : [player]color_block = map{}
        for (P -> WaterBar : WaterUIWidgets):
            if (P.IsActive[]):
                var IsAuthorizedForSet : logic = true
                if (Manager := FarmManager?, RequiredClassIndex >= 0):
                    if (PlayerClass := Manager.PlayerClassIndex[P]):
                        if (PlayerClass <> RequiredClassIndex):
                            set IsAuthorizedForSet = false
                    else:
                        set IsAuthorizedForSet = false
                if (IsAuthorizedForSet?):
                    var WaterBarWidth : float = 190.0
                    if (WaterResource.WaterCapacity > 0):
                        set WaterBarWidth = 190.0 * Clamp((CurrentWaterLevel * 1.0) / (WaterResource.WaterCapacity * 1.0), 0.0, 1.0)
                    WaterBar.SetDesiredSize(vector2{X := WaterBarWidth, Y := 20.0})
                    if (set ActiveBars[P] = WaterBar) {}
        set WaterUIWidgets = ActiveBars
        
        var ActiveTexts : [player]text_block = map{}
        for (P -> WaterText : WaterTextWidgets):
            if (P.IsActive[]):
                var IsAuthorizedForSet : logic = true
                if (Manager := FarmManager?, RequiredClassIndex >= 0):
                    if (PlayerClass := Manager.PlayerClassIndex[P]):
                        if (PlayerClass <> RequiredClassIndex):
                            set IsAuthorizedForSet = false
                    else:
                        set IsAuthorizedForSet = false
                if (IsAuthorizedForSet?):
                    WaterText.SetText(StringToMessage("Water: {CurrentWaterLevel}%"))
                    if (set ActiveTexts[P] = WaterText) {}
        set WaterTextWidgets = ActiveTexts

    UpdateWaterDisplay() : void =
        # UI will update automatically via state changes
        # This method is now unused but kept for compatibility
        return

    EnableSet(MAgent : ?agent) : void =             
        if (Agent := MAgent?, Player := player[Agent]):
            if (not Player.IsActive[]):  # ← ADD THIS
                return
            if (Manager := FarmManager?):
                var IsAuthorized : logic = true
                if (Manager.AddPlayerTrigger?):
                    set IsAuthorized = if (Manager.FarmAddedPlayers.Find[Player]) then true else false
                
                # NEW - Check class index match
                if (IsAuthorized?, RequiredClassIndex >= 0):
                    if (PlayerClass := Manager.PlayerClassIndex[Player]):
                        if (PlayerClass <> RequiredClassIndex):
                            set IsAuthorized = false
                
                if (IsAuthorized?):
                    for (C : Crops):
                        spawn{C.EnableCrop()}
    
    ResetCrops()<suspends> : void =
        set CurrentWaterLevel = 0
        UpdateWaterDisplay()
        
        for (C : Crops):
            C.CancelEvent.Signal()
            Sleep(0.1)
            
            # ✅ DISPOSE DYNAMICALLY SPAWNED PROPS
            if (RP := C.CurrentReadyProp?):
                if (RP.IsValid[]):
                    RP.Hide()
                    RP.Dispose()
            
            if (CP := C.CurrentCropProp?):
                if (CP.IsValid[]):
                    CP.Hide()
                    CP.Dispose()
            
            if (DP := C.CurrentDisplayProp?):
                if (DP.IsValid[]):
                    DP.Dispose()
            
            # ✅ RESET ALL CROP STATE
            set C.CurrentCropProp = false
            set C.CurrentReadyProp = false
            set C.CurrentDisplayProp = false
            set C.IsGrown = false
            set C.IsPlaced = false
            set C.IsDead = false
            set C.TheCropType = false
            set C.VariantName = ""
            
            # ✅ DISABLE INTERACTION DEVICES
            C.CollectDevices.TriggerToCollect.Disable()
            C.CollectDevices.ButtonToCollect.Disable()
            
            if (PlacementDevs := C.PlacementDevices?):
                PlacementDevs.TriggerToPlace.Disable()
                PlacementDevs.ButtonToPlace.Disable()
        
        for (C : Crops):
            C.WateringButton.Disable()
 
# ====================================================================================================
# CROP TYPE CLASS
# ====================================================================================================
 
TT_FM_CropType_CropName<localizes>:message = "The name of this crop type."
TT_FM_CropType_CropGainCurrency<localizes>:message = "The currency gained from this crop type."
TT_FM_CropType_AnimationType<localizes>:message = "The animation type used for this crop."
TT_FM_CropType_RequirePlacement<localizes>:message = "Whether this crop requires placement. Adds different options for how a crop is placed."
TT_FM_CropType_CropCollectedTrigger<localizes>:message = "A trigger device that will trigger whenever this crop is collected."
TT_FM_CropType_CropGrowTime<localizes>:message = "The time it takes for this crop to grow."
TT_FM_CropType_VariantPropBlueprints<localizes>:message = "Optional variant prop overrides for this crop type. VariantName must match the farm variant name."

crop_variant_prop_blueprint := class<concrete>:
    @editable VariantName : string = ""
    @editable GrowingPropAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable ReadyPropAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable CriticalPropAsset : creative_prop_asset = DefaultCreativePropAsset
 
TD_CropType := class<concrete>:
    @editable{ToolTip := TT_FM_CropType_CropName} 
    CropName : string = ""
    
    @editable
    GrowingPropAsset : creative_prop_asset = DefaultCreativePropAsset
    
    @editable
    ReadyPropAsset : creative_prop_asset = DefaultCreativePropAsset

    @editable
    CriticalPropAsset : creative_prop_asset = DefaultCreativePropAsset
    
    @editable{ToolTip := TT_FM_CropType_CropGainCurrency} 
    CropGainCurrency : []crop_currency_reward = array{}
    
    @editable{ToolTip := TT_FM_CropType_AnimationType} 
    AnimationType : TD_CropAnimationTypes = TD_CropAnimationTypes{}
    
    @editable{ToolTip := TT_FM_CropType_RequirePlacement} 
    RequirePlacement : ?TD_RequirePlacementSetting = false
    
    @editable{ToolTip := TT_FM_CropType_CropCollectedTrigger} 
    CropCollectedTrigger : trigger_device = trigger_device{}
    
    @editable
    OverrideGrowTime : ?time_duration = false

    @editable
    OverrideTimeUntilDeath : ?time_duration = false

    @editable
    OverrideCriticalTime : ?time_duration = false

    @editable
    IncomePerSecond : []crop_currency_reward = array{}  # ✅ NEW - income when placed in final spot

    @editable
    IsSpecificSeed : logic = false  # ✅ If true, seed name matches crop name exactly

    @editable
    SeedRarity : crop_rarity = crop_rarity.Common

    @editable
    OverrideWithName : logic = false  # ✅ NEW - enable name override
    
    @editable
    NameArrayIndex : int = 0  # ✅ NEW - which name array slot (0, 1, 2, etc)

    @editable
    SellPrice : int = 0  # ✅ NEW - how much this crop sells for

    @editable
    PlantAudioPlayer : audio_player_device = audio_player_device{}

    @editable
    PickUpAudioPlayer : audio_player_device = audio_player_device{}

    @editable
    PlaceInFinalSpotAudioPlayer : audio_player_device = audio_player_device{}

    @editable
    SellCropAudioPlayer : audio_player_device = audio_player_device{}

    @editable
    CollectIncomeAudioPlayer : audio_player_device = audio_player_device{}

    @editable
    PlaceInFinalSpotVFXAsset : creative_prop_asset = DefaultCreativePropAsset

    @editable
    PlaceInFinalSpotVFXDuration : float = 2.0  # How long VFX stays visible

    @editable
    SellCropVFXAsset : creative_prop_asset = DefaultCreativePropAsset

    @editable
    SellCropVFXDuration : float = 2.0

    @editable
    SellCropVFXOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 100.0}  # Offset from player

    @editable
    CollectIncomeVFXAsset : creative_prop_asset = DefaultCreativePropAsset

    @editable
    CollectIncomeVFXDuration : float = 2.0

    @editable
    CollectIncomeVFXOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 100.0}  # Offset from player

    @editable
    CharacterImage : texture = UIStuff.Random

    @editable
    NotObtainedCharacterImage : texture = ExtraUIStuff.EmptySlot

    @editable{ToolTip := TT_FM_CropType_VariantPropBlueprints}
    VariantPropBlueprints : []crop_variant_prop_blueprint = array{}

    ReturnBlueprint(IsReady : logic, IsCritical : logic, Variant : string) : creative_prop_asset =
        if (Variant <> ""):
            for (VBP : VariantPropBlueprints):
                if (VBP.VariantName = Variant):
                    if (IsCritical?):
                        return VBP.CriticalPropAsset
                    if (IsReady?):
                        return VBP.ReadyPropAsset
                    return VBP.GrowingPropAsset
        if (IsCritical?):
            return CriticalPropAsset
        if (IsReady?):
            return ReadyPropAsset
        return GrowingPropAsset
 
# ====================================================================================================
# PLACEMENT SETTINGS
# ====================================================================================================
 
TT_FM_RPS_PlacementCost<localizes>:message = "The cost to place this crop."
TT_FM_RPS_WhenPlacingPropIs<localizes>:message = "How the prop should display when waiting to be placed."
TT_FM_RPS_CropPlacedTrigger<localizes>:message = "A trigger device that will trigger whenever this crop is placed."
TT_FM_RPS_SetButtonCollectText<localizes>:message = "If using a button to place and collect, this text will be added to the button when the crop is ready to be collected."
TT_FM_RPS_SetButtonPlaceText<localizes>:message = "If using a button to place and collect, this text will be added to the button when the crop is ready to be placed."
 
TD_RequirePlacementSetting := class<concrete>:
    @editable{ToolTip := TT_FM_RPS_PlacementCost} 
    PlacementCost : []crop_currency_cost = array{}
    
    @editable{ToolTip := TT_FM_RPS_WhenPlacingPropIs} 
    WhenPlacingPropIs : TD_PropPlaceType = TD_PropPlaceType.Hidden
    
    @editable{ToolTip := TT_FM_RPS_CropPlacedTrigger} 
    CropPlacedTrigger : trigger_device = trigger_device{}
    
    @editable{ToolTip := TT_FM_RPS_SetButtonCollectText} 
    SetButtonCollectText : ?string = false
    
    @editable{ToolTip := TT_FM_RPS_SetButtonPlaceText} 
    SetButtonPlaceText : ?string = false
 
TD_PropPlaceType := enum:
    Hidden
    InitialPosition
    AnimationStartPosition
 
# ====================================================================================================
# ANIMATION TYPES
# ====================================================================================================
 
TT_FM_CAT_SmoothAnimation<localizes>:message = "If enabled, the crop will use a linear smooth animation to grow."
TT_FM_CAT_StepAnimation<localizes>:message = "If enabled, the crop will use a step animation to grow where it grows one step at a time."
 
TD_CropAnimationTypes := class<concrete>:
    @editable{ToolTip := TT_FM_CAT_SmoothAnimation} 
    SmoothAnimation : ?TD_CropSmoothAnimation = false
    
    @editable{ToolTip := TT_FM_CAT_StepAnimation} 
    StepAnimation : ?TD_CropStepAnimation = false
 
TT_FM_CSA_CropMinPosition<localizes>:message = "The minimum/smallest position of the crop relative to its initial transform."
TT_FM_CSA_CropMaxPosition<localizes>:message = "The largest/final position of the crop relative to its initial transform."
 
TD_CropSmoothAnimation := class<concrete>:
    @editable{ToolTip := TT_FM_CSA_CropMinPosition} 
    CropMinPosition : transform = transform{}
    
    @editable{ToolTip := TT_FM_CSA_CropMaxPosition} 
    CropMaxPosition : transform = transform{}
 
TT_FM_CSA_CropSteps<localizes>:message = "An array of different steps the crop will take to grow relative to its initial transform."
TT_FM_CSA_AnimateBetweenSteps<localizes>:message = "If enabled, the crop will animate between each step. If disabled, the crop will teleport to each step."
 
TD_CropStepAnimation := class<concrete>:
    @editable{ToolTip := TT_FM_CSA_CropSteps} 
    CropSteps : []transform = array{}
    
    @editable{ToolTip := TT_FM_CSA_AnimateBetweenSteps} 
    AnimateBetweenSteps : logic = false
 
# ====================================================================================================
# DEVICE CLASSES
# ====================================================================================================
 
TT_FM_CD_TriggerToCollect<localizes>:message = "A trigger device that will collect the crop when triggered."
TT_FM_CD_ButtonToCollect<localizes>:message = "A button device that will collect the crop when interacted with."
 
TD_CollectDevice := class<concrete>:
    @editable{ToolTip := TT_FM_CD_TriggerToCollect} 
    TriggerToCollect : trigger_device = trigger_device{}
    
    @editable{ToolTip := TT_FM_CD_ButtonToCollect} 
    ButtonToCollect : button_device = button_device{}
 
TT_FM_PD_TriggerToPlace<localizes>:message = "A trigger device that will place the crop when triggered."
TT_FM_PD_ButtonToPlace<localizes>:message = "A button device that will place the crop when interacted with."
 
TD_PlacementDevice := class<concrete>:
    @editable{ToolTip := TT_FM_PD_TriggerToPlace} 
    TriggerToPlace : trigger_device = trigger_device{}
    
    @editable{ToolTip := TT_FM_PD_ButtonToPlace} 
    ButtonToPlace : button_device = button_device{}

    
 
# ====================================================================================================
# HELPER FUNCTIONS
# ====================================================================================================
 
FixTransform1(InTransform : transform) : transform =
    return transform{
        Translation := vector3{
            X := InTransform.Translation.X,
            Y := -InTransform.Translation.Y,   # flip Y coordinate
            Z := InTransform.Translation.Z
        },
        Rotation := InTransform.Rotation,
        Scale := InTransform.Scale
    }

GetRarityString(Rarity : crop_rarity) : string =
    if (Rarity = crop_rarity.Common) { return "Common" }
    if (Rarity = crop_rarity.Uncommon) { return "Uncommon" }
    if (Rarity = crop_rarity.Rare) { return "Rare" }
    if (Rarity = crop_rarity.Epic) { return "Epic" }
    if (Rarity = crop_rarity.Legendary) { return "Legendary" }
    if (Rarity = crop_rarity.Mythic) { return "Mythic" }
    if (Rarity = crop_rarity.BrainrotGod) { return "Brainrot God" }
    if (Rarity = crop_rarity.Secret) { return "Secret" }
    if (Rarity = crop_rarity.OG) { return "OG" }
    return "Common"
