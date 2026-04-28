using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Fortnite.com/Devices/CreativeAnimation }
using { /Fortnite.com/Devices/CreativeAnimation/InterpolationTypes }
using { /Verse.org/Assets}
using { /Verse.org/Colors}
using { SimulatorAssets }
using { /Fortnite.com/Characters}
using { /Fortnite.com/UI}
using { /UnrealEngine.com/Temporary/UI}
using { /Verse.org/Simulation/Tags }
using { /Verse.org/Random}
using { /Fortnite.com/AI}
using { /Fortnite.com/Animation/PlayAnimation}
using { /Fortnite.com/Game}
using { /Verse.org/Concurrency}
using { DynamicTextMaterial.text_display_manager }

SimulatorAssets<public> := module:
    HealthBar<public> := module:

material_settings := struct:
    HealthBarMaterial : material
    MaterialIndex : int = 0
    BarColor : color = NamedColors.Red

Damagable_Damage_Number_VFX_Settings := class<concrete>():
    @editable
    VFXProp : creative_prop_asset = DefaultCreativePropAsset
    @editable
    Duration : float = 1.5
    @editable
    CameraOffset : float = -125.0
    @editable
    StartOffset : vector3 = vector3{Z:= 180.0}
    @editable
    FinalOffset : vector3 = vector3{Z:= 200.0}

round_config := class<concrete>:
    @editable
    RoundNumber : int = 1
    @editable
    EnemySpawnInterval : float = 5.0
    @editable
    EnemiesPerWave : int = 5
    @editable
    WaveCount : int = 3  # How many mini-waves in this round
    @editable
    AllowedRarities : []npc_rarity = array{}
    @editable
    OnRoundCompleteDevice : trigger_device = trigger_device{}  # Fires when round won
    @editable
    OnRoundFailDevice : trigger_device = trigger_device{}  # Fires when king dies
    @editable
    IsLastRound : logic = false  # ✅ NEW - mark this as the final round
    @editable
    ContinueToInfiniteMode : logic = false  # ✅ NEW - if true, this round loops infinitely with increasing difficulty
    @editable
    InfiniteModeDifficultyMultiplier : float = 1.2  # ✅ NEW - how much harder each loop gets

king_death_config := class<concrete>:
    @editable
    DeathProp : creative_prop_asset = DefaultCreativePropAsset  # Skull/gravestone
    @editable
    DeathPropDuration : float = 5.0  # How long it shows
    @editable
    DeathAnimationProp : creative_prop_asset = DefaultCreativePropAsset  # ✅ SEPARATE PROP FOR ANIMATION
    @editable
    DeathAnimationDuration : float = 2.0  # ✅ How long animation shows
    @editable
    DeathAnimationOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 100.0}  # ✅ Offset from king
    @editable
    DeathPropOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 0.0}

    # King Route Selection UI Config
king_route_selection_ui_config := class<concrete>:
    @editable
    BackgroundTexture : texture = UIStuff.Random
    @editable
    BackgroundSize : vector2 = vector2{X := 600.0, Y := 400.0}
    @editable
    QuestionText : string = "Choose Your King Route"
    @editable
    ButtonTextSize : float = 24.0

# King Route - Contains independent progression for each route type
king_route := class<concrete>:
    @editable
    RouteName : string = "King"  # Display name (e.g., "King", "Queen", "Dragon")
    @editable
    RouteRebirths : []rebirth_config = array{}  # Independent rebirth progression for this route
    @editable
    InitialKing : king_character = king_character{}  # Starting king for this route

# Handler for route selection buttons
route_selection_button_handler := class:
    Controller : tower_defense_controller
    Agent : agent
    RouteIndex : int
    
    OnButtonClicked(Msg:widget_message) : void =
        if (Player := player[Msg.Player], Agent = agent[Player]):
            spawn{Controller.OnRouteSelected(Agent, RouteIndex)}

# Handler for route switch triggers
route_switch_trigger_handler := class:
    Controller : tower_defense_controller
    Agent : agent
    
    OnTriggered(MAgent : ?agent) : void =
        if (TriggeringAgent := MAgent?, TriggeringAgent = Agent):
            spawn{Controller.ShowRouteSelectionUI(Agent, true)}

placement_zone := class<concrete>:
    @editable
    Zone : mutator_zone_device = mutator_zone_device{}
    @editable
    BoundCorner1 : creative_prop = creative_prop{}
    @editable
    BoundCorner2 : creative_prop = creative_prop{}

CustomEvent := class<concrete>():
    var TDController : tower_defense_controller = tower_defense_controller{}
    @editable EventName : string = ""
    @editable StartEventTrigger : trigger_device = trigger_device{}
    @editable EventDurationTimer : timer_device = timer_device{}
    @editable BoostRarities : ?type{_X : float where _X >= 0.0, _X <= 1.0} = false
    @editable BoostVariants : ?type{_X : float where _X >= 0.0, _X <= 1.0} = false
    @editable OnlyAllowCertainRarities : ?[]string = false
    @editable OnlyAllowCertainDefenders : ?[]string = false
    @editable OnlyAllowCertainEnemies : ?[]string = false
    @editable OnlyAllowCertainVariants : ?[]string = false
    @editable PropsToHide : []creative_prop = array{}
    @editable PropsToShow : []creative_prop = array{}

    StartEvent(MAgent : ?agent) : void = spawn{HandleEvent()}
    HandleEvent()<suspends> : void =
        EventDurationTimer.Start()
        set TDController.CurrentEvent = option{Self}
        for(Prop : PropsToHide){Prop.Hide()}
        for(Prop : PropsToShow){Prop.Show()}
        EventDurationTimer.SuccessEvent.Await()
        set TDController.CurrentEvent = false
        for(Prop : PropsToHide){Prop.Show()}
        for(Prop : PropsToShow){Prop.Hide()}

CustomVariant := class<concrete>():
    @editable Name : string = ""
    @editable Chance : type{_X : float where _X >= 0.0, _X <= 1.0} = 0.0
    @editable CharacterRarity : attacker_character_rarity = attacker_character_rarity.Common
    @editable VariantTier : attacker_variant_tier = attacker_variant_tier.Normal
    @editable UsePresetBalance : logic = true
    @editable DamageMultiplier : float = 1.0
    @editable HealthMultiplier : float = 1.0
    @editable IncomeMultiplier : float = 1.0
    @editable DisplayColor : color = color{}

attacker_character_rarity := enum:
    Common
    Rare
    Epic
    Legendary
    Mythic
    BrainrotGod
    Secret
    OG

attacker_variant_tier := enum:
    Normal
    Gold
    Diamond
    Rainbow

attacker_variant_balance_profile := class<concrete>:
    DamageMultiplier : float = 1.0
    HealthMultiplier : float = 1.0
    Chance : float = 1.0

GetAttackerRarityBaseMultiplier(R : attacker_character_rarity)<transacts> : float =
    case (R):
        attacker_character_rarity.Common => 1.00
        attacker_character_rarity.Rare => 1.20
        attacker_character_rarity.Epic => 1.50
        attacker_character_rarity.Legendary => 2.00
        attacker_character_rarity.Mythic => 2.80
        attacker_character_rarity.BrainrotGod => 4.00
        attacker_character_rarity.Secret => 6.00
        attacker_character_rarity.OG => 8.00

GetAttackerVariantTierProfile(Tier : attacker_variant_tier)<transacts> : attacker_variant_balance_profile =
    case (Tier):
        attacker_variant_tier.Normal => attacker_variant_balance_profile{DamageMultiplier := 1.00, HealthMultiplier := 1.00, Chance := 0.70}
        attacker_variant_tier.Gold => attacker_variant_balance_profile{DamageMultiplier := 1.35, HealthMultiplier := 1.30, Chance := 0.20}
        attacker_variant_tier.Diamond => attacker_variant_balance_profile{DamageMultiplier := 1.85, HealthMultiplier := 1.75, Chance := 0.08}
        attacker_variant_tier.Rainbow => attacker_variant_balance_profile{DamageMultiplier := 2.60, HealthMultiplier := 2.40, Chance := 0.02}

ResolveAttackerVariantDamageMultiplier(Variant : CustomVariant)<transacts> : float =
    if (Variant.UsePresetBalance?):
        TierProfile := GetAttackerVariantTierProfile(Variant.VariantTier)
        return GetAttackerRarityBaseMultiplier(Variant.CharacterRarity) * TierProfile.DamageMultiplier
    return Variant.DamageMultiplier

ResolveAttackerVariantHealthMultiplier(Variant : CustomVariant)<transacts> : float =
    if (Variant.UsePresetBalance?):
        TierProfile := GetAttackerVariantTierProfile(Variant.VariantTier)
        return GetAttackerRarityBaseMultiplier(Variant.CharacterRarity) * TierProfile.HealthMultiplier
    return Variant.HealthMultiplier

ResolveAttackerVariantChance(Variant : CustomVariant)<transacts> : float =
    if (Variant.UsePresetBalance?):
        TierProfile := GetAttackerVariantTierProfile(Variant.VariantTier)
        return TierProfile.Chance
    return Variant.Chance

MapNpcRarityToAttackerRarity(R : npc_rarity)<transacts> : attacker_character_rarity =
    case (R):
        npc_rarity.Common => attacker_character_rarity.Common
        npc_rarity.Rare => attacker_character_rarity.Rare
        npc_rarity.Epic => attacker_character_rarity.Epic
        npc_rarity.Legendary => attacker_character_rarity.Legendary
        npc_rarity.Mythic => attacker_character_rarity.Mythic
        npc_rarity.BrainrotGod => attacker_character_rarity.BrainrotGod
        npc_rarity.Secret => attacker_character_rarity.Secret
        npc_rarity.OG => attacker_character_rarity.OG

CustomRarity := class<concrete><unique>():
    @editable Rarity : npc_rarity = npc_rarity.Common
    @editable Chance : type{_X : float where _X >= 0.0, _X <= 1.0} = 0.0
    @editable DisplayColor : color = color{}

# Add this class definition
HPDisplaySettings := class<concrete>:
    @editable
    KingName : string = "King"
    @editable
    Prop : creative_prop_asset = DefaultCreativePropAsset
    @editable
    ZOffset : int = 100
    @editable
    PropRotation : rotation = rotation{}
    @editable
    PropScale : vector3 = vector3{X:=1.0, Y:=1.0, Z:=1.0}
    @editable
    RowsFont : []font_type = array{}
    @editable
    RowsCustomization : []RowMaterialSettings = array{}
    @editable
    GlobalCustomization : GlobalMaterialSettings = GlobalMaterialSettings{}
    @editable
    RowCount : int = 4

king_character := class<concrete>:
    @editable
    PropAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable
    Location : transform = transform{}
    @editable
    RotationOffset : float = 0.0 
    @editable
    MaxHealth : float = 500.0
    @editable
    CharacterName : string = "King"
    @editable
    AttackTransforms : []transform = array{} 
    @editable
    Variants : []king_variant = array{}  # ✅ ADD THIS LINE
    @editable
    EnableHealthBar : logic = true  # ✅ NEW: Enable HP bar above king
    @editable
    HealthBarSettings : HPDisplaySettings = HPDisplaySettings{}  # ✅ NEW
    @editable
    KingNPCSpawner : npc_spawner_device = npc_spawner_device{}

king_variant := class<concrete>:
    @editable
    VariantName : string = "King"
    @editable
    Level : int = 1
    @editable
    PropAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable
    MaxHealthMultiplier : float = 1.0  # Multiply base king health
    @editable
    PropScale : vector3 = vector3{X:=1.0, Y:=1.0, Z:=1.0}

rebirth_config := class<concrete>:
    @editable
    RebirthLevel : int = 0  # 0 = starting level
    @editable
    RebirthName : string = "Rebirth 0"
    @editable
    DefenderPurchaseLimits : []int = array{}  # One limit per defender type (same order as Defenders array)
    @editable
    GlobalDefenderPurchaseLimit : int = 0  # 0 = disabled, >0 = total purchases allowed across all defender types
    @editable
    KingVariant : king_variant = king_variant{}
    @editable
    RebirthTrigger : trigger_device = trigger_device{}  # Trigger to activate this rebirth
    @editable
    RebirthCost : float = 0.0  # Optional: future currency cost
    @editable
    CannotRebirthDuringGameMessage : hud_message_device = hud_message_device{}
    @editable
    RebirthPropAssets : []creative_prop_asset = array{}  # ✅ CHANGED: Assets instead of props
    @editable
    RebirthPropTransforms : []transform = array{}  # ✅ NEW: One transform per asset
    @editable
    RebirthAccolade : accolades_device = accolades_device{}

defender_projectile_settings := class<concrete>:
    @editable
    ProjectileAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable
    ProjectileSpawnOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 100.0}
    @editable
    ProjectileSpeed : float = 2000.0
    @editable
    ProjectileHitVFX : creative_prop_asset = DefaultCreativePropAsset
    @editable
    VFXDuration : float = 0.5
    @editable
    AttackType : attack_type = attack_type.NormalProjectile
    @editable
    LightningConfig : ?lightning_config = false

defender_combat_settings := class<concrete>:
    @editable
    Damage : float = 10.0
    @editable
    Range : float = 1000.0
    @editable
    FireRate : float = 1.0
    @editable
    MaxHealth : float = 100.0
    @editable
    FreezeEffect : ?freeze_effect_config = false
    @editable
    DamageNumberSettings : ?Damagable_Damage_Number_VFX_Settings = false

defender_audio_settings := class<concrete>:
    @editable
    ShootSound : audio_player_device = audio_player_device{}
    @editable
    HitSound : audio_player_device = audio_player_device{}

defender_animation_settings := class<concrete>:
    @editable
    AttackAnimationProp : creative_prop_asset = DefaultCreativePropAsset
    @editable
    AttackAnimationDuration : float = 0.5
    @editable
    AttackAnimationOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 0.0}

defender_placement_settings := class<concrete>:
    @editable
    PlacementSound : audio_player_device = audio_player_device{}
    @editable
    PlacementVFXAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable
    PlacementVFXDuration : float = 1.0
    @editable
    MainPropPlacementOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 0.0}
    @editable
    UseCarryPreviewProp : logic = false  # ✅ NEW
    @editable
    CarryPreviewPropAsset : creative_prop_asset = DefaultCreativePropAsset  # ✅ NEW - static mesh stand-in

defender_secondary_prop_settings := class<concrete>:
    @editable
    HasSecondaryProp : logic = false
    @editable
    SecondaryPropAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable
    SecondaryPropOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := -50.0}
    @editable
    SecondaryPropRotationOffset : float = 0.0

defender_shop_settings := class<concrete>:
    @editable
    PurchaseCost : int = 100
    @editable
    CurrencyType : string = "Gold"
    @editable
    PurchaseTrigger : trigger_device = trigger_device{}
    @editable
    UpgradeCost : float = 100.0
    @editable
    UpgradeCostMultiplier : float = 1.5
    @editable
    UpgradeVariants : []defender_variant = array{}
    @editable
    AdditionalAutoLevelsAfterVariants : int = 20
    
    


defending_prop := class<concrete>:
    @editable
    DefenderName : string = "Defender"
    @editable
    PropAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable
    InitialRotationOffset : float = 180.0
    @editable
    ShopSettings : defender_shop_settings = defender_shop_settings{}
    @editable
    CombatSettings : defender_combat_settings = defender_combat_settings{}
    @editable
    ProjectileSettings : defender_projectile_settings = defender_projectile_settings{}
    @editable
    AudioSettings : defender_audio_settings = defender_audio_settings{}
    @editable
    AnimationSettings : defender_animation_settings = defender_animation_settings{}
    @editable
    PlacementSettings : defender_placement_settings = defender_placement_settings{}
    @editable
    SecondaryPropSettings : defender_secondary_prop_settings = defender_secondary_prop_settings{}
    @editable
    DefenderImage : texture = UIStuff.Random

    # Attack type enum
attack_type := enum:
    NormalProjectile
    LightningStrike
    None

npc_rarity := enum:
    Common
    Rare
    Epic
    Legendary
    Mythic
    BrainrotGod
    Secret
    OG

NPCRarityToString(Rarity : npc_rarity)<transacts> : string =
    case(Rarity):
        npc_rarity.Common => "Common"
        npc_rarity.Rare => "Rare"
        npc_rarity.Epic => "Epic"
        npc_rarity.Legendary => "Legendary"
        npc_rarity.Mythic => "Mythic"
        npc_rarity.BrainrotGod => "Brainrot God"
        npc_rarity.Secret => "Secret"
        npc_rarity.OG => "OG"

# Freeze effect config
freeze_effect_config := class<concrete>:
    @editable
    FreezeDuration : float = 2.0  # How long enemy is slowed
    @editable
    SpeedMultiplier : float = 0.3  # 0.3 = 30% speed (70% slow)
    @editable
    FreezeVFX : creative_prop_asset = DefaultCreativePropAsset  # Ice particles on enemy
    @editable
    VFXDuration : float = 2.0

# Lightning config
lightning_config := class<concrete>:
    @editable
    SpawnVFXAtDefender : creative_prop_asset = DefaultCreativePropAsset  # Flash at tower
    @editable
    VFXDuration : float = 0.3
    @editable
    SkyHeight : float = 2000.0  # How high above target lightning spawns
    @editable
    LightningSpeed : float = 5000.0  # Falls faster than normal projectile

GetDefenderAutoDamageScalePerLevel(DefenderType : defending_prop) : float =
    if (DefenderType.ProjectileSettings.AttackType = attack_type.LightningStrike):
        return 1.24
    else if (DefenderType.ProjectileSettings.AttackType = attack_type.None):
        return 1.10
    return 1.18

GetDefenderAutoRangeScalePerLevel(DefenderType : defending_prop) : float =
    if (DefenderType.ProjectileSettings.AttackType = attack_type.LightningStrike):
        return 1.04
    else if (DefenderType.ProjectileSettings.AttackType = attack_type.None):
        return 1.08
    return 1.03

GetDefenderAutoFireRateScalePerLevel(DefenderType : defending_prop) : float =
    if (DefenderType.ProjectileSettings.AttackType = attack_type.LightningStrike):
        return 0.96
    else if (DefenderType.ProjectileSettings.AttackType = attack_type.None):
        return 0.98
    return 0.95

GetDefenderAutoHealthScalePerLevel(DefenderType : defending_prop) : float =
    if (DefenderType.ProjectileSettings.AttackType = attack_type.LightningStrike):
        return 1.10
    else if (DefenderType.ProjectileSettings.AttackType = attack_type.None):
        return 1.14
    return 1.12

GetDefenderAutoPriceScalePerLevel(DefenderType : defending_prop) : float =
    if (DefenderType.ProjectileSettings.AttackType = attack_type.LightningStrike):
        return 1.22
    else if (DefenderType.ProjectileSettings.AttackType = attack_type.None):
        return 1.14
    return 1.18

GetDefenderMaxUpgradeLevel(DefenderType : defending_prop) : int =
    return DefenderType.ShopSettings.UpgradeVariants.Length + DefenderType.ShopSettings.AdditionalAutoLevelsAfterVariants

GetDefenderUpgradeCostAtLevel(DefenderType : defending_prop, CurrentLevel : int) : int =
    CombinedMultiplier := DefenderType.ShopSettings.UpgradeCostMultiplier * GetDefenderAutoPriceScalePerLevel(DefenderType)
    if (Cost := Floor[DefenderType.ShopSettings.UpgradeCost * Pow(CombinedMultiplier, CurrentLevel * 1.0)]):
        return Max(1, Cost)
    return 1

GetAttackerEliminationGold(Atk : enemy_type, State : player_state) : int =
    BaseGold := case(Atk.VariantSettings.Rarity):
        npc_rarity.Common => 10
        npc_rarity.Rare => 35
        npc_rarity.Epic => 75
        npc_rarity.Legendary => 175
        npc_rarity.Mythic => 225
        npc_rarity.BrainrotGod => 350
        npc_rarity.Secret => 500
        npc_rarity.OG => 750
    RoundScale := 1.0 + ((State.CurrentRound - 1) * 0.15)
    if (Scaled := Floor[BaseGold * RoundScale]):
        return Max(1, Scaled)
    return BaseGold

GetRoundEndBonusGold(State : player_state, RoundNum : int) : int =
    LoopBonus := State.RoundLoopCount * 25
    return 50 + (RoundNum * 20) + LoopBonus

FormatCompactNumber(Value : int) : string =
    # Get absolute value for magnitude checks
    AbsVal := Abs(Value)

    # Determine sign prefix for negative numbers
    SignPrefix := if (Value < 0) then "-" else ""

    # Values under 1000 are returned as-is
    if (AbsVal < 1000):
        return "{Value}"

    # Thousands (K)
    if (AbsVal < 1000000):
        # Convert int to float for division, then floor back to int
        if (Result := Floor[AbsVal * 1.0 / 1000.0]):
            return "{SignPrefix}{Result}K"

    # Millions (M)
    if (AbsVal < 1000000000):
        if (Result := Floor[AbsVal * 1.0 / 1000000.0]):
            return "{SignPrefix}{Result}M"

    # Billions (B)
    if (AbsVal < 1000000000000):
        if (Result := Floor[AbsVal * 1.0 / 1000000000.0]):
            return "{SignPrefix}{Result}B"

    # Trillions (T) and above
    if (Result := Floor[AbsVal * 1.0 / 1000000000000.0]):
        return "{SignPrefix}{Result}T"

    # Fallback if any floor operation fails (should not happen with valid ints)
    return "{Value}"

defender_variant := class<concrete>:
    @editable
    VariantName : string = ""
    @editable
    Level : int = 1
    @editable
    DamageMultiplier : float = 1.0
    @editable
    RangeMultiplier : float = 1.0
    @editable
    FireRateMultiplier : float = 1.0  # Lower is faster
    @editable
    HealthMultiplier : float = 1.0
    @editable
    PropAsset : creative_prop_asset = DefaultCreativePropAsset  # Visual for this variant
    @editable
    AttackAnimationProp : creative_prop_asset = DefaultCreativePropAsset
    @editable

    @editable
    UseCustomMainPropOffset : logic = false  # If false, use base defender's offset
    
    @editable
    MainPropPlacementOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 0.0}

    @editable UseCustomSecondaryProp : logic = false  # If false, use base defender's secondary prop
    
    @editable
    SecondaryPropAsset : creative_prop_asset = DefaultCreativePropAsset
    
    @editable
    SecondaryPropOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := -50.0}
    
    @editable
    SecondaryPropRotationOffset : float = 0.0

VariantNPCSpawner := class<concrete>():
    @editable VariantName : string = ""
    @editable NPCSpawner : npc_spawner_device = npc_spawner_device{}
    @editable WalkAnimation : ?animation_sequence = false
    @editable AttackAnimation : ?animation_sequence = false

enemy_combat_settings := class<concrete>:
    @editable
    Damage : float = 10.0
    @editable
    Range : float = 150.0
    @editable
    MaxHealth : float = 40.0
    @editable
    AttackInterval : float = 1.0
    @editable
    MovementSpeed : float = 300.0
    @editable
    StopDistance : float = 100.0

enemy_audio_settings := class<concrete>:
    @editable
    AttackSound : audio_player_device = audio_player_device{}
    @editable
    HitSound : audio_player_device = audio_player_device{}
    @editable
    DefeatedSound : audio_player_device = audio_player_device{}

enemy_health_bar_settings := class<concrete>:
    @editable
    EnableHealthBar : logic = false
    @editable
    HealthBarSettings : HPDisplaySettings = HPDisplaySettings{}

enemy_variant_settings := class<concrete>:
    @editable
    Rarity : npc_rarity = npc_rarity.Common
    @editable
    RequireEvent : ?string = false
    @editable
    VariantNPCSpawners : []VariantNPCSpawner = array{}
    @editable
    DamageNumberSettings : ?Damagable_Damage_Number_VFX_Settings = false

enemy_type := class<concrete>:
    @editable
    EnemyName : string = "Enemy"
    @editable
    NPCDefinition : npc_spawner_device = npc_spawner_device{}
    @editable
    WalkAnimation : ?animation_sequence = false
    @editable
    AttackAnimation : ?animation_sequence = false
    @editable
    InitialRotationOffset : float = 180.0
    @editable
    EnemyNPCTeam : int = 2
    @editable
    CombatSettings : enemy_combat_settings = enemy_combat_settings{}
    @editable
    AudioSettings : enemy_audio_settings = enemy_audio_settings{}
    @editable
    HealthBarSettings : enemy_health_bar_settings = enemy_health_bar_settings{}
    @editable
    VariantSettings : enemy_variant_settings = enemy_variant_settings{}

class_selector_handler := class:
    Index : int
    Controller : tower_defense_controller
    
    HandleClassSwitched(Agent:agent):void =
        if (Cfg := Controller.PlayerConfigs[Index]):
            Controller.OnClassSwitch(Agent, Cfg, Index)  # ✅ Pass index

join_plot_trigger_handler := class:
    Index : int
    Controller : tower_defense_controller

    OnTriggered(MAgent : ?agent) : void =
        if (Agent := MAgent?):
            Controller.OnJoinPlotTriggered(Agent, Index)

plot_settings := class<concrete>:
    @editable
    Selector : class_and_team_selector_device = class_and_team_selector_device{}
    @editable
    JoinPlotTrigger : trigger_device = trigger_device{}
    @editable
    ConfigTeleporter : teleporter_device = teleporter_device{}
    @editable
    AutoAssignClass : logic = true
    @editable
    JoinPlotPropAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable
    JoinPlotPropTransform : transform = transform{}
    @editable
    KingBillboard : billboard_device = billboard_device{}
    @editable
    GameStatusBillboard : billboard_device = billboard_device{}
    @editable
    FarmManager : ?TD_Farm_Manager = false
    @editable
    RebirthCinematicSequence : cinematic_sequence_device = cinematic_sequence_device{}

player_placement_settings := class<concrete>:
    @editable
    Manipulator : prop_manipulator_device = prop_manipulator_device{}
    @editable
    PlacementZones : []placement_zone = array{}
    @editable
    ConfirmPlacementInput : input_trigger_device = input_trigger_device{}
    @editable
    CancelPlacementInput : input_trigger_device = input_trigger_device{}
    @editable
    ValidPlacementMaterial : ?material = false
    @editable
    InvalidPlacementMaterial : ?material = false
    @editable
    MinDefenderSpacing : float = 150.0
    @editable
    DefenderUIButtons : []button_device = array{}

    
round_progression_scaling_settings := class<concrete>:
    @editable
    EnableScaling : logic = true
    @editable
    AttackerDamagePerRoundMultiplier : float = 1.08
    @editable
    AttackerHealthPerRoundMultiplier : float = 1.10
    @editable
    KingHealthPerRoundMultiplier : float = 1.06


player_gameplay_settings := class<concrete>:
    @editable
    StartWavesTrigger : trigger_device = trigger_device{}
    @editable
    PauseButton : button_device = button_device{}
    @editable
    StopButton : button_device = button_device{}
    @editable
    ToggleKingHealthUIButton : button_device = button_device{}
    @editable
    Rounds : []round_config = array{}
    @editable
    WinTrigger : trigger_device = trigger_device{}
    @editable
    ContinueUIConfig : continue_ui_config = continue_ui_config{}
    @editable
    EnemyPathWaypoints : []transform = array{}
    @editable
    EnemySpawnTransforms : []transform = array{}
    @editable
    RoundProgressionScaling : round_progression_scaling_settings = round_progression_scaling_settings{}
    @editable
    AttackerEliminatedAccolade : accolades_device = accolades_device{}
    @editable
    GameLostAccolade : accolades_device = accolades_device{}
    @editable
    GameStoppedAccolade : accolades_device = accolades_device{}
    @editable
    RoundWonAccolade : accolades_device = accolades_device{}
    @editable
    DefenderPlacedAccolade : accolades_device = accolades_device{}
    @editable
    DefenderUpgradedAccolade : accolades_device = accolades_device{}


player_message_settings := class<concrete>:
    @editable
    CannotPlaceDuringRoundMessage : hud_message_device = hud_message_device{}
    @editable
    CannotStartDuringRoundMessage : hud_message_device = hud_message_device{}
    @editable
    CanOnlyPauseStopDuringRoundMessage : hud_message_device = hud_message_device{}

player_route_settings := class<concrete>:
    @editable
    KingRoutes : []king_route = array{}
    @editable
    RouteSwitchTrigger : trigger_device = trigger_device{}
    @editable
    RouteSelectionUIConfig : king_route_selection_ui_config = king_route_selection_ui_config{}
    @editable
    CannotSwitchDuringGameMessage : hud_message_device = hud_message_device{}

player_king_death_settings := class<concrete>:
    @editable
    KingDeathConfig : king_death_config = king_death_config{}


# Per-player configuration
player_config := class<concrete>:
    @editable
    PlotSettings : plot_settings = plot_settings{}
    @editable
    PlacementSettings : player_placement_settings = player_placement_settings{}
    @editable
    GameplaySettings : player_gameplay_settings = player_gameplay_settings{}
    @editable
    MessageSettings : player_message_settings = player_message_settings{}
    @editable
    RouteSettings : player_route_settings = player_route_settings{}
    @editable
    KingDeathSettings : player_king_death_settings = player_king_death_settings{}
    @editable
    Defenders : []defending_prop = array{}
    @editable
    Attackers : []enemy_type = array{}
    @editable
    InitialGlobalDefenderPurchaseLimit : int = 10  # Starting total defender purchases allowed before rebirth upgrades

    var CurrentRound : int = 0
    var RoundInProgress : logic = false
    var RoundUI : ?canvas = false  # Round display
    var RoundText : ?text_block = false
    var CurrentJoinPlotProp : ?creative_prop = false
    var IsOccupied : logic = false
    var OccupiedByAgent : ?agent = false

# Struct types for tracking props and their health
defense_unit := struct:
    Prop : creative_prop
    Health : float
    DefenderTypeIndex : int
    CurrentVariantLevel : int
    MaybeVariant : ?CustomVariant
    SecondaryProp : ?creative_prop
    PlacementID : int = -1
    ButtonIndex : int = -1
    IsPlayingAttackAnim : logic = false
    FromHotbar : logic = false

enemy_state := enum{ Walking, Attacking, Dead }
    
