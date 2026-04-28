using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Assets }
using { /Verse.org/Colors }

#──────────────────────────────────────────────────────────────
#  AUDIO CONFIG
#──────────────────────────────────────────────────────────────
pin_pad_audio_config := class<concrete>:
    @editable OpenUI  : audio_player_device = audio_player_device{}
    @editable CloseUI : audio_player_device = audio_player_device{}
    @editable Success : audio_player_device = audio_player_device{}
    @editable Failure : audio_player_device = audio_player_device{}

pin_pad_reward := class<concrete>:
    @editable IsEnabled : logic = false

    @editable IsCharacterReward : logic = false
    @editable CharacterName : string = ""
    @editable UseFarmManagerCharacterData : logic = true
    @editable CharacterRarity : string = ""
    @editable CharacterVariant : string = "None"
    @editable CharacterIncomePerSecond : int = 0
    @editable CharacterImage : texture = MasterAssets.Placeholder

    @editable IsResourceReward : logic = false
    @editable ResourceName : string = "Gold"
    @editable ResourceAmount : int = 0

    @editable IsResourceBoostReward : logic = false
    @editable BoostResourceName : string = "Gold"
    @editable BoostAmount : float = 0.0

pin_pad_code_entry := class<concrete>:
    @editable IsEnabled : logic = true
    @editable CodeID : string = "CODE_1"
    @editable CodeText : string = "1234"
    @editable IsOneUse : logic = false
    @editable SuccessTrigger : trigger_device = trigger_device{}
    @editable SuccessAccolade : accolades_device = accolades_device{}
    @editable Rewards : []pin_pad_reward = array{}

#──────────────────────────────────────────────────────────────
#  PER-PLAYER RUNTIME STATE
#──────────────────────────────────────────────────────────────
pin_pad_player_state := class:
    var IsUIOpen    : logic  = false
    var CurrentCode : string = ""

resolved_pin_pad_character_reward := class:
    var CharacterRarity : string = ""
    var CharacterIncomePerSecond : int = 0
    var CharacterImage : texture = MasterAssets.Placeholder

