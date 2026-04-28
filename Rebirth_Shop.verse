using { /Fortnite.com/Devices }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Colors }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Fortnite.com/UI }
using { /Verse.org/Assets }
using { /Verse.org/Concurrency }

# ─────────────────────────────────────────────────────────────────────────────
#  UNLOCKABLE SLOT
#  One of up to 6 things a rebirth tier can grant the player.
#  Set IsEnabled = false to leave that slot unused for a given rebirth.
# ─────────────────────────────────────────────────────────────────────────────
rebirth_resource_grant_entry := class<concrete>:
    @editable
    CurrencyName : string = "Gold"
    @editable
    Amount : int = 0
    
rebirth_unlockable := class<concrete>:
    @editable
    IsEnabled : logic = false

    # true  = farm character, granted via AddToInventory
    # false = non-character (egg, item, etc.) - add your own grant logic in GrantUnlockable()
    @editable
    IsCharacter : logic = false

    # Used when IsCharacter = true
    @editable
    CharacterName : string = ""
    @editable
    UseFarmManagerCharacterData : logic = true
    @editable
    CharacterRarity : string = ""
    @editable
    CharacterVariant : string = "None"
    @editable
    CharacterIncomePerSecond : int = 0
    @editable
    CharacterImage : texture = MasterAssets.Placeholder

    # Used when IsCharacter = false
    @editable
    UnlockImage : texture = MasterAssets.Placeholder
    @editable
    UnlockLabel : string = "???"
    @editable
    IsResourceBoost : logic = false
    @editable
    BoostCurrencyName : string = "Gold"
    @editable
    BoostAmount : float = 1.0
    @editable
    BoostLabel : string = "+1 Resource Boost"
    @editable
    IsResourceGrant : logic = false
    @editable
    ResourceGrants : []rebirth_resource_grant_entry = array{}
    @editable
    GrantLabel : string = "Resource Bundle"
    @editable
    IsInfoOnly : logic = false
    @editable
    InfoLine : string = ""
# ─────────────────────────────────────────────────────────────────────────────
#  CHARACTER REQUIREMENT
#  Player must currently own this character in their farm inventory to rebirth.
#  Set IsEnabled = false if this requirement slot is unused for a given rebirth.
# ─────────────────────────────────────────────────────────────────────────────
rebirth_character_requirement := class<concrete>:
    @editable
    IsEnabled : logic = false
    @editable
    RequiredCharacterName : string = ""
    @editable
    UseFarmManagerCharacterData : logic = true
    @editable
    RequiredCharacterVariant : string = "Any"
    @editable
    RequirementImage : texture = MasterAssets.Placeholder

# ─────────────────────────────────────────────────────────────────────────────
#  SINGLE REBIRTH CONFIG
#  One entry in the Rebirths array. The system works through them in order.
# ─────────────────────────────────────────────────────────────────────────────
rebirth_ui_config := class<concrete>:
    @editable
    RebirthName : string = "Rebirth 1"
    @editable
    RebirthDescription : string = "Prestige into a new tier."
    # King variant slot
    @editable
    KingSlotEnabled : logic = false
    @editable
    KingSlotImage : texture = MasterAssets.Placeholder
    @editable
    KingSlotLabel : string = "New King"

    # Defender limit slot
    @editable
    DefenderSlotEnabled : logic = false
    @editable
    DefenderSlotImage : texture = MasterAssets.Placeholder
    @editable
    DefenderSlotLabel : string = "+1 Defender"
    @editable
    DefenderPurchaseLimits : []int = array{}
    @editable
    GlobalDefenderPurchaseLimit : int = 0

    # Which RouteRebirths index this maps to
    @editable
    RebirthIndex : int = 0

    # Income/s the player must have to rebirth
    @editable
    IncomeCost : float = 1000.0

    # Up to 2 character requirements
    @editable
    CharacterRequirement1 : rebirth_character_requirement = rebirth_character_requirement{}
    @editable
    CharacterRequirement2 : rebirth_character_requirement = rebirth_character_requirement{}

    # Up to 6 unlockables granted on successful rebirth
    @editable
    Unlockable1 : rebirth_unlockable = rebirth_unlockable{}
    @editable
    Unlockable2 : rebirth_unlockable = rebirth_unlockable{}
    @editable
    Unlockable3 : rebirth_unlockable = rebirth_unlockable{}
    @editable
    Unlockable4 : rebirth_unlockable = rebirth_unlockable{}

    # Per-rebirth resets
    @editable
    ResetInventoryOnRebirth : logic = false
    @editable
    ResetIncomeOnRebirth : logic = false

    @editable
    IsCharRequiredVisibility : logic = true

# ─────────────────────────────────────────────────────────────────────────────
#  AUDIO CONFIG
# ─────────────────────────────────────────────────────────────────────────────
rebirth_v2_audio := class<concrete>:
    @editable OpenUI         : audio_player_device = audio_player_device{}
    @editable CloseUI        : audio_player_device = audio_player_device{}
    @editable RebirthSuccess : audio_player_device = audio_player_device{}
    @editable RebirthSuccessEnd   : audio_player_device = audio_player_device{}
    @editable RebirthFail    : audio_player_device = audio_player_device{}
    @editable RebirthFailReqs     : audio_player_device = audio_player_device{}

rebirth_v2_cinematic := class<concrete>:
    @editable
    DelayBeforePlaySeconds : float = 0.15
    @editable
    InventoryAudioStartDelaySeconds : float = 1.10

# ─────────────────────────────────────────────────────────────────────────────
#  HUD MESSAGE CONFIG
# ─────────────────────────────────────────────────────────────────────────────
rebirth_v2_hud := class<concrete>:
    @editable RebirthSuccessMessage   : hud_message_device = hud_message_device{}
    @editable RebirthFailMessage      : hud_message_device = hud_message_device{}
    @editable NotEnoughIncomeMessage  : hud_message_device = hud_message_device{}
    @editable MissingCharacterMessage : hud_message_device = hud_message_device{}
    @editable GameRunningMessage      : hud_message_device = hud_message_device{}
    @editable MaxRebirthMessage       : hud_message_device = hud_message_device{}


resolved_rebirth_character_reward := class:
    var CharacterRarity : string = ""
    var CharacterIncomePerSecond : int = 0
    var CharacterImage : texture = MasterAssets.Placeholder