enemy_unit := struct:
    ID : int
    Agent : agent
    Health : float
    MaxHealth : float
    AttackerIndex : int
    IsAttacking : logic
    HealthBarProp : ?creative_prop
    HealthBarID : string = ""
    IsDead : logic
    ScaledDamage : float
    MaybeVariant : ?CustomVariant
    FrozenUntil : float = 0.0
    CurrentSpeedMultiplier : float = 1.0

defender_attack_priority := enum:
    Closest
    Farthest
    LowestHP

var ActiveTDControllerByPlayer : weak_map(player, logic) = map{}
    
player_state := class<concrete>:
    Config : player_config = player_config{}
    var Defenses : []defense_unit = array{}
    var Enemies : []enemy_unit = array{}
    var HPTrackerRunning : [int]logic = map{}
    var KingHealth : float = 500.0
    var KingHealthBar : ?color_block = false
    var KingHealthText : ?text_block = false
    var KingUIContainer : ?widget = false
    var CurrentRound : int = 0  
    var RoundInProgress : logic = false  
    var RoundUI : ?canvas = false  
    var RoundText : ?text_block = false  
    var UsedButtonIndices : []int = array{}
    var DefenderLastFireTime : [int]float = map{}
    var EnemyRemovalLock : logic = false
    var DefenderRemovalLock : logic = false
    var GameRunning : logic = false 
    var GamePaused : logic = false
    var PausedAtRound : int = 0
    var PausedAtWave : int = 0
    var RoundLoopCount : int = 0
    var CurrentRebirthLevel : int = 0
    var DefenderPurchaseCounts : [int]int = map{}
    var CurrentKingProp : ?creative_prop = false
    var CurrentKingMaxHealth : float = 500.0
    var ContinueUICanvas : ?canvas = false
    var WaitingForContinueChoice : logic = false
    var SelectedKingRoute : int = -1
    var KingRouteProgress : [int]int = map{}
    var RouteSelectionUICanvas : ?canvas = false
    var WaitingForRouteSelection : logic = false
    var CurrentRebirthProps : []creative_prop = array{}
    var KingHealthBarProp : ?creative_prop = false 
    var KingHPBarFollowToken : int = 0
    var SelectedUpgradePlacementID : int = -1
    var DefenderAttackPriority : [int]defender_attack_priority = map{}
    var DefenderPurchaseLimits : [int]int = map{}
    var GlobalDefenderPurchaseLimit : int = 0
    var KingUIEnabled : logic = true


continue_ui_config := class<concrete>:
    @editable
    BackgroundTexture : texture = UIStuff.Random
    @editable
    BackgroundSize : vector2 = vector2{X := 600.0, Y := 300.0}
    @editable
    QuestionText : string = "Do you want to continue?"
    @editable
    ContinueButtonText : string = "Continue"
    @editable
    StopButtonText : string = "Stop"

carried_defender := class:
    Prop : creative_prop
    DefenderIndex : int
    CurrentVariantLevel : int = 0
    CarryID : int = 0
    CountsAsShopPurchase : logic = false
    CarryingAgent : agent
    var IsInValidZone : logic = false

purchase_defender_handler := class:
    Controller : tower_defense_controller
    Agent : agent
    DefenderIndex : int
    Config : player_config
    
    OnTriggered(MAgent : ?agent) : void =
        if (TriggeringAgent := MAgent?, TriggeringAgent = Agent):
            if (State := Controller.States[Agent]):
                if (State.GameRunning = true):
                    Controller.ShowFailureMessage(Agent, "Cannot Place During Round!")
                    return

                # ✅ ADD THIS: Block if already carrying a defender
                var AlreadyCarrying : logic = false
                for (Carried : Controller.CarriedDefenders):
                    if (Carried.CarryingAgent = Agent):
                        set AlreadyCarrying = true
                if (AlreadyCarrying?):
                    return

                if (State1 := Controller.States[Agent]):
                    if (State1.GlobalDefenderPurchaseLimit > 0):
                        var TotalPurchased : int = 0
                        for (CountIdx -> Count : State1.DefenderPurchaseCounts):
                            set TotalPurchased += Count
                        if (TotalPurchased >= State1.GlobalDefenderPurchaseLimit):
                            return
                    else:
                        if (Limit := State1.DefenderPurchaseLimits[DefenderIndex]):
                            var Count : int = 0
                            if (C := State1.DefenderPurchaseCounts[DefenderIndex]):
                                set Count = C
                            if (Count >= Limit):
                                return
                
                if (DefenderIndex >= 0, DefenderIndex < Config.Defenders.Length):
                    if (Def := Config.Defenders[DefenderIndex]):
                        if (Character := TriggeringAgent.GetFortCharacter[]):
                            ViewRot := Character.GetViewRotation()
                            Forward := ViewRot.GetLocalForward()
                            SpawnPos := Character.GetTransform().Translation + Forward * 300.0
                            
                            DefRot := MakeRotation(vector3{X:=0.0,Y:=0.0,Z:=1.0}, DegreesToRadians(Def.InitialRotationOffset))
                            var PreviewAsset : creative_prop_asset = Def.PropAsset
                            if (Def.PlacementSettings.UseCarryPreviewProp?):
                                set PreviewAsset = Def.PlacementSettings.CarryPreviewPropAsset
                            Result := SpawnProp(PreviewAsset, SpawnPos, DefRot)
                            if (SpawnedProp := Result(0)?):
                                NewCarryID := Controller.NextCarryID
                                set Controller.NextCarryID = Controller.NextCarryID + 1
                                NewCarried := carried_defender{
                                    Prop := SpawnedProp,
                                    DefenderIndex := DefenderIndex,
                                    CarryingAgent := TriggeringAgent,
                                    CarryID := NewCarryID
                                }
                                set Controller.CarriedDefenders += array{NewCarried}
                                
                                if (Agent1 := agent[Agent]):
                                    Config.PlacementSettings.ConfirmPlacementInput.Disable()
                                    Config.PlacementSettings.CancelPlacementInput.Disable()
                                    Config.PlacementSettings.ConfirmPlacementInput.Enable()
                                    Config.PlacementSettings.CancelPlacementInput.Enable()
                                    Config.PlacementSettings.ConfirmPlacementInput.Register(Agent1)
                                    Config.PlacementSettings.CancelPlacementInput.Register(Agent1)
                                
                                spawn{Controller.FollowPlayerWithPreview(SpawnedProp, TriggeringAgent, DefenderIndex, Config)}
                                spawn{Controller.HandlePlacementInputs(TriggeringAgent, SpawnedProp, DefenderIndex, Config)}

upgrade_button_handler := class:
    Controller : tower_defense_controller
    Agent : agent
    ButtonIndex : int
    
    OnInteracted(InteractingAgent : agent) : void =
        if (InteractingAgent = Agent):
            if (State := Controller.States[Agent]):
                for (Def : State.Defenses):
                    if (Def.ButtonIndex = ButtonIndex):
                        Controller.OpenDefenderUpgradeUI(Agent, Def.PlacementID)


rebirth_trigger_handler := class:
    Controller : tower_defense_controller
    Agent : agent
    RebirthIndex : int
    
    OnTriggered(MAgent : ?agent) : void =
        if (TriggeringAgent := MAgent?, TriggeringAgent = Agent):
            spawn{Controller.HandleRebirth(Agent, RebirthIndex)}

pause_button_handler := class:
    Controller : tower_defense_controller
    Agent : agent
    
    OnInteracted(InteractingAgent : agent) : void =
        if (InteractingAgent = Agent):
            Controller.HandlePauseToggle(Agent)

stop_button_handler := class:
    Controller : tower_defense_controller
    Agent : agent

    OnInteracted(InteractingAgent : agent) : void =
        if (InteractingAgent = Agent):
            Controller.HandleStopGame(Agent)

king_ui_toggle_button_handler := class:
    Controller : tower_defense_controller
    Agent : agent

    OnInteracted(InteractingAgent : agent) : void =
        if (InteractingAgent = Agent):
            Controller.HandleKingUIToggle(Agent)

custom_target_info := struct:
    Target : agent
    HasLineOfSight : logic
    Attitude : logic

tower_defense_enemy_behavior := class(npc_behavior):
    var Controller : tower_defense_controller = tower_defense_controller{}
    var EnemyID : int = 0
    var OwnerAgent : ?agent = false
    ReadyEvent : event() = event(){}

    OnBegin<override>()<suspends>:void =
        ReadyEvent.Await()
        
        if:
            NAgent := GetAgent[]
            Owner := OwnerAgent?
            State := Controller.States[Owner]
            Character := NAgent.GetFortCharacter[]
            Nav := Character.GetNavigatable[]
        then:
            # ✅ WALK THROUGH WAYPOINTS TO REACH KING
            for (Waypoint : State.Config.GameplaySettings.EnemyPathWaypoints):
                FixedWaypoint := Controller.FixTransform(Waypoint)
                NavTarget := MakeNavigationTarget(FixedWaypoint.Translation)
                Nav.NavigateTo(NavTarget, ?ReachRadius := 100.0)
                Sleep(0.5)
            
            # ✅ NAVIGATE TO KING POSITION
            if (State.SelectedKingRoute >= 0, State.SelectedKingRoute < State.Config.RouteSettings.KingRoutes.Length):
                if (Route := State.Config.RouteSettings.KingRoutes[State.SelectedKingRoute]):
                    KingPos := Controller.FixTransform(Route.InitialKing.Location).Translation
                    FinalTarget := MakeNavigationTarget(KingPos)
                    Nav.NavigateTo(FinalTarget, ?ReachRadius := 150.0)
                    
                    # ✅ ATTACK KING LOOP
                    Controller.AttackKing(NAgent, EnemyID, Owner)
    
        
