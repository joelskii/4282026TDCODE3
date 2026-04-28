using { /Fortnite.com/Devices }
using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Simulation }
using { /Verse.org/Assets }
using { /Verse.org/Colors }
using { StudBrainrotIndex }

index_tab := enum:
    Normal
    Gold
    Diamond
    Rainbow


index_completion_reward_type := enum:
    CashMultiplier
    CharacterUnlock
    Custom

index_completion_reward := class<concrete>:
    @editable RewardType : index_completion_reward_type = index_completion_reward_type.CashMultiplier
    @editable RewardText : string = "Cash Multiplier"
    @editable ShowPercentage : logic = false
    @editable RewardPercentage : int = 0
    @editable CashMultiplier : float = 1.0
    @editable RewardCharacterName : string = ""
    @editable RewardCharacterVariant : string = "None"
    @editable RewardTrigger : ?trigger_device = false

SlotCount<internal> : int = 12

character_index_player_state := class:
    var ActiveTab     : index_tab     = index_tab.Normal
    var CurrentPage   : int           = 0
    var IsUIOpen      : logic         = false
    var DiscoveredSet : [string]logic = map{}
    var ClaimedCompletionRewards : [string]logic = map{}
    var CashRewardMultiplier : float = 1.0

CharacterIndexManager := class(creative_device):

    @editable FarmManager : TD_Farm_Manager = TD_Farm_Manager{}
    @editable OpenButton  : button_device = button_device{}
    @editable UnlockSound : audio_player_device = audio_player_device{}
    @editable TDPersistenceManager : ?Base_TD_Persistence_Manager = false
    @editable NormalCompletionRewards : []index_completion_reward = array{}
    @editable GoldCompletionRewards : []index_completion_reward = array{}
    @editable DiamondCompletionRewards : []index_completion_reward = array{}
    @editable RainbowCompletionRewards : []index_completion_reward = array{}

    # Unlocked slot backgrounds per rarity
    @editable BG_Common      : texture = ExtraUIStuff.CharacterBackground
    @editable BG_Uncommon    : texture = ExtraUIStuff.CharacterBackground
    @editable BG_Rare        : texture = ExtraUIStuff.CharacterBackground
    @editable BG_Epic        : texture = ExtraUIStuff.CharacterBackground
    @editable BG_Legendary   : texture = ExtraUIStuff.CharacterBackground
    @editable BG_Mythic      : texture = ExtraUIStuff.CharacterBackground
    @editable BG_BrainrotGod : texture = ExtraUIStuff.CharacterBackground
    @editable BG_Secret      : texture = ExtraUIStuff.CharacterBackground
    @editable BG_OG          : texture = ExtraUIStuff.CharacterBackground
    @editable BG_Locked      : texture = ExtraUIStuff.CharacterBackground

    var PlayerStates   : [player]character_index_player_state           = map{}
    var PlayerMainRefs : [player]StudBrainrotIndex.WBP_Brainrot_Index   = map{}
    var PlayerUnlockRefs : [player]ExtraUIStuff.CharacterUnlockWBP      = map{}

    # Cached for performance (avoid rebuilding/sorting every refresh)
    var CachedBuilt : logic = false
    var CacheBuildInProgress : logic = false
    var CachedNormal  : []TD_CropType = array{}
    var CachedGold    : []TD_CropType = array{}
    var CachedDiamond : []TD_CropType = array{}
    var CachedRainbow : []TD_CropType = array{}

    OnBegin<override>()<suspends> : void =
        OpenButton.InteractedWithEvent.Subscribe(OnOpenPressed)
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerJoined)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)
        for (P : GetPlayspace().GetPlayers()):
            InitPlayer(P)

    OnPlayerJoined(Agent : agent) : void =
        if (P := player[Agent]):
            InitPlayer(P)

    OnPlayerRemoved(P : player) : void =
        spawn{CleanupPlayerOnLeave(P)}

    CleanupPlayerOnLeave(P : player)<suspends> : void =
        if (PlayerUI := GetPlayerUI[P], Ref := PlayerMainRefs[P]):
            PlayerUI.RemoveWidget(Ref)
        if (PlayerUI := GetPlayerUI[P], UnlockRef := PlayerUnlockRefs[P]):
            PlayerUI.RemoveWidget(UnlockRef)

        var NewStates : [player]character_index_player_state = map{}
        for (K -> V : PlayerStates, K <> P):
            if (set NewStates[K] = V) {}
        set PlayerStates = NewStates

        var NewMainRefs : [player]StudBrainrotIndex.WBP_Brainrot_Index = map{}
        for (K -> V : PlayerMainRefs, K <> P):
            if (set NewMainRefs[K] = V) {}
        set PlayerMainRefs = NewMainRefs

        var NewUnlockRefs : [player]ExtraUIStuff.CharacterUnlockWBP = map{}
        for (K -> V : PlayerUnlockRefs, K <> P):
            if (set NewUnlockRefs[K] = V) {}
        set PlayerUnlockRefs = NewUnlockRefs

    InitPlayer(P : player) : void =
        if (not PlayerStates[P]):
            if (set PlayerStates[P] = character_index_player_state{}) {}
            if (set PlayerMainRefs[P] = StudBrainrotIndex.WBP_Brainrot_Index{}) {}
            if (set PlayerUnlockRefs[P] = ExtraUIStuff.CharacterUnlockWBP{}) {}
            if (State := PlayerStates[P]):
                LoadIndexPersistence(P, State)

    # Backwards compatibility
    OnCharacterDiscovered(Agent : agent, CharacterName : string, VariantName : string) : void =
        OnCropDiscovered(Agent, CharacterName, VariantName)

    OnCropDiscovered(Agent : agent, CropName : string, VariantName : string) : void =
        if (P := player[Agent], State := PlayerStates[P]):
            SafeVariant := if (VariantName = "") then "None" else VariantName
            Key := "{CropName}|{SafeVariant}"
            var IsNew : logic = false
            if (not State.DiscoveredSet[Key]):
                if (set State.DiscoveredSet[Key] = true) {}
                set IsNew = true

            if (IsNew?):
                UnlockSound.Play(P)
                spawn{ ShowUnlockPopup(P, CropName, SafeVariant) }
                if (State.IsUIOpen?):
                    RefreshDiscoveredEntry(P, CropName, SafeVariant)
                SaveIndexPersistence(P, State)

    ShowUnlockPopup(P : player, CropName : string, VariantName : string)<suspends> : void =
        ShowCharacterPopup(P, CropName, VariantName, true)

    ShowCropNeedsWaterPopup(P : player, CropName : string, VariantName : string) : void =
        spawn{ShowCharacterPopup(P, CropName, VariantName, false)}

    ShowCropAlertPopup(P : player, CropName : string, VariantName : string, AlertText : string)<suspends> : void =
        ShowCharacterPopup(P, CropName, VariantName, false)

    ShowCharacterPopup(P : player, CropName : string, VariantName : string, IsUnlockPopup : logic)<suspends> : void =
        if (not P.IsActive[]):
            return
        if (Ref := PlayerUnlockRefs[P], PlayerUI := GetPlayerUI[P]):
            var FoundCropType : ?TD_CropType = false
            AllCrops := GetAllCropTypes()
            for (CropType : AllCrops):
                if (CropType.CropName = CropName):
                    set FoundCropType = option{CropType}
            if (CropType := FoundCropType?):
                set Ref.ObtainedTextVar = S2M("{CropName} Obtained!")
                set Ref.RarityTextVar   = S2M(GetRarityString(CropType.SeedRarity))
                set Ref.VariantTextVar  = if (VariantName = "None") { S2M("") } else { S2M(VariantName) }
            for (CropType : AllCrops):
                if (CropType.CropName = CropName):
                    set FoundCropType = option{CropType}
            if (CropType := FoundCropType?):
                var IsVariant : logic = false
                if (VariantName <> "None"):
                    set IsVariant = true
                VariantPrefix := if (IsVariant?) then "{VariantName} " else ""
                if (IsUnlockPopup?):
                    set Ref.ObtainedTextVar = S2M("{VariantPrefix}{CropName} Obtained!")
                else:
                    set Ref.ObtainedTextVar = S2M("{CropName} Needs Water!")
                PopupRarity := if (IsVariant?) then VariantName else GetRarityString(CropType.SeedRarity)
                set Ref.RarityTextVar   = S2M(PopupRarity)
                set Ref.VariantTextVar  = if (IsVariant?) { S2M(VariantName) } else { S2M("") }
                set Ref.CharacterImageVar = CropType.CharacterImage
                set Ref.IsPlaying = 1.0
                PlayerUI.AddWidget(Ref, player_ui_slot{ InputMode := ui_input_mode.None, ZOrder := 20 })
                Sleep(3.5)
                if (IsUnlockPopup?):
                    Sleep(3.5)
                else:
                    Sleep(2.5)
                set Ref.IsPlaying = 0.0
                Sleep(0.2)
                PlayerUI.RemoveWidget(Ref)




    OnOpenPressed(Agent : agent) : void =
        if (P := player[Agent]):
            spawn{ OpenUI(P) }

    OpenUI(P : player)<suspends> : void =
        if (not P.IsActive[]):
            return
        if (State := PlayerStates[P], PlayerUI := GetPlayerUI[P], Ref := PlayerMainRefs[P]):
            if (State.IsUIOpen?):
                return
            set State.IsUIOpen = true
            PlayerUI.AddWidget(Ref, player_ui_slot{ InputMode := ui_input_mode.All })
            PlayerUI.SetFocus(Ref)
            RefreshUI(P)
            if (not CachedBuilt?):
                spawn{ BuildCachesAndRefresh(P) }
            spawn{ WaitForButtons(P) }

    CloseUI(P : player)<suspends> : void =
        if (not P.IsActive[]):
            return
        if (State := PlayerStates[P], PlayerUI := GetPlayerUI[P], Ref := PlayerMainRefs[P]):
            PlayerUI.RemoveWidget(Ref)
            set State.IsUIOpen = false

    BuildCachesAndRefresh(P : player)<suspends> : void =
        EnsureCachesAsync()
        if (State := PlayerStates[P], State.IsUIOpen?):
            RefreshUI(P)

    WaitForButtons(P : player)<suspends> : void =
        if (not P.IsActive[]):
            return
        if (State := PlayerStates[P], Ref := PlayerMainRefs[P]):
            race:
                block:
                    Ref.ClickedEvent_EXIT.Await()
                    spawn{ CloseUI(P) }
                block:
                    loop:
                        if (not P.IsActive[]):
                            return
                        race:
                            block:
                                Ref.ClickedEvent_Mutant_NORMAL.Await()
                                if (not P.IsActive[]):
                                    return
                                SwitchTab(P, State, index_tab.Normal)
                            block:
                                Ref.ClickedEvent_Mutant_GOLD.Await()
                                if (not P.IsActive[]):
                                    return
                                SwitchTab(P, State, index_tab.Gold)
                            block:
                                Ref.ClickedEvent_Mutant_DIAMOND.Await()
                                if (not P.IsActive[]):
                                    return
                                SwitchTab(P, State, index_tab.Diamond)
                            block:
                                Ref.ClickedEvent_Mutant_RAINBOW.Await()
                                if (not P.IsActive[]):
                                    return
                                SwitchTab(P, State, index_tab.Rainbow)
                            block:
                                Ref.ClickedEvent_Page_NEXT.Await()
                                if (not P.IsActive[]):
                                    return
                                TryNextPage(P, State)
                            block:
                                Ref.ClickedEvent_Page_LAST.Await()
                                if (not P.IsActive[]):
                                    return
                                TryPrevPage(P, State)

    SwitchTab(P : player, State : character_index_player_state, NewTab : index_tab) : void =
        set State.ActiveTab = NewTab
        set State.CurrentPage = 0
        RefreshUI(P)

    TryNextPage(P : player, State : character_index_player_state) : void =
        Entries := GetEntriesForTab(State.ActiveTab)
        TotalPages := CalcPageCount(Entries.Length)
        if (State.CurrentPage + 1 < TotalPages):
            set State.CurrentPage = State.CurrentPage + 1
            RefreshUI(P)

    TryPrevPage(P : player, State : character_index_player_state) : void =
        if (State.CurrentPage > 0):
            set State.CurrentPage = State.CurrentPage - 1
            RefreshUI(P)

    EnsureCachesAsync()<suspends> : void =
        if (CachedBuilt? or CacheBuildInProgress?):
            return
        set CacheBuildInProgress = true

        AllCrops := GetAllCropTypes()

        var NormalArr  : []TD_CropType = array{}
        var GoldArr    : []TD_CropType = array{}
        var DiamondArr : []TD_CropType = array{}
        var RainbowArr : []TD_CropType = array{}

        var Count : int = 0
        for (CropType : AllCrops):
            set NormalArr += array{CropType}
            if (HasVariant(CropType, "Gold") = true):
                set GoldArr += array{CropType}
            if (HasVariant(CropType, "Diamond") = true):
                set DiamondArr += array{CropType}
            if (HasVariant(CropType, "Rainbow") = true):
                set RainbowArr += array{CropType}
            set Count += 1
            if (Count >= 20):
                set Count = 0
                Sleep(0.0)

        set CachedNormal  = SortByRarityFast(NormalArr)
        set CachedGold    = SortByRarityFast(GoldArr)
        set CachedDiamond = SortByRarityFast(DiamondArr)
        set CachedRainbow = SortByRarityFast(RainbowArr)
        set CachedBuilt = true
        set CacheBuildInProgress = false

    RefreshUI(P : player) : void =
        if (State := PlayerStates[P], Ref := PlayerMainRefs[P]):
            Entries := GetEntriesForTab(State.ActiveTab)
            Total := Entries.Length
            UpdateHeader(P, Ref, State, Total)
            PageNum := State.CurrentPage

            for (Slot := 1..SlotCount):
                EntryIdx := PageNum * SlotCount + (Slot - 1)
                if (EntryIdx < Total):
                    if (CropType := Entries[EntryIdx]):
                        VariantName := GetVariantNameForTab(State.ActiveTab)
                        Key := "{CropType.CropName}|{VariantName}"
                        var IsOwned : logic = false
                        if (State.DiscoveredSet[Key]?):
                            set IsOwned = true

                        Rarity := GetRarityString(CropType.SeedRarity)
                        SetSlotName(Ref, Slot, if (IsOwned?) then CropType.CropName else "???")
                        SetSlotRarity(Ref, Slot, if (IsOwned?) then Rarity else "")
                        if (IsOwned?):
                            SetSlotLocked(Ref, Slot, false)
                        else:
                            SetSlotLocked(Ref, Slot, true)

                        if (IsOwned?):
                            SetSlotIcon(Ref, Slot, CropType.CharacterImage)
                            SetSlotBackground(Ref, Slot, GetBackgroundForRarity(Rarity))
                        else:
                            SetSlotIcon(Ref, Slot, CropType.NotObtainedCharacterImage)
                            SetSlotBackground(Ref, Slot, BG_Locked)
                else:
                    SetSlotName(Ref, Slot, "")
                    SetSlotRarity(Ref, Slot, "")
                    SetSlotLocked(Ref, Slot, true)
                    SetSlotIcon(Ref, Slot, ExtraUIStuff.EmptySlot)
                    SetSlotBackground(Ref, Slot, BG_Locked)

    RefreshDiscoveredEntry(P : player, CropName : string, VariantName : string) : void =
        if (State := PlayerStates[P], Ref := PlayerMainRefs[P]):
            ActiveVariant := GetVariantNameForTab(State.ActiveTab)
            if (ActiveVariant <> VariantName):
                return

            Entries := GetEntriesForTab(State.ActiveTab)
            Total := Entries.Length
            UpdateHeader(P, Ref, State, Total)

            var EntryIndex : int = -1
            for (Idx -> CropType : Entries):
                if (CropType.CropName = CropName, EntryIndex < 0):
                    set EntryIndex = Idx

            if (EntryIndex < 0):
                return

            CurrentPageStart := State.CurrentPage * SlotCount
            CurrentPageEnd := CurrentPageStart + (SlotCount - 1)
            if (EntryIndex < CurrentPageStart or EntryIndex > CurrentPageEnd):
                return

            if (CropType := Entries[EntryIndex]):
                Slot := (EntryIndex - CurrentPageStart) + 1
                Rarity := GetRarityString(CropType.SeedRarity)
                SetSlotName(Ref, Slot, CropType.CropName)
                SetSlotRarity(Ref, Slot, Rarity)
                SetSlotLocked(Ref, Slot, false)
                SetSlotIcon(Ref, Slot, CropType.CharacterImage)
                SetSlotBackground(Ref, Slot, GetBackgroundForRarity(Rarity))

    UpdateHeader(P : player, Ref : StudBrainrotIndex.WBP_Brainrot_Index, State : character_index_player_state, Total : int) : void =
        TotalPages := CalcPageCount(Total)
        if (State.CurrentPage >= TotalPages):
            set State.CurrentPage = TotalPages - 1

        PageNum := State.CurrentPage
        Owned := CountOwnedForTab(State, State.ActiveTab)
        Percent := CalculatePercent(Owned, Total)
        DisplayPage := PageNum + 1
        Fill := CalculateFill(Owned, Total)

        set Ref.MSG_Count_OWNED = S2M("{Owned}")
        set Ref.MSG_Count_TOTAL = S2M("{Total}")
        set Ref.MSG_Page_CURRENTANDTOTAL = S2M("{DisplayPage}/{TotalPages}")
        set Ref.MSG_PERCENT_OWNED = S2M("{Percent}%")
        set Ref.Msg_Count_PERCENTDISCOVERED = S2M("{Percent}%")
        set Ref.FLOAT_PROGRESS_BAR_FILL = Fill

        # Progress bar variables
        set Ref.ProgressBarText = S2M("{Owned}/{Total}")
        set Ref.ProgressBar = Fill
        set Ref.ProgressBarAnim = Fill
        set Ref.ProgressBarAnimSpeed = 8.0
        set Ref.ProgressBarAnimStartTime = 0.0
        set Ref.ProgressBarAnimEndTime = Fill
        set Ref.ProgressBarCancelAnimation = 0.0

        UpdateCollectionRewardUI(P, Ref, State, Owned, Total)

    UpdateCollectionRewardUI(P : player, Ref : StudBrainrotIndex.WBP_Brainrot_Index, State : character_index_player_state, Owned : int, Total : int) : void =
        var IsCompleted : logic = false
        if (Total > 0, Owned >= Total):
            set IsCompleted = true
        if (IsCompleted = true):
            set Ref.MSG_CollectCharacters = S2M("Collect {GetTabDisplayName(State.ActiveTab)} Brainrots")
        else:
            set Ref.MSG_CollectCharacters = S2M("Collect {GetTabDisplayName(State.ActiveTab)} Brainrots for")

        Rewards := GetCompletionRewardsForTab(State.ActiveTab)
        if (IsCompleted = true):
            set Ref.MSG_CollectCharactersReward = S2M("Completed")
            set Ref.MSG_CollectCharactersRewardPercentage = S2M("")
        else if (PrimaryReward := Rewards[0]):
            set Ref.MSG_CollectCharactersReward = S2M(PrimaryReward.RewardText)
            if (PrimaryReward.RewardType = index_completion_reward_type.CashMultiplier, PrimaryReward.ShowPercentage?):
                set Ref.MSG_CollectCharactersRewardPercentage = S2M("+{PrimaryReward.RewardPercentage}%")
            else:
                set Ref.MSG_CollectCharactersRewardPercentage = S2M("")
        else:
            set Ref.MSG_CollectCharactersReward = S2M("")
            set Ref.MSG_CollectCharactersRewardPercentage = S2M("")

        if (IsCompleted = true):
            TryGrantCompletionRewards(P, State, State.ActiveTab, Rewards)


    TryGrantCompletionRewards(P : player, State : character_index_player_state, Tab : index_tab, Rewards : []index_completion_reward) : void =
        TabKey := GetTabClaimKey(Tab)
        if (State.ClaimedCompletionRewards[TabKey]?):
            return
        if (Rewards.Length = 0):
            return

        for (Reward : Rewards):
            GrantCompletionReward(P, State, Reward)

        if (set State.ClaimedCompletionRewards[TabKey] = true) {}
        SaveIndexPersistence(P, State)

    GrantCompletionReward(P : player, State : character_index_player_state, Reward : index_completion_reward) : void =
        if (Reward.RewardType = index_completion_reward_type.CashMultiplier):
            if (Reward.CashMultiplier > 0.0):
                set State.CashRewardMultiplier *= Reward.CashMultiplier
        else if (Reward.RewardType = index_completion_reward_type.CharacterUnlock):
            if (Reward.RewardCharacterName <> ""):
                SafeVariant := if (Reward.RewardCharacterVariant = "") then "None" else Reward.RewardCharacterVariant
                OnCropDiscovered(P, Reward.RewardCharacterName, SafeVariant)

        if (Trigger := Reward.RewardTrigger?):
            Trigger.Trigger(P)

    GetCompletionRewardsForTab(Tab : index_tab) : []index_completion_reward =
        if (Tab = index_tab.Gold):
            return GoldCompletionRewards
        if (Tab = index_tab.Diamond):
            return DiamondCompletionRewards
        if (Tab = index_tab.Rainbow):
            return RainbowCompletionRewards
        return NormalCompletionRewards

    GetTabDisplayName(Tab : index_tab) : string =
        if (Tab = index_tab.Normal)  { return "Normal" }
        if (Tab = index_tab.Gold)    { return "Gold" }
        if (Tab = index_tab.Diamond) { return "Diamond" }
        if (Tab = index_tab.Rainbow) { return "Rainbow" }
        return "Normal"

    GetTabClaimKey(Tab : index_tab) : string =
        return "CompletionReward_{GetTabDisplayName(Tab)}"

    LoadIndexPersistence(P : player, State : character_index_player_state) : void =
        PersistOpt := GetPersistenceManager()
        if (Persist := PersistOpt?):
            Persist.InitializePlayer(P)

            SavedDiscovered := Persist.LoadIndexDiscoveredKeys(P)
            for (Key : SavedDiscovered):
                if (set State.DiscoveredSet[Key] = true) {}

            SavedClaimed := Persist.LoadIndexClaimedRewards(P)
            for (ClaimedKey : SavedClaimed):
                if (set State.ClaimedCompletionRewards[ClaimedKey] = true) {}

            SavedMultiplier := Persist.LoadIndexCashRewardMultiplier(P)
            if (SavedMultiplier > 0.0):
                set State.CashRewardMultiplier = SavedMultiplier

            # Backfill from farm inventory only for legacy players with no saved index discoveries.
            if (SavedDiscovered.Length = 0):
                FarmSlots := Persist.LoadFarmInventorySlots(P)
                var AddedFromInventory : logic = false
                for (Slot : FarmSlots):
                    if (Slot.CharacterName <> ""):
                        LegacyKey := "{Slot.CharacterName}|None"
                        if (not State.DiscoveredSet[LegacyKey]):
                            if (set State.DiscoveredSet[LegacyKey] = true) {}
                            set AddedFromInventory = true

                if (AddedFromInventory?):
                    SaveIndexPersistence(P, State)

    SaveIndexPersistence(P : player, State : character_index_player_state) : void =
        PersistOpt := GetPersistenceManager()
        if (Persist := PersistOpt?):
            var DiscoveredKeys : []string = array{}
            var ClaimedKeys : []string = array{}

            for (Key -> Value : State.DiscoveredSet):
                if (Value?):
                    set DiscoveredKeys += array{Key}

            for (Key -> Value : State.ClaimedCompletionRewards):
                if (Value?):
                    set ClaimedKeys += array{Key}

            Persist.SaveIndexData(P, DiscoveredKeys, ClaimedKeys, State.CashRewardMultiplier)

    GetPersistenceManager() : ?Base_TD_Persistence_Manager =
        if (Persist := TDPersistenceManager?):
            return option{Persist}
        if (FarmPersist := FarmManager.PersistenceManager?):
            return option{FarmPersist}
        return false

    CountOwnedForTab(State : character_index_player_state, Tab : index_tab) : int =
        Entries := GetEntriesForTab(Tab)
        VariantName := GetVariantNameForTab(Tab)
        var Count : int = 0
        for (CropType : Entries):
            Key := "{CropType.CropName}|{VariantName}"
            if (State.DiscoveredSet[Key]?):
                set Count += 1
        return Count

    CalculatePercent(Owned : int, Total : int) : int =
        if (Total <= 0):
            return 0
        PctF := (Owned * 100.0) / (Total * 1.0)
        if (PctI := Int[PctF]):
            return Clamp(PctI, 0, 100)
        return 0

    CalculateFill(Owned : int, Total : int) : float =
        if (Total <= 0):
            return 0.0
        return Clamp((Owned * 1.0) / (Total * 1.0), 0.0, 1.0)

    GetEntriesForTab(Tab : index_tab) : []TD_CropType =
        if (Tab = index_tab.Gold):
            return CachedGold
        if (Tab = index_tab.Diamond):
            return CachedDiamond
        if (Tab = index_tab.Rainbow):
            return CachedRainbow
        return CachedNormal

    GetVariantNameForTab(Tab : index_tab) : string =
        if (Tab = index_tab.Normal)  { return "None" }
        if (Tab = index_tab.Gold)    { return "Gold" }
        if (Tab = index_tab.Diamond) { return "Diamond" }
        if (Tab = index_tab.Rainbow) { return "Rainbow" }
        return "None"

    GetBackgroundForRarity(Rarity : string) : texture =
        if (Rarity = "Common")       { return BG_Common }
        if (Rarity = "Uncommon")     { return BG_Uncommon }
        if (Rarity = "Rare")         { return BG_Rare }
        if (Rarity = "Epic")         { return BG_Epic }
        if (Rarity = "Legendary")    { return BG_Legendary }
        if (Rarity = "Mythic")       { return BG_Mythic }
        if (Rarity = "Brainrot God") { return BG_BrainrotGod }
        if (Rarity = "Secret")       { return BG_Secret }
        if (Rarity = "OG")           { return BG_OG }
        return BG_Common

    HasVariant(CropType : TD_CropType, TargetVariant : string)<transacts> : logic =
        for (VBP : CropType.VariantPropBlueprints):
            if (VBP.VariantName = TargetVariant):
                return true
        return false

    GetRarityOrder(Rarity : string) : int =
        if (Rarity = "Common")       { return 0 }
        if (Rarity = "Uncommon")     { return 1 }
        if (Rarity = "Rare")         { return 2 }
        if (Rarity = "Epic")         { return 3 }
        if (Rarity = "Legendary")    { return 4 }
        if (Rarity = "Mythic")       { return 5 }
        if (Rarity = "Brainrot God") { return 6 }
        if (Rarity = "Secret")       { return 7 }
        if (Rarity = "OG")           { return 8 }
        return 99

    SortByRarityFast(Input : []TD_CropType) : []TD_CropType =
        var R0 : []TD_CropType = array{}
        var R1 : []TD_CropType = array{}
        var R2 : []TD_CropType = array{}
        var R3 : []TD_CropType = array{}
        var R4 : []TD_CropType = array{}
        var R5 : []TD_CropType = array{}
        var R6 : []TD_CropType = array{}
        var R7 : []TD_CropType = array{}
        var R8 : []TD_CropType = array{}
        var R9 : []TD_CropType = array{}

        for (CropType : Input):
            R := GetRarityOrder(GetRarityString(CropType.SeedRarity))
            if (R = 0):
                set R0 += array{CropType}
            else if (R = 1):
                set R1 += array{CropType}
            else if (R = 2):
                set R2 += array{CropType}
            else if (R = 3):
                set R3 += array{CropType}
            else if (R = 4):
                set R4 += array{CropType}
            else if (R = 5):
                set R5 += array{CropType}
            else if (R = 6):
                set R6 += array{CropType}
            else if (R = 7):
                set R7 += array{CropType}
            else if (R = 8):
                set R8 += array{CropType}
            else:
                set R9 += array{CropType}

        var Out : []TD_CropType = array{}
        set Out += R0
        set Out += R1
        set Out += R2
        set Out += R3
        set Out += R4
        set Out += R5
        set Out += R6
        set Out += R7
        set Out += R8
        set Out += R9
        return Out

    GetAllCropTypes() : []TD_CropType =
        if (FarmManager.GlobalSharedCropPool.Length > 0):
            return FarmManager.GlobalSharedCropPool

        var Result : []TD_CropType = array{}
        var Names : [string]logic = map{}
        for (CropSet : FarmManager.CropSets):
            for (CropType : CropSet.SharedCropPool):
                if (not Names[CropType.CropName]):
                    if (set Names[CropType.CropName] = true) {}
                    set Result += array{CropType}
        return Result


    CalcPageCount(Total : int) : int =
        if (Total <= 0):
            return 1
        Pages := Total + (SlotCount - 1)
        if (Res := Int[(Pages * 1.0) / (SlotCount * 1.0)], Res > 0):
            return Res
        return 1

    SetSlotName(Ref : StudBrainrotIndex.WBP_Brainrot_Index, Slot : int, Value : string) : void =
        Msg := S2M(Value)
        if (Slot = 1) { set Ref.MSG_Slot_NAME_1 = Msg }
        else if (Slot = 2) { set Ref.MSG_Slot_NAME_2 = Msg }
        else if (Slot = 3) { set Ref.MSG_Slot_NAME_3 = Msg }
        else if (Slot = 4) { set Ref.MSG_Slot_NAME_4 = Msg }
        else if (Slot = 5) { set Ref.MSG_Slot_NAME_5 = Msg }
        else if (Slot = 6) { set Ref.MSG_Slot_NAME_6 = Msg }
        else if (Slot = 7) { set Ref.MSG_Slot_NAME_7 = Msg }
        else if (Slot = 8) { set Ref.MSG_Slot_NAME_8 = Msg }
        else if (Slot = 9) { set Ref.MSG_Slot_NAME_9 = Msg }
        else if (Slot = 10) { set Ref.MSG_Slot_NAME_10 = Msg }
        else if (Slot = 11) { set Ref.MSG_Slot_NAME_11 = Msg }
        else if (Slot = 12) { set Ref.MSG_Slot_NAME_12 = Msg }

    SetSlotRarity(Ref : StudBrainrotIndex.WBP_Brainrot_Index, Slot : int, Value : string) : void =
        Msg := S2M(Value)
        if (Slot = 1) { set Ref.MSG_Slot_RARITY_1 = Msg }
        else if (Slot = 2) { set Ref.MSG_Slot_RARITY_2 = Msg }
        else if (Slot = 3) { set Ref.MSG_Slot_RARITY_3 = Msg }
        else if (Slot = 4) { set Ref.MSG_Slot_RARITY_4 = Msg }
        else if (Slot = 5) { set Ref.MSG_Slot_RARITY_5 = Msg }
        else if (Slot = 6) { set Ref.MSG_Slot_RARITY_6 = Msg }
        else if (Slot = 7) { set Ref.MSG_Slot_RARITY_7 = Msg }
        else if (Slot = 8) { set Ref.MSG_Slot_RARITY_8 = Msg }
        else if (Slot = 9) { set Ref.MSG_Slot_RARITY_9 = Msg }
        else if (Slot = 10) { set Ref.MSG_Slot_RARITY_10 = Msg }
        else if (Slot = 11) { set Ref.MSG_Slot_RARITY_11 = Msg }
        else if (Slot = 12) { set Ref.MSG_Slot_RARITY_12 = Msg }

    SetSlotIcon(Ref : StudBrainrotIndex.WBP_Brainrot_Index, Slot : int, Value : texture) : void =
        if (Slot = 1) { set Ref.T_Slot_ICON_1 = Value }
        else if (Slot = 2) { set Ref.T_Slot_ICON_2 = Value }
        else if (Slot = 3) { set Ref.T_Slot_ICON_3 = Value }
        else if (Slot = 4) { set Ref.T_Slot_ICON_4 = Value }
        else if (Slot = 5) { set Ref.T_Slot_ICON_5 = Value }
        else if (Slot = 6) { set Ref.T_Slot_ICON_6 = Value }
        else if (Slot = 7) { set Ref.T_Slot_ICON_7 = Value }
        else if (Slot = 8) { set Ref.T_Slot_ICON_8 = Value }
        else if (Slot = 9) { set Ref.T_Slot_ICON_9 = Value }
        else if (Slot = 10) { set Ref.T_Slot_ICON_10 = Value }
        else if (Slot = 11) { set Ref.T_Slot_ICON_11 = Value }
        else if (Slot = 12) { set Ref.T_Slot_ICON_12 = Value }

    SetSlotBackground(Ref : StudBrainrotIndex.WBP_Brainrot_Index, Slot : int, Value : texture) : void =
        if (Slot = 1) { set Ref.T_Slot_Background_1 = Value }
        else if (Slot = 2) { set Ref.T_Slot_Background_2 = Value }
        else if (Slot = 3) { set Ref.T_Slot_Background_3 = Value }
        else if (Slot = 4) { set Ref.T_Slot_Background_4 = Value }
        else if (Slot = 5) { set Ref.T_Slot_Background_5 = Value }
        else if (Slot = 6) { set Ref.T_Slot_Background_6 = Value }
        else if (Slot = 7) { set Ref.T_Slot_Background_7 = Value }
        else if (Slot = 8) { set Ref.T_Slot_Background_8 = Value }
        else if (Slot = 9) { set Ref.T_Slot_Background_9 = Value }
        else if (Slot = 10) { set Ref.T_Slot_Background_10 = Value }
        else if (Slot = 11) { set Ref.T_Slot_Background_11 = Value }
        else if (Slot = 12) { set Ref.T_Slot_Background_12 = Value }

    SetSlotLocked(Ref : StudBrainrotIndex.WBP_Brainrot_Index, Slot : int, Value : logic) : void =
        if (Slot = 1) { set Ref.IsLocked_1 = Value }
        else if (Slot = 2) { set Ref.IsLocked_2 = Value }
        else if (Slot = 3) { set Ref.IsLocked_3 = Value }
        else if (Slot = 4) { set Ref.IsLocked_4 = Value }
        else if (Slot = 5) { set Ref.IsLocked_5 = Value }
        else if (Slot = 6) { set Ref.IsLocked_6 = Value }
        else if (Slot = 7) { set Ref.IsLocked_7 = Value }
        else if (Slot = 8) { set Ref.IsLocked_8 = Value }
        else if (Slot = 9) { set Ref.IsLocked_9 = Value }
        else if (Slot = 10) { set Ref.IsLocked_10 = Value }
        else if (Slot = 11) { set Ref.IsLocked_11 = Value }
        else if (Slot = 12) { set Ref.IsLocked_12 = Value }