# ─────────────────────────────────────────────────────────────────────────────
#  REBIRTH UI MANAGER
# ─────────────────────────────────────────────────────────────────────────────
rebirth_ui_manager_v2 := class(creative_device):

    @editable
    TowerDefenseController : tower_defense_controller = tower_defense_controller{}

    @editable
    InventoryManagerRef : InventoryManager = InventoryManager{}

    @editable
    FarmManagerRef : ?TD_Farm_Manager = false

    @editable
    OpenShopTrigger : trigger_device = trigger_device{}

    @editable
    CloseShopTrigger : trigger_device = trigger_device{}

    @editable
    EnableDebugBypassRebirth : logic = false

    @editable
    DebugBypassRebirthTrigger : trigger_device = trigger_device{}

    @editable
    Audio : rebirth_v2_audio = rebirth_v2_audio{}

    @editable
    HUD : rebirth_v2_hud = rebirth_v2_hud{}

    @editable
    Cinematic : rebirth_v2_cinematic = rebirth_v2_cinematic{}

    # Fill this array in UEFN with one rebirth_config per tier, in order.
    # Index 0 = first rebirth the player works toward, 1 = second, etc.
    @editable
    Rebirths : []rebirth_ui_config = array{}

    var PlayerRebirthLevel : [player]int                              = map{}
    var PlayerWidgets      : [player]UIStuff.RebirthUIReal  = map{}
    var PlayerSession      : [player]int                              = map{}
    var PlayerLastBarProg  : [player]float                            = map{}
    var PlayerShowStillNeeded   : [player]logic   = map{}
    var PlayerRebirthInProgress : [player]logic = map{}

    # ─────────────────────────────────────────────────────────────
    OnBegin<override>()<suspends> : void =
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerAdded)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)

        for (P : GetPlayspace().GetPlayers()):
            if (P.IsActive[]):
                InitPlayer(P)

        OpenShopTrigger.TriggeredEvent.Subscribe(OnOpenTrigger)
        CloseShopTrigger.TriggeredEvent.Subscribe(OnCloseTrigger)
        DebugBypassRebirthTrigger.TriggeredEvent.Subscribe(OnDebugBypassTrigger)

    OnPlayerAdded(P : player) : void =
        if (P.IsActive[]):
            InitPlayer(P)

    OnPlayerRemoved(P : player) : void =
        RemoveUI(P)
        CleanupPlayerRuntimeState(P)

    CleanupPlayerRuntimeState(P : player) : void =
        var NewLevels : [player]int = map{}
        for (K -> V : PlayerRebirthLevel, K <> P):
            if (set NewLevels[K] = V) {}
        set PlayerRebirthLevel = NewLevels

        var NewSessions : [player]int = map{}
        for (K -> V : PlayerSession, K <> P):
            if (set NewSessions[K] = V) {}
        set PlayerSession = NewSessions

        var NewWidgets : [player]UIStuff.RebirthUIReal = map{}
        for (K -> V : PlayerWidgets, K <> P):
            if (set NewWidgets[K] = V) {}
        set PlayerWidgets = NewWidgets

        var NewBars : [player]float = map{}
        for (K -> V : PlayerLastBarProg, K <> P):
            if (set NewBars[K] = V) {}
        set PlayerLastBarProg = NewBars

        var NewStillNeeded : [player]logic = map{}
        for (K -> V : PlayerShowStillNeeded, K <> P):
            if (set NewStillNeeded[K] = V) {}
        set PlayerShowStillNeeded = NewStillNeeded

        var NewRebirthInProgress : [player]logic = map{}
        for (K -> V : PlayerRebirthInProgress, K <> P):
            if (set NewRebirthInProgress[K] = V) {}
        set PlayerRebirthInProgress = NewRebirthInProgress


    InitPlayer(P : player) : void =
        if (P.IsActive[]):
            if (not PlayerRebirthLevel[P]):
                var LoadedLevel : int = 0
                if (Stats := PlayerStatsMap[P]):
                    if (Stats.SelectedKingRoute >= 0):
                        for (KRP -> Val : Stats.KingRouteProgressData):
                            if (Val.RouteIndex = Stats.SelectedKingRoute):
                                set LoadedLevel = Val.RebirthLevel
                if (set PlayerRebirthLevel[P] = LoadedLevel) {}

    OnOpenTrigger(MaybeAgent : ?agent) : void =
        if (A := MaybeAgent?, P := player[A]): 
            ShowUI(P)

    OnCloseTrigger(MaybeAgent : ?agent) : void =
        if (A := MaybeAgent?, P := player[A]): 
            RemoveUI(P)

    OnDebugBypassTrigger(MaybeAgent : ?agent) : void =
        if (EnableDebugBypassRebirth = false):
            return
        if (A := MaybeAgent?, P := player[A]):
            spawn{ TryRebirthBypassRequirements(P) }

    # ─────────────────────────────────────────────────────────────
    #  SHOW UI
    # ─────────────────────────────────────────────────────────────
    ShowUI(P : player) : void =
        if (not P.IsActive[]): 
            return
        if (Agent := agent[P]):
            Audio.OpenUI.Play(Agent)

        # Bump session so any running loop from a prior open is cancelled
        var Sess : int = 1
        if (Old := PlayerSession[P]): 
            set Sess = Old + 1
        if (set PlayerSession[P] = Sess) {}
        if (set PlayerLastBarProg[P] = 0.0) {}

        if (PlayerUI := GetPlayerUI[P]):
            W := UIStuff.RebirthUIReal{}
            set W.WidgetOpenAnim = 1.0
            PopulateWidget(P, W)
            set W.UnlockCharacterAnim = 0.0
            if (set PlayerWidgets[P] = W) {}
            PlayerUI.AddWidget(W, player_ui_slot{InputMode := ui_input_mode.All})
            PlayerUI.SetFocus(W)
            spawn{ RunUILoop(P, Sess) }

    # ─────────────────────────────────────────────────────────────
    #  UI LOOP
    #  Polls income every 0.1s and drives the progress bar.
    #  Races against the Close and Rebirth buttons simultaneously.
    # ─────────────────────────────────────────────────────────────
    RunUILoop(P : player, MySession : int)<suspends> : void =
        loop:
            if (Cur := PlayerSession[P]):
                if (Cur <> MySession): 
                    return
            else: 
                return

            if (not P.IsActive[]): 
                return

            if (W := PlayerWidgets[P]):
                var RebirthBusy : logic = false
                if (Busy := PlayerRebirthInProgress[P]):
                    set RebirthBusy = Busy
                if (RebirthBusy?):
                    Sleep(0.1)
                else:
                    PopulateWidget(P, W)
                    race:
                        block:
                            Sleep(0.1)
                        block:
                            W.CloseButton.Await()
                            RemoveUI(P)
                            return
                        block:
                            W.RebirthButtonE.Await()
                            spawn{ TryRebirth(P) }
                            # Stay in loop so bar keeps updating while TryRebirth validates
            else:
                return

    # ─────────────────────────────────────────────────────────────
    #  UPDATE BAR PROGRESS
    # ─────────────────────────────────────────────────────────────
    UpdateBarProgress(P : player, W :  UIStuff.RebirthUIReal) : void =
        if (not P.IsActive[]):
            return
        if (Agent := agent[P]):
            Level := GetCurrentLevel(P)
            if (Level >= Rebirths.Length):
                set W.BarProgress = 1.0
                set W.BarMessage = S2M("Reached End")
                return
            if (Cfg := Rebirths[Level]):
                var CurrentIncome : float = 0.0
                if (P2 := player[Agent]):
                    set CurrentIncome = TowerDefenseController.EconomyManager.GetCurrencyAmount(P2, "Gold") * 1.0
                Cost := Cfg.IncomeCost
                var Progress : float = 0.0
                if (Cost > 0.0):
                    Raw := CurrentIncome / Cost
                    if (Raw >= 1.0):
                        set Progress = 1.0
                    else:
                        set Progress = Raw
                var CurInt : int = 0
                var CostInt : int = 0
                var Req1Met : logic = true
                var Req2Met : logic = true
                IncomeMet := if (CurrentIncome >= Cost) then true else false
                if (Req1Met = true and Req2Met = true and IncomeMet = true):
                    set Progress = 1.0
                    set W.BarMessage = S2M("{TowerDefenseController.EconomyManager.FormatNumberIntWithSuffix(CurInt)} / {TowerDefenseController.EconomyManager.FormatNumberIntWithSuffix(CostInt)} • Requirements Met")
                else:
                    set W.BarMessage = S2M("{TowerDefenseController.EconomyManager.FormatNumberIntWithSuffix(CurInt)} / {TowerDefenseController.EconomyManager.FormatNumberIntWithSuffix(CostInt)}")
                var LastProg : float = 0.0
                if (L := PlayerLastBarProg[P]):
                    set LastProg = L
                set W.BarAnimStartTime   = LastProg
                set W.BarAnimEndTime     = Progress
                set W.BarAnim            = 1.0
                set W.BarAnimSpeed       = 2.0
                set W.BarCancelAnimation = 0.0
                set W.BarProgress        = Progress
                if (set PlayerLastBarProg[P] = Progress) {}
                if (C := Floor[CurrentIncome]):
                    set CurInt = C
                if (C := Floor[Cost]):
                    set CostInt = C
                if (Cfg.CharacterRequirement1.IsEnabled? and Cfg.CharacterRequirement1.RequiredCharacterName <> ""):
                    if (PlayerOwnsCharacter(P, Cfg.CharacterRequirement1.RequiredCharacterName) = false):
                        set Req1Met = false
                if (Cfg.CharacterRequirement2.IsEnabled? and Cfg.CharacterRequirement2.RequiredCharacterName <> ""):
                    if (PlayerOwnsCharacter(P, Cfg.CharacterRequirement2.RequiredCharacterName) = false):
                        set Req2Met = false

    # ─────────────────────────────────────────────────────────────
    #  POPULATE WIDGET
    #  Fills all static display fields for the current rebirth tier.
    # ─────────────────────────────────────────────────────────────

    X : string = "X"
    PopulateWidget(P : player, W : UIStuff.RebirthUIReal) : void =
        set W.CloseButtonText = S2M("X")
        Level := GetCurrentLevel(P)
        if (Level >= Rebirths.Length):
            set W.RequirementsText = S2M("Reached End")
            set W.RequirementsTextColor = color{R := 1.0, G := 0.84, B := 0.0}
            set W.RequirementText1 = S2M("")
            set W.RequirementUnlockText1 = S2M("")
            set W.RequirementText2 = S2M("")
            set W.RequirementUnlockText2 = S2M("")
            set W.BarMessage = S2M("Reached End")
            set W.BarProgress = 1.0
            EndColor := color{R := 1.0, G := 0.84, B := 0.0}
            SetUnlockSlot(W, 1, MasterAssets.Placeholder, "Reached End", "", EndColor, "")
            SetUnlockSlot(W, 2, MasterAssets.Placeholder, "Reached End", "", EndColor, "")
            SetUnlockSlot(W, 3, MasterAssets.Placeholder, "Reached End", "", EndColor, "")
            SetUnlockSlot(W, 4, MasterAssets.Placeholder, "Reached End", "", EndColor, "")
            SetUnlockSlot(W, 5, MasterAssets.Placeholder, "Reached End", "", EndColor, "")
            SetUnlockSlot(W, 6, MasterAssets.Placeholder, "Reached End", "", EndColor, "")
            return
        if (Cfg := Rebirths[Level]):

            set W.IsCharRequiredVisibility = Cfg.IsCharRequiredVisibility

            # Requirements status text
            var Req1Met : logic = true
            var Req2Met : logic = true
            var IncomeMet : logic = true
            if (Cfg.CharacterRequirement1.IsEnabled? and Cfg.CharacterRequirement1.RequiredCharacterName <> ""):
                if (PlayerOwnsCharacter(P, Cfg.CharacterRequirement1.RequiredCharacterName) = false):
                    set Req1Met = false
            if (Cfg.CharacterRequirement2.IsEnabled? and Cfg.CharacterRequirement2.RequiredCharacterName <> ""):
                if (PlayerOwnsCharacter(P, Cfg.CharacterRequirement2.RequiredCharacterName) = false):
                    set Req2Met = false
            if (Agent := agent[P]):
                if (P2 := player[Agent]):
                    CurrentIncome := TowerDefenseController.EconomyManager.GetCurrencyAmount(P2, "Gold") * 1.0
                    if (CurrentIncome < Cfg.IncomeCost):
                        set IncomeMet = false
            if (Req1Met = true and Req2Met = true and IncomeMet = true):
                set W.RequirementsText = S2M("Requirements Met")
                set W.RequirementsTextColor = color{R := 0.0, G := 1.0, B := 0.0}
                var CurIntMet : int = 0
                var CostIntMet : int = 0
                if (Agent2 := agent[P]):
                    if (P2 := player[Agent2]):
                        MetIncome := TowerDefenseController.EconomyManager.GetCurrencyAmount(P2, "Gold") * 1.0
                        if (C := Floor[MetIncome]):
                            set CurIntMet = C
                if (C := Floor[Cfg.IncomeCost]):
                    set CostIntMet = C
                set W.BarMessage = S2M("{TowerDefenseController.EconomyManager.FormatNumberIntWithSuffix(CurIntMet)} / {TowerDefenseController.EconomyManager.FormatNumberIntWithSuffix(CostIntMet)} • Requirements Met")
                set W.BarProgress = 1.0
            else:
                var StillNeeded : logic = false
                if (Flag := PlayerShowStillNeeded[P]):
                    set StillNeeded = Flag
                if (StillNeeded?):
                    set W.RequirementsText = S2M("Requirements Still Needed")
                    set W.RequirementsTextColor = color{R := 1.0, G := 0.5, B := 0.0}
                else:
                    set W.RequirementsText = S2M("Requirements Needed")
                    set W.RequirementsTextColor = color{R := 1.0, G := 0.0, B := 0.0}

                var CurrentIncome : float = 0.0
                if (Agent := agent[P]):
                    if (P2 := player[Agent]):
                        set CurrentIncome = TowerDefenseController.EconomyManager.GetCurrencyAmount(P2, "Gold") * 1.0
                var CurInt : int = 0
                var CostInt : int = 0
                if (C := Floor[CurrentIncome]):
                    set CurInt = C
                if (C := Floor[Cfg.IncomeCost]):
                    set CostInt = C
                if (Req1Met = true and Req2Met = true and IncomeMet = true):
                    set W.BarMessage = S2M("{TowerDefenseController.EconomyManager.FormatNumberIntWithSuffix(CurInt)} / {TowerDefenseController.EconomyManager.FormatNumberIntWithSuffix(CostInt)} • Requirements Met")
                    set W.BarProgress = 1.0
                else:
                    set W.BarMessage = S2M("{TowerDefenseController.EconomyManager.FormatNumberIntWithSuffix(CurInt)} / {TowerDefenseController.EconomyManager.FormatNumberIntWithSuffix(CostInt)}")
                    var PopulateProgress : float = 0.0
                        if (Cfg.IncomeCost > 0.0):
                            RawPopulate := CurrentIncome / Cfg.IncomeCost
                            if (RawPopulate >= 1.0):
                                set PopulateProgress = 1.0
                            else:
                                set PopulateProgress = RawPopulate
                        set W.BarProgress = PopulateProgress


            if (Cfg.IsCharRequiredVisibility?):
                # Requirement slot 1
                if (Cfg.CharacterRequirement1.IsEnabled? and Cfg.CharacterRequirement1.RequiredCharacterName <> ""):
                    set W.RequirementText1 = S2M(BuildRequirementDisplayLabel(Cfg.CharacterRequirement1))
                    set W.RequirementImage1 = GetRequirementImageForConfig(P, Cfg.CharacterRequirement1)
                    if (PlayerMeetsCharacterRequirement(P, Cfg.CharacterRequirement1) = true):
                        set W.RequirementUnlockText1      = S2M("Have")
                        set W.RequirementUnlockTextColor1 = color{R := 0.0, G := 1.0, B := 0.0}
                    else:
                        set W.RequirementUnlockText1      = S2M("Need")
                        set W.RequirementUnlockTextColor1 = color{R := 1.0, G := 0.0, B := 0.0}
                else:
                    set W.RequirementText1       = S2M("")
                    set W.RequirementUnlockText1 = S2M("")

                # Requirement slot 2
                if (Cfg.CharacterRequirement2.IsEnabled? and Cfg.CharacterRequirement2.RequiredCharacterName <> ""):
                    set W.RequirementText2 = S2M(BuildRequirementDisplayLabel(Cfg.CharacterRequirement2))
                    set W.RequirementImage2 = GetRequirementImageForConfig(P, Cfg.CharacterRequirement2)
                    if (PlayerMeetsCharacterRequirement(P, Cfg.CharacterRequirement2) = true):
                        set W.RequirementUnlockText2      = S2M("Have")
                        set W.RequirementUnlockTextColor2 = color{R := 0.0, G := 1.0, B := 0.0}
                    else:
                        set W.RequirementUnlockText2      = S2M("Need")
                        set W.RequirementUnlockTextColor2 = color{R := 1.0, G := 0.0, B := 0.0}
                else:
                    set W.RequirementText2       = S2M("")
                    set W.RequirementUnlockText2 = S2M("")

            UnlocksVisible := if (Req1Met = true and Req2Met = true and IncomeMet = true) then true else false
            PopulateUnlockSlot(W, 1, Cfg.Unlockable1, UnlocksVisible)
            PopulateUnlockSlot(W, 2, Cfg.Unlockable2, UnlocksVisible)
            PopulateUnlockSlot(W, 3, Cfg.Unlockable3, UnlocksVisible)
            PopulateUnlockSlot(W, 4, Cfg.Unlockable4, UnlocksVisible)
            
            # Slot 5 = King variant display
            if (Cfg.KingSlotEnabled?):
                SetUnlockSlot(W, 5, Cfg.KingSlotImage, Cfg.KingSlotLabel, "", color{R := 1.0, G := 0.84, B := 0.0}, "")
            else:
                ClearUnlockSlot(W, 5)
            
            # Slot 6 = Defender limit display
            if (Cfg.DefenderSlotEnabled?):
                SetUnlockSlot(W, 6, Cfg.DefenderSlotImage, Cfg.DefenderSlotLabel, "", color{R := 0.3, G := 0.7, B := 1.0}, "")
            else:
                ClearUnlockSlot(W, 6)

    PopulateUnlockSlot(W : UIStuff.RebirthUIReal, Idx : int, U : rebirth_unlockable, ShowInfoLine : logic) : void =
        if (U.IsEnabled?):
            ResolvedData := ResolveRebirthCharacterData(U)
            Img    := if (U.IsCharacter?) then ResolvedData.CharacterImage else U.UnlockImage
            Label  := if (U.IsCharacter?) then U.CharacterName else if (U.IsResourceBoost?) then U.BoostLabel else if (U.IsResourceGrant?) then U.GrantLabel else U.UnlockLabel
            DisplayRarity := if (U.CharacterVariant = "None" or U.CharacterVariant = "") then ResolvedData.CharacterRarity else U.CharacterVariant
            Rarity := if (U.IsCharacter?) then DisplayRarity else ""
            RarityColor := if (U.IsResourceBoost?) then color{R := 0.20, G := 0.95, B := 0.45} else if (U.IsResourceGrant?) then color{R := 1.0, G := 0.84, B := 0.0} else GetRarityColor1(Rarity)
            IncomeStr := if (U.IsCharacter?) then "${TowerDefenseController.EconomyManager.FormatNumberIntWithSuffix(ResolvedData.CharacterIncomePerSecond)}/s" else if (U.IsResourceBoost?) then "{U.BoostCurrencyName} x{TowerDefenseController.EconomyManager.FormatTwoDecimals(U.BoostAmount * 1.0)}" else if (U.IsResourceGrant?) then BuildResourceGrantSummary(U.ResourceGrants) else if (U.IsInfoOnly?) then if (ShowInfoLine?) then U.InfoLine else "" else ""
            SetUnlockSlot(W, Idx, Img, Label, Rarity, RarityColor, IncomeStr)
        else:
            ClearUnlockSlot(W, Idx)

    PopulateRewardPreviewSlots(W : UIStuff.RebirthUIReal, Cfg : rebirth_ui_config) : void =
        PopulateUnlockSlot(W, 1, Cfg.Unlockable1, true)
        PopulateUnlockSlot(W, 2, Cfg.Unlockable2, true)
        PopulateUnlockSlot(W, 3, Cfg.Unlockable3, true)
        PopulateUnlockSlot(W, 4, Cfg.Unlockable4, true)
        if (Cfg.KingSlotEnabled?):
            SetUnlockSlot(W, 5, Cfg.KingSlotImage, Cfg.KingSlotLabel, "", color{R := 1.0, G := 0.84, B := 0.0}, "")
        else:
            ClearUnlockSlot(W, 5)
        if (Cfg.DefenderSlotEnabled?):
            SetUnlockSlot(W, 6, Cfg.DefenderSlotImage, Cfg.DefenderSlotLabel, "", color{R := 0.3, G := 0.7, B := 1.0}, "")
        else:
            ClearUnlockSlot(W, 6)

    BuildResourceGrantSummary(Grants : []rebirth_resource_grant_entry) : string =
        var FirstLine : string = ""
        var Count : int = 0
        for (G : Grants):
            if (G.Amount <> 0):
                set Count += 1
                if (Count = 1):
                    set FirstLine = "+{TowerDefenseController.EconomyManager.FormatNumberIntWithSuffix(G.Amount)} {G.CurrencyName}"
        if (Count = 0):
            return ""
        if (Count = 1):
            return FirstLine
        return "{FirstLine} +{Count - 1} more"

    SetUnlockSlot(W : UIStuff.RebirthUIReal, Idx : int, Img : texture, Label : string, Rarity : string, RarityColor : color, IncomeStr : string) : void =
        if (Idx = 1):
            set W.UnlockImage1           = Img
            set W.UnlockText1            = S2M(Label)
            set W.UnlockRarityText1      = S2M(Rarity)
            set W.UnlockRarityTextColor1 = RarityColor
            set W.UnlockIncomeText1      = S2M(IncomeStr)
        else if (Idx = 2):
            set W.UnlockImage2           = Img
            set W.UnlockText2            = S2M(Label)
            set W.UnlockRarityText2      = S2M(Rarity)
            set W.UnlockRarityTextColor2 = RarityColor
            set W.UnlockIncomeText2      = S2M(IncomeStr)
        else if (Idx = 3):
            set W.UnlockImage3           = Img
            set W.UnlockText3            = S2M(Label)
            set W.UnlockRarityText3      = S2M(Rarity)
            set W.UnlockRarityTextColor3 = RarityColor
            set W.UnlockIncomeText3      = S2M(IncomeStr)
        else if (Idx = 4):
            set W.UnlockImage4           = Img
            set W.UnlockText4            = S2M(Label)
            set W.UnlockRarityText4      = S2M(Rarity)
            set W.UnlockRarityTextColor4 = RarityColor
            set W.UnlockIncomeText4      = S2M(IncomeStr)
        else if (Idx = 5):
            set W.UnlockImage5           = Img
            set W.UnlockText5            = S2M(Label)
            set W.UnlockRarityText5      = S2M(Rarity)
            set W.UnlockRarityTextColor5 = RarityColor
            set W.UnlockIncomeText5      = S2M(IncomeStr)
        else if (Idx = 6):
            set W.UnlockImage6           = Img
            set W.UnlockText6            = S2M(Label)
            set W.UnlockRarityText6      = S2M(Rarity)
            set W.UnlockRarityTextColor6 = RarityColor
            set W.UnlockIncomeText6      = S2M(IncomeStr)
    
    ClearUnlockSlot(W : UIStuff.RebirthUIReal, Idx : int) : void =
        if (Idx = 1):
            set W.UnlockText1        = S2M("")
            set W.UnlockRarityText1  = S2M("")
            set W.UnlockIncomeText1  = S2M("")
        else if (Idx = 2):
            set W.UnlockText2        = S2M("")
            set W.UnlockRarityText2  = S2M("")
            set W.UnlockIncomeText2  = S2M("")
        else if (Idx = 3):
            set W.UnlockText3        = S2M("")
            set W.UnlockRarityText3  = S2M("")
            set W.UnlockIncomeText3  = S2M("")
        else if (Idx = 4):
            set W.UnlockText4        = S2M("")
            set W.UnlockRarityText4  = S2M("")
            set W.UnlockIncomeText4  = S2M("")
        else if (Idx = 5):
            set W.UnlockText5        = S2M("")
            set W.UnlockRarityText5  = S2M("")
            set W.UnlockIncomeText5  = S2M("")
        else if (Idx = 6):
            set W.UnlockText6        = S2M("")
            set W.UnlockRarityText6  = S2M("")
            set W.UnlockIncomeText6  = S2M("")

    GetRequirementImage(P : player, Name : string, Fallback : texture)<transacts> : texture =
        var Found : texture = Fallback
        for (Slot : InventoryManagerRef.GetAllFarmSlotsReadonly(P)):
            if (Slot.CharacterName = Name):
                set Found = Slot.CharacterImage
        Found

    # ─────────────────────────────────────────────────────────────
    #  TRY REBIRTH
    # ─────────────────────────────────────────────────────────────
    TryRebirth(P : player)<suspends> : void =
        if (not P.IsActive[]):
            return
        var AlreadyBusy : logic = false
        if (Busy := PlayerRebirthInProgress[P]):
            set AlreadyBusy = Busy
        if (AlreadyBusy?):
            return
        if (Agent := agent[P]):
            if (State := TowerDefenseController.States[Agent]):
                if (State.GameRunning = true):
                    Audio.RebirthFail.Play(Agent)
                    HUD.GameRunningMessage.Show(Agent)
                    return
            Level := GetCurrentLevel(P)
            if (Level >= Rebirths.Length):
                Audio.RebirthFail.Play(Agent)
                HUD.MaxRebirthMessage.Show(Agent)
                if (W := PlayerWidgets[P]):
                    set W.RequirementsText = S2M("No More Rebirths")
                    set W.RequirementsTextColor = color{R := 1.0, G := 0.0, B := 0.0}
                spawn{ ResetNoMoreRebirthsText(P) }
                return
            if (Cfg := Rebirths[Level]):
                    var CurrentIncome : float = 0.0
                    if (P2 := player[Agent]):
                        set CurrentIncome = TowerDefenseController.EconomyManager.GetCurrencyAmount(P2, "Gold") * 1.0
                    if (CurrentIncome < Cfg.IncomeCost):
                        Audio.RebirthFail.Play(Agent)
                        HUD.NotEnoughIncomeMessage.Show(Agent)
                        SetRequirementsStillNeededText(P)
                        spawn{ ResetRequirementsText(P) }
                        return
                    if (Cfg.CharacterRequirement1.IsEnabled? and Cfg.CharacterRequirement1.RequiredCharacterName <> ""):
                        if (PlayerOwnsCharacter(P, Cfg.CharacterRequirement1.RequiredCharacterName) = false):
                            Audio.RebirthFailReqs.Play(Agent)
                            HUD.MissingCharacterMessage.Show(Agent)
                            SetRequirementsStillNeededText(P)
                            spawn{ ResetRequirementsText(P) }
                            return
                    if (Cfg.CharacterRequirement2.IsEnabled? and Cfg.CharacterRequirement2.RequiredCharacterName <> ""):
                        if (PlayerOwnsCharacter(P, Cfg.CharacterRequirement2.RequiredCharacterName) = false):
                            Audio.RebirthFailReqs.Play(Agent)
                            HUD.MissingCharacterMessage.Show(Agent)
                            SetRequirementsStillNeededText(P)
                            spawn{ ResetRequirementsText(P) }
                            return

                    if (Cfg.ResetIncomeOnRebirth?):
                        if (P2 := player[Agent]):
                            TowerDefenseController.EconomyManager.AddCurrency(P2, "Gold", -(TowerDefenseController.EconomyManager.GetCurrencyAmount(P2, "Gold")))
                    if (set PlayerRebirthInProgress[P] = true) {}
                    NewLevel := Level + 1
                    if (set PlayerRebirthLevel[P] = NewLevel) {}
                    if (State2 := TowerDefenseController.States[Agent]):
                        if (State2.SelectedKingRoute >= 0):
                            TowerDefenseController.TDPersistenceManager.UpdateSelectedKingRoute(P, State2.SelectedKingRoute)
                            TowerDefenseController.TDPersistenceManager.UpdateKingRouteProgress(P, State2.SelectedKingRoute, NewLevel)
                    TowerDefenseController.TDPersistenceManager.UpdateRebirthLevel(P, NewLevel)
                    if (W := PlayerWidgets[P]):
                        PopulateRewardPreviewSlots(W, Cfg)
                        set W.UnlockCharacterAnim = 0.0
                        set W.UnlockCharacterAnim = 1.0
                    if (Cinematic.InventoryAudioStartDelaySeconds > 0.0):
                        Sleep(Cinematic.InventoryAudioStartDelaySeconds)
                    PlayRebirthSuccessInventoryAudio(Agent)
                    if (Cinematic.DelayBeforePlaySeconds > 0.0):
                        Sleep(Cinematic.DelayBeforePlaySeconds)
                    PlayPlotRebirthCinematic(Agent)
                    GrantUnlockables(P, Cfg)
                    spawn{ TowerDefenseController.HandleRebirth(Agent, NewLevel, ?PurchaseLimits := Cfg.DefenderPurchaseLimits, ?GlobalPurchaseLimit := Cfg.GlobalDefenderPurchaseLimit) }
                    TowerDefenseController.EconomyManager.SetPlayerRebirthLevel(P, NewLevel, true)
                    if (W := PlayerWidgets[P]):
                        set W.RebirthSuccessfulText = true
                        set W.RebirthSuccessImage1 = true
                        set W.RebirthSuccessImage2 = true
                        set W.RebirthSuccessAnim = 0.0
                        set W.RebirthSuccessAnim = 1.0
                    Audio.RebirthSuccessEnd.Play(Agent)
                    HUD.RebirthSuccessMessage.Show(Agent)
                    if (set PlayerRebirthInProgress[P] = false) {}
                    Sleep(2.0)
                    RemoveUISilent(P)


    TryRebirthBypassRequirements(P : player)<suspends> : void =
        if (not P.IsActive[]):
            return
        var AlreadyBusy : logic = false
        if (Busy := PlayerRebirthInProgress[P]):
            set AlreadyBusy = Busy
        if (AlreadyBusy?):
            return
        if (Agent := agent[P]):
            Level := GetCurrentLevel(P)
            if (Level >= Rebirths.Length):
                return
            if (Cfg := Rebirths[Level]):
                if (Cfg.ResetIncomeOnRebirth?):
                    if (P2 := player[Agent]):
                        TowerDefenseController.EconomyManager.AddCurrency(P2, "Gold", -(TowerDefenseController.EconomyManager.GetCurrencyAmount(P2, "Gold")))
                if (set PlayerRebirthInProgress[P] = true) {}
                NewLevel := Level + 1
                if (set PlayerRebirthLevel[P] = NewLevel) {}
                if (State2 := TowerDefenseController.States[Agent]):
                    if (State2.SelectedKingRoute >= 0):
                        TowerDefenseController.TDPersistenceManager.UpdateSelectedKingRoute(P, State2.SelectedKingRoute)
                        TowerDefenseController.TDPersistenceManager.UpdateKingRouteProgress(P, State2.SelectedKingRoute, NewLevel)
                TowerDefenseController.TDPersistenceManager.UpdateRebirthLevel(P, NewLevel)
                if (W := PlayerWidgets[P]):
                    PopulateRewardPreviewSlots(W, Cfg)
                    set W.UnlockCharacterAnim = 0.0
                    set W.UnlockCharacterAnim = 1.0
                if (Cinematic.InventoryAudioStartDelaySeconds > 0.0):
                    Sleep(Cinematic.InventoryAudioStartDelaySeconds)
                PlayRebirthSuccessInventoryAudio(Agent)
                if (Cinematic.DelayBeforePlaySeconds > 0.0):
                    Sleep(Cinematic.DelayBeforePlaySeconds)
                PlayPlotRebirthCinematic(Agent)
                GrantUnlockables(P, Cfg)
                spawn{ TowerDefenseController.HandleRebirth(Agent, NewLevel, ?PurchaseLimits := Cfg.DefenderPurchaseLimits, ?GlobalPurchaseLimit := Cfg.GlobalDefenderPurchaseLimit) }
                if (W := PlayerWidgets[P]):
                    set W.RebirthSuccessfulText = true
                    set W.RebirthSuccessImage1 = true
                    set W.RebirthSuccessImage2 = true
                    set W.RebirthSuccessAnim = 0.0
                    set W.RebirthSuccessAnim = 1.0
                Audio.RebirthSuccessEnd.Play(Agent)
                HUD.RebirthSuccessMessage.Show(Agent)
                if (set PlayerRebirthInProgress[P] = false) {}
                Sleep(2.0)
                RemoveUISilent(P)

    # ─────────────────────────────────────────────────────────────
    #  GRANT UNLOCKABLES
    # ─────────────────────────────────────────────────────────────
    GrantUnlockables(P : player, Cfg : rebirth_ui_config)<suspends> : void =
        GrantUnlockable(P, Cfg.Unlockable1)
        Sleep(0.30)
        GrantUnlockable(P, Cfg.Unlockable2)
        Sleep(0.30)
        GrantUnlockable(P, Cfg.Unlockable3)
        Sleep(0.30)
        GrantUnlockable(P, Cfg.Unlockable4)
        Sleep(0.30)

    PlayPlotRebirthCinematic(Agent : agent) : void =
        if (State := TowerDefenseController.States[Agent]):
            State.Config.PlotSettings.RebirthCinematicSequence.Play(Agent)

    PlayRebirthSuccessInventoryAudio(Agent : agent)<suspends> : void =
        Audio.RebirthSuccess.Play(Agent)
        Sleep(0.14)
        Audio.RebirthSuccess.Play(Agent)
        Sleep(0.14)
        Audio.RebirthSuccess.Play(Agent)
        Sleep(0.14)
        Audio.RebirthSuccess.Play(Agent)
        Sleep(0.14)
        Audio.RebirthSuccess.Play(Agent)
        Sleep(0.14)
        Audio.RebirthSuccess.Play(Agent)
        Sleep(0.25)

    GrantUnlockable(P : player, U : rebirth_unlockable)<suspends> : void =
        if (not U.IsEnabled?): 
            return
        if (U.IsCharacter?):
            ResolvedData := ResolveRebirthCharacterData(U)
            InventoryManagerRef.AddToInventory(
                P,
                U.CharacterName,
                if (U.CharacterVariant = "None" or U.CharacterVariant = "") then ResolvedData.CharacterRarity else U.CharacterVariant,
                ResolvedData.CharacterIncomePerSecond,
                ResolvedData.CharacterImage
            )
            NotifyIndexCharacterDiscovered(P, U.CharacterName, U.CharacterVariant)
            return
        if (U.IsResourceBoost?):
            TowerDefenseController.EconomyManager.AddCurrencyBoost(P, U.BoostCurrencyName, U.BoostAmount)
            return
        if (U.IsResourceGrant?):
            for (G : U.ResourceGrants):
                if (G.Amount <> 0):
                    TowerDefenseController.EconomyManager.AddCurrency(P, G.CurrencyName, G.Amount)
                    Sleep(0.20)
            return
        if (U.IsInfoOnly?):
            return
        # Non-character: add your grant logic here (eggs, items, etc.)

    NotifyIndexCharacterDiscovered(Player : player, CharacterName : string, CharacterRarity : string) : void =
        if (Agent := agent[Player], FarmManager := FarmManagerRef?, Index := FarmManager.CharacterIndex?):
            VariantName := if (
                CharacterRarity = "Common" or
                CharacterRarity = "Uncommon" or
                CharacterRarity = "Rare" or
                CharacterRarity = "Epic" or
                CharacterRarity = "Legendary" or
                CharacterRarity = "Mythic" or
                CharacterRarity = "Brainrot God" or
                CharacterRarity = "Secret" or
                CharacterRarity = "OG"
            ) then "None" else CharacterRarity
            Index.OnCropDiscovered(Agent, CharacterName, VariantName)

    ResolveRebirthCharacterData(U : rebirth_unlockable) : resolved_rebirth_character_reward =
        Resolved := resolved_rebirth_character_reward{
            CharacterRarity := U.CharacterRarity
            CharacterIncomePerSecond := U.CharacterIncomePerSecond
            CharacterImage := U.CharacterImage
        }

        if (not U.UseFarmManagerCharacterData?):
            return Resolved

        if (FarmManager := FarmManagerRef?):
            for (CropType : FarmManager.GlobalSharedCropPool):
                if (CropType.CropName = U.CharacterName):
                    set Resolved.CharacterRarity = GetRarityString(CropType.SeedRarity)
                    set Resolved.CharacterImage = CropType.CharacterImage
                    if (CropType.IncomePerSecond.Length > 0):
                        if (FirstIncomeReward := CropType.IncomePerSecond[0]):
                            set Resolved.CharacterIncomePerSecond = FirstIncomeReward.Amount
                    return Resolved

        return Resolved

    # ─────────────────────────────────────────────────────────────
    #  HELPERS
    # ─────────────────────────────────────────────────────────────
    GetCurrentLevel(P : player) : int =
        if (L := PlayerRebirthLevel[P]): 
            L
        else: 
            0
    
    PlayerOwnsCharacter(P : player, Name : string)<transacts> : logic =
        for (Slot : InventoryManagerRef.GetAllFarmSlotsReadonly(P)):
            if (Slot.CharacterName = Name):
                return true
        return false

    GetRequirementImageForConfig(P : player, Req : rebirth_character_requirement)<transacts> : texture =
        if (Req.UseFarmManagerCharacterData?):
            if (FarmManager := FarmManagerRef?):
                for (CropType : FarmManager.GlobalSharedCropPool):
                    if (CropType.CropName = Req.RequiredCharacterName):
                        return CropType.CharacterImage
        return GetRequirementImage(P, Req.RequiredCharacterName, Req.RequirementImage)

    BuildRequirementDisplayLabel(Req : rebirth_character_requirement) : string =
        if (Req.RequiredCharacterVariant = "" or Req.RequiredCharacterVariant = "Any"):
            return Req.RequiredCharacterName
        return "{Req.RequiredCharacterName} ({Req.RequiredCharacterVariant})"

    PlayerMeetsCharacterRequirement(P : player, Req : rebirth_character_requirement)<transacts> : logic =
        if (Req.RequiredCharacterName = ""):
            return true
        for (Slot : InventoryManagerRef.GetAllFarmSlotsReadonly(P)):
            if (Slot.CharacterName = Req.RequiredCharacterName):
                if (Req.RequiredCharacterVariant = "" or Req.RequiredCharacterVariant = "Any"):
                    return true
                if (Slot.CharacterRarity = Req.RequiredCharacterVariant):
                    return true
        return false

    ClearPlayerFarmInventory(P : player) : void =
        set InventoryManagerRef.Slot1  = false
        set InventoryManagerRef.Slot2  = false
        set InventoryManagerRef.Slot3  = false
        set InventoryManagerRef.Slot4  = false
        set InventoryManagerRef.Slot5  = false
        set InventoryManagerRef.Slot6  = false
        set InventoryManagerRef.Slot7  = false
        set InventoryManagerRef.Slot8  = false
        set InventoryManagerRef.Slot9  = false
        set InventoryManagerRef.Slot10 = false
        set InventoryManagerRef.Slot11 = false
        set InventoryManagerRef.Slot12 = false
        set InventoryManagerRef.Slot13 = false
        set InventoryManagerRef.Slot14 = false
        set InventoryManagerRef.Slot15 = false
        set InventoryManagerRef.Slot16 = false
        set InventoryManagerRef.Slot17 = false
        set InventoryManagerRef.Slot18 = false
        set InventoryManagerRef.Slot19 = false
        set InventoryManagerRef.Slot20 = false
        InventoryManagerRef.SaveInventoryToPersistence(P)
        InventoryManagerRef.RefreshUI()

    # ─────────────────────────────────────────────────────────────
    #  REMOVE UI
    # ─────────────────────────────────────────────────────────────
    RemoveUI(P : player) : void =
        spawn{ RemoveUIAsync(P) }
    
    RemoveUIAsync(P : player)<suspends> : void =
        var Next : int = 1
        if (Old := PlayerSession[P]): 
            set Next = Old + 1
        if (set PlayerSession[P] = Next) {}
    
        if (Agent := agent[P]):
            Audio.CloseUI.Play(Agent)
    
        if (W := PlayerWidgets[P]):
            set W.WidgetOpenAnim = 0.0
        
        Sleep(0.65)
    
        if (W := PlayerWidgets[P], PlayerUI := GetPlayerUI[P]):
            PlayerUI.RemoveWidget(W)
    
        var TmpW : [player]UIStuff.RebirthUIReal = map{}
        for (K -> V : PlayerWidgets, K <> P):
            if (set TmpW[K] = V) {}
        set PlayerWidgets = TmpW
    
        var TmpBar : [player]float = map{}
        for (K -> V : PlayerLastBarProg, K <> P):
            if (set TmpBar[K] = V) {}
        set PlayerLastBarProg = TmpBar

    RemoveUISilent(P : player) : void =
        spawn{ RemoveUISilentAsync(P) }
    
    RemoveUISilentAsync(P : player)<suspends> : void =
        var Next : int = 1
        if (Old := PlayerSession[P]): 
            set Next = Old + 1
        if (set PlayerSession[P] = Next) {}
    
        if (W := PlayerWidgets[P]):
            set W.WidgetOpenAnim = 0.0
        
        Sleep(0.65)
    
        if (W := PlayerWidgets[P], PlayerUI := GetPlayerUI[P]):
            PlayerUI.RemoveWidget(W)
    
        var TmpW : [player]UIStuff.RebirthUIReal = map{}
        for (K -> V : PlayerWidgets, K <> P):
            if (set TmpW[K] = V) {}
        set PlayerWidgets = TmpW
    
        var TmpBar : [player]float = map{}
        for (K -> V : PlayerLastBarProg, K <> P):
            if (set TmpBar[K] = V) {}
        set PlayerLastBarProg = TmpBar

    GetRarityColor1(Rarity : string) : color =
        if (Rarity = "Common"):
            return color{R := 0.7, G := 0.7, B := 0.7}
        else if (Rarity = "Uncommon"):
            return color{R := 0.2, G := 0.8, B := 0.2}
        else if (Rarity = "Rare"):
            return color{R := 0.2, G := 0.4, B := 1.0}
        else if (Rarity = "Epic"):
            return color{R := 0.6, G := 0.1, B := 0.9}
        else if (Rarity = "Legendary"):
            return color{R := 1.0, G := 0.6, B := 0.0}
        else if (Rarity = "Mythic"):
            return color{R := 1.0, G := 0.2, B := 0.2}
        else:
            return color{R := 1.0, G := 1.0, B := 1.0}

    ResetRequirementsText(P : player)<suspends> : void =
        Sleep(1.0)
        if (set PlayerShowStillNeeded[P] = false) {}
        if (W := PlayerWidgets[P]):
            set W.RequirementsText = S2M("Requirements Needed")
            set W.RequirementsTextColor = color{R := 1.0, G := 0.0, B := 0.0}

    SetRequirementsStillNeededText(P : player) : void =
        if (set PlayerShowStillNeeded[P] = true) {}
        if (W := PlayerWidgets[P]):
            set W.RequirementsText = S2M("Requirements Still Needed")
            set W.RequirementsTextColor = color{R := 1.0, G := 0.5, B := 0.0}

    ResetNoMoreRebirthsText(P : player)<suspends> : void =
        Sleep(1.0)
        if (W := PlayerWidgets[P]):
            set W.RequirementsText = S2M("Reached End")
            set W.RequirementsTextColor = color{R := 1.0, G := 0.84, B := 0.0}