#──────────────────────────────────────────────────────────────
#  MAIN MANAGER
#──────────────────────────────────────────────────────────────
pin_pad_ui_manager := class(creative_device):

    var MainRef : StudBrainrotIndex.PinPad_Device = StudBrainrotIndex.PinPad_Device{}
    var PlayerMainRefs : [player]StudBrainrotIndex.PinPad_Device = map{}

    @editable
    OpenPinPadTrigger  : trigger_device = trigger_device{}
    @editable
    ClosePinPadTrigger : trigger_device = trigger_device{}

    @editable
    Audio : pin_pad_audio_config = pin_pad_audio_config{}

    @editable
    MaxCodeLength : int = 24

    @editable
    SuccessHUD : hud_message_device = hud_message_device{}

    @editable
    FailureHUD : hud_message_device = hud_message_device{}

    @editable
    TDPersistenceManager : Base_TD_Persistence_Manager = Base_TD_Persistence_Manager{}

    @editable
    EconomyManager : economy_manager = economy_manager{}

    @editable
    InventoryManagerRef : InventoryManager = InventoryManager{}

    @editable
    FarmManagerRef : ?TD_Farm_Manager = false

    @editable
    PinCodes : []pin_pad_code_entry = array{}

    var PlayerStates : [agent]pin_pad_player_state = map{}
    var PlayerUsedCodeIDs : [player][]string = map{}

    OnBegin<override>()<suspends> : void =
        OpenPinPadTrigger.TriggeredEvent.Subscribe(OnOpenTriggered)
        ClosePinPadTrigger.TriggeredEvent.Subscribe(OnCloseTriggered)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerAdded)

        for (P : GetPlayspace().GetPlayers()):
            if (P.IsActive[]):
                LoadPlayerCodeUsage(P)

    OnPlayerAdded(Player : player) : void =
        if (Player.IsActive[]):
            LoadPlayerCodeUsage(Player)

    LoadPlayerCodeUsage(Player : player) : void =
        UsedCodes := TDPersistenceManager.LoadPinPadUsedCodes(Player)
        if (set PlayerUsedCodeIDs[Player] = UsedCodes) {}

    OnPlayerRemoved(Player : player) : void =
        var LeavingAgent : ?agent = false
        if (A := agent[Player]):
            set LeavingAgent = option{A}
        if (A := LeavingAgent?):
            spawn{RemoveUIForDisconnect(Player, A)}

            var NewStates : [agent]pin_pad_player_state = map{}
            for (K -> V : PlayerStates, K <> A):
                if (set NewStates[K] = V) {}
            set PlayerStates = NewStates

        var NewRefs : [player]StudBrainrotIndex.PinPad_Device = map{}
        for (K -> V : PlayerMainRefs, K <> Player):
            if (set NewRefs[K] = V) {}
        set PlayerMainRefs = NewRefs

        var NewUsed : [player][]string = map{}
        for (K -> V : PlayerUsedCodeIDs, K <> Player):
            if (set NewUsed[K] = V) {}
        set PlayerUsedCodeIDs = NewUsed

    #──────────────────────────────
    #  OPEN / CLOSE
    #──────────────────────────────
    OnOpenTriggered(MaybeAgent : ?agent) : void =
        if (Agent := MaybeAgent?, Player := player[Agent]):
            if (not Player.IsActive[]):
                return
            IsAuthorized : logic = IsPlayerAuthorizedForPinPad(Player)
            if (not IsAuthorized?):
                FailureHUD.SetText(S2M("Join a plot before using the pin-pad."))
                FailureHUD.Show(Agent)
                return
            EnsurePlayerState(Agent)
            if (not PlayerUsedCodeIDs[Player]):
                LoadPlayerCodeUsage(Player)
            ShowUI(Player, Agent)

    IsPlayerAuthorizedForPinPad(Player : player) : logic =
        if (FarmManager := FarmManagerRef?):
            var IsAddedToFarm : logic = false
            if (FarmManager.FarmAddedPlayers.Find[Player]):
                set IsAddedToFarm = true

            var HasPlotClass : logic = false
            if (PlayerClass := FarmManager.PlayerClassIndex[Player]):
                if (PlayerClass >= 0):
                    set HasPlotClass = true

            if (IsAddedToFarm? or HasPlotClass?):
                return true
            return false
        return true

    OnCloseTriggered(MaybeAgent : ?agent) : void =
        if (Agent := MaybeAgent?, Player := player[Agent]):
            if (not Player.IsActive[]):
                return
            spawn{RemoveUI(Player, Agent)}

    EnsurePlayerState(Agent : agent) : void =
        if (not PlayerStates[Agent]):
            NewState := pin_pad_player_state{}
            if (set PlayerStates[Agent] = NewState) {}

    ShowUI(Player : player, Agent : agent) : void =
        if (not Player.IsActive[]):
            return
        if (State := PlayerStates[Agent]):
            if (State.IsUIOpen?):
                return
            if (PlayerUI := GetPlayerUI[Player]):
                Ref := GetOrCreatePlayerRef(Player)
                set State.IsUIOpen = true
                set State.CurrentCode = ""
                Audio.OpenUI.Play(Agent)
                set Ref.PinPadNumbers      = S2M("")
                set Ref.PinPadNumbersColor = color{R:=1.0, G:=1.0, B:=1.0}
                set Ref.ButtonNumber0_MSG  = S2M("0")
                set Ref.ButtonNumber1_MSG  = S2M("1")
                set Ref.ButtonNumber2_MSG  = S2M("2")
                set Ref.ButtonNumber3_MSG  = S2M("3")
                set Ref.ButtonNumber4_MSG  = S2M("4")
                set Ref.ButtonNumber5_MSG  = S2M("5")
                set Ref.ButtonNumber6_MSG  = S2M("6")
                set Ref.ButtonNumber7_MSG  = S2M("7")
                set Ref.ButtonNumber8_MSG  = S2M("8")
                set Ref.ButtonNumber9_MSG  = S2M("9")
                set Ref.ButtonDelete_MSG   = S2M("Delete")
                set Ref.ButtonEnter_MSG    = S2M("Enter")
                set MainRef = Ref
                PlayerUI.AddWidget(Ref, player_ui_slot{InputMode := ui_input_mode.All})
                PlayerUI.SetFocus(Ref)
                spawn{WaitForButtons(Player, Agent, Ref)}

    GetOrCreatePlayerRef(Player : player) : StudBrainrotIndex.PinPad_Device =
        if (Ref := PlayerMainRefs[Player]):
            return Ref
        NewRef := StudBrainrotIndex.PinPad_Device{}
        if (set PlayerMainRefs[Player] = NewRef) {}
        return NewRef

    RemoveUI(Player : player, Agent : agent)<suspends> : void =
        if (not Player.IsActive[]):
            return
        if (State := PlayerStates[Agent]):
            set State.IsUIOpen = false
        if (PlayerUI := GetPlayerUI[Player], Ref := PlayerMainRefs[Player]):
            Audio.CloseUI.Play(Agent)
            Sleep(0.5)
            PlayerUI.RemoveWidget(Ref)

    RemoveUIForDisconnect(Player : player, Agent : agent)<suspends> : void =
        if (State := PlayerStates[Agent]):
            set State.IsUIOpen = false
        if (PlayerUI := GetPlayerUI[Player], Ref := PlayerMainRefs[Player]):
            Sleep(0.1)
            PlayerUI.RemoveWidget(Ref)

    #──────────────────────────────
    #  APPEND / DELETE HELPERS
    #──────────────────────────────
    AppendDigit(Agent : agent, Digit : string) : void =
        if (State := PlayerStates[Agent]):
            var Len : int = 0
            for (C : State.CurrentCode):
                set Len = Len + 1
            if (Len >= MaxCodeLength):
                return
            set State.CurrentCode = "{State.CurrentCode}{Digit}"
            set MainRef.PinPadNumbers      = S2M(State.CurrentCode)
            set MainRef.PinPadNumbersColor = color{R:=1.0, G:=1.0, B:=1.0}

    DeleteLastChar(Agent : agent) : void =
        if (State := PlayerStates[Agent]):
            var Len : int = 0
            for (C : State.CurrentCode):
                set Len = Len + 1
            if (Len <= 0):
                set MainRef.PinPadNumbers      = S2M("Nothing to delete!")
                set MainRef.PinPadNumbersColor = color{R:=1.0, G:=0.0, B:=0.0}
                spawn{ResetDisplayAfterDelay(Agent)}
                return
            var Updated : string = ""
            var Idx : int = 0
            for (C : State.CurrentCode):
                if (Idx < Len - 1):
                    set Updated = "{Updated}{C}"
                set Idx = Idx + 1
            set State.CurrentCode = Updated
            set MainRef.PinPadNumbers      = S2M(Updated)
            set MainRef.PinPadNumbersColor = color{R:=1.0, G:=1.0, B:=1.0}

    GetCodeUniqueID(CodeCfg : pin_pad_code_entry) : string =
        if (CodeCfg.CodeID <> ""):
            return CodeCfg.CodeID
        return CodeCfg.CodeText

    IsCodeAlreadyUsed(Player : player, CodeCfg : pin_pad_code_entry) : logic =
        if (not CodeCfg.IsOneUse?):
            return false
        CodeUniqueID := GetCodeUniqueID(CodeCfg)
        if (UsedCodes := PlayerUsedCodeIDs[Player]):
            for (UsedID : UsedCodes):
                if (UsedID = CodeUniqueID):
                    return true
        return false

    MarkCodeAsUsed(Player : player, CodeCfg : pin_pad_code_entry) : void =
        if (not CodeCfg.IsOneUse?):
            return

        CodeUniqueID := GetCodeUniqueID(CodeCfg)
        var UpdatedUsedCodes : []string = array{}
        if (Existing := PlayerUsedCodeIDs[Player]):
            set UpdatedUsedCodes = Existing

        var AlreadyUsed : logic = false
        for (UsedID : UpdatedUsedCodes):
            if (UsedID = CodeUniqueID):
                set AlreadyUsed = true

        if (not AlreadyUsed?):
            set UpdatedUsedCodes += array{CodeUniqueID}
            if (set PlayerUsedCodeIDs[Player] = UpdatedUsedCodes) {}
            TDPersistenceManager.SavePinPadUsedCodes(Player, UpdatedUsedCodes)

    ResolveCharacterRewardData(Reward : pin_pad_reward) : resolved_pin_pad_character_reward =
        Resolved := resolved_pin_pad_character_reward{
            CharacterRarity := Reward.CharacterRarity
            CharacterIncomePerSecond := Reward.CharacterIncomePerSecond
            CharacterImage := Reward.CharacterImage
        }

        if (not Reward.UseFarmManagerCharacterData?):
            return Resolved

        if (FarmManager := FarmManagerRef?):
            for (CropType : FarmManager.GlobalSharedCropPool):
                if (CropType.CropName = Reward.CharacterName):
                    set Resolved.CharacterRarity = GetRarityString(CropType.SeedRarity)
                    set Resolved.CharacterImage = CropType.CharacterImage
                    if (CropType.IncomePerSecond.Length > 0):
                        if (FirstIncomeReward := CropType.IncomePerSecond[0]):
                            set Resolved.CharacterIncomePerSecond = FirstIncomeReward.Amount
                    return Resolved

        return Resolved

    GrantReward(Player : player, Reward : pin_pad_reward) : void =
        if (not Reward.IsEnabled?):
            return

        if (Reward.IsCharacterReward?):
            ResolvedData := ResolveCharacterRewardData(Reward)
            DisplayRarity := if (Reward.CharacterVariant = "None" or Reward.CharacterVariant = "") then ResolvedData.CharacterRarity else Reward.CharacterVariant
            InventoryManagerRef.AddToInventory(
                Player,
                Reward.CharacterName,
                DisplayRarity,
                ResolvedData.CharacterIncomePerSecond,
                ResolvedData.CharacterImage
            )
            NotifyIndexCharacterDiscovered(Player, Reward.CharacterName, Reward.CharacterVariant)

        if (Reward.IsResourceReward?):
            if (Reward.ResourceAmount <> 0):
                EconomyManager.AddCurrency(Player, Reward.ResourceName, Reward.ResourceAmount)
                if (Agent := agent[Player]):
                    SuccessHUD.SetText(S2M("Code reward: +{Reward.ResourceAmount} {Reward.ResourceName}"))
                    SuccessHUD.Show(Agent)
            return

        if (Reward.IsResourceBoostReward?):
            if (Reward.BoostAmount <> 0):
                EconomyManager.AddCurrencyBoost(Player, Reward.BoostResourceName, Reward.BoostAmount)
                if (Agent := agent[Player]):
                    SuccessHUD.SetText(S2M("Code reward: +{Reward.BoostAmount} {Reward.BoostResourceName} boost"))
                    SuccessHUD.Show(Agent)
            return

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

    GrantCodeRewards(Player : player, CodeCfg : pin_pad_code_entry) : void =
        for (Reward : CodeCfg.Rewards):
            GrantReward(Player, Reward)

    TryEnterCode(Player : player, Agent : agent) : void =
        if (State := PlayerStates[Agent]):
            var MatchedCode : ?pin_pad_code_entry = false
            for (CodeCfg : PinCodes):
                if (CodeCfg.IsEnabled?):
                    if (State.CurrentCode = CodeCfg.CodeText):
                        set MatchedCode = option{CodeCfg}

            if (CodeCfg := MatchedCode?):
                CodeAlreadyUsed : logic = IsCodeAlreadyUsed(Player, CodeCfg)
                if (CodeAlreadyUsed?):
                    set MainRef.PinPadNumbers      = S2M("Code already used!")
                    set MainRef.PinPadNumbersColor = color{R:=1.0, G:=0.35, B:=0.35}
                    Audio.Failure.Play(Agent)
                    FailureHUD.SetText(S2M("This code is one-time and was already redeemed."))
                    FailureHUD.Show(Agent)
                    set State.CurrentCode = ""
                    spawn{ResetDisplayAfterDelay(Agent)}
                    return

                set MainRef.PinPadNumbers      = S2M("Access Granted!")
                set MainRef.PinPadNumbersColor = color{R:=0.0, G:=1.0, B:=0.2}
                Audio.Success.Play(Agent)
                CodeCfg.SuccessTrigger.Trigger(Agent)
                CodeCfg.SuccessAccolade.Award(Agent)
                GrantCodeRewards(Player, CodeCfg)
                MarkCodeAsUsed(Player, CodeCfg)
                spawn{CloseAfterSuccess(Player, Agent)}
            else:
                set MainRef.PinPadNumbers      = S2M("Wrong Code!")
                set MainRef.PinPadNumbersColor = color{R:=1.0, G:=0.0, B:=0.0}
                Audio.Failure.Play(Agent)
                set State.CurrentCode = ""
                spawn{ResetDisplayAfterDelay(Agent)}

    ResetDisplayAfterDelay(Agent : agent)<suspends> : void =
        Sleep(1.5)
        if (State := PlayerStates[Agent]):
            if (State.IsUIOpen?):
                set MainRef.PinPadNumbers      = S2M(State.CurrentCode)
                set MainRef.PinPadNumbersColor = color{R:=1.0, G:=1.0, B:=1.0}

    CloseAfterSuccess(Player : player, Agent : agent)<suspends> : void =
        Sleep(1.5)
        spawn{RemoveUI(Player, Agent)}

    #──────────────────────────────
    #  BUTTON LOOP
    #──────────────────────────────
    WaitForButtons(Player : player, Agent : agent, Ref : StudBrainrotIndex.PinPad_Device)<suspends> : void =
        if (not Player.IsActive[]):
            return
        race:
            block:
                Ref.PinPadExitEvent.Await()
                spawn{RemoveUI(Player, Agent)}
            block:
                loop:
                    if (not Player.IsActive[]):
                        return
                    race:
                        block:
                            Ref.ButtonNumber0_Event.Await()
                            if (not Player.IsActive[]): 
                                return
                            set MainRef = Ref
                            AppendDigit(Agent, "0")
                        block:
                            Ref.ButtonNumber1_Event.Await()
                            if (not Player.IsActive[]): 
                                return
                            set MainRef = Ref
                            AppendDigit(Agent, "1")
                        block:
                            Ref.ButtonNumber2_Event.Await()
                            if (not Player.IsActive[]): 
                                return
                            set MainRef = Ref
                            AppendDigit(Agent, "2")
                        block:
                            Ref.ButtonNumber3_Event.Await()
                            if (not Player.IsActive[]): 
                                return
                            set MainRef = Ref
                            AppendDigit(Agent, "3")
                        block:
                            Ref.ButtonNumber4_Event.Await()
                            if (not Player.IsActive[]): 
                                return
                            set MainRef = Ref
                            AppendDigit(Agent, "4")
                        block:
                            Ref.ButtonNumber5_Event.Await()
                            if (not Player.IsActive[]): 
                                return
                            set MainRef = Ref
                            AppendDigit(Agent, "5")
                        block:
                            Ref.ButtonNumber6_Event.Await()
                            if (not Player.IsActive[]): 
                                return
                            set MainRef = Ref
                            AppendDigit(Agent, "6")
                        block:
                            Ref.ButtonNumber7_Event.Await()
                            if (not Player.IsActive[]): 
                                return
                            set MainRef = Ref
                            AppendDigit(Agent, "7")
                        block:
                            Ref.ButtonNumber8_Event.Await()
                            if (not Player.IsActive[]): 
                                return
                            set MainRef = Ref
                            AppendDigit(Agent, "8")
                        block:
                            Ref.ButtonNumber9_Event.Await()
                            if (not Player.IsActive[]): 
                                return
                            set MainRef = Ref
                            AppendDigit(Agent, "9")
                        block:
                            Ref.ButtonDelete_Event.Await()
                            if (not Player.IsActive[]): 
                                return
                            set MainRef = Ref
                            DeleteLastChar(Agent)
                        block:
                            Ref.ButtonEnter_Event.Await()
                            if (not Player.IsActive[]): 
                                return
                            set MainRef = Ref
                            TryEnterCode(Player, Agent)