# Main device
tower_defense_controller := class(creative_device):
    @editable
    PlayerConfigs : []player_config = array{}
    @editable
    CarryOffset : vector3 = vector3{X := 100.0, Y := 0.0, Z := 50.0}  # NEW: for carrying
    @editable Rarities : []CustomRarity = array{}
    @editable Variants : []CustomVariant = array{CustomVariant{Name := "None"}}
    @editable AllEvents : []CustomEvent = array{}
    @editable
    EconomyManager : economy_manager = economy_manager{}
    @editable
    TDPersistenceManager : Base_TD_Persistence_Manager = Base_TD_Persistence_Manager{}
    @editable AutoAssignPlot : logic = false
    var CurrentEvent : ?CustomEvent = false
    DefenderUpgradeUI : ExtraUIStuff.DefenderUpgradeWBP = ExtraUIStuff.DefenderUpgradeWBP{}
    var TextManager : text_display_manager_device = text_display_manager_device{}
    @editable
    CharacterInventory : ?InventoryManager = false
    @editable
    GlobalFailureMessage : hud_message_device = hud_message_device{}


    var States : [agent]player_state = map{}
    var PlayerToAgent : [player]agent = map{}
    var CarriedDefenders : []carried_defender = array{}  # NEW: track carried props
    var NextCarryID : int = 1
         
    OnBegin<override>()<suspends>:void =
        GetSimulationElapsedTime()
        set TextManager = text_display_manager_device{}
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerJoined)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerLeft)
        InitializeEvents()
    
        # ✅ SPAWN JOIN PLOT PROPS FOR ALL CONFIGS AT START
        for(Idx := 0..Self.PlayerConfigs.Length-1):
            if (Cfg := Self.PlayerConfigs[Idx]):
                # Hard reset runtime occupancy on match/device start.
                set Cfg.IsOccupied = false
                set Cfg.OccupiedByAgent = false
                Cfg.PlotSettings.JoinPlotTrigger.Enable()
                SpawnJoinPlotProp(Cfg)
        
        Players := GetPlayspace().GetPlayers()
        for (P : Players):
            if (P.IsActive[]):
                # Clear any stale weak-map lock for players already present before subscriptions finished.
                if (set ActiveTDControllerByPlayer[P] = false) {}
                OnPlayerJoined(P)
        for (Idx := 0..Self.PlayerConfigs.Length-1):
            if (Cfg := Self.PlayerConfigs[Idx]):
                Handler := class_selector_handler{Index := Idx, Controller := Self}
                Cfg.PlotSettings.Selector.ClassSwitchedEvent.Subscribe(Handler.HandleClassSwitched)
                JoinHandler := join_plot_trigger_handler{Index := Idx, Controller := Self}
                Cfg.PlotSettings.JoinPlotTrigger.TriggeredEvent.Subscribe(JoinHandler.OnTriggered)
                Cfg.GameplaySettings.StartWavesTrigger.TriggeredEvent.Subscribe(Self.HandleStartWaves)
                Cfg.PlotSettings.Selector.Disable()
                Cfg.PlotSettings.JoinPlotTrigger.Enable()


    # ✅ PLAYER JOINED EVENT
    var InitializedPlayers : []player = array{}
    OnPlayerJoined(Player : player) : void =
        Print("PLAYER JOINED")
        # Clear any stale lock state from prior sessions/disconnect races.
        if (set ActiveTDControllerByPlayer[Player] = false) {}
        # ✅ SKIP IF ALREADY INITIALIZED
        if (InitializedPlayers.Find[Player]):
            Print("Player already initialized, skipping")
            return
        
        set InitializedPlayers += array{Player}
        # ✅ REMOVED AUTO-ASSIGNMENT - Players must click Join Plot prop
        Print("Player joined but not auto-assigned (waiting for Join Plot interaction)")

    SpawnJoinPlotProp(Cfg:player_config):void =
        # Dispose old prop if it exists
        if (OldProp := Cfg.CurrentJoinPlotProp?):
            if (OldProp.IsValid[]):
                OldProp.Dispose()
        
        # Spawn new prop
        FixedTransform := FixTransform(Cfg.PlotSettings.JoinPlotPropTransform)

        Result := SpawnProp(Cfg.PlotSettings.JoinPlotPropAsset, FixedTransform.Translation, FixedTransform.Rotation)
        if (NewProp := Result(0)?):
            NewProp.Show()
            set Cfg.CurrentJoinPlotProp = option{NewProp}
            Print("🔥 SPAWNED JOIN PLOT PROP - STORED")
        else:
            Print("🔥 FAILED TO SPAWN JOIN PLOT PROP!")

            
    OnJoinPlotTriggered(Agent:agent, ConfigIndex:int):void =
        if (P := player[Agent], not P.IsActive[]):
            return
        if (P := player[Agent], Cfg := PlayerConfigs[ConfigIndex]):
            if (ActiveTDControllerByPlayer[P]?):
                Print("JOIN BLOCKED: PLAYER LOCKED TO EXISTING/PENDING PLOT")
                Cfg.MessageSettings.CannotStartDuringRoundMessage.SetText(StringToMessage("Already Have A Plot!"))
                Cfg.MessageSettings.CannotStartDuringRoundMessage.Show(Agent)
                SendPlayerBackToAssignedPlot(Agent)
                return

            # If already assigned to any plot, reject and return player to owned plot.
            for (ExistingCfg : PlayerConfigs):
                if (ExistingCfg.OccupiedByAgent? = Agent):
                    Print("JOIN BLOCKED: PLAYER ALREADY IN ANOTHER PLOT")
                    Cfg.MessageSettings.CannotStartDuringRoundMessage.SetText(StringToMessage("Already Have A Plot!"))
                    Cfg.MessageSettings.CannotStartDuringRoundMessage.Show(Agent)
                    SendPlayerBackToAssignedPlot(Agent)
                    return

            if (Cfg.IsOccupied?):
                Print("JOIN BLOCKED: PLOT IS OCCUPIED")
                Cfg.MessageSettings.CannotStartDuringRoundMessage.SetText(StringToMessage("Already Have A Plot!"))
                Cfg.MessageSettings.CannotStartDuringRoundMessage.Show(Agent)
                return

            # Lock immediately to prevent rapid multi-trigger joins before class switch callback finishes.
            if (set ActiveTDControllerByPlayer[P] = true) {}
            Cfg.PlotSettings.Selector.Enable()
            Cfg.PlotSettings.Selector.ChangeClass(Agent)

    InitializeAndAssignPlayer(InAgent : agent)<suspends> : void=
        Sleep(0.1)
        if (P := player[InAgent], not P.IsActive[]): 
            return
        
        var FoundConfig : ?player_config = false
        var FoundIndex : int = -1
        
        # If global AutoAssignPlot is enabled, pick first available config
        if (AutoAssignPlot?):
            for(idx := 0..PlayerConfigs.Length-1):
                if (PCfg := PlayerConfigs[idx], not FoundConfig?):
                    set FoundConfig = option{PCfg}
                    set FoundIndex = idx  # ✅ Track index here
        else:
            # Otherwise check for configs with AutoAssignClass enabled
            for(idx := 0..PlayerConfigs.Length-1):
                if (PCfg := PlayerConfigs[idx], not FoundConfig?):
                    if(PCfg.PlotSettings.AutoAssignClass?):
                        set FoundConfig = option{PCfg}
                        set FoundIndex = idx  # ✅ Track index here
        
        # Assign to config if found
        if (SelectedConfig := FoundConfig?):
            OnClassSwitch(InAgent, SelectedConfig, FoundIndex)  # ✅ Pass index
        else:
            Print("⚠️ NO CONFIG AVAILABLE FOR AUTO-ASSIGN")

    ShowFailureMessage(Agent : agent, Text : string) : void =
        GlobalFailureMessage.SetText(StringToMessage(Text))
        GlobalFailureMessage.Show(Agent)

    ApplyDefenderLimitsForCurrentRebirth(Agent : agent) : void =
        if (State := States[Agent], Cfg := State.Config):
            set State.DefenderPurchaseLimits = map{}
            set State.GlobalDefenderPurchaseLimit = Cfg.InitialGlobalDefenderPurchaseLimit
            if (State.SelectedKingRoute >= 0, State.SelectedKingRoute < Cfg.RouteSettings.KingRoutes.Length):
                if (Route := Cfg.RouteSettings.KingRoutes[State.SelectedKingRoute]):
                    if (State.CurrentRebirthLevel >= 0, State.CurrentRebirthLevel < Route.RouteRebirths.Length):
                        if (RebirthCfg := Route.RouteRebirths[State.CurrentRebirthLevel]):
                            var NewLimits : [int]int = map{}
                            if (RebirthCfg.DefenderPurchaseLimits.Length > 0):
                                for (LimitIdx := 0..RebirthCfg.DefenderPurchaseLimits.Length - 1):
                                    if (Limit := RebirthCfg.DefenderPurchaseLimits[LimitIdx]):
                                        if (set NewLimits[LimitIdx] = Limit) {}
                            set State.DefenderPurchaseLimits = NewLimits
                            set State.GlobalDefenderPurchaseLimit = RebirthCfg.GlobalDefenderPurchaseLimit

    RefreshDefenderShopPurchaseText(Agent : agent) : void =
        if (State := States[Agent], Cfg := State.Config):
            var TotalPurchased : int = 0
            for (CountIdx -> Count : State.DefenderPurchaseCounts):
                set TotalPurchased += Count

            if (Cfg.Defenders.Length > 0):
                for (DefIdx := 0..Cfg.Defenders.Length - 1):
                    if (Def := Cfg.Defenders[DefIdx]):
                        var Purchased : int = 0
                        if (CurrentCount := State.DefenderPurchaseCounts[DefIdx]):
                            set Purchased = CurrentCount

                        var LimitSuffix : string = "{Purchased}/∞"
                        if (State.GlobalDefenderPurchaseLimit > 0):
                            set LimitSuffix = "{TotalPurchased}/{State.GlobalDefenderPurchaseLimit} Total"
                        else:
                            if (Limit := State.DefenderPurchaseLimits[DefIdx]):
                                set LimitSuffix = "{Purchased}/{Limit}"
                        Print("SHOP COUNT [{Def.DefenderName}] {LimitSuffix}")


    GetDefenderPurchaseStatusText(State : player_state, DefenderIndex : int) : string =
        if (DefenderIndex >= 0, DefenderIndex < State.Config.Defenders.Length):
            if (Def := State.Config.Defenders[DefenderIndex]):
                var Purchased : int = 0
                if (CurrentCount := State.DefenderPurchaseCounts[DefenderIndex]):
                    set Purchased = CurrentCount

                var TotalPurchased : int = 0
                for (Idx -> Count : State.DefenderPurchaseCounts):
                    set TotalPurchased += Count

                if (State.GlobalDefenderPurchaseLimit > 0):
                    return "{Def.DefenderName}: {TotalPurchased}/{State.GlobalDefenderPurchaseLimit} Total"

                if (Limit := State.DefenderPurchaseLimits[DefenderIndex]):
                    return "{Def.DefenderName}: {Purchased}/{Limit}"

                return "{Def.DefenderName}: {Purchased}/∞"
        return "Defender"
        
    OnPlayerLeft(Player:player):void =
        Print("PLAYER LEFT: CLEANING UP")
        var LeavingAgent : ?agent = false
        if (MappedAgent := PlayerToAgent[Player]):
            set LeavingAgent = option{MappedAgent}
        else if (ResolvedAgent := agent[Player]):
            # Fallback in case PlayerToAgent was already rebuilt before this callback runs.
            set LeavingAgent = option{ResolvedAgent}

        if (Agent := LeavingAgent?):
            Print("FOUND AGENT FOR LEAVING PLAYER")
            if (State := States[Agent]):
                if (HotbarMgr := CharacterInventory?.HotbarManagerRef?):
                    HotbarMgr.PersistHotbarToInventory(Player)
                # Return placed defenders before disposal so players keep their towers on reconnect.
                ReturnAllDefendersToInventory(Agent, ?ForcedPlayer := option{Player})
                # Dispose all defender props
                for (Def : State.Defenses):
                    if (Def.Prop.IsValid[]):
                        Def.Prop.Dispose()
                    if (SecondaryProp := Def.SecondaryProp?):
                        if (SecondaryProp.IsValid[]):
                            SecondaryProp.Dispose()
                    
                # Kill all enemy NPCs  
                for (Enemy : State.Enemies):
                    if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                        if (Dmg := damageable[EnemyChar]):
                            Dmg.Damage(99999.0)
                    if (HPBar := Enemy.HealthBarProp?):
                        if (Enemy.HealthBarID <> ""):
                            TextManager.DisposePropMaterial(Enemy.HealthBarID)
                        HPBar.Dispose()
                
                # ✅ CLEANUP PLACEMENT SPOTS
                for (Def : State.Defenses):
                    if (Def.ButtonIndex >= 0):
                        if (Btn := State.Config.PlacementSettings.DefenderUIButtons[Def.ButtonIndex]):
                            Btn.Disable()
                set State.UsedButtonIndices = array{}
                
                # ✅ CLEANUP REBIRTH PROPS
                for (Prop : State.CurrentRebirthProps):
                    if (Prop.IsValid[]):
                        Prop.Dispose()
                
                # ✅ CLEANUP KING HP BAR
                if (KingHPBar := State.KingHealthBarProp?):
                    if (KingHPBar.IsValid[]):
                        KingHPBar.Dispose()
                
                # Clean up carried defenders for this player
                var NewCarriedList : []carried_defender = array{}
                for (Carried : CarriedDefenders):
                    if (Carried.CarryingAgent <> Agent):
                        set NewCarriedList += array{Carried}
                    else:
                        if (Carried.Prop.IsValid[]):
                            Carried.Prop.Dispose()
                set CarriedDefenders = NewCarriedList
                ReturnCarriedDefendersToInventory(Agent, ?ForcedPlayer := option{Player})
                if (State.CurrentRound >= 0, State.CurrentRound < State.Config.GameplaySettings.Rounds.Length):
                    if (RoundCfg := State.Config.GameplaySettings.Rounds[State.CurrentRound]):
                        var LeavingDisplayRound : int = RoundCfg.RoundNumber
                        if (State.RoundLoopCount > 0):
                            set LeavingDisplayRound = RoundCfg.RoundNumber + State.RoundLoopCount
                        if (PlayerStats := TDPersistenceManager.GetPlayerStats[Player]):
                            if (LeavingDisplayRound > PlayerStats.HighestRoundReached):
                                TDPersistenceManager.UpdateHighestRoundReached(Player, LeavingDisplayRound)
                # Leaving/disconnect should end the run; do not resume round progress on reconnect.
                TDPersistenceManager.UpdateCurrentRound(Player, 0)
                    
                # Remove UI
                if (UI := State.KingUIContainer?):
                    if (PlayerUI := GetPlayerUI[Player]):
                        PlayerUI.RemoveWidget(UI)
                if (RoundUI := State.RoundUI?):
                    if (PlayerUI := GetPlayerUI[Player]):
                        PlayerUI.RemoveWidget(RoundUI)
                if (PlayerUI := GetPlayerUI[Player]):
                    PlayerUI.RemoveWidget(DefenderUpgradeUI)
    
                # ✅ CLEAR BILLBOARD WHEN PLAYER LEAVES
                State.Config.PlotSettings.KingBillboard.SetText(StringToMessage("Empty"))
    
                # Remove from States map
                var NewStates : [agent]player_state = map{}
                for (Key -> Value : States):
                    if (Key <> Agent):
                        if (set NewStates[Key] = Value) {}
                set States = NewStates

                # ✅ MARK CONFIG AS NO LONGER OCCUPIED
                set State.Config.IsOccupied = false
                set State.Config.OccupiedByAgent = false

                # ✅ ENABLE THE SELECTOR AGAIN
                State.Config.PlotSettings.JoinPlotTrigger.Enable()
                Print("🔥 JOIN TRIGGER RE-ENABLED")
                
                SpawnJoinPlotProp(State.Config)

            
                # Remove from PlayerToAgent map   
                var NewPlayerToAgent : [player]agent = map{}
                for (Key -> Value : PlayerToAgent):
                    if (Key <> Player):
                        if (set NewPlayerToAgent[Key] = Value) {}
                set PlayerToAgent = NewPlayerToAgent
                
                Print("PLAYER CLEANUP COMPLETE")

        # Always clear player identity mappings even if state was already removed.
        RemovePlayerMapping(Player)
        RemoveFromInitializedPlayers(Player)
        ClearTDControllerLock(Player)


    ClearTDControllerLock(Player : player) : void =
        if (set ActiveTDControllerByPlayer[Player] = false) {}

    SendPlayerBackToAssignedPlot(Agent : agent) : void =
        for (Cfg : PlayerConfigs):
            if (Cfg.OccupiedByAgent? = Agent):
                spawn{DelayedTeleport(Agent, Cfg)}
                return

    RemovePlayerMapping(Player : player) : void =
        var NewPlayerToAgent : [player]agent = map{}
        for (Key -> Value : PlayerToAgent):
            if (Key <> Player):
                if (set NewPlayerToAgent[Key] = Value) {}
        set PlayerToAgent = NewPlayerToAgent

    RemoveFromInitializedPlayers(Player : player) : void =
        var NewInitialized : []player = array{}
        for (Existing : InitializedPlayers):
            if (Existing <> Player):
                set NewInitialized += array{Existing}
        set InitializedPlayers = NewInitialized

    ReturnAllDefendersToInventory(Agent : agent, ?ForcedPlayer : ?player = false) : void =
        if (State := States[Agent], Cfg := State.Config):
            var TargetPlayer : ?player = false
            if (P := ForcedPlayer?):
                set TargetPlayer = option{P}
            else if (P := player[Agent]):
                set TargetPlayer = option{P}

            if (Inv := CharacterInventory?, P := TargetPlayer?):
                var ReturnedAny : logic = false
                for (Def : State.Defenses):
                    if (Def.DefenderTypeIndex >= 0):  # skip king
                        if (DefType := Cfg.Defenders[Def.DefenderTypeIndex]):
                            # Compute scaled damage at current upgrade level
                            var DmgInt : int = 0
                            var FinalDamage : float = DefType.CombatSettings.Damage
                            if (Def.CurrentVariantLevel > 0, Def.CurrentVariantLevel <= DefType.ShopSettings.UpgradeVariants.Length):
                                if (Variant := DefType.ShopSettings.UpgradeVariants[Def.CurrentVariantLevel - 1]):
                                    set FinalDamage = DefType.CombatSettings.Damage * Variant.DamageMultiplier
                            set FinalDamage = FinalDamage * Pow(GetDefenderAutoDamageScalePerLevel(DefType), Def.CurrentVariantLevel * 1.0)
                            if (D := Floor[FinalDamage]):
                                set DmgInt = D

                            if (not Def.FromHotbar?):
                                # Only return to inventory if it was a shop purchase, not a hotbar placement
                                Inv.AddTowerToInventory(P, DefType.DefenderName, "Tower", DmgInt, DefType.DefenderImage, ?UpgradeLevel := Def.CurrentVariantLevel)
                                set ReturnedAny = true

                            if (Def.Prop.IsValid[]):
                                Def.Prop.Dispose()
                            if (Secondary := Def.SecondaryProp?):
                                if (Secondary.IsValid[]):
                                    Secondary.Dispose()
                # Force a final inventory persistence flush after all returns are applied.
                if (ReturnedAny?):
                    Inv.SaveInventoryToPersistenceFromStoredState(P)

            # Clear all non-king defenses
            var NewDefenses : []defense_unit = array{}
            for (Def : State.Defenses):
                if (Def.DefenderTypeIndex = -1):
                    set NewDefenses += array{Def}
            set State.Defenses = NewDefenses

    ReturnCarriedDefendersToInventory(Agent : agent, ?ForcedPlayer : ?player = false) : void =
        if (State := States[Agent], Cfg := State.Config):
            var TargetPlayer : ?player = false
            if (P := ForcedPlayer?):
                set TargetPlayer = option{P}
            else if (P := player[Agent]):
                set TargetPlayer = option{P}

            var NewCarriedList : []carried_defender = array{}
            if (Inv := CharacterInventory?, P := TargetPlayer?):
                var ReturnedAny : logic = false
                for (Carried : CarriedDefenders):
                    if (Carried.CarryingAgent <> Agent):
                        set NewCarriedList += array{Carried}
                    else:
                        if (Carried.DefenderIndex >= 0):
                            if (DefType := Cfg.Defenders[Carried.DefenderIndex]):
                                var DmgInt : int = 0
                                if (D := Floor[DefType.CombatSettings.Damage]):
                                    set DmgInt = D
                                Inv.AddTowerToInventory(P, DefType.DefenderName, "Tower", DmgInt, DefType.DefenderImage, ?UpgradeLevel := Carried.CurrentVariantLevel)
                                set ReturnedAny = true
                        if (Carried.Prop.IsValid[]):
                            Carried.Prop.Dispose()
                set CarriedDefenders = NewCarriedList
                if (ReturnedAny?):
                    Inv.SaveInventoryToPersistenceFromStoredState(P)
            else:
                for (Carried : CarriedDefenders):
                    if (Carried.CarryingAgent <> Agent):
                        set NewCarriedList += array{Carried}
                    else:
                        if (Carried.Prop.IsValid[]):
                            Carried.Prop.Dispose()
                set CarriedDefenders = NewCarriedList

    AutoSaveTowerInventorySnapshot(Agent : agent, Player : player)<suspends> : void =
        loop:
            Sleep(2.0)
            if (not Player.IsActive[]):
                break
            if (not States[Agent]):
                break
            SaveTowerInventorySnapshot(Agent, Player)

    SaveTowerInventorySnapshot(Agent : agent, Player : player) : void =
        if (State := States[Agent], Cfg := State.Config, PMgr := TDPersistenceManager, Inv := CharacterInventory?):
            var Snapshot : []saved_inventory_slot = array{}

            for (S : Inv.GetAllTowerSlotsReadonly(Player)):
                set Snapshot += array{saved_inventory_slot{
                    CharacterName := S.CharacterName,
                    CharacterRarity := S.CharacterRarity,
                    CharacterIncome := S.CharacterIncome,
                    CharacterIncomeInt := S.CharacterIncomeInt,
                    SlotType := S.SlotType
                }}

            if (HotbarMgr := Inv.HotbarManagerRef?):
                for (S : HotbarMgr.GetTowerHotbarSnapshot(Player)):
                    set Snapshot += array{saved_inventory_slot{
                        CharacterName := S.CharacterName,
                        CharacterRarity := S.CharacterRarity,
                        CharacterIncome := S.CharacterIncome,
                        CharacterIncomeInt := S.CharacterIncomeInt,
                        SlotType := S.SlotType
                    }}

            for (Def : State.Defenses):
                if (Def.DefenderTypeIndex >= 0):
                    if (DefType := Cfg.Defenders[Def.DefenderTypeIndex]):
                        var FinalDmg : float = DefType.CombatSettings.Damage
                        if (Def.CurrentVariantLevel > 0, Def.CurrentVariantLevel <= DefType.ShopSettings.UpgradeVariants.Length):
                            if (Variant := DefType.ShopSettings.UpgradeVariants[Def.CurrentVariantLevel - 1]):
                                set FinalDmg = DefType.CombatSettings.Damage * Variant.DamageMultiplier
                        set FinalDmg = FinalDmg * Pow(GetDefenderAutoDamageScalePerLevel(DefType), Def.CurrentVariantLevel * 1.0)
                        var DmgInt : int = 0
                        if (D := Floor[FinalDmg]):
                            set DmgInt = D
                        if (not Def.FromHotbar?):
                            set Snapshot += array{saved_inventory_slot{
                                CharacterName := DefType.DefenderName,
                                CharacterRarity := "Tower",
                                CharacterIncome := "{DmgInt} DMG",
                                CharacterIncomeInt := DmgInt,
                                CharacterUpgradeLevel := Def.CurrentVariantLevel,
                                SlotType := "tower"
                            }}

            for (Carried : CarriedDefenders):
                if (Carried.CarryingAgent = Agent, Carried.DefenderIndex >= 0):
                    if (DefType := Cfg.Defenders[Carried.DefenderIndex]):
                        var DmgInt : int = 0
                        if (D := Floor[DefType.CombatSettings.Damage]):
                            set DmgInt = D
                        set Snapshot += array{saved_inventory_slot{
                            CharacterName := DefType.DefenderName,
                            CharacterRarity := "Tower",
                            CharacterIncome := "{DmgInt} DMG",
                            CharacterIncomeInt := DmgInt,
                            CharacterUpgradeLevel := Carried.CurrentVariantLevel,
                            SlotType := "tower"
                        }}

            PMgr.SaveTowerInventorySlots(Player, Snapshot)





    GetBoundedPosition(TryPos : vector3, Bound1 : vector3, Bound2 : vector3) : vector3 =
        MaxVec := vector3{
            X := Max(Bound1.X, Bound2.X),
            Y := Max(Bound1.Y, Bound2.Y),
            Z := Max(Bound1.Z, Bound2.Z)
        }
        MinVec := vector3{
            X := Min(Bound1.X, Bound2.X),
            Y := Min(Bound1.Y, Bound2.Y),
            Z := Min(Bound1.Z, Bound2.Z)
        }
        var Final : vector3 = TryPos
        if (TryPos.X >= MaxVec.X): 
            set Final.X = MaxVec.X
        if (TryPos.X <= MinVec.X): 
            set Final.X = MinVec.X
        if (TryPos.Y >= MaxVec.Y): 
            set Final.Y = MaxVec.Y
        if (TryPos.Y <= MinVec.Y): 
            set Final.Y = MinVec.Y
        return Final
        

    HandlePlacementInputs(Agent : agent, PreviewProp : creative_prop, DefenderIndex : int, Cfg : player_config)<suspends> : void =
        if (P := player[Agent], not P.IsActive[]):
            return
        
        if (Agent1 := agent[Agent]):
            race:
                block:
                    var Placed : logic = false
                    loop:
                        Cfg.PlacementSettings.ConfirmPlacementInput.PressedEvent.Await()
                        
                        if (Placed = true):
                            break
                        
                        if (State := States[Agent]):
                            var InZone : logic = false
                            var ThisCarryID2 : int = -1
                            for (Carried : CarriedDefenders):
                                if (Carried.CarryingAgent = Agent, Carried.Prop.IsValid[], PreviewProp.IsValid[]):
                                    if (Carried.Prop.GetTransform().Translation = PreviewProp.GetTransform().Translation):
                                        set InZone = Carried.IsInValidZone
                                        set ThisCarryID2 = Carried.CarryID

                            var TooClose : logic = false
                            for (ExistingDef : State.Defenses):
                                if (ExistingDef.DefenderTypeIndex <> -1):  # Skip king
                                    if (ExistingDef.Prop.IsValid[]):
                                        ExistingPos := ExistingDef.Prop.GetTransform().Translation
                                        RawTransform := PreviewProp.GetTransform()
                                        HorizDist := Distance(
                                            vector3{X := ExistingPos.X, Y := ExistingPos.Y, Z := 0.0},
                                            vector3{X := RawTransform.Translation.X, Y := RawTransform.Translation.Y, Z := 0.0}
                                        )
                                        if (HorizDist < Cfg.PlacementSettings.MinDefenderSpacing):
                                            set TooClose = true

                            if (TooClose?):
                                Print("❌ TOO CLOSE TO EXISTING DEFENDER")
                            
                            if (InZone = false):
                                Print("❌ NOT IN VALID ZONE - CANNOT PLACE")
                            else if (TooClose?):
                                Print("❌ TOO CLOSE TO EXISTING DEFENDER - CANNOT PLACE")
                            else:
                                if (Def := Cfg.Defenders[DefenderIndex]):
                                    RawTransform := PreviewProp.GetTransform()
                                    # Get the ground Z from your bound corners (they sit on the ground)
                                    var GroundZ : float = 0.0
                                    for (PZone : Cfg.PlacementSettings.PlacementZones):
                                        if (PZone.Zone.IsInVolume[Agent]):
                                            B1 := PZone.BoundCorner1.GetTransform().Translation
                                            B2 := PZone.BoundCorner2.GetTransform().Translation
                                            set GroundZ = (B1.Z + B2.Z) / 2.0

                                    PlacedPos := vector3{
                                        X := RawTransform.Translation.X + Def.PlacementSettings.MainPropPlacementOffset.X,
                                        Y := RawTransform.Translation.Y + Def.PlacementSettings.MainPropPlacementOffset.Y,
                                        Z := GroundZ + Def.PlacementSettings.MainPropPlacementOffset.Z
                                    }
                                    PlacedRot := RawTransform.Rotation
                
                                    PreviewProp.Dispose()

                                    Sleep(0.0)
                
                                    var FreshProp : ?creative_prop = false
                                    FreshResult := SpawnProp(Def.PropAsset, PlacedPos, PlacedRot)
                                    if (SpawnedFresh := FreshResult(0)?):
                                        SpawnedFresh.Show()
                                        set FreshProp = option{SpawnedFresh}
                
                                    if (ActualProp := FreshProp?):
                                        var MaybeSecondaryProp : ?creative_prop = false
                                        if (Def.SecondaryPropSettings.HasSecondaryProp?):
                                            SecondaryPos := vector3{
                                                X := RawTransform.Translation.X + Def.SecondaryPropSettings.SecondaryPropOffset.X,
                                                Y := RawTransform.Translation.Y + Def.SecondaryPropSettings.SecondaryPropOffset.Y,
                                                Z := GroundZ + Def.SecondaryPropSettings.SecondaryPropOffset.Z
                                            }
                                            SecondaryResult := SpawnProp(Def.SecondaryPropSettings.SecondaryPropAsset, SecondaryPos, PlacedRot)
                                            if (SecondaryProp := SecondaryResult(0)?):
                                                SecondaryProp.Show()
                                                set MaybeSecondaryProp = option{SecondaryProp}
                                        
                                        
                                        MaybeButtonIdx := GetNextAvailableButtonIndex(State)
                                        var ButtonIdx : int = -1
                                        if (BIdx := MaybeButtonIdx?):
                                            set ButtonIdx = BIdx
                                            set State.UsedButtonIndices += array{BIdx}
                                            if (Btn := Cfg.PlacementSettings.DefenderUIButtons[BIdx]):
                                                BtnTransform := transform{
                                                    Translation := PlacedPos + vector3{Z := 100.0},
                                                    Rotation := rotation{},
                                                    Scale := vector3{X:=1.0,Y:=1.0,Z:=1.0}
                                                }
                                                spawn{MoveButton(Btn, BtnTransform)}
                                                Btn.Enable()

                                        var CarriedVariantLevel : int = 0
                                        var CarriedFromHotbar : logic = false
                                        for (Carried : CarriedDefenders):
                                            if (Carried.CarryingAgent = Agent):
                                                set CarriedVariantLevel = Carried.CurrentVariantLevel
                                                set CarriedFromHotbar = logic{not Carried.CountsAsShopPurchase?}
                                        
                                        NewPlacementID := State.Defenses.Length
                                        # Check if this came from hotbar (not a direct shop purchase)
                                        var IsFromHotbar : logic = false
                                        for (Carried : CarriedDefenders):
                                            if (Carried.CarryingAgent = Agent, Carried.CountsAsShopPurchase = false):
                                                set IsFromHotbar = true

                                        NewDefense := defense_unit{
                                            Prop := ActualProp,
                                            Health := Def.CombatSettings.MaxHealth,
                                            DefenderTypeIndex := DefenderIndex,
                                            CurrentVariantLevel := CarriedVariantLevel,
                                            MaybeVariant := false,
                                            SecondaryProp := MaybeSecondaryProp,
                                            ButtonIndex := ButtonIdx,
                                            PlacementID := NewPlacementID
                                        }
                                        
                                        set State.Defenses += array{NewDefense}

                                        Def.PlacementSettings.PlacementSound.Play(Agent)
                                        spawn{SpawnPlacementVFX(PlacedPos, Def)}
                                    
                                        var NewCarriedList : []carried_defender = array{}
                                        for (Carried : CarriedDefenders):
                                            if (Carried.Prop.IsValid[]):
                                                if (Carried.CarryingAgent <> Agent):
                                                    set NewCarriedList += array{Carried}
                                        set CarriedDefenders = NewCarriedList
                                        set Placed = true
                                        var NewPurchaseCount : int = 1
                                        if (ExistingCount := State.DefenderPurchaseCounts[DefenderIndex]):
                                            set NewPurchaseCount = ExistingCount + 1
                                        if (set State.DefenderPurchaseCounts[DefenderIndex] = NewPurchaseCount) {}
                                        if (P2 := player[Agent]):
                                            TDPersistenceManager.UpdateDefenderPurchaseCount(P2, DefenderIndex, NewPurchaseCount)
                                        RefreshDefenderShopPurchaseText(Agent)

                                        if (HotbarMgr := CharacterInventory?.HotbarManagerRef?, P2 := player[Agent]):
                                            HotbarMgr.OnDefenderPlaced(P2)
                                        Cfg.GameplaySettings.DefenderPlacedAccolade.Award(Agent)

                                        Cfg.PlacementSettings.ConfirmPlacementInput.Unregister(Agent1)
                                        Cfg.PlacementSettings.CancelPlacementInput.Unregister(Agent1)
                                        Cfg.PlacementSettings.ConfirmPlacementInput.Disable()
                                        Cfg.PlacementSettings.CancelPlacementInput.Disable()
                                        break
                
                block:
                    Cfg.PlacementSettings.CancelPlacementInput.PressedEvent.Await()
                    PreviewProp.Dispose()
                    
                    var NewCarriedList : []carried_defender = array{}
                    for (Carried : CarriedDefenders):
                        if (Carried.Prop.IsValid[]):
                            if (Carried.CarryingAgent <> Agent):
                                set NewCarriedList += array{Carried}
                    set CarriedDefenders = NewCarriedList
                    
                    Cfg.PlacementSettings.ConfirmPlacementInput.Unregister(Agent1)
                    Cfg.PlacementSettings.CancelPlacementInput.Unregister(Agent1)
                    Cfg.PlacementSettings.ConfirmPlacementInput.Disable()
                    Cfg.PlacementSettings.CancelPlacementInput.Disable()

    SpawnPlacementVFX(Location : vector3, Def : defending_prop)<suspends> : void =
        VFXResult := SpawnProp(Def.PlacementSettings.PlacementVFXAsset, Location, rotation{})
        if (VFXProp := VFXResult(0)?):
            VFXProp.Show()
            Sleep(Def.PlacementSettings.PlacementVFXDuration)
            if (VFXProp.IsValid[]):
                VFXProp.Dispose()

    MakeUsernameMessage<localizes>(Plr : player) : message =
        "{Plr}"
    
    UpdateConfigBillboard(Cfg : player_config, Agent : agent) : void =
        if (P := player[Agent], P.IsActive[]):
            Cfg.PlotSettings.KingBillboard.SetText(MakeUsernameMessage(P))
        else:
            Cfg.PlotSettings.KingBillboard.SetText(StringToMessage("Empty"))

    DelayedTeleport(Agent : agent, Cfg : player_config)<suspends> : void =
        Sleep(0.3)
        Cfg.PlotSettings.ConfigTeleporter.Teleport(Agent)

    InitializeEvents() : void =
        for(Event : AllEvents):
            set Event.TDController = Self
            Event.StartEventTrigger.TriggeredEvent.Subscribe(Event.StartEvent)

    ReturnRarity(Rarity : npc_rarity) : ?CustomRarity =
        for(R : Rarities):
            if(R.Rarity = Rarity):
                return option{R}
        return false

    SelectEnemyType(Cfg : player_config) : ?tuple(int, ?CustomVariant) =
        Print("⚠️ RARITIES ARRAY LENGTH: {Rarities.Length}")
        # Build an enemy pool and a parallel index pool that maps back to the original Cfg.Attackers indices
        var EnemyPool : []enemy_type = Cfg.Attackers
        var EnemyIndexPool : []int = array{}
        for (Idx := 0..Cfg.Attackers.Length - 1):
            set EnemyIndexPool += array{Idx}
        
        # If an event restricts enemies, filter both the enemies and the index mapping together
        if(CE := CurrentEvent?):
            if(AllowedEnemies := CE.OnlyAllowCertainEnemies?):
                var FilteredEnemies : []enemy_type = array{}
                var FilteredIndices : []int = array{}
                for (Idx := 0..Cfg.Attackers.Length - 1):
                    if (AllowedEnemies.Find["{Idx}"]):
                        if (Atk := Cfg.Attackers[Idx]):
                            set FilteredEnemies += array{Atk}
                            set FilteredIndices += array{Idx}
                if(FilteredEnemies.Length > 0):
                    set EnemyPool = FilteredEnemies
                    set EnemyIndexPool = FilteredIndices
                else:
                    return false
        
        # Pick rarity from the current pool
        MaybeRarity := GetRarity(EnemyPool)
        if (SelectedRarity := MaybeRarity?):
            var AvailableOriginalIdxs: []int = array{}
            
            for (PoolIdx := 0..EnemyPool.Length - 1):
                if (Enemy := EnemyPool[PoolIdx]):
                    if (Enemy.VariantSettings.Rarity = SelectedRarity.Rarity):
                        if (RequiredEvent := Enemy.VariantSettings.RequireEvent?):
                            if (TheCurrentEvent := CurrentEvent?, TheCurrentEvent.EventName = RequiredEvent):
                                if (OriginalIdx := EnemyIndexPool[PoolIdx]):
                                    set AvailableOriginalIdxs += array{OriginalIdx}
                        else:
                            if (OriginalIdx := EnemyIndexPool[PoolIdx]):
                                set AvailableOriginalIdxs += array{OriginalIdx}
            
            if (AvailableOriginalIdxs.Length > 0):
                RandomIndex := GetRandomInt(0, AvailableOriginalIdxs.Length - 1)
                if (SelectedOriginalIdx := AvailableOriginalIdxs[RandomIndex]):
                    MaybeVariant := GetVariant(SelectedRarity.Rarity)
                    return option{ (SelectedOriginalIdx, MaybeVariant) }
                    
        return false
        

    GetRarity(EnemyPool : []enemy_type) : ?CustomRarity =
        # Build list of rarities from enemy pool
        var RarityPoolFromEnemies : []CustomRarity = array{}
        for(Enemy : EnemyPool):
            MaybeR := ReturnRarity(Enemy.VariantSettings.Rarity)
            if(R := MaybeR?, not RarityPoolFromEnemies.Find[R]):
                set RarityPoolFromEnemies += array{R}
        
        if(RarityPoolFromEnemies.Length <= 0):
            return false
        
        var RarityPool : []CustomRarity = RarityPoolFromEnemies
        
                # ✅ FILTER BY EVENT OR ROUND CONFIG
        if(CE := CurrentEvent?):
            # Event is active - use event's allowed rarities
            if(OnlyRar := CE.OnlyAllowCertainRarities?):
                var Tmp : []CustomRarity = array{}
                for(R : RarityPoolFromEnemies):
                    if(OnlyRar.Find[R.Rarity]):
                        set Tmp += array{R}
                if(Tmp.Length <= 0):
                    return false
                set RarityPool = Tmp
        else:
            # No event - filter by round config's AllowedRarities
            var CurrentRoundIndex : int = 0
            for(AgentKey -> State : States):
                set CurrentRoundIndex = State.CurrentRound
            
            # Get the round config and check AllowedRarities
            for(AgentKey -> State : States):
                if(CurrentRoundIndex >= 0, CurrentRoundIndex < State.Config.GameplaySettings.Rounds.Length):
                    if(RoundCfg := State.Config.GameplaySettings.Rounds[CurrentRoundIndex]):
                        if(RoundCfg.AllowedRarities.Length > 0):
                            # Filter to only allowed rarities for this round
                            var FilteredByRound : []CustomRarity = array{}
                            for(R : RarityPoolFromEnemies):
                                if(RoundCfg.AllowedRarities.Find[R.Rarity]):
                                    set FilteredByRound += array{R}
                            
                            if(FilteredByRound.Length > 0):
                                set RarityPool = FilteredByRound
                            else:
                                return false  # No matching rarities for this round
        
        # ✅ CALCULATE WEIGHTED CHANCES (with optional boost)
        var EffChances : []float = array{}
        var Total : float = 0.0
        var BoostOn : logic = false
        var BoostThreshold : float = 0.0
        
        if(CE := CurrentEvent?):
            if(BR := CE.BoostRarities?):
                set BoostOn = true
                set BoostThreshold = BR
        
        for(R : RarityPool):
            var W : float = R.Chance
            if(BoostOn?):
                if(W >= BoostThreshold):
                    set W *= 1.25
                else:
                    set W *= 0.85
            if(W < 0.0):
                set W = 0.0
            set EffChances += array{W}
            set Total += W
        
        if(Total <= 0.0):
            return false
        
        # ✅ WEIGHTED RANDOM SELECTION
        Pick := GetRandomFloat(0.0, Total)
        var Run : float = 0.0
        for(idx -> W : EffChances):
            set Run += W
            if(Pick <= Run):
                return option{RarityPool[idx]}
        
        return option{RarityPool[RarityPool.Length - 1]}

    GetVariant(TargetRarity : npc_rarity) : ?CustomVariant =
        var VariantPool : []CustomVariant = Variants
        DesiredRarity := MapNpcRarityToAttackerRarity(TargetRarity)

        var RarityFilteredVariants : []CustomVariant = array{}
        for (V : VariantPool):
            # If using preset balance, variant rarity should match selected attacker rarity.
            if (V.UsePresetBalance?):
                if (V.CharacterRarity = DesiredRarity):
                    set RarityFilteredVariants += array{V}
            else:
                # Manual variants remain allowed for all rarities.
                set RarityFilteredVariants += array{V}
        if (RarityFilteredVariants.Length > 0):
            set VariantPool = RarityFilteredVariants

        if(ACurrentEvent := CurrentEvent?):
            if(NewVariantList := ACurrentEvent.OnlyAllowCertainVariants?):
                set VariantPool = array{}
                for(Vari : Variants):
                    if(NewVariantList.Find[Vari.Name]):
                        set VariantPool += array{Vari}
                if(VariantPool.Length <= 0):
                    set VariantPool = Variants
        var Weights : []float = array{}
        var TotalWeight : float = 0.0
        var HasBoost : logic = false
        var BoostThreshold : float = 0.0
        if(ACurrentEvent := CurrentEvent?):
            if(BV := ACurrentEvent.BoostVariants?):
                set HasBoost = true
                set BoostThreshold = BV
        for(V : VariantPool):
            var Base : float = ResolveAttackerVariantChance(V)
            if(HasBoost?):
                if(Base >= BoostThreshold):
                    set Base *= 1.25
                else:
                    set Base *= 0.85
            if(Base < 0.0):
                set Base = 0.0
            set Weights += array{Base}
            set TotalWeight += Base
        if(TotalWeight <= 0.0):
            RandomIndex := GetRandomInt(0, VariantPool.Length - 1)
            return option{VariantPool[RandomIndex]}
        Pick := GetRandomFloat(0.0, TotalWeight)
        var Running : float = 0.0
        for(idx -> W : Weights):
            set Running += W
            if(Pick <= Running):
                if(VariantPool[idx].Name = "None"):
                    return false
                else:
                    return option{VariantPool[idx]}
        return option{VariantPool[0]}

    ShowRouteSelectionUI(Agent:agent, IsSwitching:logic)<suspends>:void =
        if (State := States[Agent], P := player[Agent], PlayerUI := GetPlayerUI[P]):
            if (not P.IsActive[]): 
                return
            Cfg := State.Config
            UIConfig := Cfg.RouteSettings.RouteSelectionUIConfig

            if (IsSwitching?, State.GameRunning = true):
                ShowFailureMessage(Agent, "Cannot Switch Route During Game!")
                return
            
            QuestionBlock := text_block{
                DefaultText := StringToMessage(UIConfig.QuestionText),
                DefaultTextColor := NamedColors.White,
                DefaultTextSize := 28.0
            }
            
            var RouteButtons : []widget = array{}
            for (RouteIdx := 0..Cfg.RouteSettings.KingRoutes.Length - 1):
                if (Route := Cfg.RouteSettings.KingRoutes[RouteIdx]):
                    RouteBtn := button_loud{DefaultText := StringToMessage(Route.RouteName)}
                    
                    BtnHandler := route_selection_button_handler{
                        Controller := Self,
                        Agent := Agent,
                        RouteIndex := RouteIdx
                    }
                    RouteBtn.OnClick().Subscribe(BtnHandler.OnButtonClicked)
                    
                    set RouteButtons += array{RouteBtn}
            
            var ButtonSlots : []stack_box_slot = array{}
            for (Btn : RouteButtons):
                set ButtonSlots += array{stack_box_slot{
                    Widget := Btn,
                    Padding := margin{Bottom := 10.0}
                }}
            
            ButtonStack := stack_box{
                Orientation := orientation.Vertical,
                Slots := ButtonSlots
            }
            
            Background := texture_block{
                DefaultImage := UIConfig.BackgroundTexture,
                DefaultDesiredSize := UIConfig.BackgroundSize
            }
            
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
                    }
                }
            }
            
            UICanvas := canvas{
                Slots := array{
                    canvas_slot{
                        Widget := MainPanel, Anchors := anchors{Minimum := vector2{X:=0.5, Y:=0.5}, Maximum := vector2{X:=0.5, Y:=0.5}},
                        Alignment := vector2{X := 0.5, Y := 0.5},
                        SizeToContent := true
                    }
                }
            }

            PlayerUI.AddWidget(UICanvas, player_ui_slot{InputMode := ui_input_mode.All})
            set State.RouteSelectionUICanvas = option{UICanvas}
            set State.WaitingForRouteSelection = true

    HideRouteSelectionUI(Agent:agent):void =
        if (State := States[Agent], P := player[Agent], PlayerUI := GetPlayerUI[P]):
            if (not P.IsActive[]): 
                return
            if (UI := State.RouteSelectionUICanvas?):
                PlayerUI.RemoveWidget(UI)
                set State.RouteSelectionUICanvas = false
                set State.WaitingForRouteSelection = false   

    OnRouteSelected(Agent:agent, RouteIndex:int)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]):
            return
        if (State := States[Agent], Cfg := State.Config):
            Print("ROUTE {RouteIndex} SELECTED")

            HideRouteSelectionUI(Agent)

            var IsSwitching : logic = false
            if (State.SelectedKingRoute >= 0, State.SelectedKingRoute <> RouteIndex):
                set IsSwitching = true

                if (set State.KingRouteProgress[State.SelectedKingRoute] = State.CurrentRebirthLevel) {}
                Print("SAVED ROUTE {State.SelectedKingRoute} PROGRESS: REBIRTH {State.CurrentRebirthLevel}")
                if (P2 := player[Agent]):
                    TDPersistenceManager.UpdateKingRouteProgress(P2, State.SelectedKingRoute, State.CurrentRebirthLevel)

            set State.SelectedKingRoute = RouteIndex
            if (P3 := player[Agent]):
                TDPersistenceManager.UpdateSelectedKingRoute(P3, RouteIndex)

            var LoadedRebirthLevel : int = 0
            if (SavedProgress := State.KingRouteProgress[RouteIndex]):
                set LoadedRebirthLevel = SavedProgress
            set State.CurrentRebirthLevel = LoadedRebirthLevel
            Print("LOADED ROUTE {RouteIndex} PROGRESS: REBIRTH {LoadedRebirthLevel}")

            if (RouteIndex >= 0, RouteIndex < Cfg.RouteSettings.KingRoutes.Length):
                if (Route := Cfg.RouteSettings.KingRoutes[RouteIndex]):
                    # Shrink old UI if switching routes
                    if (IsSwitching?):
                        if (P5 := player[Agent], PlayerUI := GetPlayerUI[P5]):
                            if (OldUI := State.KingUIContainer?):
                                spawn{ShrinkUIOut(PlayerUI, OldUI, 0.3)}
                                Sleep(0.3)
                            set State.KingUIContainer = false
                            set State.KingHealthBar = false
                            set State.KingHealthText = false

                    SpawnKingForRoute(Agent, Route)

                    if (LoadedRebirthLevel >= 0, LoadedRebirthLevel < Route.RouteRebirths.Length):
                        if (StartingRebirth := Route.RouteRebirths[LoadedRebirthLevel]):
                            for (PropIdx := 0..StartingRebirth.RebirthPropAssets.Length - 1):
                                if (PropAsset := StartingRebirth.RebirthPropAssets[PropIdx]):
                                    if (PropIdx >= StartingRebirth.RebirthPropTransforms.Length):
                                        Print("⚠️ REBIRTH PROP TRANSFORM MISSING AT INDEX {PropIdx} - SKIPPING SPAWN")
                                    else:
                                        var PropTransform : transform = transform{}
                                        if (SavedTransform := StartingRebirth.RebirthPropTransforms[PropIdx]):
                                            set PropTransform = FixTransform(SavedTransform)

                                        PropResult := SpawnProp(PropAsset, PropTransform.Translation, PropTransform.Rotation)
                                        if (NewProp := PropResult(0)?):
                                            NewProp.Show()
                                            set State.CurrentRebirthProps += array{NewProp}

                                        ApplyDefenderLimitsForCurrentRebirth(Agent)
                                        RefreshDefenderShopPurchaseText(Agent)

                    if (IsSwitching?):
                        Sleep(0.1)
                        AddKingUIWithAnimation(Agent, Route.InitialKing.CharacterName, State.KingHealth, State.CurrentKingMaxHealth)

    SpawnKingForRoute(Agent:agent, Route:king_route)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent]):
            Print("SPAWNING KING FOR ROUTE")
            
            if (OldKing := State.CurrentKingProp?):
                Print("DISPOSING OLD KING")
                if (OldKing.IsValid[]):
                    AnimateDefenderScale(OldKing, 1.0, 0.0, 0.5)
                    Sleep(0.5)
                    OldKing.Dispose()
            
            var CurrentKingVariant : king_variant = king_variant{}
            var BaseHealth : float = Route.InitialKing.MaxHealth
            var KingPropAsset : creative_prop_asset = Route.InitialKing.PropAsset
            var KingScale : vector3 = vector3{X:=1.0, Y:=1.0, Z:=1.0}
            var ActiveRebirthPropAssets : []creative_prop_asset = array{}
            var ActiveRebirthPropTransforms : []transform = array{}

            Print("REBIRTH LEVEL: {State.CurrentRebirthLevel}")
            if (State.CurrentRebirthLevel >= 0):
                if (State.CurrentRebirthLevel < Route.RouteRebirths.Length):
                    if (RebirthCfg := Route.RouteRebirths[State.CurrentRebirthLevel]):
                        Print("USING REBIRTH VARIANT")
                        set CurrentKingVariant = RebirthCfg.KingVariant
                        set BaseHealth = Route.InitialKing.MaxHealth * GetRebirthCumulativeHealthMultiplier(Route, State.CurrentRebirthLevel)
                        set KingPropAsset = CurrentKingVariant.PropAsset
                        set KingScale = CurrentKingVariant.PropScale
                        set ActiveRebirthPropAssets = RebirthCfg.RebirthPropAssets
                        set ActiveRebirthPropTransforms = RebirthCfg.RebirthPropTransforms
                        set BaseHealth = BaseHealth * GetKingHealthRoundMultiplier(State)
            
            FixedTransform := FixTransform(Route.InitialKing.Location)
            
            Print("SPAWNING KING PROP AT: X={FixedTransform.Translation.X}, Y={FixedTransform.Translation.Y}, Z={FixedTransform.Translation.Z}")

            Result := SpawnProp(KingPropAsset, FixedTransform.Translation, FixedTransform.Rotation)
            if (NewKingProp := Result(0)?):
                Print("KING PROP SPAWNED SUCCESSFULLY")
                
                NewKingProp.Show()
                Print("KING PROP SHOWN")
                
                if(NewKingProp.TeleportTo[FixedTransform]) {}
                if(NewKingProp.TeleportTo[transform{
                    Translation := FixedTransform.Translation,
                    Rotation := FixedTransform.Rotation,
                    Scale := vector3{X:=0.01, Y:=0.01, Z:=0.01}
                }]) {}
                Sleep(0.05)
                AnimateDefenderScale(NewKingProp, 0.01, KingScale.X, 0.8)
                FinalKingTransform := NewKingProp.GetTransform()
                if(NewKingProp.TeleportTo[transform{
                    Translation := FinalKingTransform.Translation,
                    Rotation := FinalKingTransform.Rotation,
                    Scale := KingScale
                }]) {}
                                
                set State.CurrentKingProp = option{NewKingProp}
                set State.CurrentKingMaxHealth = BaseHealth
                set State.KingHealth = BaseHealth

                for (OldProp : State.CurrentRebirthProps):
                    if (OldProp.IsValid[]):
                        OldProp.Hide()
                        OldProp.Dispose()
                set State.CurrentRebirthProps = array{}

                for (PropIdx := 0..ActiveRebirthPropAssets.Length - 1):
                    if (PropAsset := ActiveRebirthPropAssets[PropIdx]):
                        var PropTransform : transform = transform{}
                        if (PropIdx < ActiveRebirthPropTransforms.Length):
                            if (SavedTransform := ActiveRebirthPropTransforms[PropIdx]):
                                set PropTransform = FixTransform(SavedTransform)

                        PropResult := SpawnProp(PropAsset, PropTransform.Translation, PropTransform.Rotation)
                        if (NewProp := PropResult(0)?):
                            NewProp.Show()
                            set State.CurrentRebirthProps += array{NewProp}
   
                    # ✅ REPLACE WITH JUST THIS:
                    KingDefense := defense_unit{
                        Prop := NewKingProp,
                        Health := BaseHealth,
                        DefenderTypeIndex := -1,
                        CurrentVariantLevel := 0,
                        MaybeVariant := false,
                        SecondaryProp := false
                    }
                    set State.Defenses += array{KingDefense}
                
                Print("KING SPAWNED - Health: {BaseHealth}, MaxHealth: {State.CurrentKingMaxHealth}")
                UpdateKingHealthUI(State)
                
                # ✅ NEW: SPAWN KING HP BAR IF ENABLED
                if (Route.InitialKing.EnableHealthBar?):
                    # Dispose old HP bar if it exists
                    if (OldHPBar := State.KingHealthBarProp?):
                        if (OldHPBar.IsValid[]):
                            OldHPBar.Dispose()
                    
                    HPSettings := Route.InitialKing.HealthBarSettings
                    KingPos := NewKingProp.GetTransform().Translation
                    
                    # ✅ SPAWN WITH FACE-UP ROTATION
                    FaceUpRotation := MakeRotation(vector3{X:=1.0, Y:=0.0, Z:=0.0}, DegreesToRadians(-90.0))
                    HPZOffset := HPSettings.ZOffset + (State.CurrentRebirthLevel * 12)

                    HPBarResult := SpawnProp(HPSettings.Prop, KingPos + vector3{Z := HPZOffset * 1.0}, FaceUpRotation)
                    if (HPBarProp := HPBarResult(0)?):
                        HPBarProp.Show()

                        InitialTransform := transform{
                            Translation := KingPos + vector3{Z := HPZOffset * 1.0},
                            Rotation := FaceUpRotation,
                            Scale := HPSettings.PropScale  # ✅ NOW THIS WORKS
                        }
                        if (HPBarProp.TeleportTo[InitialTransform]) {}
                        
                        set State.KingHealthBarProp = option{HPBarProp}
                        NextFollowToken := State.KingHPBarFollowToken + 1
                        set State.KingHPBarFollowToken = NextFollowToken
                        spawn{FollowKingWithHPBar(NewKingProp, HPBarProp, HPSettings, State, NextFollowToken)}
                        Print("✅ KING HP BAR SPAWNED WITH SCALE: {HPSettings.PropScale}")
            else:
                Print("FAILED TO SPAWN KING PROP!")
                            
    GetRebirthCumulativeHealthMultiplier(Route : king_route, RebirthLevel : int)<transacts> : float =
        if (RebirthLevel <= 0):
            return 1.0
        var Multiplier : float = 1.0
        for (Idx := 1..RebirthLevel):
            if (Idx < Route.RouteRebirths.Length):
                if (RebirthCfg := Route.RouteRebirths[Idx]):
                    set Multiplier = Multiplier * RebirthCfg.KingVariant.MaxHealthMultiplier
        return Multiplier

    ShowContinueUI(Agent:agent):void =
        if (State := States[Agent], P := player[Agent], PlayerUI := GetPlayerUI[P]):
            if (not P.IsActive[]): 
                return
            Cfg := State.Config
            UIConfig := Cfg.GameplaySettings.ContinueUIConfig
            
            # Question text
            QuestionBlock := text_block{
                DefaultText := StringToMessage(UIConfig.QuestionText),
                DefaultTextColor := NamedColors.White,
                DefaultTextSize := 28.0
            }
            
            # Continue button (right)
            ContinueBtn := button_loud{DefaultText := StringToMessage(UIConfig.ContinueButtonText)}
            ContinueBtn.OnClick().Subscribe(OnContinuePressed)
            
            # Stop button (left)
            StopBtn := button_loud{DefaultText := StringToMessage(UIConfig.StopButtonText)}
            StopBtn.OnClick().Subscribe(OnStopPressed)
            
            # Button row
            ButtonRow := stack_box{
                Orientation := orientation.Horizontal,
                Slots := array{
                    stack_box_slot{Widget := StopBtn, Padding := margin{Right := 20.0}},
                    stack_box_slot{Widget := ContinueBtn}
                }
            }
            
            # Background
            Background := texture_block{
                DefaultImage := UIConfig.BackgroundTexture,
                DefaultDesiredSize := UIConfig.BackgroundSize
            }
            
            # Main panel
            MainPanel := overlay{
                Slots := array{
                    overlay_slot{Widget := Background},
                    overlay_slot{
                        Widget := QuestionBlock,
                        HorizontalAlignment := horizontal_alignment.Center,
                        VerticalAlignment := vertical_alignment.Center,
                        Padding := margin{Bottom := 80.0}
                    },
                    overlay_slot{
                        Widget := ButtonRow,
                        HorizontalAlignment := horizontal_alignment.Center,
                        VerticalAlignment := vertical_alignment.Bottom,
                        Padding := margin{Bottom := 40.0}
                    }
                }
            }
            
            # Canvas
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
            set State.ContinueUICanvas = option{UICanvas}
            set State.WaitingForContinueChoice = true
    
    HideContinueUI(Agent:agent):void =
        if (State := States[Agent], P := player[Agent], PlayerUI := GetPlayerUI[P]):
            if (not P.IsActive[]): 
                return
            if (UI := State.ContinueUICanvas?):
                PlayerUI.RemoveWidget(UI)
            set State.ContinueUICanvas = false
            set State.WaitingForContinueChoice = false
    
    OnContinuePressed(Msg:widget_message):void =
        if (Player := player[Msg.Player]):
            if (not Player.IsActive[]): 
                return  # ✅ ADD THIS LINE
            if (Agent := agent[Player], State := States[Agent]):
                Print("CONTINUE BUTTON PRESSED")
                set State.RoundLoopCount += 1
                ApplyKingRoundScaling(State)
                UpdateKingHealthUI(State)
                HideContinueUI(Agent)
    
    OnStopPressed(Msg:widget_message):void =
        if (Player := player[Msg.Player]):
            if (not Player.IsActive[]): 
                return  # ✅ ADD THIS LINE
            if (Agent := agent[Player], State := States[Agent], Cfg := State.Config):
                Print("STOP BUTTON PRESSED")
                set State.GameRunning = false
                HideContinueUI(Agent)
                Cfg.GameplaySettings.WinTrigger.Trigger(Agent)

    HandlePauseToggle(Agent : agent) : void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent], Cfg := State.Config):
                # ✅ CHECK IF GAME IS RUNNING FIRST
                if (State.GameRunning = false):
                    Print("🔥 GAME NOT RUNNING - PAUSE BLOCKED")
                    Cfg.MessageSettings.CanOnlyPauseStopDuringRoundMessage.SetText(StringToMessage("Can Only Pause/Stop During A Game!"))
                    Cfg.MessageSettings.CanOnlyPauseStopDuringRoundMessage.Show(Agent)
                    return
                
                if (State.GamePaused = true):
                    # UNPAUSE - Resume game
                    Print("RESUMING GAME FROM ROUND {State.PausedAtRound}, WAVE {State.PausedAtWave}")
                    set State.GamePaused = false
                    
                    # ✅ UPDATE BUTTON TEXT
                    Cfg.GameplaySettings.PauseButton.SetInteractionText(StringToMessage("Pause Round"))
                    
                    # ✅ RESTORE ROUND UI
                    if (RoundCfg := State.Config.GameplaySettings.Rounds[State.CurrentRound]):
                        var DisplayRoundNum : int = RoundCfg.RoundNumber
                        if (State.RoundLoopCount > 0):
                            set DisplayRoundNum = RoundCfg.RoundNumber + State.RoundLoopCount
                        ShowRoundUI(Agent, DisplayRoundNum)
                else:
                    # PAUSE - Freeze game
                    Print("PAUSING GAME AT ROUND {State.CurrentRound}")
                    set State.GamePaused = true
                    set State.PausedAtRound = State.CurrentRound
                    Cfg.MessageSettings.CanOnlyPauseStopDuringRoundMessage.SetText(StringToMessage("Game Has Been Paused!"))
                    Cfg.MessageSettings.CanOnlyPauseStopDuringRoundMessage.Show(Agent)
                    Cfg.MessageSettings.CanOnlyPauseStopDuringRoundMessage.SetText(StringToMessage("Can Only Pause/Stop During A Game!"))
                    Cfg.GameplaySettings.GameStoppedAccolade.Award(Agent)

                    # ✅ UPDATE BUTTON TEXT
                    Cfg.GameplaySettings.PauseButton.SetInteractionText(StringToMessage("Unpause Round"))
                    
                    # ✅ SHOW PAUSED UI
                    ShowRoundUI(Agent, -1)
                    
                    # Kill all current enemies
                    for (Enemy : State.Enemies):
                        if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                            if (Dmg := damageable[EnemyChar]):
                                Dmg.Damage(99999.0)
                        if (HPBar := Enemy.HealthBarProp?):
                            if (Enemy.HealthBarID <> ""):
                                TextManager.DisposePropMaterial(Enemy.HealthBarID)
                            HPBar.Dispose()
                    set State.Enemies = array{}
            
            
    
    HandleStopGame(Agent : agent) : void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent], Cfg := State.Config):
            if (State.GameRunning = false):
                Print("🔥 GAME NOT RUNNING - STOP BLOCKED")
                Cfg.MessageSettings.CanOnlyPauseStopDuringRoundMessage.SetText(StringToMessage("Can Only Pause/Stop During A Game!"))
                Cfg.MessageSettings.CanOnlyPauseStopDuringRoundMessage.Show(Agent)
                return
            
            Print("STOPPING GAME COMPLETELY")
            set State.GameRunning = false
            set State.GamePaused = false
            set State.RoundInProgress = false
            if (P := player[Agent]):
                TDPersistenceManager.UpdateCurrentRound(P, 0)
    
            Cfg.PlotSettings.GameStatusBillboard.SetText(StringToMessage("Start Game"))
            
            for (Enemy : State.Enemies):
                if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                    if (Dmg := damageable[EnemyChar]):
                        Dmg.Damage(99999.0)
                if (HPBar := Enemy.HealthBarProp?):
                    if (Enemy.HealthBarID <> ""):
                        TextManager.DisposePropMaterial(Enemy.HealthBarID)
                    HPBar.Dispose()
            set State.Enemies = array{}
            
            set State.KingHealth = State.CurrentKingMaxHealth
            UpdateKingHealthUI(State)
            
            if (KingProp := State.CurrentKingProp?):
                KingProp.Show()
            
            # ✅ RETURN ALL DEFENDERS TO INVENTORY INSTEAD OF RESPAWNING
            ReturnAllDefendersToInventory(Agent)
            
            set State.CurrentRound = 0
            set State.RoundLoopCount = 0
            set State.DefenderPurchaseCounts = map{}
            RefreshDefenderShopPurchaseText(Agent)
            if (P := player[Agent]):
                TDPersistenceManager.ClearAllDefenderPurchaseCounts(P)
            
            HideRoundUI(Agent)
            UpdateConfigBillboard(Cfg, Agent)
            HideContinueUI(Agent)
            Cfg.GameplaySettings.PauseButton.SetInteractionText(StringToMessage("Pause Round"))
            Cfg.MessageSettings.CanOnlyPauseStopDuringRoundMessage.SetText(StringToMessage("Game Has Been Stopped!"))
            Cfg.MessageSettings.CanOnlyPauseStopDuringRoundMessage.Show(Agent)
            Cfg.MessageSettings.CanOnlyPauseStopDuringRoundMessage.SetText(StringToMessage("Can Only Pause/Stop During A Game!"))

    HandleKingUIToggle(Agent:agent):void =
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
            if (State := States[Agent], Cfg := State.Config):
                if (State.KingUIEnabled?):
                    set State.KingUIEnabled = false
                    if (UI := State.KingUIContainer?):
                        if (PlayerUI := GetPlayerUI[P]):
                            PlayerUI.RemoveWidget(UI)
                    set State.KingUIContainer = false
                    set State.KingHealthBar = false
                    set State.KingHealthText = false
                    Cfg.GameplaySettings.ToggleKingHealthUIButton.SetInteractionText(StringToMessage("Show King HP UI"))
                else:
                    set State.KingUIEnabled = true
                    Cfg.GameplaySettings.ToggleKingHealthUIButton.SetInteractionText(StringToMessage("Hide King HP UI"))
                    var KingName : string = "King"
                    if (State.SelectedKingRoute >= 0, State.SelectedKingRoute < Cfg.RouteSettings.KingRoutes.Length):
                        if (Route := Cfg.RouteSettings.KingRoutes[State.SelectedKingRoute]):
                            set KingName = Route.InitialKing.CharacterName
                    AddKingUI(Agent, KingName, State.KingHealth, State.CurrentKingMaxHealth)

    HandleRebirth(Agent:agent, RebirthIdx:int, ?PurchaseLimits : []int = array{}, ?GlobalPurchaseLimit : int = -1)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]):
            return

        if (State := States[Agent], Cfg := State.Config):
            if (State.GameRunning = true):
                Print("CANNOT REBIRTH WHILE GAME IS RUNNING")
                if (State.SelectedKingRoute >= 0, State.SelectedKingRoute < Cfg.RouteSettings.KingRoutes.Length):
                    if (Route := Cfg.RouteSettings.KingRoutes[State.SelectedKingRoute]):
                        RebirthCfgIndex : int = RebirthIdx
                        if (RebirthCfgIndex >= 0, RebirthCfgIndex < Route.RouteRebirths.Length):
                            if (RebirthCfg := Route.RouteRebirths[RebirthCfgIndex]):
                                ShowFailureMessage(Agent, "Cannot Rebirth During Game!")
                return

            if (State.SelectedKingRoute < 0):
                Print("NO ROUTE SELECTED - CANNOT REBIRTH")
                return

            if (State.SelectedKingRoute >= Cfg.RouteSettings.KingRoutes.Length):
                Print("INVALID ROUTE INDEX")
                return

            if (Route := Cfg.RouteSettings.KingRoutes[State.SelectedKingRoute]):
                if (RebirthIdx <= 0):
                    return

                RebirthCfgIndex : int = RebirthIdx 
                if (RebirthCfgIndex >= Route.RouteRebirths.Length):
                    return

                var EffectivePurchaseLimits : []int = PurchaseLimits
                var EffectiveGlobalPurchaseLimit : int = GlobalPurchaseLimit

                if (RebirthCfg := Route.RouteRebirths[RebirthCfgIndex]):
                    Print("ACTIVATING REBIRTH LEVEL {RebirthIdx}: {RebirthCfg.RebirthName}")
                    RebirthCfg.RebirthAccolade.Award(Agent)

                    if (EffectivePurchaseLimits.Length = 0):
                        set EffectivePurchaseLimits = RebirthCfg.DefenderPurchaseLimits
                    if (EffectiveGlobalPurchaseLimit < 0):
                        set EffectiveGlobalPurchaseLimit = RebirthCfg.GlobalDefenderPurchaseLimit

                    for (OldProp : State.CurrentRebirthProps):
                        if (OldProp.IsValid[]):
                            OldProp.Hide()
                            OldProp.Dispose()
                    set State.CurrentRebirthProps = array{}

                    # ✅ RETURN ALL DEFENDERS TO INVENTORY INSTEAD OF JUST DISPOSING
                    ReturnAllDefendersToInventory(Agent)

                    # ✅ RESET PLACEMENT SPOTS
                    for (Idx := 0..Cfg.PlacementSettings.DefenderUIButtons.Length - 1):
                        if (Btn := Cfg.PlacementSettings.DefenderUIButtons[Idx]):
                            Btn.Disable()
                    set State.UsedButtonIndices = array{}

                    Print("RESETTING PURCHASE COUNTERS...")
                    set State.DefenderPurchaseCounts = map{}
                    if (P2 := player[Agent]):
                        TDPersistenceManager.ClearAllDefenderPurchaseCounts(P2)

                    var NewLimits : [int]int = map{}
                    for (LimitIdx := 0..EffectivePurchaseLimits.Length - 1):
                        if (Limit := EffectivePurchaseLimits[LimitIdx]):
                            if (set NewLimits[LimitIdx] = Limit) {}
                    set State.DefenderPurchaseLimits = NewLimits
                    if (EffectiveGlobalPurchaseLimit > 0):
                        set State.GlobalDefenderPurchaseLimit = EffectiveGlobalPurchaseLimit
                    RefreshDefenderShopPurchaseText(Agent)

                    # RebirthIdx is LEVEL (1-based) here, persist as level
                    set State.CurrentRebirthLevel = RebirthIdx
                    if (P := player[Agent]):
                        TDPersistenceManager.UpdateSelectedKingRoute(P, State.SelectedKingRoute)
                        TDPersistenceManager.UpdateKingRouteProgress(P, State.SelectedKingRoute, RebirthIdx)
                        TDPersistenceManager.UpdateRebirthLevel(P, RebirthIdx)
                        EconomyManager.SetPlayerRebirthLevel(P, RebirthIdx, true)

                    Print("UPGRADING KING TO VARIANT...")
                    UpgradeKingVariant(Agent, RebirthCfg.KingVariant, Route)

                    for (PropIdx := 0..RebirthCfg.RebirthPropAssets.Length - 1):
                        if (PropAsset := RebirthCfg.RebirthPropAssets[PropIdx]):
                            var PropTransform : transform = transform{}
                            if (PropIdx < RebirthCfg.RebirthPropTransforms.Length):
                                if (SavedTransform := RebirthCfg.RebirthPropTransforms[PropIdx]):
                                    set PropTransform = FixTransform(SavedTransform)

                            PropResult := SpawnProp(PropAsset, PropTransform.Translation, PropTransform.Rotation)
                            if (NewProp := PropResult(0)?):
                                NewProp.Show()
                                set State.CurrentRebirthProps += array{NewProp}

                    Print("✅ REBIRTH COMPLETE! Now at level {RebirthIdx}")

    UpgradeKingVariant(Agent:agent, Variant:king_variant, Route:king_route)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent]):
            Print("UPGRADING KING TO: {Variant.VariantName}")
            
            # Get current king prop
            if (OldKingProp := State.CurrentKingProp?):
                # Hide and shrink old king
                AnimateDefenderScale(OldKingProp, 1.0, 0.0, 0.8)
                Sleep(0.8)
                OldKingProp.Hide()
                
                BaseFixed := FixTransform(Route.InitialKing.Location)
                FixedTransform := transform{
                    Translation := BaseFixed.Translation,
                    Rotation := BaseFixed.Rotation,
                    Scale := Variant.PropScale
                }
                
                Result := SpawnProp(Variant.PropAsset, FixedTransform.Translation, FixedTransform.Rotation)
                if (NewKingProp := Result(0)?):
                    Print("SPAWNED NEW KING PROP")
                    
                    # Dispose old king prop
                    OldKingProp.Dispose()
                    
                    # Update state to track new king prop
                    set State.CurrentKingProp = option{NewKingProp}
                    NewKingProp.Show()
                    
                    # Set it to tiny first
                    SmallTransform := transform{
                        Translation := FixedTransform.Translation,
                        Rotation := FixedTransform.Rotation,
                        Scale := vector3{X:=0.01, Y:=0.01, Z:=0.01}
                    }
                    if(NewKingProp.TeleportTo[SmallTransform]) {}
                    
                    # Grow animation
                    AnimateDefenderScale(NewKingProp, 0.01, Variant.PropScale.X, 0.8)
                    FinalKingTransform := NewKingProp.GetTransform()
                    if(NewKingProp.TeleportTo[transform{
                        Translation := FinalKingTransform.Translation,
                        Rotation := FinalKingTransform.Rotation,
                        Scale := Variant.PropScale
                    }]) {}
                    
                    # Update king health with multiplier (using BASE health from route config)
                    NewMaxHealth := Route.InitialKing.MaxHealth * GetRebirthCumulativeHealthMultiplier(Route, State.CurrentRebirthLevel) * GetKingHealthRoundMultiplier(State)
                    set State.CurrentKingMaxHealth = NewMaxHealth
                    set State.KingHealth = NewMaxHealth

                    UpdateKingHealthUI(State)

                    if (Route.InitialKing.EnableHealthBar?):
                        if (OldHPBar := State.KingHealthBarProp?):
                            if (OldHPBar.IsValid[]):
                                OldHPBar.Dispose()

                        HPSettings := Route.InitialKing.HealthBarSettings
                        KingPos := NewKingProp.GetTransform().Translation
                        FaceUpRotation := MakeRotation(vector3{X:=1.0, Y:=0.0, Z:=0.0}, DegreesToRadians(-90.0))
                        HPZOffset := HPSettings.ZOffset + (State.CurrentRebirthLevel * 12)
                        HPBarResult := SpawnProp(HPSettings.Prop, KingPos + vector3{Z := HPZOffset * 1.0}, FaceUpRotation)
                        if (HPBarProp := HPBarResult(0)?):
                            HPBarProp.Show()
                            HPTransform := transform{
                                Translation := KingPos + vector3{Z := HPZOffset * 1.0},
                                Rotation := FaceUpRotation,
                                Scale := HPSettings.PropScale
                            }
                            if (HPBarProp.TeleportTo[HPTransform]) {}
                            set State.KingHealthBarProp = option{HPBarProp}
                            NextFollowToken := State.KingHPBarFollowToken + 1
                            set State.KingHPBarFollowToken = NextFollowToken
                            spawn{FollowKingWithHPBar(NewKingProp, HPBarProp, HPSettings, State, NextFollowToken)}

                    Print("✅ KING UPGRADED! New health: {NewMaxHealth}")
                else:
                    Print("❌ FAILED TO SPAWN NEW KING PROP")

    UpgradeDefender(Agent: agent, PlacementID: int)<suspends>: void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent], Cfg := State.Config):
            var FoundDefIdx : int = -1
            for (Idx := 0..State.Defenses.Length - 1):
                if (Def := State.Defenses[Idx]):
                    if (Def.PlacementID = PlacementID):
                        set FoundDefIdx = Idx
            
            if (FoundDefIdx < 0):
                return
            
            if:
                CurrentDef := State.Defenses[FoundDefIdx]
                DefenderType := Cfg.Defenders[CurrentDef.DefenderTypeIndex]
            then:
                MaxUpgradeLevel := GetDefenderMaxUpgradeLevel(DefenderType)
                if (CurrentDef.CurrentVariantLevel >= MaxUpgradeLevel):
                    ShowFailureMessage(Agent, "Defender is already max level.")
                    return

                UpgradeCost := GetDefenderUpgradeCostAtLevel(DefenderType, CurrentDef.CurrentVariantLevel)
                if (UpgradePlayer := player[Agent]):
                    CurrentCurrency := EconomyManager.GetCurrencyAmount(UpgradePlayer, DefenderType.ShopSettings.CurrencyType)
                    if (CurrentCurrency < UpgradeCost):
                        ShowFailureMessage(Agent, "Need ${UpgradeCost} to upgrade.")
                        return
                    EconomyManager.AddCurrency(UpgradePlayer, DefenderType.ShopSettings.CurrencyType, -UpgradeCost)
                else:
                    return

                NextLevel := CurrentDef.CurrentVariantLevel + 1
                
                if (CurrentDef.CurrentVariantLevel < DefenderType.ShopSettings.UpgradeVariants.Length):
                    if (NextVariant := DefenderType.ShopSettings.UpgradeVariants[CurrentDef.CurrentVariantLevel]):
                        if (OldSecondary := CurrentDef.SecondaryProp?):
                            if (OldSecondary.IsValid[]):
                                OldSecondary.Dispose()
                        
                        DefPos := CurrentDef.Prop.GetTransform().Translation
                        var NewSecondaryProp : ?creative_prop = false
                        
                        # NEW
                        if (DefenderType.SecondaryPropSettings.HasSecondaryProp?):
                            var SecondaryAssetToUse : creative_prop_asset = DefenderType.SecondaryPropSettings.SecondaryPropAsset
                            var SecondaryOffsetToUse : vector3 = DefenderType.SecondaryPropSettings.SecondaryPropOffset
                            var SecondaryRotOffsetToUse : float = DefenderType.SecondaryPropSettings.SecondaryPropRotationOffset
                            
                            # ✅ CHECK EACH VARIANT LEVEL UP TO AND INCLUDING THE NEW ONE
                            if (NextVariant.UseCustomSecondaryProp?):
                                set SecondaryAssetToUse = NextVariant.SecondaryPropAsset
                                set SecondaryOffsetToUse = NextVariant.SecondaryPropOffset
                                set SecondaryRotOffsetToUse = NextVariant.SecondaryPropRotationOffset
                            
                            # ✅ USE DefPos (saved BEFORE old prop was disposed) NOT CurrentDef.Prop.GetTransform()
                            SecondaryPos := vector3{
                                X := DefPos.X - DefenderType.PlacementSettings.MainPropPlacementOffset.X + SecondaryOffsetToUse.X,
                                Y := DefPos.Y - DefenderType.PlacementSettings.MainPropPlacementOffset.Y + SecondaryOffsetToUse.Y,
                                Z := DefPos.Z - DefenderType.PlacementSettings.MainPropPlacementOffset.Z + SecondaryOffsetToUse.Z
                            }
                            var FinalSecondaryRot : rotation = rotation{}
                            if (SecondaryRotOffsetToUse <> 0.0):
                                set FinalSecondaryRot = FinalSecondaryRot.ApplyYaw(DegreesToRadians(SecondaryRotOffsetToUse))
                            
                            SecondaryResult := SpawnProp(SecondaryAssetToUse, SecondaryPos, FinalSecondaryRot)
                            if (SecondaryProp := SecondaryResult(0)?):
                                SecondaryProp.Show()
                                set NewSecondaryProp = option{SecondaryProp}
                        
                        AutoHealthScale := Pow(GetDefenderAutoHealthScalePerLevel(DefenderType), NextLevel * 1.0)
                        NewHealth := DefenderType.CombatSettings.MaxHealth * NextVariant.HealthMultiplier * AutoHealthScale

                        # Dispose old prop and spawn variant prop
                        CurrentDef.Prop.Dispose()
                        Sleep(0.0)
                        
                        var NewMainProp : ?creative_prop = false
                        NewPropResult := SpawnProp(NextVariant.PropAsset, DefPos, rotation{})
                        if (SpawnedProp := NewPropResult(0)?):
                            SpawnedProp.Show()
                            set NewMainProp = option{SpawnedProp}
                        
                        if (ActualNewProp := NewMainProp?):
                            if (set State.Defenses[FoundDefIdx] = defense_unit{
                                Prop := ActualNewProp,
                                Health := NewHealth,
                                DefenderTypeIndex := CurrentDef.DefenderTypeIndex,
                                CurrentVariantLevel := NextLevel,
                                MaybeVariant := CurrentDef.MaybeVariant,
                                SecondaryProp := NewSecondaryProp,
                                PlacementID := PlacementID,
                                ButtonIndex := CurrentDef.ButtonIndex
                            }):
                                Cfg.GameplaySettings.DefenderUpgradedAccolade.Award(Agent)
                else:
                    var HealthVariantScale : float = 1.0
                    if (DefenderType.ShopSettings.UpgradeVariants.Length > 0):
                        LastVariantIndex := DefenderType.ShopSettings.UpgradeVariants.Length - 1
                        if (LastVariant := DefenderType.ShopSettings.UpgradeVariants[LastVariantIndex]):
                            set HealthVariantScale = LastVariant.HealthMultiplier

                    AutoHealthScale := Pow(GetDefenderAutoHealthScalePerLevel(DefenderType), NextLevel * 1.0)
                    NewHealth := DefenderType.CombatSettings.MaxHealth * HealthVariantScale * AutoHealthScale
                    if (set State.Defenses[FoundDefIdx] = defense_unit{
                        Prop := CurrentDef.Prop,
                        Health := NewHealth,
                        DefenderTypeIndex := CurrentDef.DefenderTypeIndex,
                        CurrentVariantLevel := NextLevel,
                        MaybeVariant := CurrentDef.MaybeVariant,
                        SecondaryProp := CurrentDef.SecondaryProp,
                        PlacementID := PlacementID,
                        ButtonIndex := CurrentDef.ButtonIndex
                    }):
                        Cfg.GameplaySettings.DefenderUpgradedAccolade.Award(Agent)        
    # ✅ LOCK FUNCTIONS     
    AcquireDefenderLock(State:player_state)<suspends>:void =
        loop:
            if (State.DefenderRemovalLock = false):
                set State.DefenderRemovalLock = true
                return
            Sleep(0.01)

    ReleaseDefenderLock(State:player_state):void =
        set State.DefenderRemovalLock = false

    # ✅ LOCK FUNCTIONS
    AcquireEnemyLock(State:player_state)<suspends>:void =
        loop:
            if (State.EnemyRemovalLock = false):
                set State.EnemyRemovalLock = true
                return
            Sleep(0.01)  # Wait 10ms and try again

    ReleaseEnemyLock(State:player_state):void =
        set State.EnemyRemovalLock = false


                    # Inside tower_defense_controller class
    FollowPlayerWithDefender(Prop:creative_prop, Agent:agent)<suspends> : void =
        loop:
            # Check if this prop is still being carried
            var StillCarried : logic = false
            for (Carried : CarriedDefenders):
                if (Carried.Prop.IsValid[], Prop.IsValid[]):
                    if (Carried.Prop.GetTransform().Translation = Prop.GetTransform().Translation, Carried.CarryingAgent = Agent):
                        set StillCarried = true
            
            if (StillCarried = false):
                break
            
            if (Character := Agent.GetFortCharacter[]):
                if (not Character.IsActive[]): 
                    break
                PlayerTransform := Character.GetTransform()
                NewPropPosition := PlayerTransform.Translation + PlayerTransform.Rotation.RotateVector(CarryOffset)
                NewTransform := transform{
                    Translation := NewPropPosition,
                    Rotation := PlayerTransform.Rotation,
                    Scale := Prop.GetTransform().Scale
                }
                MoveResult := Prop.MoveTo(NewTransform, 0.1)
                if (MoveResult = move_to_result.DestinationReached):
                    Sleep(0.0)
                else:
                    break
            else:
                break

    CheckInAnyZone(Agent : agent, Cfg : player_config) : logic =
        var Found : logic = false
        for (PZone : Cfg.PlacementSettings.PlacementZones):
            if (PZone.Zone.IsInVolume[Agent]):
                set Found = true
        Found
    
    GetNextAvailableButtonIndex(State : player_state) : ?int =
        if (State.Config.PlacementSettings.DefenderUIButtons.Length = 0):
            return false
        for (Idx := 0..State.Config.PlacementSettings.DefenderUIButtons.Length - 1):
            if (not State.UsedButtonIndices.Find[Idx]):
                return option{Idx}
        return false
    
    ReleaseButtonIndex(State : player_state, ButtonIdx : int) : void =
        var NewUsed : []int = array{}
        for (Idx : State.UsedButtonIndices):
            if (Idx <> ButtonIdx):
                set NewUsed += array{Idx}
        set State.UsedButtonIndices = NewUsed
    
    # Change signature:
    FollowPlayerWithPreview(Prop : creative_prop, Agent : agent, DefenderIndex : int, Cfg : player_config)<suspends> : void =
        spawn{UpdateZoneFlag(Prop, Agent, Cfg)}
        loop:
            var StillCarried : logic = false
            var ThisCarryID : int = -1
            for (Carried : CarriedDefenders):
                if (Carried.Prop.IsValid[], Prop.IsValid[]):
                    if (Carried.Prop.GetTransform().Translation = Prop.GetTransform().Translation, Carried.CarryingAgent = Agent):
                        set StillCarried = true
                        set ThisCarryID = Carried.CarryID
            
            if (StillCarried = false):
                break
            
            if (Character := Agent.GetFortCharacter[]):
                if (not Character.IsActive[]):
                    break
            
                PlayerTransform := Character.GetTransform()
                ViewRot := Character.GetViewRotation()
                Forward := ViewRot.GetLocalForward()
                
                ForwardFlat := vector3{
                    X := Forward.X,
                    Y := Forward.Y,
                    Z := 0.0
                }
                var FlatDir : vector3 = ForwardFlat
                if (UnitDir := ForwardFlat.MakeUnitVector[]):
                    set FlatDir = UnitDir
                
                RawPos := vector3{
                    X := PlayerTransform.Translation.X + FlatDir.X * 200.0,
                    Y := PlayerTransform.Translation.Y + FlatDir.Y * 200.0,
                    Z := PlayerTransform.Translation.Z - 90.0
                }
                
                # Find the active zone's bounds
                var Bound1 : vector3 = vector3{X := -99999.0, Y := -99999.0, Z := -99999.0}
                var Bound2 : vector3 = vector3{X := 99999.0, Y := 99999.0, Z := 99999.0}
                for (PZone : Cfg.PlacementSettings.PlacementZones):
                    if (PZone.Zone.IsInVolume[Agent]):
                        set Bound1 = PZone.BoundCorner1.GetTransform().Translation
                        set Bound2 = PZone.BoundCorner2.GetTransform().Translation
                PreviewPos := GetBoundedPosition(RawPos, Bound1, Bound2)

                # ✅ APPLY PER-DEFENDER Z OFFSET TO PREVIEW
                var DefZOffset : float = 0.0
                if (Def := Cfg.Defenders[DefenderIndex]):
                    set DefZOffset = Def.PlacementSettings.MainPropPlacementOffset.Z

                PreviewPos1 := vector3{
                    X := PreviewPos.X,
                    Y := PreviewPos.Y,
                    Z := PlayerTransform.Translation.Z - 90.0 + DefZOffset  # ✅ Z OFFSET APPLIED
                }
                
                NewTransform := transform{
                    Translation := PreviewPos1,
                    Rotation := PlayerTransform.Rotation,
                    Scale := Prop.GetTransform().Scale
                }
                
                var InZone : logic = false
                for (Idx := 0..CarriedDefenders.Length - 1):
                    if (C := CarriedDefenders[Idx]):
                        if (C.CarryingAgent = Agent, C.CarryID = ThisCarryID):
                            set InZone = C.IsInValidZone
                
                if (InZone = true):
                    if (Mat := Cfg.PlacementSettings.ValidPlacementMaterial?):
                        Prop.SetMaterial(Mat, ?Index := 0)
                        Prop.SetMaterial(Mat, ?Index := 1)
                        Prop.SetMaterial(Mat, ?Index := 2)
                else:
                    if (Mat := Cfg.PlacementSettings.InvalidPlacementMaterial?):
                        Prop.SetMaterial(Mat, ?Index := 0)
                        Prop.SetMaterial(Mat, ?Index := 1)
                        Prop.SetMaterial(Mat, ?Index := 2)
                
                Prop.MoveTo(NewTransform, 0.1)
                Sleep(0.0)
            else:
                break

    UpdateZoneFlag(Prop : creative_prop, Agent : agent, Cfg : player_config)<suspends> : void =
        loop:
            var StillCarried : logic = false
            var ThisCarryID : int = -1
            for (Carried : CarriedDefenders):
                if (Carried.CarryingAgent = Agent, Carried.Prop.IsValid[], Prop.IsValid[]):
                    if (Carried.Prop.GetTransform().Translation = Prop.GetTransform().Translation):
                        set StillCarried = true
                        set ThisCarryID = Carried.CarryID

            if (StillCarried = false):
                break
            
            var InZone : logic = false
            if (FC := Agent.GetFortCharacter[]):
                PlayerPos := FC.GetTransform().Translation
                PropPos := Prop.GetTransform().Translation
                
                HorizDist := Distance(
                    vector3{X := PlayerPos.X, Y := PlayerPos.Y, Z := 0.0},
                    vector3{X := PropPos.X, Y := PropPos.Y, Z := 0.0}
                )
                
                for (PZone : Cfg.PlacementSettings.PlacementZones):
                    if (PZone.Zone.IsInVolume[Agent]):
                        if (HorizDist <= 300.0):
                            set InZone = true
    
            var TooClose : logic = false
            if (State := States[Agent]):
                if (FC := Agent.GetFortCharacter[]):
                    PropPos := Prop.GetTransform().Translation
                    for (ExistingDef : State.Defenses):
                        if (ExistingDef.DefenderTypeIndex <> -1):
                            if (ExistingDef.Prop.IsValid[]):
                                ExistingPos := ExistingDef.Prop.GetTransform().Translation
                                HorizDist := Distance(
                                    vector3{X := ExistingPos.X, Y := ExistingPos.Y, Z := 0.0},
                                    vector3{X := PropPos.X, Y := PropPos.Y, Z := 0.0}
                                )
                                if (HorizDist < Cfg.PlacementSettings.MinDefenderSpacing):
                                    set TooClose = true
    
            var FinalValidZone : logic = false
            if (InZone = true, TooClose = false):
                set FinalValidZone = true
    
            for (Idx := 0..CarriedDefenders.Length - 1):
                if (C := CarriedDefenders[Idx]):
                    if (C.CarryingAgent = Agent, C.CarryID = ThisCarryID):
                        if (set CarriedDefenders[Idx] = carried_defender{
                            Prop := C.Prop,
                            DefenderIndex := C.DefenderIndex,
                            CurrentVariantLevel := C.CurrentVariantLevel,
                            CarryingAgent := C.CarryingAgent,
                            CarryID := C.CarryID,
                            CountsAsShopPurchase := C.CountsAsShopPurchase,
                            IsInValidZone := FinalValidZone
                        }) {}
            Sleep(0.1)

    HandleStartWaves(MAgent : ?agent) : void =
        if (Agent := MAgent?):
            if (P := player[Agent], not P.IsActive[]): 
                return
            if (State := States[Agent], Cfg := State.Config):
                # ✅ CHECK IF GAME IS ALREADY RUNNING
                if (State.GameRunning = true):
                    Print("GAME ALREADY RUNNING, IGNORING TRIGGER")
                    ShowFailureMessage(Agent, "Round Already In Progress!")
                    return

                     # ✅ UPDATE BILLBOARD
                Cfg.PlotSettings.GameStatusBillboard.SetText(StringToMessage("Game Started"))
                
                # ✅ SET THE LOCK
                set State.GameRunning = true
                set State.GamePaused = false
    
                set State.CurrentRound = 0
                set State.RoundInProgress = false
                spawn{RunRound(Agent)}
                spawn{RunDefenses(Agent)}

    RunDefenses(Agent:agent)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent]):
            loop:
                # ✅ EXIT IF GAME STOPPED
                if (State.GameRunning = false):
                    Print("RUNDEFENSES EXITING - GAME STOPPED")
                    return
                
                # ✅ CHECK FOR PAUSE
                if (State.GamePaused = false):
                    CurrentTime := GetSimulationElapsedTime()
                    
                    for (DefenseIdx := 0..State.Defenses.Length - 1):
                        if (DefenseIdx >= 0, DefenseIdx < State.Defenses.Length, Defense := State.Defenses[DefenseIdx]):
                            # ✅ SKIP KING - IT DOESN'T SHOOT
                            if (Defense.DefenderTypeIndex <> -1):
                                if (Defender := State.Config.Defenders[Defense.DefenderTypeIndex]):
                                    if (Defense.Prop.IsValid[]):
                                        # Calculate actual stats based on variant level
                                        var FinalDamage : float = Defender.CombatSettings.Damage
                                        var FinalRange : float = Defender.CombatSettings.Range
                                        var FinalFireRate : float = Defender.CombatSettings.FireRate

                                        if (Defense.CurrentVariantLevel > 0, Defense.CurrentVariantLevel <= Defender.ShopSettings.UpgradeVariants.Length):
                                            if (Variant := Defender.ShopSettings.UpgradeVariants[Defense.CurrentVariantLevel - 1]):
                                                set FinalDamage = Defender.CombatSettings.Damage * Variant.DamageMultiplier
                                                set FinalRange = Defender.CombatSettings.Range * Variant.RangeMultiplier
                                                set FinalFireRate = Defender.CombatSettings.FireRate * Variant.FireRateMultiplier
                                        
                                        # CHECK IF ENOUGH TIME HAS PASSED SINCE LAST FIRE
                                        if (Defender.ProjectileSettings.AttackType <> attack_type.None):
                                            var LastFire : float = 0.0
                                            if (StoredTime := State.DefenderLastFireTime[DefenseIdx]):
                                                set LastFire = StoredTime
                                        
                                            TimeSinceLastFire := CurrentTime - LastFire
                                            
                                            # ONLY FIRE IF ENOUGH TIME HAS PASSED
                                            if (TimeSinceLastFire >= FinalFireRate):
                                                DefPos := Defense.Prop.GetTransform().Translation
                                                
                                                var ClosestEnemy : ?int = false
                                                var ClosestDistance : float = FinalRange + 1.0
                                                var FarthestDistance : float = -1.0
                                                var LowestHP : float = 999999.0

                                                var Priority : defender_attack_priority = defender_attack_priority.Closest
                                                if (PlacementPriority := State.DefenderAttackPriority[Defense.PlacementID]):
                                                    set Priority = PlacementPriority

                                                for (EnemyIdx := 0..State.Enemies.Length - 1):
                                                    if (EnemyIdx >= 0, EnemyIdx < State.Enemies.Length):
                                                        if (Enemy := State.Enemies[EnemyIdx]):
                                                            if (Enemy.IsDead = false):
                                                                if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                                                                    EnemyPos := EnemyChar.GetTransform().Translation
                                                                    Dist := Distance(DefPos, EnemyPos)
                                                                    if (Dist <= FinalRange):
                                                                        if (Priority = defender_attack_priority.Closest):
                                                                            if (Dist < ClosestDistance):
                                                                                set ClosestEnemy = option{EnemyIdx}
                                                                                set ClosestDistance = Dist
                                                                        else if (Priority = defender_attack_priority.Farthest):
                                                                            if (Dist > FarthestDistance):
                                                                                set ClosestEnemy = option{EnemyIdx}
                                                                                set FarthestDistance = Dist
                                                                        else:
                                                                            if (Enemy.Health < LowestHP):
                                                                                set ClosestEnemy = option{EnemyIdx}
                                                                                set LowestHP = Enemy.Health
                                                
                                                # Attack closest enemy
                                                if (TargetIdx := ClosestEnemy?, TargetIdx >= 0, TargetIdx < State.Enemies.Length):
                                                    if (Enemy := State.Enemies[TargetIdx]):
                                                        if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                                                            EnemyPos := EnemyChar.GetTransform().Translation

                                                            # ✅ ROTATE DEFENDER TO FACE ENEMY - SUBTRACT 90 DEGREES
                                                            DefenderPos := Defense.Prop.GetTransform().Translation
                                                            DirectionToEnemy := vector3{
                                                                X := EnemyPos.X - DefenderPos.X,
                                                                Y := EnemyPos.Y - DefenderPos.Y,
                                                                Z := 0.0
                                                            }
                                                            if (Dir := DirectionToEnemy.MakeUnitVector[]):
                                                                Yaw := ArcTan(Dir.Y, Dir.X)
                                                                
                                                                # ✅ SUBTRACT 90 DEGREES (PI/2)
                                                                FinalYaw := Yaw + DegreesToRadians(Defender.InitialRotationOffset)
                                                                FacingRot := MakeRotation(vector3{X:=0.0, Y:=0.0, Z:=1.0}, FinalYaw)
                                                                
                                                                CurrentTransform := Defense.Prop.GetTransform()
                                                                if (Defense.Prop.TeleportTo[CurrentTransform.Translation, FacingRot]) {}
                                                            
                                                            # Shoot projectile logic (same as before)
                                                            Defender.AudioSettings.ShootSound.Play()

                                                            if (Defense.IsPlayingAttackAnim = false):
                                                                spawn{HandleAttackAnimation(State, DefenseIdx, Defender, DefPos, Defense.Prop.GetTransform().Rotation)}

                                                            if (Defender.ProjectileSettings.AttackType = attack_type.LightningStrike):
                                                                if (LightningCfg := Defender.ProjectileSettings.LightningConfig?):
                                                                    spawn{SpawnLightningVFX(DefPos, LightningCfg)}
                                                                    SkyPos := EnemyPos + vector3{Z := LightningCfg.SkyHeight}
                                                                    TargetPosAdjusted := EnemyPos + Defender.ProjectileSettings.ProjectileSpawnOffset
                                                                    ProjResult := SpawnProp(Defender.ProjectileSettings.ProjectileAsset, SkyPos, rotation{})
                                                                    if (Proj := ProjResult(0)?):
                                                                        spawn{MoveProjectileSmooth(Proj, SkyPos, TargetPosAdjusted, LightningCfg.LightningSpeed, State, TargetIdx, FinalDamage, Defender)}
                                                            else:
                                                                SpawnPos := DefPos + Defender.ProjectileSettings.ProjectileSpawnOffset
                                                                TargetPosAdjusted := EnemyPos + Defender.ProjectileSettings.ProjectileSpawnOffset
                                                                ProjResult := SpawnProp(Defender.ProjectileSettings.ProjectileAsset, SpawnPos, rotation{})
                                                                if (Proj := ProjResult(0)?):
                                                                    spawn{MoveProjectileSmooth(Proj, SpawnPos, TargetPosAdjusted, Defender.ProjectileSettings.ProjectileSpeed, State, TargetIdx, FinalDamage, Defender)}
                                                            
                                                            if (set State.DefenderLastFireTime[DefenseIdx] = CurrentTime) {}
                
                Sleep(0.1)

    HandleAttackAnimation(State:player_state, DefenseIdx:int, Defender:defending_prop, DefPos:vector3, FacingRot:rotation)<suspends>:void =
        if (Def := State.Defenses[DefenseIdx]):
            if (set State.Defenses[DefenseIdx] = defense_unit{Prop := Def.Prop, Health := Def.Health, DefenderTypeIndex := Def.DefenderTypeIndex, CurrentVariantLevel := Def.CurrentVariantLevel, MaybeVariant := Def.MaybeVariant, SecondaryProp := Def.SecondaryProp, PlacementID := Def.PlacementID, ButtonIndex := Def.ButtonIndex, IsPlayingAttackAnim := true}) {}
            
            Def.Prop.Hide()
            var AnimPropToUse : creative_prop_asset = Defender.AnimationSettings.AttackAnimationProp
            if (Def.CurrentVariantLevel > 0, Def.CurrentVariantLevel <= Defender.ShopSettings.UpgradeVariants.Length):
                if (Variant := Defender.ShopSettings.UpgradeVariants[Def.CurrentVariantLevel - 1]):
                    set AnimPropToUse = Variant.AttackAnimationProp

            DefAnimPos := DefPos + Defender.AnimationSettings.AttackAnimationOffset
            AnimResult := SpawnProp(AnimPropToUse, DefAnimPos, FacingRot)
            if (AnimProp := AnimResult(0)?):
                AnimProp.Show()
                Sleep(Defender.AnimationSettings.AttackAnimationDuration)
                if (AnimProp.IsValid[]):
                    AnimProp.Dispose()
            
            if (Def2 := State.Defenses[DefenseIdx]):
                if (set State.Defenses[DefenseIdx] = defense_unit{Prop := Def2.Prop, Health := Def2.Health, DefenderTypeIndex := Def2.DefenderTypeIndex, CurrentVariantLevel := Def2.CurrentVariantLevel, MaybeVariant := Def2.MaybeVariant, SecondaryProp := Def2.SecondaryProp, PlacementID := Def2.PlacementID, ButtonIndex := Def2.ButtonIndex, IsPlayingAttackAnim := false}) {}
            
            if (Def2 := State.Defenses[DefenseIdx]):
                if (Def2.Prop.IsValid[]):
                    Def2.Prop.Show()
  

    OnClassSwitch(Agent:agent, Cfg:player_config, ConfigIndex:int):void =
        if (P := player[Agent]):
            if (ActiveTDControllerByPlayer[P]?):
                var HasActiveAssignment : logic = false
                if (MappedAgent := PlayerToAgent[P]):
                    if (States[MappedAgent]):
                        set HasActiveAssignment = true
                if (HasActiveAssignment?):
                    Print("PLAYER ALREADY ASSIGNED TO A TD PLOT")
                    SendPlayerBackToAssignedPlot(Agent)
                    return
                # stale lock fallback
                if (set ActiveTDControllerByPlayer[P] = false) {}


        # ✅ CHECK IF PLAYER IS ALREADY IN A CLASS
        for (CheckCfg : PlayerConfigs):
            if (CheckCfg.OccupiedByAgent? = Agent):
                Print("PLAYER ALREADY IN A CLASS - CANNOT SWITCH")
                SendPlayerBackToAssignedPlot(Agent)
                return
        
        # ✅ CHECK IF THIS CLASS IS ALREADY OCCUPIED
        if (Cfg.IsOccupied?):
            Print("THIS CLASS IS ALREADY OCCUPIED")
            if (P := player[Agent]):
                if (set ActiveTDControllerByPlayer[P] = false) {}
            return
        
        # ✅ DISPOSE JOIN PLOT PROP WHEN PLAYER JOINS
        if (JoinProp := Cfg.CurrentJoinPlotProp?):
            Print("🔥 PROP FOUND - DISPOSING")
            JoinProp.Hide()
            JoinProp.Dispose()
            Print("🔥 PROP HIDDEN AND DISPOSED")
        else:
            Print("🔥 NO PROP TO DISPOSE")
        set Cfg.CurrentJoinPlotProp = false
        
        # ✅ MARK CONFIG AS OCCUPIED
        set Cfg.IsOccupied = true
        set Cfg.OccupiedByAgent = option{Agent}
        Print("🔥 CONFIG MARKED AS OCCUPIED")

        # ✅ DISABLE THE SELECTOR SO NO ONE ELSE CAN USE IT
        Cfg.PlotSettings.Selector.Disable()
        Cfg.PlotSettings.JoinPlotTrigger.Disable()
        Print("🔥 SELECTOR DISABLED")

        # CLEANUP OLD STATE IF IT EXISTS
        if (OldState := States[Agent]):
            Print("CLEANING UP OLD STATE FOR CLASS SWITCH")
            
            # Dispose old defenders
            for (Def : OldState.Defenses):
                if (Def.Prop.IsValid[]):
                    Def.Prop.Dispose()
            
            # Kill old enemies
            for (Enemy : OldState.Enemies):
                if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                    if (Dmg := damageable[EnemyChar]):
                        Dmg.Damage(99999.0)
                if (HPBar := Enemy.HealthBarProp?):
                    if (Enemy.HealthBarID <> ""):
                        TextManager.DisposePropMaterial(Enemy.HealthBarID)
                    HPBar.Dispose()
            
            # Clean up carried defenders for this player
            var NewCarriedList : []carried_defender = array{}
            for (Carried : CarriedDefenders):
                if (Carried.CarryingAgent <> Agent):
                    set NewCarriedList += array{Carried}
                else:
                    if (Carried.Prop.IsValid[]):
                        Carried.Prop.Dispose()
            set CarriedDefenders = NewCarriedList
            ReturnCarriedDefendersToInventory(Agent)
            
            # ✅ CLEANUP PLACEMENT SPOTS
            for (Def : OldState.Defenses):
                if (Def.ButtonIndex >= 0):
                    if (Btn := OldState.Config.PlacementSettings.DefenderUIButtons[Def.ButtonIndex]):
                        Btn.Disable()
            
            # Remove UI - use agent to player conversion
            if (P := player[Agent]):
                if (PlayerUI := GetPlayerUI[P]):
                    if (UI := OldState.KingUIContainer?):
                        PlayerUI.RemoveWidget(UI)
                    if (RoundUI := OldState.RoundUI?):
                        PlayerUI.RemoveWidget(RoundUI)
                    PlayerUI.RemoveWidget(DefenderUpgradeUI)
        
        # NOW CREATE NEW STATE
        State := player_state{Config := Cfg}
        set State.CurrentRound = 0
        set State.RoundInProgress = false
        set State.CurrentRebirthLevel = 0
        set State.DefenderPurchaseCounts = map{}
        set State.GlobalDefenderPurchaseLimit = Cfg.InitialGlobalDefenderPurchaseLimit
        set State.SelectedKingRoute = -1
        set State.KingRouteProgress = map{}
        set State.KingHealth = 500.0

        # ADD THESE LINES AFTER: State := player_state{Config := Cfg}
        # Initialize persistence for this player
        if (P := player[Agent]):
            TDPersistenceManager.InitializePlayer(P)
            TDPersistenceManager.ClearAllDefenderPurchaseCounts(P)
            if (HotbarMgr := CharacterInventory?.HotbarManagerRef?):
                HotbarMgr.EnsurePlayerInitialized(P)
            
            # Load saved data
            if:
                P.IsActive[]
                SavedStats := PlayerStatsMap[P]
            then:
                # Load selected route
                set State.SelectedKingRoute = SavedStats.SelectedKingRoute
                if (State.SelectedKingRoute < 0 or State.SelectedKingRoute >= Cfg.RouteSettings.KingRoutes.Length):
                    set State.SelectedKingRoute = -1
                
                # Load route progress
                for (RouteProgress : SavedStats.KingRouteProgressData):
                    if (set State.KingRouteProgress[RouteProgress.RouteIndex] = RouteProgress.RebirthLevel) {}

                # Align active rebirth level with the selected route so join/switch
                # does not overwrite persisted progress with default 0.
                if (State.SelectedKingRoute >= 0):
                    if (SavedSelectedProgress := State.KingRouteProgress[State.SelectedKingRoute]):
                        set State.CurrentRebirthLevel = SavedSelectedProgress

                # Load farm inventory slots
                FarmSlots := TDPersistenceManager.LoadFarmInventorySlots(P)
                IndexKeys := TDPersistenceManager.LoadIndexDiscoveredKeys(P)
                if (Inv := CharacterInventory?):
                    var FarmData : []inventory_slot_data = array{}
                    for (S : FarmSlots):
                        # Look up texture from crop types (prefer exact rarity match)
                        var FoundTexture : texture = UIStuff.Random
                        var HasFallbackTexture : logic = false
                        var PreferredVariant : string = "None"
                        var HasNormal : logic = false
                        var HasGold : logic = false
                        var HasDiamond : logic = false
                        var HasRainbow : logic = false

                        for (K : IndexKeys):
                            if (K = "{S.CharacterName}|None"):
                                set HasNormal = true
                            else if (K = "{S.CharacterName}|Gold"):
                                set HasGold = true
                            else if (K = "{S.CharacterName}|Diamond"):
                                set HasDiamond = true
                            else if (K = "{S.CharacterName}|Rainbow"):
                                set HasRainbow = true

                        if (HasRainbow?, not HasNormal?):
                            set PreferredVariant = "Rainbow"
                        else if (HasDiamond?, not HasNormal?):
                            set PreferredVariant = "Diamond"
                        else if (HasGold?, not HasNormal?):
                            set PreferredVariant = "Gold"

                        if (FarmMgr := Cfg.PlotSettings.FarmManager?):
                            var Pool : []TD_CropType = array{}
                            if (FarmMgr.GlobalSharedCropPool.Length > 0):
                                set Pool = FarmMgr.GlobalSharedCropPool
                            else:
                                for (CS : FarmMgr.CropSets):
                                    set Pool += CS.SharedCropPool

                            for (CT : Pool):
                                if (CT.CropName = S.CharacterName):
                                    var VariantMatch : logic = true
                                    if (PreferredVariant <> "None"):
                                        set VariantMatch = false
                                        for (VBP : CT.VariantPropBlueprints):
                                            if (VBP.VariantName = PreferredVariant):
                                                set VariantMatch = true
                                    CropRarity := GetRarityString(CT.SeedRarity)
                                    if (VariantMatch?, CropRarity = S.CharacterRarity):
                                        set FoundTexture = CT.CharacterImage
                                    if (VariantMatch?, not HasFallbackTexture?):
                                        set FoundTexture = CT.CharacterImage
                                        set HasFallbackTexture = true

                        set FarmData += array{inventory_slot_data{
                            CharacterName := S.CharacterName,
                            CharacterRarity := S.CharacterRarity,
                            CharacterIncome := S.CharacterIncome,
                            CharacterIncomeInt := S.CharacterIncomeInt,
                            SlotType := S.SlotType,
                            CharacterImage := FoundTexture
                        }}
                    Inv.LoadFarmSlots(P, FarmData)

                # Load tower inventory slots
                TowerSlots := TDPersistenceManager.LoadTowerInventorySlots(P)
                if (Inv := CharacterInventory?):
                    var TowerData : []inventory_slot_data = array{}
                    for (S : TowerSlots):
                        # Look up texture from defenders
                        var FoundTexture : texture = UIStuff.Random
                        for (Def : Cfg.Defenders):
                            if (Def.DefenderName = S.CharacterName):
                                set FoundTexture = Def.DefenderImage
                        set TowerData += array{inventory_slot_data{
                            CharacterName := S.CharacterName,
                            CharacterRarity := S.CharacterRarity,
                            CharacterIncome := S.CharacterIncome,
                            CharacterIncomeInt := S.CharacterIncomeInt,
                            CharacterUpgradeLevel := S.CharacterUpgradeLevel,
                            SlotType := S.SlotType,
                            CharacterImage := FoundTexture
                        }}
                    Inv.LoadTowerSlots(P, TowerData)

        
        # Subscribe to purchase triggers
        for (DefIdx := 0..Cfg.Defenders.Length-1):
            if (Def := Cfg.Defenders[DefIdx]):
                Handler := purchase_defender_handler{Controller := Self, Agent := Agent, DefenderIndex := DefIdx, Config := Cfg}
                Def.ShopSettings.PurchaseTrigger.TriggeredEvent.Subscribe(Handler.OnTriggered)

        for (BtnIdx := 0..Cfg.PlacementSettings.DefenderUIButtons.Length - 1):
            if (Btn := Cfg.PlacementSettings.DefenderUIButtons[BtnIdx]):
                UpgradeHandler := upgrade_button_handler{Controller := Self, Agent := Agent, ButtonIndex := BtnIdx}
                Btn.InteractedWithEvent.Subscribe(UpgradeHandler.OnInteracted)

        # ✅ ADD THIS NEW SECTION - Subscribe pause/stop buttons
        PauseHandler := pause_button_handler{Controller := Self, Agent := Agent}
        Cfg.GameplaySettings.PauseButton.InteractedWithEvent.Subscribe(PauseHandler.OnInteracted)

        StopHandler := stop_button_handler{Controller := Self, Agent := Agent}
        Cfg.GameplaySettings.StopButton.InteractedWithEvent.Subscribe(StopHandler.OnInteracted)

        KingUIToggleHandler := king_ui_toggle_button_handler{Controller := Self, Agent := Agent}
        Cfg.GameplaySettings.ToggleKingHealthUIButton.InteractedWithEvent.Subscribe(KingUIToggleHandler.OnInteracted)

        Cfg.PlacementSettings.ConfirmPlacementInput.Disable()
        Cfg.PlacementSettings.CancelPlacementInput.Disable()

        # Set initial button text
        Cfg.GameplaySettings.PauseButton.SetInteractionText(StringToMessage("Pause Round"))
        Cfg.GameplaySettings.StopButton.SetInteractionText(StringToMessage("Stop Rounds"))
        Cfg.GameplaySettings.ToggleKingHealthUIButton.SetInteractionText(StringToMessage("Hide King HP UI"))
    
        # SUBSCRIBE TO ROUTE SWITCH TRIGGER
        RouteSwitchHandler := route_switch_trigger_handler{Controller := Self, Agent := Agent}
        Cfg.RouteSettings.RouteSwitchTrigger.TriggeredEvent.Subscribe(RouteSwitchHandler.OnTriggered)
    
        # SUBSCRIBE TO REBIRTH TRIGGERS FOR EACH ROUTE
        for (RouteIdx := 0..Cfg.RouteSettings.KingRoutes.Length-1):
            if (Route := Cfg.RouteSettings.KingRoutes[RouteIdx]):
                for (RebirthIdx := 0..Route.RouteRebirths.Length-1):
                    if (RebirthCfg := Route.RouteRebirths[RebirthIdx]):
                        RebirthHandler := rebirth_trigger_handler{Controller := Self, Agent := Agent, RebirthIndex := RebirthIdx}
                        RebirthCfg.RebirthTrigger.TriggeredEvent.Subscribe(RebirthHandler.OnTriggered)
        
        if (set States[Agent] = State) {}
        ApplyDefenderLimitsForCurrentRebirth(Agent)
        RefreshDefenderShopPurchaseText(Agent)

        # ADD THIS - Map player to agent
        if (P := player[Agent]):
            if (set PlayerToAgent[P] = Agent) {}
            if (set ActiveTDControllerByPlayer[P] = true) {}
            spawn{AutoSaveTowerInventorySnapshot(Agent, P)}

            # ✅ TELEPORT PLAYER TO THEIR CONFIG LOCATION
        spawn{DelayedTeleport(Agent, Cfg)}

        UpdateConfigBillboard(Cfg, Agent)

        # ✅ INITIALIZE GAME STATUS BILLBOARD
        Cfg.PlotSettings.GameStatusBillboard.SetText(StringToMessage("Start Game"))

        
        # START ROUTE SELECTION PROCESS
        spawn{InitializeRouteSelection(Agent, ConfigIndex)}
    
    InitializeRouteSelection(Agent:agent, ConfigIndex:int)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent], Cfg := State.Config):
            if (State.SelectedKingRoute < 0 or State.SelectedKingRoute >= Cfg.RouteSettings.KingRoutes.Length):
                set State.SelectedKingRoute = -1
            Print("SHOWING ROUTE SELECTION UI")
            ShowRouteSelectionUI(Agent, false)
            
            loop:
                if (State.SelectedKingRoute >= 0 and State.SelectedKingRoute < Cfg.RouteSettings.KingRoutes.Length):
                    Print("ROUTE SELECTED: {State.SelectedKingRoute}")
                    break
                Sleep(0.5)
            
            Sleep(0.5)
            
            if (State.SelectedKingRoute >= 0, State.SelectedKingRoute < Cfg.RouteSettings.KingRoutes.Length):
                if (Route := Cfg.RouteSettings.KingRoutes[State.SelectedKingRoute]):
                    Print("ADDING KING UI")
                    AddKingUI(Agent, Route.InitialKing.CharacterName, State.KingHealth, State.CurrentKingMaxHealth)

                        # ✅ Call farm manager directly with the index
            if (FarmMgr := Cfg.PlotSettings.FarmManager?):
                FarmMgr.OnFarmClassSwitch(Agent, ConfigIndex)

    AddKingUI(Agent:agent, KingName:string, CurrentHP:float, MaxHP:float):void =
        if (P := player[Agent], PlayerUI := GetPlayerUI[P], State := States[Agent]):
            if (State.KingUIEnabled = false):
                return
            if (OldUI := State.KingUIContainer?):
                PlayerUI.RemoveWidget(OldUI)
            set State.KingUIContainer = false
            set State.KingHealthBar = false
            set State.KingHealthText = false

            CurHP := State.KingHealth
            MaxHPNow := State.CurrentKingMaxHealth
            # Background bar (black) - WIDER
            BackgroundBar := color_block{
                DefaultColor := NamedColors.Black,
                DefaultDesiredSize := vector2{X := 720.0, Y := 38.0}
            }

            # ✅ CALCULATE WIDTH SAFELY
            var HealthBarWidth : float = 710.0
            if (MaxHPNow > 0.0):
                set HealthBarWidth = 710.0 * Clamp(CurHP / MaxHPNow, 0.0, 1.0)

            # Health bar (green) - TALLER
            HealthBar1 := color_block{
                DefaultColor := NamedColors.Green,
                DefaultDesiredSize := vector2{X := HealthBarWidth, Y := 30.0}
            }

            # King name text - ✅ BIGGER SIZE WITH SHADOW
            KingNameText := text_block{
                DefaultText := StringToMessage(KingName),
                DefaultTextColor := NamedColors.White,
                DefaultTextSize := 55.0
            }
            # ✅ ADD SHADOW
            KingNameText.SetShadowOpacity(1.0)
            KingNameText.SetShadowOffset(option{vector2{X := 2.0, Y := 2.0}})

            # HP text
            var HPTextString : string = "??/??"
            if (CurrentHPInt := Floor[CurHP], MaxHPInt := Floor[MaxHPNow]):
                set HPTextString = "{CurrentHPInt}/{MaxHPInt}"
            HPText := text_block{
                DefaultText := StringToMessage(HPTextString),
                DefaultTextColor := NamedColors.White
            }
            # ✅ ADD SHADOW TO HP TEXT TOO
            HPText.SetShadowOpacity(1.0)
            HPText.SetShadowOffset(option{vector2{X := 1.0, Y := 1.0}})

            # Overlay bars and HP text
            BarOverlay := overlay:
                Slots := array:
                    overlay_slot{Widget := BackgroundBar}
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Left
                        VerticalAlignment := vertical_alignment.Center
                        Padding := margin{Left := 5.0}
                        Widget := HealthBar1
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Center
                        Widget := HPText

            # Stack name above bar
            KingStack := stack_box:
                Orientation := orientation.Vertical
                Slots := array:
                    stack_box_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        Padding := margin{Bottom := 10.0}
                        Widget := KingNameText
                    stack_box_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        Widget := BarOverlay

            # Canvas to position at BOTTOM CENTER
            KingCanvas := canvas:
                Slots := array:
                    canvas_slot:
                        Anchors := anchors{Minimum := vector2{X := 0.5, Y := 1.0}, Maximum := vector2{X := 0.5, Y := 1.0}}
                        Offsets := margin{Left := 0.0, Top := -195.0, Right := 0.0, Bottom := 0.0}
                        Alignment := vector2{X := 0.5, Y := 1.0}
                        SizeToContent := true
                        Widget := KingStack

            PlayerUI.AddWidget(KingCanvas)

            set State.KingHealthBar = option{HealthBar1}
            set State.KingHealthText = option{HPText}
            set State.KingUIContainer = option{KingCanvas}
            UpdateKingHealthUI(State)

    StringToMessage<localizes>(S:string):message = "{S}"

    UpdateKingHealthUI(State:player_state):void =
        if (HPBar := State.KingHealthBar?, HPText := State.KingHealthText?):
            MaxHP := State.CurrentKingMaxHealth
            CurrentHP := State.KingHealth
            
            # ✅ CHECK FOR ZERO BEFORE DIVIDING
            if (MaxHP > 0.0):
                Ratio := Clamp(CurrentHP / MaxHP, 0.0, 1.0)
                HPBar.SetDesiredSize(vector2{X := 710.0 * Ratio, Y := 30.0})
            else:
                # Fallback if MaxHP is 0
                HPBar.SetDesiredSize(vector2{X := 0.0, Y := 30.0})
            
            var HPTextString : string = "??/??"
            if (CurrentHPInt := Floor[CurrentHP], MaxHPInt := Floor[MaxHP]):
                set HPTextString = "{CurrentHPInt}/{MaxHPInt}"
            HPText.SetText(StringToMessage(HPTextString))

    RunRound(Agent:agent)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        Print("🔥 RUNROUND STARTED FOR AGENT")
        if (State := States[Agent], Cfg := State.Config):
            Print("🔥 STATE AND CFG FOUND")
            loop:
                Print("🔥 PASSED PAUSE CHECK")
                if (State.GameRunning = false):
                    Print("❌ GAME NOT RUNNING - EXITING")
                    return

                Print("🔥 GAME IS RUNNING")
                var CurrentRoundIndex : int = State.CurrentRound
                Print("🔥 CURRENT ROUND INDEX: {CurrentRoundIndex}")
                
                if (CurrentRoundIndex >= Cfg.GameplaySettings.Rounds.Length):
                    Print("ALL ROUNDS COMPLETE! PLAYER WINS!")
                    CleanupAllEnemyHPBars(State)
                    set State.GameRunning = false
                    Cfg.PlotSettings.GameStatusBillboard.SetText(StringToMessage("Start Game"))
                    Cfg.GameplaySettings.WinTrigger.Trigger(Agent)
                    return
                
                if (RoundCfg := Cfg.GameplaySettings.Rounds[CurrentRoundIndex]):
                    var DisplayRoundNum : int = RoundCfg.RoundNumber
                    if (State.RoundLoopCount > 0):
                        set DisplayRoundNum = RoundCfg.RoundNumber + State.RoundLoopCount
                    
                    ShowRoundUI(Agent, DisplayRoundNum)
                    set State.RoundInProgress = true
                    if (P := player[Agent]):
                        TDPersistenceManager.UpdateCurrentRound(P, DisplayRoundNum)
                        if (PlayerStats := TDPersistenceManager.GetPlayerStats[P]):
                            if (DisplayRoundNum > PlayerStats.HighestRoundReached):
                                TDPersistenceManager.UpdateHighestRoundReached(P, DisplayRoundNum)
                    
                    var DifficultyMult : float = 1.0
                    if (State.RoundLoopCount > 0):
                        set DifficultyMult = Pow(RoundCfg.InfiniteModeDifficultyMultiplier, State.RoundLoopCount * 1.0)
                        Print("INFINITE MODE - LOOP {State.RoundLoopCount}, DIFFICULTY: {DifficultyMult}")
                    
                    var Wave : int = 0
                    loop:
                        if (Wave >= RoundCfg.WaveCount):
                            break
                        
                        Print("SPAWNING WAVE {Wave + 1}")
                        
                        if (State.GamePaused = true):
                            Print("GAMEPAUSE VALUE BEFORE LOOP: TRUE")
                        else:
                            Print("GAMEPAUSE VALUE BEFORE LOOP: FALSE")
                        
                        loop:
                            if (State.GamePaused = true):
                                Print("IN PAUSE CHECK LOOP - PAUSED: TRUE")
                            else:
                                Print("IN PAUSE CHECK LOOP - PAUSED: FALSE")
                                
                            if (State.GamePaused = false):
                                Print("BREAKING FROM PAUSE LOOP")
                                break
                            Sleep(0.5)
                        
                        Print("AFTER PAUSE CHECK, STARTING SPAWN")
                        
                        for (SpawnIdx := 0..RoundCfg.EnemiesPerWave - 1):
                            if (State.KingHealth <= 0.0):
                                HandleKingDeath(Agent)
                                return
                            
                            if (State.GameRunning = false):
                                return
                            
                            MaybeSelected := SelectEnemyType(Cfg)
                            if(Selected := MaybeSelected?):
                                TypeIdx := Selected(0)
                                MaybeVariant := Selected(1)
                                
                                if:
                                    TypeIdx >= 0
                                    TypeIdx < Cfg.Attackers.Length
                                    Atk := Cfg.Attackers[TypeIdx]
                                then:
                                    var SpawnerToUse : npc_spawner_device = Atk.NPCDefinition
                                    var WalkAnimToUse : ?animation_sequence = Atk.WalkAnimation
                                    var AttackAnimToUse : ?animation_sequence = Atk.AttackAnimation
                                    
                                    if(Variant := MaybeVariant?):
                                        for(VNS : Atk.VariantSettings.VariantNPCSpawners):
                                            if(VNS.VariantName = Variant.Name):
                                                set SpawnerToUse = VNS.NPCSpawner
                                                set WalkAnimToUse = VNS.WalkAnimation
                                                set AttackAnimToUse = VNS.AttackAnimation
                                    
                                    SpawnerToUse.Spawn()
                                    SpawnedAgent := SpawnerToUse.SpawnedEvent.Await()

                                    if (EnemyChar := SpawnedAgent.GetFortCharacter[]):
                                        SpawnRot := MakeRotationFromYawPitchRollDegrees(Atk.InitialRotationOffset, 0.0, 0.0)
                                        if (EnemyChar.TeleportTo[EnemyChar.GetTransform().Translation, SpawnRot]) {}

                                    Sleep(0.5)

                                    if (EnemyChar := SpawnedAgent.GetFortCharacter[]):
                                        if (Cfg.GameplaySettings.EnemySpawnTransforms.Length > 0):
                                            RandomSpawnIdx := GetRandomInt(0, Cfg.GameplaySettings.EnemySpawnTransforms.Length - 1)
                                            if (SpawnTransform := Cfg.GameplaySettings.EnemySpawnTransforms[RandomSpawnIdx]):
                                                FixedSpawnTransform := FixTransform(SpawnTransform)
                                                OffsetX := GetRandomFloat(-80.0, 80.0)
                                                AdjustedPos := vector3{
                                                    X := FixedSpawnTransform.Translation.X + OffsetX,
                                                    Y := FixedSpawnTransform.Translation.Y,
                                                    Z := FixedSpawnTransform.Translation.Z
                                                }
                                                SpawnRot := MakeRotationFromYawPitchRollDegrees(Atk.InitialRotationOffset, 0.0, 0.0)
                                                if (EnemyChar.TeleportTo[AdjustedPos, SpawnRot]) {}
                                                Sleep(0.1)
                                    
                                    EnemyID := State.Enemies.Length

                                    # SPAWN HEALTH BAR IF ENABLED
                                    var HealthMult : float = 1.0
                                    var DamageMult : float = 1.0
                                    if(Variant := MaybeVariant?):
                                        set HealthMult *= ResolveAttackerVariantHealthMultiplier(Variant)
                                        set DamageMult *= ResolveAttackerVariantDamageMultiplier(Variant)
                                    
                                    AttackerHealthRoundMult := GetAttackerHealthRoundMultiplier(State)
                                    AttackerDamageRoundMult := GetAttackerDamageRoundMultiplier(State)
                                    ScaledHealth := Atk.CombatSettings.MaxHealth * DifficultyMult * HealthMult * AttackerHealthRoundMult
                                    ScaledDmg := Atk.CombatSettings.Damage * DifficultyMult * DamageMult * AttackerDamageRoundMult

                                    # SPAWN HEALTH BAR IF ENABLED
                                    var MaybeHPBar : ?creative_prop = false
                                    var HPBarID : string = ""

                                    if (Atk.HealthBarSettings.EnableHealthBar?):
                                        if (EnemyChar := SpawnedAgent.GetFortCharacter[]):
                                            HPSettings := Atk.HealthBarSettings.HealthBarSettings
                                            EnemyPos := EnemyChar.GetTransform().Translation
                                            HPBarResult := SpawnProp(HPSettings.Prop, EnemyPos + vector3{Z := HPSettings.ZOffset * 1.0}, HPSettings.PropRotation)
                                            if (HPBarProp := HPBarResult(0)?):
                                                set MaybeHPBar = option{HPBarProp}
                                                HPBarProp.Show()
                                    
                                                set HPBarID = "enemy_{EnemyID}_{GetRandomInt(1000,9999)}"
                                    
                                                RarityStr := NPCRarityToString(Atk.VariantSettings.Rarity)
                                    
                                                var InitLines : [int]string = map{}
                                                if (set InitLines[0] = RarityStr) {}
                                                if (set InitLines[1] = Atk.EnemyName) {}
                                                var InitHPStr : string = "0/0"
                                                if (HPInt := Floor[ScaledHealth], MaxInt := Floor[ScaledHealth]):
                                                    set InitHPStr = "{HPInt}/{MaxInt}"
                                                if (set InitLines[2] = InitHPStr) {}
                                    
                                                FontsMap := BuildFontsMap(HPSettings)
                                                TextMat := BuildTextSettings(HPSettings)
                                    
                                                TextManager.SetPropText(HPBarProp, HPBarID, InitLines, option{FontsMap}, option{3})  # RowCount = 3
                                                TextManager.CustomizePropText(HPBarID, TextMat)
                                                TextManager.UpdateTextSimple(HPBarID, InitLines, option{ScaledHealth}, option{ScaledHealth})
                                    
                                                spawn{FollowNPCWithHPBar(EnemyChar, HPBarProp, HPSettings)}

                                    set State.Enemies = State.Enemies + array{enemy_unit{
                                        ID := EnemyID, 
                                        Agent := SpawnedAgent,
                                        Health := ScaledHealth,
                                        MaxHealth := ScaledHealth,  # ADD THIS
                                        AttackerIndex := TypeIdx,
                                        IsAttacking := false,
                                        HealthBarProp := MaybeHPBar,
                                        HealthBarID := HPBarID,
                                        IsDead := false,
                                        ScaledDamage := ScaledDmg,
                                        MaybeVariant := MaybeVariant
                                    }}

                                    spawn{MoveEnemyAlongPath(SpawnedAgent, EnemyID, Agent)}
                        
                        Print("WAITING FOR WAVE {Wave + 1} TO DIE")
                        loop:
                            if (State.GameRunning = false):
                                return
                            
                            var LivingCount : int = 0
                            for (Enemy : State.Enemies):
                                if (Enemy.IsDead = false):
                                    set LivingCount += 1
                            
                            if (LivingCount = 0):
                                Print("WAVE {Wave + 1} COMPLETE!")
                                break
                            Sleep(0.5)
                        set Wave += 1

                    Print("ROUND {RoundCfg.RoundNumber} COMPLETE!")
                    set State.RoundInProgress = false
                    HideRoundUI(Agent)
                    RoundCfg.OnRoundCompleteDevice.Trigger(Agent)
                    CleanupAllEnemyHPBars(State)

                    if (P := player[Agent]):
                        RoundBonus := GetRoundEndBonusGold(State, RoundCfg.RoundNumber)
                        EconomyManager.AddCurrency(P, "Gold", RoundBonus)

                    if (P := player[Agent]):
                        if (State.RoundLoopCount > 0):
                            set DisplayRoundNum = RoundCfg.RoundNumber + State.RoundLoopCount
                        TDPersistenceManager.UpdateCurrentRound(P, DisplayRoundNum)
                        if (PlayerStats := TDPersistenceManager.GetPlayerStats[P]):
                            if (DisplayRoundNum > PlayerStats.HighestRoundReached):
                                TDPersistenceManager.UpdateHighestRoundReached(P, DisplayRoundNum)
                    
                    if (RoundCfg.IsLastRound?):
                        if (RoundCfg.ContinueToInfiniteMode?):
                            if (State.RoundLoopCount = 0):
                                Print("LAST ROUND COMPLETE - SHOWING CONTINUE UI")
                                ShowContinueUI(Agent)
                                
                                loop:
                                    if (State.GameRunning = false):
                                        return
                                    if (State.WaitingForContinueChoice = false):
                                        break
                                    Sleep(0.5)
                            else:
                                Print("INFINITE MODE LOOP {State.RoundLoopCount} COMPLETE - CONTINUING")
                                set State.RoundLoopCount += 1
                                ApplyKingRoundScaling(State)
                                UpdateKingHealthUI(State)
                        else:
                            Print("FINAL ROUND COMPLETE - GAME WON!")
                            set State.GameRunning = false
                            # ✅ RETURN ALL DEFENDERS TO INVENTORY ON WIN
                            ReturnAllDefendersToInventory(Agent)
                            Cfg.GameplaySettings.WinTrigger.Trigger(Agent)
                            return
                    else:
                        set State.CurrentRound += 1
                        Cfg.GameplaySettings.RoundWonAccolade.Award(Agent)
                        ApplyKingRoundScaling(State)
                        UpdateKingHealthUI(State)

                    Sleep(3.0)

    CleanupAllEnemyHPBars(State:player_state):void =
        Print("CLEANING UP ALL ENEMY HP BARS")
        for (Enemy : State.Enemies):
            if (HPBar := Enemy.HealthBarProp?):
                if (Enemy.HealthBarID <> ""):
                    TextManager.DisposePropMaterial(Enemy.HealthBarID)
                if (HPBar.IsValid[]):
                    HPBar.Dispose()
        
        # Clear the enemies array since rounds are done
        set State.Enemies = array{}

    ShowRoundUI(Agent:agent, RoundNum:int):void =
        # ✅ HIDE OLD ROUND UI FIRST IF IT EXISTS
        if (State := States[Agent]):
            if (OldUI := State.RoundUI?):
                if (P := player[Agent], PlayerUI := GetPlayerUI[P]):
                    PlayerUI.RemoveWidget(OldUI)
            set State.RoundUI = false
            set State.RoundText = false
        
        if (P := player[Agent], PlayerUI := GetPlayerUI[P]):
            # ✅ CHOOSE TEXT BASED ON ROUND NUMBER
            var DisplayText : string = "Round {RoundNum}"
            if (RoundNum = -1):
                set DisplayText = "Paused"
            
            # ✅ BIGGER TEXT WITH SHADOW
            RoundText := text_block{
                DefaultText := StringToMessage(DisplayText),
                DefaultTextColor := NamedColors.White,
                DefaultTextSize := 62.0  # ✅ INCREASED FROM 32.0
            }
            # ✅ SET SHADOW USING METHODS (not in constructor)
            RoundText.SetShadowOpacity(1.0)  # ✅ FULL OPACITY
            RoundText.SetShadowOffset(option{vector2{X := 2.0, Y := 2.0}})  # ✅ 2px OFFSET
            
            # ✅ WHITE BORDER (OUTER LAYER)
            WhiteBorder := color_block{
                DefaultColor := NamedColors.White,
                DefaultDesiredSize := vector2{X := 300.0, Y := 90.0}  # ✅ BIGGER TO FIT NEW SIZE
            }
            
            # ✅ GREEN BACKGROUND (INNER LAYER)
            GreenBackground := color_block{
                DefaultColor := NamedColors.Green,
                DefaultDesiredSize := vector2{X := 285.0, Y := 75.0}  # ✅ SMALLER THAN BORDER
            }
            
            # ✅ LAYER: WHITE BORDER → GREEN BG → TEXT
            RoundOverlay := overlay:
                Slots := array:
                    overlay_slot{Widget := WhiteBorder}  # ✅ BOTTOM LAYER (WHITE)
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Center
                        Widget := GreenBackground  # ✅ MIDDLE LAYER (GREEN)
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Center
                        Widget := RoundText  # ✅ TOP LAYER (TEXT)
            
            RoundCanvas := canvas:
                Slots := array:
                    canvas_slot:
                        Anchors := anchors{Minimum := vector2{X:=0.5, Y:=0.0}, Maximum := vector2{X:=0.5, Y:=0.0}}
                        Offsets := margin{Top := 50.0}
                        Alignment := vector2{X := 0.5, Y := 0.0}
                        SizeToContent := true
                        Widget := RoundOverlay
            
            PlayerUI.AddWidget(RoundCanvas)
            if (State := States[Agent]):
                set State.RoundUI = option{RoundCanvas}
                set State.RoundText = option{RoundText}
    
    HideRoundUI(Agent:agent):void =
        if:
            State := States[Agent]
            UI := State.RoundUI?
            P := player[Agent]
            PlayerUI := GetPlayerUI[P]
        then:
            PlayerUI.RemoveWidget(UI)
            set State.RoundUI = false
    
    HandleKingDeath(Agent:agent)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent], Cfg := State.Config):
            if (State.SelectedKingRoute < 0, State.SelectedKingRoute >= Cfg.RouteSettings.KingRoutes.Length):
                Print("❌ NO VALID ROUTE SELECTED")
                return
            
            if (Route := Cfg.RouteSettings.KingRoutes[State.SelectedKingRoute]):
                var NewDefenses : []defense_unit = array{}
                for (Def : State.Defenses):
                    if (Def.DefenderTypeIndex <> -1):
                        set NewDefenses += array{Def}
                set State.Defenses = NewDefenses
                
                for (Enemy : State.Enemies):
                    if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                        if (Dmg := damageable[EnemyChar]):
                            Dmg.Damage(99999.0)
                    if (HPBar := Enemy.HealthBarProp?):
                        if (Enemy.HealthBarID <> ""):
                            TextManager.DisposePropMaterial(Enemy.HealthBarID)
                        if (HPBar.IsValid[]):
                            HPBar.Dispose()
                set State.Enemies = array{}
                
                if (KingProp := State.CurrentKingProp?):
                    if (KingProp.IsValid[]):
                        KingProp.Hide()
                
                if (KingHPBar := State.KingHealthBarProp?):
                    if (KingHPBar.IsValid[]):
                        KingHPBar.Hide()
    
                DeathCfg := Cfg.KingDeathSettings.KingDeathConfig
                
                var AnimPos : vector3 = Route.InitialKing.Location.Translation + DeathCfg.DeathAnimationOffset
                if (KingProp := State.CurrentKingProp?):
                    if (KingProp.IsValid[]):
                        set AnimPos = KingProp.GetTransform().Translation + DeathCfg.DeathAnimationOffset
                
                AnimResult := SpawnProp(DeathCfg.DeathAnimationProp, AnimPos, rotation{})
                if (AnimProp := AnimResult(0)?):
                    AnimProp.Show()
                    spawn{SpawnKingDeathAnimation(AnimProp, DeathCfg.DeathAnimationDuration)}
                
                var DeathPos : vector3 = Route.InitialKing.Location.Translation + DeathCfg.DeathPropOffset
                if (KingProp := State.CurrentKingProp?):
                    if (KingProp.IsValid[]):
                        set DeathPos = KingProp.GetTransform().Translation + DeathCfg.DeathPropOffset
                
                DeathResult := SpawnProp(DeathCfg.DeathProp, DeathPos, rotation{})
                if (DeathProp := DeathResult(0)?):
                    DeathProp.Show()
                    spawn{HideDeathPropAfterDelay(DeathProp, DeathCfg.DeathPropDuration)}
                
                Sleep(DeathCfg.DeathPropDuration)
                
                if (KingProp := State.CurrentKingProp?):
                    if (KingProp.IsValid[]):
                        KingTransform := FixTransform(Route.InitialKing.Location)
                        if (KingProp.TeleportTo[KingTransform]) {}
                        KingProp.Show()
    
                if (KingHPBar := State.KingHealthBarProp?):
                    if (KingHPBar.IsValid[]):
                        KingHPBar.Show()
    
                var RespawnKingMaxHealth : float = Route.InitialKing.MaxHealth
                if (State.CurrentRebirthLevel > 0):
                    if (State.CurrentRebirthLevel <= Route.RouteRebirths.Length):
                        if (RebirthCfg := Route.RouteRebirths[State.CurrentRebirthLevel]):
                            set RespawnKingMaxHealth = Route.InitialKing.MaxHealth * RebirthCfg.KingVariant.MaxHealthMultiplier

                # Reset king HP to its route/rebirth base after death (no round-scaling carryover).
                set State.CurrentKingMaxHealth = RespawnKingMaxHealth
                set State.KingHealth = RespawnKingMaxHealth
                UpdateKingHealthUI(State)
    
                if (KingProp := State.CurrentKingProp?):
                    if (KingProp.IsValid[]):
                        KingDefense := defense_unit{
                            Prop := KingProp,
                            Health := State.CurrentKingMaxHealth,
                            DefenderTypeIndex := -1,
                            CurrentVariantLevel := 0,
                            MaybeVariant := false,
                            SecondaryProp := false
                        }
                        set State.Defenses += array{KingDefense}
    
                # ✅ RETURN ALL DEFENDERS TO INVENTORY INSTEAD OF RESPAWNING
                ReturnAllDefendersToInventory(Agent)
    
                if (RoundCfg := Cfg.GameplaySettings.Rounds[State.CurrentRound]):
                    RoundCfg.OnRoundFailDevice.Trigger(Agent)
                
                set State.CurrentRound = 0
                set State.RoundLoopCount = 0
                set State.DefenderPurchaseCounts = map{}
                set State.RoundInProgress = false
                set State.GameRunning = false
                if (P := player[Agent]):
                    TDPersistenceManager.UpdateCurrentRound(P, 0)
                    TDPersistenceManager.ClearAllDefenderPurchaseCounts(P)
    
                Cfg.PlotSettings.GameStatusBillboard.SetText(StringToMessage("Start Game"))
                HideRoundUI(Agent)
                Cfg.GameplaySettings.GameLostAccolade.Award(Agent)

    HideDeathPropAfterDelay(DeathProp:creative_prop, Duration:float)<suspends>:void =
        Sleep(Duration)
        if (DeathProp.IsValid[]):
            DeathProp.Hide()
            DeathProp.Dispose()

    MoveButton(Btn : button_device, NewTransform : transform)<suspends> : void =
        if (Btn.TeleportTo[NewTransform]) {}

    UpdateHealthBarVisual(State:player_state, EnemyID:int):void =
        if:
            EnemyID >= 0
            EnemyID < State.Enemies.Length
            Unit := State.Enemies[EnemyID]
            Unit.HealthBarProp?
            Atk := State.Config.Attackers[Unit.AttackerIndex]
        then:
            if (Unit.HealthBarID = ""):
                return
    
            RarityStr := NPCRarityToString(Atk.VariantSettings.Rarity)
            var HPStr : string = "0/0"
            if (HPInt := Floor[Unit.Health], MaxInt := Floor[Unit.MaxHealth]):
                set HPStr = "{HPInt}/{MaxInt}"
    
            var TextLines : [int]string = map{}
            if (set TextLines[0] = RarityStr) {}
            if (set TextLines[1] = Atk.EnemyName) {}
            if (set TextLines[2] = HPStr) {}
    
            TextManager.UpdateTextSimple(Unit.HealthBarID, TextLines, option{Unit.Health}, option{Unit.MaxHealth})

    # ✅ NEW: Dynamically find the next valid defender to attack (closest first)
    FindNextDefenderToAttack(State:player_state, EnemyChar:fort_character) : ?tuple(int, defense_unit) =
        if (not EnemyChar.IsActive[]):
            return false
        
        EnemyPos := EnemyChar.GetTransform().Translation
        
        # Find closest alive defender
        var ClosestDefIdx : int = -1
        var ClosestDist : float = 999999.0
        var ClosestDef : ?defense_unit = false
        
        for (DefIdx := 0..State.Defenses.Length - 1):
            if (DefIdx >= 0, DefIdx < State.Defenses.Length):
                if (Def := State.Defenses[DefIdx]):
                    if (Def.Prop.IsValid[], Def.Health > 0.0, Def.DefenderTypeIndex <> -1):
                        DefPos := Def.Prop.GetTransform().Translation
                        Dist := Distance(EnemyPos, DefPos)
                        
                        if (Dist < ClosestDist):
                            set ClosestDefIdx = DefIdx
                            set ClosestDist = Dist
                            set ClosestDef = option{Def}
        
        # Return the closest defender if found
        if (Def := ClosestDef?, ClosestDefIdx >= 0):
            return option{(ClosestDefIdx, Def)}
        
        return false

    # ✅ NEW: ISOLATED ATTACK FUNCTION - Each defender gets its own complete attack context
    AttackSingleDefender(OwnerAgent:agent, EnemyAgent:agent, EnemyID:int, DefIdx:int, State:player_state, Nav:navigatable, EnemyChar:fort_character, Anim:play_animation_controller)<suspends>:void =
        if (OP := player[OwnerAgent], not OP.IsActive[]): 
            return
        # Verify defender still exists
        if (DefIdx >= 0 and DefIdx < State.Defenses.Length):
            if (CurrentDef := State.Defenses[DefIdx]):
                # ADD THIS CHECK - king is handled by AttackKing, not here
                if (CurrentDef.DefenderTypeIndex = -1):
                    return
        
        if (Def := State.Defenses[DefIdx]):
            if (not Def.Prop.IsValid[] or Def.Health <= 0.0):
                return
            
            DefPos := Def.Prop.GetTransform().Translation
            var TargetPos : vector3 = DefPos

            # Calculate attack position (same logic as before)
            if (Def.DefenderTypeIndex = -1):
                if (State.SelectedKingRoute >= 0, State.SelectedKingRoute < State.Config.RouteSettings.KingRoutes.Length):
                    if (Route := State.Config.RouteSettings.KingRoutes[State.SelectedKingRoute]):
                        if (Route.InitialKing.AttackTransforms.Length > 0):
                            RandomAttackIdx := GetRandomInt(0, Route.InitialKing.AttackTransforms.Length - 1)
                            if (AttackTransform := Route.InitialKing.AttackTransforms[RandomAttackIdx]):
                                FixedKingAttack := FixTransform(AttackTransform)
                                set TargetPos = vector3{
                                    X := FixedKingAttack.Translation.X,
                                    Y := FixedKingAttack.Translation.Y,
                                    Z := DefPos.Z
                                }
            else:
                    Radius := 300.0
                    RandomAngle := GetRandomFloat(0.0, 6.28318530718)
                    OffsetX1 := Cos(RandomAngle) * Radius
                    OffsetY1 := Sin(RandomAngle) * Radius
                    set TargetPos = vector3{
                        X := DefPos.X + OffsetX1,
                        Y := DefPos.Y + OffsetY1,
                        Z := DefPos.Z
                    }

            # Apply random offset
            OffsetX := GetRandomFloat(-35.0, 35.0)
            OffsetY := GetRandomFloat(-35.0, 35.0)
            set TargetPos = vector3{X := TargetPos.X + OffsetX, Y := TargetPos.Y + OffsetY, Z := TargetPos.Z}

            Print("🚶 [ID:{EnemyID}] NAVIGATING TO DEFENDER {DefIdx}")
            
            # Navigation loop (same as before)
            var NavCompleted : logic = false
            loop:
                if (NavCompleted?):
                    break
                    
                if (EnemyID >= 0, EnemyID < State.Enemies.Length):
                    if (CheckUnit := State.Enemies[EnemyID], CheckAtk := State.Config.Attackers[CheckUnit.AttackerIndex]):
                        BaseSpeedMultiplier := Clamp(CheckAtk.CombatSettings.MovementSpeed / 100.0, 0.5, 2.0)
                        CurrentTime := GetSimulationElapsedTime()
                        
                        if (CheckUnit.FrozenUntil > CurrentTime):
                            if (CheckUnit.CurrentSpeedMultiplier <= 0.01):
                                Print("🧊 [ID:{EnemyID}] FROZEN - WAITING")
                                TimeRemaining := CheckUnit.FrozenUntil - CurrentTime
                                Sleep(TimeRemaining)
                                
                                if (set State.Enemies[EnemyID] = enemy_unit{
                                    ID := CheckUnit.ID,
                                    Agent := CheckUnit.Agent,
                                    Health := CheckUnit.Health,
                                    MaxHealth := CheckUnit.MaxHealth,  # ADD
                                    AttackerIndex := CheckUnit.AttackerIndex,
                                    IsAttacking := CheckUnit.IsAttacking,
                                    HealthBarProp := CheckUnit.HealthBarProp,
                                    HealthBarID := CheckUnit.HealthBarID,  # also missing from yours
                                    IsDead := CheckUnit.IsDead,
                                    ScaledDamage := CheckUnit.ScaledDamage,
                                    MaybeVariant := CheckUnit.MaybeVariant,
                                    FrozenUntil := 0.0,
                                    CurrentSpeedMultiplier := 1.0
                                }) {}
                                Nav.SetMovementSpeedMultiplier(BaseSpeedMultiplier)
                                Print("♻️ [ID:{EnemyID}] UNFROZEN - RESUMING")
                            else:
                                SpeedMultiplier := Clamp(BaseSpeedMultiplier * CheckUnit.CurrentSpeedMultiplier, 0.5, 2.0)
                                Nav.SetMovementSpeedMultiplier(SpeedMultiplier)
                                Print("🐌 [ID:{EnemyID}] SLOWED - Speed: {SpeedMultiplier}")
                        else:
                            if (CheckUnit.CurrentSpeedMultiplier < 1.0):
                                if (set State.Enemies[EnemyID] = enemy_unit{
                                    ID := CheckUnit.ID,
                                        Agent := CheckUnit.Agent,
                                        Health := CheckUnit.Health,
                                        MaxHealth := CheckUnit.MaxHealth,  # ADD
                                        AttackerIndex := CheckUnit.AttackerIndex,
                                        IsAttacking := CheckUnit.IsAttacking,
                                        HealthBarProp := CheckUnit.HealthBarProp,
                                        HealthBarID := CheckUnit.HealthBarID,  # also missing from yours
                                        IsDead := CheckUnit.IsDead,
                                        ScaledDamage := CheckUnit.ScaledDamage,
                                        MaybeVariant := CheckUnit.MaybeVariant,
                                        FrozenUntil := 0.0,
                                        CurrentSpeedMultiplier := 1.0
                                    }) {}
                            Nav.SetMovementSpeedMultiplier(BaseSpeedMultiplier)
                
                CurrentPos := EnemyChar.GetTransform().Translation
                DistToTarget := Distance(CurrentPos, TargetPos)
                if (DistToTarget <= 50.0):
                    Print("✅ [ID:{EnemyID}] ALREADY AT DEFENDER")
                    set NavCompleted = true
                    break
                
                NavTarget := MakeNavigationTarget(TargetPos)
                race:
                    block:
                        Nav.NavigateTo(NavTarget, ?ReachRadius := 50.0)
                        Print("✅ [ID:{EnemyID}] NAVIGATION COMPLETED")
                        set NavCompleted = true
                    block:
                        loop:
                            Sleep(0.1)
                            if (EnemyID >= 0, EnemyID < State.Enemies.Length):
                                if (MonitorUnit := State.Enemies[EnemyID]):
                                    CurrentTime := GetSimulationElapsedTime()
                                    if (MonitorUnit.FrozenUntil > CurrentTime, MonitorUnit.CurrentSpeedMultiplier <= 0.01):
                                        Print("🧊 [ID:{EnemyID}] FROZE DURING NAV - CANCELING")
                                        Nav.StopNavigation()
                                        break

            # Rotate to face defender
            if (Def.Prop.IsValid[]):
                DefenderPos := Def.Prop.GetTransform().Translation
                NPCPos1 := EnemyChar.GetTransform().Translation
                DirectionToDefender := vector3{
                    X := DefenderPos.X - NPCPos1.X,
                    Y := DefenderPos.Y - NPCPos1.Y,
                    Z := 0.0
                }
                if (Dir := DirectionToDefender.MakeUnitVector[]):
                    Yaw := ArcTan(Dir.Y, Dir.X)
                    FacingRot := MakeRotation(vector3{X:=0.0, Y:=0.0, Z:=1.0}, Yaw)
                    if (EnemyChar.TeleportTo[NPCPos1, FacingRot]) {}

            Print("⚔️ [ID:{EnemyID}] STARTING ATTACK LOOP ON DEFENDER {DefIdx}")

            # ---- Precompute Attack Animation (Before Loop) ----

            var AttackAnimToUse : ?animation_sequence = false
            if (Unit := State.Enemies[EnemyID]):
                if (Atk := State.Config.Attackers[Unit.AttackerIndex]):
                    set AttackAnimToUse = Atk.AttackAnimation
                    if(Variant := Unit.MaybeVariant?):
                        for(VNS : Atk.VariantSettings.VariantNPCSpawners):
                            if(VNS.VariantName = Variant.Name):
                                if(VarAnim := VNS.AttackAnimation?):
                                    set AttackAnimToUse = option{VarAnim}

            # ✅ ATTACK LOOP - COMPLETELY ISOLATED PER DEFENDER
            var AnimationStarted : logic = false
            loop:
                if (EnemyID < 0 or EnemyID >= State.Enemies.Length):
                    return
                
                if (Unit := State.Enemies[EnemyID]):
                    if (Unit.IsDead? or Unit.Health <= 0.0):
                        if (HPBar := Unit.HealthBarProp?):
                            if (Unit.HealthBarID <> ""):
                                TextManager.DisposePropMaterial(Unit.HealthBarID)
                            HPBar.Dispose()
                        return
                else:
                    return
                
                
                # Attack logic
                if (DefIdx >= 0 and DefIdx < State.Defenses.Length):
                    if (CurrentDef := State.Defenses[DefIdx]):
                        if (Unit := State.Enemies[EnemyID]):
                            if (Atk := State.Config.Attackers[Unit.AttackerIndex]):
                                Atk.AudioSettings.AttackSound.Play()
                                
                                if(DNSettings := Atk.VariantSettings.DamageNumberSettings?):
                                    FreshDefPos := CurrentDef.Prop.GetTransform().Translation
                                    spawn{ShowDamageNumber(FreshDefPos, Unit.ScaledDamage, 1.0, DNSettings, State)}
                                
                                Sleep(Atk.CombatSettings.AttackInterval)

                                if (CurrentDef.DefenderTypeIndex = -1):
                                    NewHP := Max(State.KingHealth - Unit.ScaledDamage, 0.0)
                                    set State.KingHealth = NewHP
                                    UpdateKingHealthUI(State)
                                    
                                    if (set State.Defenses[DefIdx] = defense_unit{
                                        Prop := CurrentDef.Prop,
                                        Health := NewHP,
                                        DefenderTypeIndex := -1,
                                        CurrentVariantLevel := CurrentDef.CurrentVariantLevel,
                                        MaybeVariant := CurrentDef.MaybeVariant,
                                        SecondaryProp := CurrentDef.SecondaryProp
                                    }) {}
                                    
                                    if (NewHP <= 0.0):
                                        spawn{HandleKingDeath(OwnerAgent)}
                                        return
                                else:
                                    NewHP := CurrentDef.Health - Unit.ScaledDamage
                                    
                                    if (set State.Defenses[DefIdx] = defense_unit{
                                        Prop := CurrentDef.Prop, 
                                        Health := NewHP, 
                                        DefenderTypeIndex := CurrentDef.DefenderTypeIndex,
                                        CurrentVariantLevel := CurrentDef.CurrentVariantLevel,
                                        MaybeVariant := CurrentDef.MaybeVariant,
                                        SecondaryProp := CurrentDef.SecondaryProp
                                    }):
                                        if (NewHP <= 0.0):
                                                
                                            AcquireDefenderLock(State)
                                            AcquireEnemyLock(State)
                                            
                                            if (DefIdx < State.Defenses.Length):
                                                if (CheckDef := State.Defenses[DefIdx]):
                                                    CheckDef.Prop.Dispose()
                                                    
                                                    if (CheckDef.ButtonIndex >= 0):
                                                        if (Btn := State.Config.PlacementSettings.DefenderUIButtons[CheckDef.ButtonIndex]):
                                                            Btn.Disable()
                                                    ReleaseButtonIndex(State, CheckDef.ButtonIndex)
                                            
                                            ReleaseEnemyLock(State)
                                            ReleaseDefenderLock(State)
                                            
                                            Print("✅ [ID:{EnemyID}] DEFENDER {DefIdx} KILLED - EXITING ATTACK FUNCTION")
                                            return  # ✅ EXIT THIS FUNCTION COMPLETELY
                                    else:
                                        Sleep(0.1)

                             
    
    PlayAttackAnimSpawn(Anim:play_animation_controller, Seq:animation_sequence, EnemyAgent:agent, CancelEvent:event())<suspends>:void =
        race:
            block:
                Anim.PlayAndAwait(Seq)
            block:
                if (EnemyChar := EnemyAgent.GetFortCharacter[]):
                    EnemyChar.EliminatedEvent().Await()
            block:
                CancelEvent.Await()  # ✅ ADD THIS

    
    FollowNPCWithHPBar(NPCChar:fort_character, HPBar:creative_prop, Settings:HPDisplaySettings)<suspends>:void =
        loop:
            if (not NPCChar.IsActive[]):
                break
            if (not HPBar.IsValid[]):
                break
            NPCPos := NPCChar.GetTransform().Translation
            HPOffset := vector3{Z := Settings.ZOffset * 1.0}
            NewTransform := transform{
                Translation := NPCPos + HPOffset,
                Rotation := Settings.PropRotation,
                Scale := Settings.PropScale
            }
            HPBar.MoveTo(NewTransform, 0.05)  # smooth lerp instead of teleport
            Sleep(0.0)  # yield each frame instead of 0.05 delay
    
    FollowKingWithHPBar(KingProp:creative_prop, HPBar:creative_prop, Settings:HPDisplaySettings, State:player_state, FollowToken:int)<suspends>:void =
        KingHPBarID := "king_hp_{GetRandomInt(1000,9999)}"
        FaceUpRotation := MakeRotation(vector3{X:=1.0, Y:=0.0, Z:=0.0}, DegreesToRadians(-90.0))

        var InitHP : string = "0/0 HP"
        if (CurInt := Floor[State.KingHealth], MaxInt := Floor[State.CurrentKingMaxHealth]):
            set InitHP = "{CurInt}/{MaxInt} HP"

        var InitLine0 : string = Settings.KingName
        var InitLine1 : string = InitHP
        var InitLines : [int]string = map{}
        if (set InitLines[0] = InitLine0) {}
        if (set InitLines[1] = InitLine1) {}

        FontsMap := BuildFontsMap(Settings)
        TextMat := BuildTextSettings(Settings)

        TextManager.SetPropText(HPBar, KingHPBarID, InitLines, option{FontsMap}, option{Settings.RowCount})
        TextManager.CustomizePropText(KingHPBarID, TextMat)
        TextManager.UpdateTextSimple(KingHPBarID, InitLines, option{State.KingHealth}, option{State.CurrentKingMaxHealth})

        loop:
            if (not KingProp.IsValid[]):
                break
            if (not HPBar.IsValid[]):
                break
            if (State.KingHPBarFollowToken <> FollowToken):
                if (HPBar.IsValid[]):
                    HPBar.Dispose()
                break

            KingPos := KingProp.GetTransform().Translation
            HPOffset := vector3{Z := (Settings.ZOffset + (State.CurrentRebirthLevel * 12)) * 1.0}

            NewTransform := transform{
                Translation := KingPos + HPOffset,
                Rotation := FaceUpRotation,
                Scale := Settings.PropScale
            }
            if (HPBar.TeleportTo[NewTransform]) {}

            var HPTextStr : string = "0/0 HP"
            if (CurInt := Floor[State.KingHealth], MaxInt := Floor[State.CurrentKingMaxHealth]):
                set HPTextStr = "{CurInt}/{MaxInt} HP"

            var UpdateLine0 : string = Settings.KingName
            var UpdateLine1 : string = HPTextStr
            var UpdateLines : [int]string = map{}
            if (set UpdateLines[0] = UpdateLine0) {}
            if (set UpdateLines[1] = UpdateLine1) {}
            TextManager.UpdateTextSimple(KingHPBarID, UpdateLines, option{State.KingHealth}, option{State.CurrentKingMaxHealth})

            Sleep(0.05)

    SpawnAttackAnimation(AnimProp:creative_prop, Duration:float)<suspends>:void =
        Sleep(Duration)
        if (AnimProp.IsValid[]):
            AnimProp.Dispose()

    SpawnKingDeathAnimation(AnimProp:creative_prop, Duration:float)<suspends>:void =
        Sleep(Duration)
        if (AnimProp.IsValid[]):
            AnimProp.Dispose()

    MoveProjectileSmooth(
        Proj:creative_prop,
        StartPos:vector3,
        TargetPos:vector3,
        ProjectileSpeed:float,
        State:player_state,
        EnemyIdx:int,
        ActualDamage:float,
        Defender:defending_prop
    )<suspends>:void =
        if (not Proj.IsValid[]){ return }
        dt := 0.016
        HitRadius := 45.0
        OffsetZ := 100.0
        MaxLifetime := 8.0
        var Lifetime:float = 0.0
        var DidHit : logic = false
        var CurrentScale : float = 0.1
        
        loop:
            if (not Proj.IsValid[]){ break }
            
            # CHECK IF ENEMY STILL EXISTS
            if (EnemyIdx < 0):
                break
            if (EnemyIdx >= State.Enemies.Length):
                break
                
            if (Enemy := State.Enemies[EnemyIdx]):
                if:
                    EnemyIdx >= 0
                    EnemyIdx < State.Enemies.Length
                    Unit := State.Enemies[EnemyIdx]
                if (Enemy.IsDead = true):  # ✅ ADD THIS CHECK
                    break
                if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                    Cur := Proj.GetTransform().Translation
                    Target := EnemyChar.GetTransform().Translation + vector3{X := 0.0, Y := 0.0, Z := OffsetZ}
                    ToTarget := vector3{
                        X := Target.X - Cur.X,
                        Y := Target.Y - Cur.Y,
                        Z := Target.Z - Cur.Z
                    }
                    
                    if (Dir := ToTarget.MakeUnitVector[]):
                        Dist := Sqrt(ToTarget.X*ToTarget.X + ToTarget.Y*ToTarget.Y + ToTarget.Z*ToTarget.Z)
                        
                        if (Dist <= HitRadius):
                            set DidHit = true
                            
                            # APPLY DAMAGE HERE WHEN PROJECTILE ACTUALLY HITS
                            if (EnemyIdx >= 0, EnemyIdx < State.Enemies.Length, CurrentEnemy := State.Enemies[EnemyIdx]):
                                NewHealth := CurrentEnemy.Health - ActualDamage

                                 # ✅ APPLY FREEZE EFFECT IF DEFENDER HAS IT
                                var NewFrozenUntil : float = CurrentEnemy.FrozenUntil
                                var NewSpeedMult : float = CurrentEnemy.CurrentSpeedMultiplier

                                if (FreezeCfg := Defender.CombatSettings.FreezeEffect?):
                                    CurrentTime := GetSimulationElapsedTime()
                                    set NewFrozenUntil = CurrentTime + FreezeCfg.FreezeDuration
                                    set NewSpeedMult = FreezeCfg.SpeedMultiplier
                                    # If SpeedMultiplier is 0 or very low, treat as full stop
                                    if (FreezeCfg.SpeedMultiplier <= 0.05):
                                        set NewSpeedMult = 0.0

                                    Print("🧊 FREEZE CONFIG FOUND!")
                                    Print("   Duration: {FreezeCfg.FreezeDuration}")
                                    Print("   Speed Mult: {FreezeCfg.SpeedMultiplier}")
                                    Print("   Frozen Until: {NewFrozenUntil}")

                                    # ✅ SPAWN FREEZE VFX
                                    spawn{SpawnFreezeVFX(Target, Enemy.Agent, FreezeCfg)}
                                    Print("🧊 FREEZE APPLIED! Duration: {FreezeCfg.FreezeDuration}, Speed: {FreezeCfg.SpeedMultiplier}")
                                
                                if (set State.Enemies[EnemyIdx] = enemy_unit{
                                    ID := CurrentEnemy.ID,
                                        Agent := CurrentEnemy.Agent,
                                        Health := NewHealth,
                                        MaxHealth := CurrentEnemy.MaxHealth,  # ADD
                                        AttackerIndex := CurrentEnemy.AttackerIndex,
                                        IsAttacking := CurrentEnemy.IsAttacking,
                                        HealthBarProp := CurrentEnemy.HealthBarProp,
                                        HealthBarID := CurrentEnemy.HealthBarID,
                                        IsDead := false,
                                        ScaledDamage := CurrentEnemy.ScaledDamage,
                                        MaybeVariant := CurrentEnemy.MaybeVariant,
                                        FrozenUntil := NewFrozenUntil,
                                        CurrentSpeedMultiplier := NewSpeedMult
                                    }) {}
                                    
                                    UpdateHealthBarVisual(State, EnemyIdx)

                                    # ✅ ADD THIS RIGHT HERE (after UpdateHealthBarVisual):
                                    if(DNSettings := Defender.CombatSettings.DamageNumberSettings?):
                                        spawn{ShowDamageNumber(Target, ActualDamage, 1.0, DNSettings, State)}
                                    
                                    if (NewHealth <= 0.0):
                                        if (OwnerAgent := State.Config.OccupiedByAgent?):
                                            State.Config.GameplaySettings.AttackerEliminatedAccolade.Award(OwnerAgent)
                                            if (OwnerPlayer := player[OwnerAgent]):
                                                if (AtkType := State.Config.Attackers[CurrentEnemy.AttackerIndex]):
                                                    KillGold := GetAttackerEliminationGold(AtkType, State)
                                                    EconomyManager.AddCurrency(OwnerPlayer, "Gold", KillGold)
                                        # PLAY DEFEATED SOUND
                                        if (AtkType := State.Config.Attackers[CurrentEnemy.AttackerIndex]):
                                            AtkType.AudioSettings.DefeatedSound.Play()
                                        
                                        # KILL THE NPC
                                        if (EnemyChar2 := CurrentEnemy.Agent.GetFortCharacter[]):
                                            if (DamageableNPC := damageable[EnemyChar2]):
                                                DamageableNPC.Damage(10000.0)
                                        
                                        # Clean up HP bar
                                        if (HPBar := CurrentEnemy.HealthBarProp?):
                                            if (CurrentEnemy.HealthBarID <> ""):
                                                TextManager.DisposePropMaterial(CurrentEnemy.HealthBarID)
                                            HPBar.Dispose()

                                        # MARK AS DEAD - DON'T REMOVE FROM ARRAY
                                        if (set State.Enemies[EnemyIdx] = enemy_unit{
                                            ID := CurrentEnemy.ID,
                                            Agent := CurrentEnemy.Agent,
                                            Health := 0.0,
                                            MaxHealth := CurrentEnemy.MaxHealth,  # ADD
                                            AttackerIndex := CurrentEnemy.AttackerIndex,
                                            IsAttacking := CurrentEnemy.IsAttacking,
                                            HealthBarProp := false,
                                            HealthBarID := "",
                                            IsDead := true,
                                            ScaledDamage := CurrentEnemy.ScaledDamage,
                                            MaybeVariant := CurrentEnemy.MaybeVariant
                                        }) {}
                            
                            # PLAY HIT SOUNDS
                            Defender.AudioSettings.HitSound.Play()
                            if (AtkType := State.Config.Attackers[Enemy.AttackerIndex]):
                                AtkType.AudioSettings.HitSound.Play()
                            
                            # SPAWN VFX
                            spawn{SpawnHitVFX(Target, Defender)}
                            break
                            
                        StepLen := Min(ProjectileSpeed * dt, Dist)
                        NewPos := vector3{
                            X := Cur.X + Dir.X * StepLen,
                            Y := Cur.Y + Dir.Y * StepLen,
                            Z := Cur.Z + Dir.Z * StepLen
                        }
                        Progress := Clamp(Lifetime / 0.3, 0.0, 1.0)
                        set CurrentScale = 0.1 + (0.9 * Progress)
                        Proj.MoveTo(transform{
                            Translation := NewPos,
                            Rotation := rotation{},
                            Scale := vector3{X := CurrentScale, Y := CurrentScale, Z := CurrentScale}
                        }, dt)
                    else:
                        break
                else:
                    break
            else:
                break
                
            Sleep(dt)
            set Lifetime += dt
            if (Lifetime >= MaxLifetime){ break }
            
        if (Proj.IsValid[]){ Proj.Hide() }
        Sleep(0.05)
        if (Proj.IsValid[]){ Proj.Dispose() }
        
    SpawnLightningVFX(Location:vector3, Config:lightning_config)<suspends>:void =
        VFXResult := SpawnProp(Config.SpawnVFXAtDefender, Location, rotation{})
        if (VFXProp := VFXResult(0)?):
            VFXProp.Show()
            Sleep(Config.VFXDuration)
            if (VFXProp.IsValid[]):
                VFXProp.Dispose()

    SpawnFreezeVFX(EnemyPos:vector3, EnemyAgent:agent, Config:freeze_effect_config)<suspends>:void =
        VFXResult := SpawnProp(Config.FreezeVFX, EnemyPos + vector3{Z := 0.0}, rotation{})
        if (VFXProp := VFXResult(0)?):
            VFXProp.Show()
            spawn{FollowEnemyWithVFX(EnemyAgent, VFXProp, Config.VFXDuration)}

    FollowEnemyWithVFX(EnemyAgent:agent, VFXProp:creative_prop, Duration:float)<suspends>:void =
        StartTime := GetSimulationElapsedTime()
        loop:
            Elapsed := GetSimulationElapsedTime() - StartTime
            if (Elapsed >= Duration):
                break
            
            if (not VFXProp.IsValid[]):
                break
            
            if (EnemyChar := EnemyAgent.GetFortCharacter[]):
                if (not EnemyChar.IsActive[]):
                    break
                EnemyPos := EnemyChar.GetTransform().Translation
                VFXProp.MoveTo(EnemyPos + vector3{Z := 0.0}, rotation{}, 0.1)
            else:
                break
            
            Sleep(0.1)
        
        if (VFXProp.IsValid[]):
            VFXProp.Dispose()            
                
                
    SpawnHitVFX(HitLocation:vector3, Defender:defending_prop)<suspends>:void =
        VFXResult := SpawnProp(Defender.ProjectileSettings.ProjectileHitVFX, HitLocation, rotation{})
        if (VFXProp := VFXResult(0)?):
            VFXProp.Show()
            Sleep(Defender.ProjectileSettings.VFXDuration)
            VFXProp.Dispose()

    GetRoundsWonForScaling(State : player_state)<transacts> : int =
        RawRoundsWon := State.CurrentRound + State.RoundLoopCount
            if (RawRoundsWon < 0):
                return 0
            return RawRoundsWon

    GetAttackerDamageRoundMultiplier(State : player_state)<transacts> : float =
        Scaling := State.Config.GameplaySettings.RoundProgressionScaling
        if (not Scaling.EnableScaling?):
            return 1.0

        RoundsWon := GetRoundsWonForScaling(State)
        if (RoundsWon <= 0):
            return 1.0

        return Pow(Scaling.AttackerDamagePerRoundMultiplier, RoundsWon * 1.0)

    GetAttackerHealthRoundMultiplier(State : player_state)<transacts> : float =
        Scaling := State.Config.GameplaySettings.RoundProgressionScaling
        if (not Scaling.EnableScaling?):
            return 1.0

        RoundsWon := GetRoundsWonForScaling(State)
        if (RoundsWon <= 0):
            return 1.0

        return Pow(Scaling.AttackerHealthPerRoundMultiplier, RoundsWon * 1.0)

    GetKingHealthRoundMultiplier(State : player_state)<transacts> : float =
        Scaling := State.Config.GameplaySettings.RoundProgressionScaling
        if (not Scaling.EnableScaling?):
            return 1.0

        RoundsWon := GetRoundsWonForScaling(State)
        if (RoundsWon <= 0):
            return 1.0

        return Pow(Scaling.KingHealthPerRoundMultiplier, RoundsWon * 1.0)

    GetCurrentKingBaseMaxHealth(State : player_state)<transacts> : float =
        Cfg := State.Config
        if (State.SelectedKingRoute >= 0, State.SelectedKingRoute < Cfg.RouteSettings.KingRoutes.Length):
            if (Route := Cfg.RouteSettings.KingRoutes[State.SelectedKingRoute]):
                var BaseHealth : float = Route.InitialKing.MaxHealth
                if (State.CurrentRebirthLevel > 0):
                    if (State.CurrentRebirthLevel <= Route.RouteRebirths.Length):
                        if (RebirthCfg := Route.RouteRebirths[State.CurrentRebirthLevel]):
                            set BaseHealth = Route.InitialKing.MaxHealth * RebirthCfg.KingVariant.MaxHealthMultiplier
                return BaseHealth
        return State.CurrentKingMaxHealth

    ApplyKingRoundScaling(State : player_state)<transacts> : void =
        BaseMax := GetCurrentKingBaseMaxHealth(State)
        TargetMax := BaseMax * GetKingHealthRoundMultiplier(State)
        if (TargetMax <= 0.0):
            return

        OldMax := State.CurrentKingMaxHealth
        OldHP := State.KingHealth
        var HPPercent : float = 1.0
        if (OldMax > 0.0):
            set HPPercent = Clamp(OldHP / OldMax, 0.0, 1.0)

        set State.CurrentKingMaxHealth = TargetMax
        set State.KingHealth = TargetMax * HPPercent

                


    MoveProjectileToTarget(Proj:creative_prop, TargetPos:vector3)<suspends>:void =
        StartPos := Proj.GetTransform().Translation
        NumSteps : int = 10
        for (Step := 0..NumSteps-1):
            T := ((Step + 1) * 1.0) / (NumSteps * 1.0)
            InterpPos := Lerp(StartPos, TargetPos, T)
            if (Proj.TeleportTo[InterpPos, rotation{}]) {}
            Sleep(0.02)
        Sleep(0.1)
        Proj.Dispose()

    FixTransform(InTransform : transform) : transform =
        return transform{
            Translation := vector3{
                X := InTransform.Translation.X,
                Y := -InTransform.Translation.Y,   # ✅ FIX Y COORDINATE
                Z := InTransform.Translation.Z
            },
            Rotation := InTransform.Rotation,
            Scale := InTransform.Scale
        }


    MoveEnemyAlongPath(EnemyAgent:agent, EnemyID:int, Owner:agent)<suspends>:void =
        if (State := States[Owner], Cfg := State.Config):
            if (EnemyChar := EnemyAgent.GetFortCharacter[]):
                if (Nav := EnemyChar.GetNavigatable[]):
                    
                    for (Waypoint : Cfg.GameplaySettings.EnemyPathWaypoints):
                        FixedWaypoint := FixTransform(Waypoint)
                        loop:
                            # Wait out any freeze before moving
                            loop:
                                CurrentTime := GetSimulationElapsedTime()
                                if (EnemyID >= 0, EnemyID < State.Enemies.Length):
                                    if (Unit := State.Enemies[EnemyID]):
                                        if (Unit.FrozenUntil > CurrentTime):
                                            Nav.StopNavigation()
                                            Sleep(Unit.FrozenUntil - CurrentTime)
                                        else:
                                            break
                                else:
                                    break
                                Sleep(0.0)
                            
                            # Race nav against freeze monitor
                            var GotFrozen : logic = false
                            race:
                                block:
                                    Nav.NavigateTo(MakeNavigationTarget(FixedWaypoint.Translation), ?ReachRadius := 100.0)
                                block:
                                    loop:
                                        Sleep(0.05)
                                        CurrentTime := GetSimulationElapsedTime()
                                        if (EnemyID >= 0, EnemyID < State.Enemies.Length):
                                            if (Unit := State.Enemies[EnemyID]):
                                                if (Unit.FrozenUntil > CurrentTime):
                                                    Nav.StopNavigation()
                                                    set GotFrozen = true
                                                    break
                            
                            if (GotFrozen = false):
                                break
                            # frozen mid-path - loop back, wait it out, retry same waypoint
                        Sleep(0.5)
                    
                    if (State.SelectedKingRoute >= 0, State.SelectedKingRoute < Cfg.RouteSettings.KingRoutes.Length):
                        if (Route := Cfg.RouteSettings.KingRoutes[State.SelectedKingRoute]):
                            KingPos := FixTransform(Route.InitialKing.Location).Translation
                            loop:
                                loop:
                                    CurrentTime := GetSimulationElapsedTime()
                                    if (EnemyID >= 0, EnemyID < State.Enemies.Length):
                                        if (Unit := State.Enemies[EnemyID]):
                                            if (Unit.FrozenUntil > CurrentTime):
                                                Nav.StopNavigation()
                                                Sleep(Unit.FrozenUntil - CurrentTime)
                                            else:
                                                break
                                    else:
                                        break
                                    Sleep(0.0)
                                
                                var GotFrozen : logic = false
                                race:
                                    block:
                                        Nav.NavigateTo(MakeNavigationTarget(KingPos), ?ReachRadius := 150.0)
                                    block:
                                        loop:
                                            Sleep(0.05)
                                            CurrentTime := GetSimulationElapsedTime()
                                            if (EnemyID >= 0, EnemyID < State.Enemies.Length):
                                                if (Unit := State.Enemies[EnemyID]):
                                                    if (Unit.FrozenUntil > CurrentTime):
                                                        Nav.StopNavigation()
                                                        set GotFrozen = true
                                                        break
                                
                                if (GotFrozen = false):
                                    break
                            
                            AttackKing(EnemyAgent, EnemyID, Owner)
    
    AttackKing(EnemyAgent:agent, EnemyID:int, Owner:agent)<suspends>:void =
        if (State := States[Owner]):
            # ✅ GET ANIMATION CONTROLLER ONCE
            var Anim : ?play_animation_controller = false
            if (EnemyChar := EnemyAgent.GetFortCharacter[]):
                if (AnimCtrl := EnemyChar.GetPlayAnimationController[]):
                    set Anim = option{AnimCtrl}
            
            loop:
                # Check if enemy is dead
                if (EnemyID >= 0, EnemyID < State.Enemies.Length):
                    if (Enemy := State.Enemies[EnemyID]):
                        if (Enemy.IsDead? or Enemy.Health <= 0.0):
                            return
                        
                        if (Atk := State.Config.Attackers[Enemy.AttackerIndex]):
                            # ✅ PLAY ATTACK ANIMATION
                            if (AnimController := Anim?):
                                # Get the correct attack animation (base or variant)
                                var AttackAnimToUse : ?animation_sequence = Atk.AttackAnimation
                                if (Variant := Enemy.MaybeVariant?):
                                    for (VNS : Atk.VariantSettings.VariantNPCSpawners):
                                        if (VNS.VariantName = Variant.Name):
                                            if (VarAnim := VNS.AttackAnimation?):
                                                set AttackAnimToUse = option{VarAnim}
                                
                                # Play the animation if it exists
                                if (AttackSeq := AttackAnimToUse?):
                                    spawn{AnimController.PlayAndAwait(AttackSeq)}

                            # Freeze check - pause attack while frozen
                            CurrentTime := GetSimulationElapsedTime()
                            if (Enemy.FrozenUntil > CurrentTime):
                                if (EnemyChar2 := EnemyAgent.GetFortCharacter[]):
                                    if (Nav2 := EnemyChar2.GetNavigatable[]):
                                        Nav2.StopNavigation()
                                Sleep(Enemy.FrozenUntil - CurrentTime)
                                if (FrozenUnit := State.Enemies[EnemyID]):
                                    if (set State.Enemies[EnemyID] = enemy_unit{
                                        ID := FrozenUnit.ID,
                                        Agent := FrozenUnit.Agent,
                                        Health := FrozenUnit.Health,
                                        MaxHealth := FrozenUnit.MaxHealth,
                                        AttackerIndex := FrozenUnit.AttackerIndex,
                                        IsAttacking := FrozenUnit.IsAttacking,
                                        HealthBarProp := FrozenUnit.HealthBarProp,
                                        HealthBarID := FrozenUnit.HealthBarID,
                                        IsDead := FrozenUnit.IsDead,
                                        ScaledDamage := FrozenUnit.ScaledDamage,
                                        MaybeVariant := FrozenUnit.MaybeVariant,
                                        FrozenUntil := 0.0,
                                        CurrentSpeedMultiplier := 1.0
                                    }) {}
                                Sleep(0.0)
                                    
            
                            Atk.AudioSettings.AttackSound.Play()
                            
                            # Damage king
                            NewKingHP := Max(State.KingHealth - Enemy.ScaledDamage, 0.0)
                            set State.KingHealth = NewKingHP
                            UpdateKingHealthUI(State)
                            
                            if (NewKingHP <= 0.0):
                                spawn{HandleKingDeath(Owner)}
                                return
                            
                            Sleep(Atk.CombatSettings.AttackInterval)
                    else:
                        return
                else:
                    return
            
    AnimateDefenderScale(Prop:creative_prop, StartScale:float, EndScale:float, Duration:float)<suspends>:void =
        StartTime := GetSimulationElapsedTime()
        loop:
            CurrentTime := GetSimulationElapsedTime()
            Elapsed := CurrentTime - StartTime
            
            if (Elapsed >= Duration):
                # Set final scale
                FinalTransform := Prop.GetTransform()
                if(Prop.TeleportTo[transform{
                    Translation := FinalTransform.Translation,
                    Rotation := FinalTransform.Rotation,
                    Scale := vector3{X := EndScale, Y := EndScale, Z := EndScale}
                }]) {}
                break
            
            # Lerp between start and end scale
            T := Elapsed / Duration
            CurrentScale := StartScale + (EndScale - StartScale) * T
            
            CurrentTransform := Prop.GetTransform()
            if(Prop.TeleportTo[transform{
                Translation := CurrentTransform.Translation,
                Rotation := CurrentTransform.Rotation,
                Scale := vector3{X := CurrentScale, Y := CurrentScale, Z := CurrentScale}
            }]) {}
            
            Sleep(0.016)  # ~60fps

    ShowDamageNumber(Location: vector3, DamageNumber: float, CritMultiplier: float, Settings: Damagable_Damage_Number_VFX_Settings, State: player_state)<suspends>: void=
        # Find the closest player to orient the damage number toward them
        var ClosestPlayer: ?player = false
        var ClosestDistance: float = 999999.0
        
        AllPlayers := GetPlayspace().GetPlayers()
        for(Player : AllPlayers):
            if(FC := Player.GetFortCharacter[], FC.IsActive[]):
                PlayerPos := FC.GetTransform().Translation
                Dist := Distance(Location, PlayerPos)
                if(Dist < ClosestDistance):
                    set ClosestDistance = Dist
                    set ClosestPlayer = option{Player}
        
        # Calculate rotation to face the closest player's VIEW DIRECTION
        var FacingRotation: rotation = rotation{}
        if(Player := ClosestPlayer?):
            if(FC := Player.GetFortCharacter[]):
                ViewRot := FC.GetViewRotation()
                # Remove pitch from view rotation - keep only yaw (horizontal rotation)
                ViewForward := ViewRot.GetLocalForward()
                # Calculate yaw by projecting forward vector onto horizontal plane
                HorizontalYaw := ArcTan(ViewForward.Y, ViewForward.X)
    
                # Determine if viewing from side or front/back
                # Check if forward is more aligned with X axis (side view) or Y axis (front/back view)
                AbsX := Abs(ViewForward.X)
                AbsY := Abs(ViewForward.Y)

                var RotationCorrection : float = 0.0
                if(AbsX > AbsY):
                    # Side view
                    set RotationCorrection = DegreesToRadians(180.0)
                else:
                    # Front or back
                    if(ViewForward.Y > 0.0):
                        # Front view - try 90°
                        set RotationCorrection = DegreesToRadians(90.0)
                    else:
                        # Back view
                        set RotationCorrection = DegreesToRadians(270.0)
        else:
            # Fallback rotation
            set FacingRotation = MakeRotation(vector3{X:=0.0, Y:=1.0, Z:=0.0}, 0.0).ApplyPitch(DegreesToRadians(90.0))
        
        RandX := GetRandomFloat(-20.0, 20.0)
        RandY := GetRandomFloat(-20.0, 20.0)
        SpawnLocation := Location + vector3{X:=RandX, Y:=RandY} + Settings.StartOffset
    
        # Spawn with larger scale
        if(prop := SpawnProp(Settings.VFXProp, transform{Translation := SpawnLocation, Rotation := FacingRotation, Scale := vector3{X:=2.5, Y:=2.5, Z:=2.5}})(0)?):
            # ✅ FIX: IMMEDIATELY SHOW PROP FOR INSTANT VISIBILITY
            prop.Show()
            
            if(CritMultiplier <= 1.0):
                DamageMaterial: SimulatorAssets.M_Numbers_Parameter_Control = SimulatorAssets.M_Numbers_Parameter_Control{}
                prop.SetMaterial(DamageMaterial)
                set DamageMaterial.DamageAmount = DamageNumber
                set DamageMaterial.Start_Pos_X = prop.GetTransform().Translation.X
                set DamageMaterial.Start_Pos_Y = prop.GetTransform().Translation.Y
                set DamageMaterial.Start_Pos_Z = prop.GetTransform().Translation.Z
                set DamageMaterial.Camera_Offset = Settings.CameraOffset
                prop.MoveTo(transform{Translation:=prop.GetTransform().Translation + Settings.FinalOffset, Rotation := FacingRotation, Scale := vector3{X:=2.75, Y:=2.5, Z:=2.5}}, Settings.Duration)
                prop.Dispose()
            else:
                DamageMaterial: SimulatorAssets.M_Numbers_Crit_Parameter_Control = SimulatorAssets.M_Numbers_Crit_Parameter_Control{}
                prop.SetMaterial(DamageMaterial)
                set DamageMaterial.DamageAmount = DamageNumber
                set DamageMaterial.Start_Pos_X = prop.GetTransform().Translation.X
                set DamageMaterial.Start_Pos_Y = prop.GetTransform().Translation.Y
                set DamageMaterial.Start_Pos_Z = prop.GetTransform().Translation.Z
                set DamageMaterial.Camera_Offset = Settings.CameraOffset
                prop.MoveTo(transform{Translation:=prop.GetTransform().Translation + Settings.FinalOffset, Rotation := FacingRotation, Scale := vector3{X:=3.5, Y:=3.0, Z:=3.0}}, Settings.Duration)
                prop.Dispose()

    ShrinkUIOut(PlayerUI:player_ui, UIWidget:widget, Duration:float)<suspends>:void =
        # Simulate shrinking by removing it after a delay
        # (Verse UI doesn't support direct scaling, so we just delay the removal for smooth transition)
        Sleep(Duration)
        PlayerUI.RemoveWidget(UIWidget)
    
    AddKingUIWithAnimation(Agent:agent, KingName:string, CurrentHP:float, MaxHP:float)<suspends>:void =
        if (P := player[Agent], PlayerUI := GetPlayerUI[P], State := States[Agent]):
            if (not P.IsActive[]):
                return
            if (State.KingUIEnabled = false):
                return
            if (OldUI := State.KingUIContainer?):
                PlayerUI.RemoveWidget(OldUI)
            set State.KingUIContainer = false
            set State.KingHealthBar = false
            set State.KingHealthText = false

            CurHP := State.KingHealth
            MaxHPNow := State.CurrentKingMaxHealth
            # Create UI elements
            BackgroundBar := color_block{
                DefaultColor := NamedColors.Black,
                DefaultDesiredSize := vector2{X := 720.0, Y := 38.0}
            }

            var HealthBarWidth : float = 710.0
            if (MaxHPNow > 0.0):
                set HealthBarWidth = 710.0 * Clamp(CurHP / MaxHPNow, 0.0, 1.0)

            HealthBar1 := color_block{
                DefaultColor := NamedColors.Green,
                DefaultDesiredSize := vector2{X := HealthBarWidth, Y := 30.0}
            }

            # ✅ BIGGER SIZE WITH SHADOW
            KingNameText := text_block{
                DefaultText := StringToMessage(KingName),
                DefaultTextColor := NamedColors.White,
                DefaultTextSize := 55.0
            }
            # ✅ ADD SHADOW
            KingNameText.SetShadowOpacity(1.0)
            KingNameText.SetShadowOffset(option{vector2{X := 2.0, Y := 2.0}})

            var HPTextString : string = "??/??"
            if (CurrentHPInt := Floor[CurHP], MaxHPInt := Floor[MaxHPNow]):
                set HPTextString = "{CurrentHPInt}/{MaxHPInt}"
            HPText := text_block{
                DefaultText := StringToMessage(HPTextString),
                DefaultTextColor := NamedColors.White
            }
            # ✅ ADD SHADOW TO HP TEXT
            HPText.SetShadowOpacity(1.0)
            HPText.SetShadowOffset(option{vector2{X := 1.0, Y := 1.0}})

            BarOverlay := overlay:
                Slots := array:
                    overlay_slot{Widget := BackgroundBar}
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Left
                        VerticalAlignment := vertical_alignment.Center
                        Padding := margin{Left := 5.0}
                        Widget := HealthBar1
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Center
                        Widget := HPText

            KingStack := stack_box:
                Orientation := orientation.Vertical
                Slots := array:
                    stack_box_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        Padding := margin{Bottom := 10.0}
                        Widget := KingNameText
                    stack_box_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        Widget := BarOverlay

            KingCanvas := canvas:
                Slots := array:
                    canvas_slot:
                        Anchors := anchors{Minimum := vector2{X := 0.5, Y := 1.0}, Maximum := vector2{X := 0.5, Y := 1.0}}
                        Offsets := margin{Left := 0.0, Top := -195.0, Right := 0.0, Bottom := 0.0}
                        Alignment := vector2{X := 0.5, Y := 1.0}
                        SizeToContent := true
                        Widget := KingStack

            # ✅ ADD WITH FADE/SCALE EFFECT (simulated with delayed visibility)
            PlayerUI.AddWidget(KingCanvas, player_ui_slot{InputMode := ui_input_mode.None})

            set State.KingHealthBar = option{HealthBar1}
            set State.KingHealthText = option{HPText}
            set State.KingUIContainer = option{KingCanvas}
            UpdateKingHealthUI(State)

    OpenDefenderUpgradeUI(Agent : agent, PlacementID : int) : void =
        if (P := player[Agent], PlayerUI := GetPlayerUI[P]):
            if (State := States[Agent], Cfg := State.Config):
                var FoundDef : ?defense_unit = false
                for (Def : State.Defenses):
                    if (Def.PlacementID = PlacementID):
                        set FoundDef = option{Def}
                
                if (Def := FoundDef?):
                    if (DefenderType := Cfg.Defenders[Def.DefenderTypeIndex]):
                        set State.SelectedUpgradePlacementID = PlacementID
                        
                        var FinalDamage : float = DefenderType.CombatSettings.Damage
                        var FinalFireRate : float = DefenderType.CombatSettings.FireRate
                        var FinalRange : float = DefenderType.CombatSettings.Range

                        if (Def.CurrentVariantLevel > 0, Def.CurrentVariantLevel <= DefenderType.ShopSettings.UpgradeVariants.Length):
                            if (Variant := DefenderType.ShopSettings.UpgradeVariants[Def.CurrentVariantLevel - 1]):
                                set FinalDamage = DefenderType.CombatSettings.Damage * Variant.DamageMultiplier
                                set FinalFireRate = DefenderType.CombatSettings.FireRate * Variant.FireRateMultiplier
                                set FinalRange = DefenderType.CombatSettings.Range * Variant.RangeMultiplier


                        LevelAsFloat := Def.CurrentVariantLevel * 1.0
                        set FinalDamage = FinalDamage * Pow(GetDefenderAutoDamageScalePerLevel(DefenderType), LevelAsFloat)
                        set FinalRange = FinalRange * Pow(GetDefenderAutoRangeScalePerLevel(DefenderType), LevelAsFloat)
                        set FinalFireRate = Max(0.05, FinalFireRate * Pow(GetDefenderAutoFireRateScalePerLevel(DefenderType), LevelAsFloat))

                        var UpgradeCostFinal : int = 0
                        var CanUpgrade : logic = false
                        MaxUpgradeLevel := GetDefenderMaxUpgradeLevel(DefenderType)
                        if (Def.CurrentVariantLevel < MaxUpgradeLevel):
                            set UpgradeCostFinal = GetDefenderUpgradeCostAtLevel(DefenderType, Def.CurrentVariantLevel)
                            set CanUpgrade = true
                            

                        var SellValue : int = 0
                        if (SV := Floor[DefenderType.ShopSettings.PurchaseCost * 1.0 / 2.0]):
                            set SellValue = SV

                        var DisplayName : string = DefenderType.DefenderName
                        if (Def.CurrentVariantLevel > 0, Def.CurrentVariantLevel <= DefenderType.ShopSettings.UpgradeVariants.Length):
                            if (Variant := DefenderType.ShopSettings.UpgradeVariants[Def.CurrentVariantLevel - 1]):
                                if (Variant.VariantName <> ""):
                                    set DisplayName = Variant.VariantName
                        set DefenderUpgradeUI.CharacterText = StringToMessage(DisplayName)
                        set DefenderUpgradeUI.DefenderImage = DefenderType.DefenderImage
                        if (DmgInt := Floor[FinalDamage]):
                            set DefenderUpgradeUI.CurrentDamage = DmgInt
                        if (RangeInt := Floor[FinalRange]):
                            set DefenderUpgradeUI.CurrentRangeText = RangeInt
                        else:
                            set DefenderUpgradeUI.CurrentRangeText = 0
                        if (FinalFireRate > 0.0):
                            SPS := 1.0 / FinalFireRate
                            SPSx10 := SPS * 10.0
                            if (SPSInt := Floor[SPSx10]):                  # Floor for float (failable, uses [])
                                if (Whole := Floor(SPSInt / 10)):         # Floor for rational (failable, uses ())
                                    Decimal := SPSInt - (Whole * 10)
                                    set DefenderUpgradeUI.CurrentFireRate = StringToMessage("{Whole}.{Decimal} SPS")
                                else:
                                    set DefenderUpgradeUI.CurrentFireRate = StringToMessage("0 SPS")
                            else:
                                set DefenderUpgradeUI.CurrentFireRate = StringToMessage("0 SPS")
                        else:
                            set DefenderUpgradeUI.CurrentFireRate = StringToMessage("0 SPS")
                        set DefenderUpgradeUI.UDExitButtonText = StringToMessage("X")
                        
                        if (CanUpgrade?):
                            set DefenderUpgradeUI.UpgradeButtonText = StringToMessage("U.G ${FormatCompactNumber(UpgradeCostFinal)} ({Def.CurrentVariantLevel}/{MaxUpgradeLevel})")
                        else:
                            set DefenderUpgradeUI.UpgradeButtonText = StringToMessage("Maxed")
                        
                        set DefenderUpgradeUI.SellButtonText = StringToMessage("Sell ${FormatCompactNumber(SellValue)}")
                        set DefenderUpgradeUI.PickUpButtonText = StringToMessage("Pick Up")

                        var CurrentPriority : defender_attack_priority = defender_attack_priority.Closest
                        if (Priority := State.DefenderAttackPriority[PlacementID]):
                            set CurrentPriority = Priority
                        set DefenderUpgradeUI.DefenderOptionText = GetPriorityText(CurrentPriority)

                        set DefenderUpgradeUI.IsOpening = false
                        PlayerUI.AddWidget(DefenderUpgradeUI, player_ui_slot{InputMode := ui_input_mode.All})
                        PlayerUI.SetFocus(DefenderUpgradeUI)
                        spawn{WaitForUpgradeUIButtons(Agent)}

    WaitForUpgradeUIButtons(Agent : agent)<suspends> : void =
        race:
            block:
                DefenderUpgradeUI.UDExitButton.Await()
                CloseDefenderUpgradeUI(Agent)
            block:
                DefenderUpgradeUI.UpgradeDefenderButton.Await()
                if (State := States[Agent]):
                    PlacementID := State.SelectedUpgradePlacementID
                    spawn{UpgradeDefender(Agent, PlacementID)}
                    Sleep(0.1)
                    OpenDefenderUpgradeUI(Agent, PlacementID)
            block:
                DefenderUpgradeUI.SellDefenderButton.Await()
                if (State := States[Agent]):
                    PlacementID := State.SelectedUpgradePlacementID
                    CloseDefenderUpgradeUI(Agent)
                    SellDefender(Agent, PlacementID)
            block:
                DefenderUpgradeUI.PickUpButtonE.Await()
                if (State := States[Agent]):
                    PlacementID := State.SelectedUpgradePlacementID
                    CloseDefenderUpgradeUI(Agent)
                    PickUpDefenderToInventory(Agent, PlacementID)
            block:
                DefenderUpgradeUI.UDDefenderOptionButton.Await()
                if (State := States[Agent]):
                    PlacementID := State.SelectedUpgradePlacementID
                    var CurrentPriority : defender_attack_priority = defender_attack_priority.Closest
                    if (Priority := State.DefenderAttackPriority[PlacementID]):
                        set CurrentPriority = Priority
                    
                    var NextPriority : defender_attack_priority = defender_attack_priority.Farthest
                    if (CurrentPriority = defender_attack_priority.Closest):
                        set NextPriority = defender_attack_priority.Farthest
                    else if (CurrentPriority = defender_attack_priority.Farthest):
                        set NextPriority = defender_attack_priority.LowestHP
                    else:
                        set NextPriority = defender_attack_priority.Closest
                    
                    if (set State.DefenderAttackPriority[PlacementID] = NextPriority) {}
                    set DefenderUpgradeUI.DefenderOptionText = GetPriorityText(NextPriority)
                    spawn{WaitForUpgradeUIButtons(Agent)}

    GetPriorityText(Priority : defender_attack_priority) : message =
        if (Priority = defender_attack_priority.Closest):
            return StringToMessage("Target: Closest")
        else if (Priority = defender_attack_priority.Farthest):
            return StringToMessage("Target: Farthest")
        else:
            return StringToMessage("Target: Lowest HP")

    CloseDefenderUpgradeUI(Agent : agent)<suspends> : void =
        if (P := player[Agent], PlayerUI := GetPlayerUI[P]):
            set DefenderUpgradeUI.IsOpening = true
            Sleep(0.25)
            PlayerUI.RemoveWidget(DefenderUpgradeUI)

    BuildTextSettings(Settings : HPDisplaySettings) : TextMaterialSettings =
        var RowsSettingsMap : [int]RowMaterialSettings = map{}
        for (Idx := 0..Settings.RowsCustomization.Length - 1):
            if (RS := Settings.RowsCustomization[Idx]):
                if (set RowsSettingsMap[Idx] = RS) {}
        return TextMaterialSettings{
            GlobalSettings := Settings.GlobalCustomization,
            RowsSettings := RowsSettingsMap
        }

    BuildFontsMap(Settings : HPDisplaySettings) : [int]font_type =
        var FontsMap : [int]font_type = map{}
        for (Idx := 0..Settings.RowsFont.Length - 1):
            if (F := Settings.RowsFont[Idx]):
                if (set FontsMap[Idx] = F) {}
        return FontsMap

    SellDefender(Agent : agent, PlacementID : int) : void =
        if (State := States[Agent], Cfg := State.Config):
            var FoundIdx : int = -1
            for (Idx := 0..State.Defenses.Length - 1):
                if (Def := State.Defenses[Idx]):
                    if (Def.PlacementID = PlacementID):
                        set FoundIdx = Idx
            
            if (FoundIdx >= 0):
                if (Def := State.Defenses[FoundIdx]):
                    if (DefenderType := Cfg.Defenders[Def.DefenderTypeIndex]):
                        var SellValue : int = 0
                        if (SV := Floor[DefenderType.ShopSettings.PurchaseCost * 1.0 / 2.0]):
                            set SellValue = SV
                        
                        if (P := player[Agent]):
                            EconomyManager.AddCurrency(P, DefenderType.ShopSettings.CurrencyType, SellValue)
                        
                        if (Def.Prop.IsValid[]):
                            Def.Prop.Dispose()
                        if (Secondary := Def.SecondaryProp?):
                            if (Secondary.IsValid[]):
                                Secondary.Dispose()
                        
                        if (Def.ButtonIndex >= 0):
                            if (Btn := Cfg.PlacementSettings.DefenderUIButtons[Def.ButtonIndex]):
                                Btn.Disable()
                        ReleaseButtonIndex(State, Def.ButtonIndex)
                        
                        var NewDefenses : []defense_unit = array{}
                        for (D : State.Defenses):
                            if (D.PlacementID <> PlacementID):
                                set NewDefenses += array{D}
                        set State.Defenses = NewDefenses

    PickUpDefenderToInventory(Agent : agent, PlacementID : int) : void =
        if (State := States[Agent], Cfg := State.Config):
            var FoundIdx : int = -1
            for (Idx := 0..State.Defenses.Length - 1):
                if (Def := State.Defenses[Idx]):
                    if (Def.PlacementID = PlacementID):
                        set FoundIdx = Idx

            if (FoundIdx >= 0):
                if (Def := State.Defenses[FoundIdx]):
                    if (DefenderType := Cfg.Defenders[Def.DefenderTypeIndex]):
                        var DamageToStore : int = 0
                        var FinalDamage : float = DefenderType.CombatSettings.Damage
                        if (Def.CurrentVariantLevel > 0, Def.CurrentVariantLevel <= DefenderType.ShopSettings.UpgradeVariants.Length):
                            if (Variant := DefenderType.ShopSettings.UpgradeVariants[Def.CurrentVariantLevel - 1]):
                                set FinalDamage = DefenderType.CombatSettings.Damage * Variant.DamageMultiplier

                        # AUTO SCALING (pickup stored damage)
                        set FinalDamage = FinalDamage * Pow(GetDefenderAutoDamageScalePerLevel(DefenderType), Def.CurrentVariantLevel * 1.0)
                        if (DmgInt := Floor[FinalDamage]):
                            set DamageToStore = DmgInt

                        if (P := player[Agent], Inv := CharacterInventory?):
                            Inv.AddTowerToInventory(P, DefenderType.DefenderName, "Tower", DamageToStore, DefenderType.DefenderImage, ?UpgradeLevel := Def.CurrentVariantLevel)

                        if (Def.Prop.IsValid[]):
                            Def.Prop.Dispose()
                        if (Secondary := Def.SecondaryProp?):
                            if (Secondary.IsValid[]):
                                Secondary.Dispose()

                        if (Def.ButtonIndex >= 0):
                            if (Btn := Cfg.PlacementSettings.DefenderUIButtons[Def.ButtonIndex]):
                                Btn.Disable()
                        ReleaseButtonIndex(State, Def.ButtonIndex)

                        var NewDefenses : []defense_unit = array{}
                        for (D : State.Defenses):
                            if (D.PlacementID <> PlacementID):
                                set NewDefenses += array{D}
                        set State.Defenses = NewDefenses