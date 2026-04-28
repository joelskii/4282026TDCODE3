using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Assets }
using { /Verse.org/Colors }

tower_shop_slot_config := class<concrete>:
    @editable DefenderIndex       : int     = 0
    @editable DefenderName        : string  = "Defender"
    @editable DefenderDescription : string  = ""
    @editable ShowDescription     : logic   = true
    @editable ShowPrice           : logic   = true
    @editable AvailableImage      : texture = UIStuff.CannonTowerPurchase # your actual default texture
    @editable SoldOutImage        : texture = UIStuff.CannonTowerSoldOut

tower_shop_audio_config := class<concrete>:
    @editable OpenUI          : audio_player_device = audio_player_device{}
    @editable CloseUI         : audio_player_device = audio_player_device{}
    @editable PurchaseSuccess : audio_player_device = audio_player_device{}
    @editable PurchaseFail    : audio_player_device = audio_player_device{}

defender_shop_ui_manager := class(creative_device):

    var PlayerMainRefs : [player]UIStuff.TowersUI = map{}
    var PlayerUIOpen : [player]logic = map{}

    @editable
    TowerDefenseController : tower_defense_controller = tower_defense_controller{}

    @editable
    SlotConfigs : []tower_shop_slot_config = array{}

    @editable
    OpenShopTrigger : trigger_device = trigger_device{}
    @editable
    CloseShopTrigger : trigger_device = trigger_device{}

    @editable
    Audio : tower_shop_audio_config = tower_shop_audio_config{}

    var IsUIOpen : logic = false

    OnBegin<override>()<suspends> : void =
        OpenShopTrigger.TriggeredEvent.Subscribe(OnOpenTriggered)
        CloseShopTrigger.TriggeredEvent.Subscribe(OnCloseTriggered)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)

    OnPlayerRemoved(Player : player) : void =
        spawn{CleanupPlayerOnLeave(Player)}

    CleanupPlayerOnLeave(Player : player)<suspends> : void =
        if (Ref := PlayerMainRefs[Player], PlayerUI := GetPlayerUI[Player]):
            PlayerUI.RemoveWidget(Ref)

        var NewRefs : [player]UIStuff.TowersUI = map{}
        for (K -> V : PlayerMainRefs, K <> Player):
            if (set NewRefs[K] = V) {}
        set PlayerMainRefs = NewRefs

        var NewOpenMap : [player]logic = map{}
        for (K -> V : PlayerUIOpen, K <> Player):
            if (set NewOpenMap[K] = V) {}
        set PlayerUIOpen = NewOpenMap

    OnOpenTriggered(MaybeAgent : ?agent) : void =
        if (Agent := MaybeAgent?, Player := player[Agent]):
            if (not Player.IsActive[]):
                return
            ShowUI(Player)

    OnCloseTriggered(MaybeAgent : ?agent) : void =
        if (Agent := MaybeAgent?, Player := player[Agent]):
            if (not Player.IsActive[]):
                return
            spawn{RemoveUI(Player)}

    ShowUI(Player : player) : void =
        if (not Player.IsActive[]):
            return
        if (Open := PlayerUIOpen[Player], Open?):
            return
        if (PlayerUI := GetPlayerUI[Player], Agent := agent[Player]):
            Ref := GetOrCreatePlayerRef(Player)
            if (set PlayerUIOpen[Player] = true) {}
            Audio.OpenUI.Play(Agent)
            set Ref.OpeningAnim = false
            set Ref.ExitButtonText = S2M("EXIT")
            RefreshAllSlotsForRef(Agent, Ref)
            PlayerUI.AddWidget(Ref, player_ui_slot{InputMode := ui_input_mode.All})
            PlayerUI.SetFocus(Ref)
            spawn{WaitForButtons(Player, Ref)}

    GetOrCreatePlayerRef(Player : player) : UIStuff.TowersUI =
        if (Ref := PlayerMainRefs[Player]):
            return Ref
        NewRef := UIStuff.TowersUI{}
        if (set PlayerMainRefs[Player] = NewRef) {}
        return NewRef

    RefreshAllSlotsForRef(Agent : agent, Ref : UIStuff.TowersUI) : void =
        RefreshAllSlots(Agent, Ref)

    RemoveUI(Player : player)<suspends> : void =
        if (not Player.IsActive[]):
            return
        if (set PlayerUIOpen[Player] = false) {}
        if (Ref := PlayerMainRefs[Player], PlayerUI := GetPlayerUI[Player], Agent := agent[Player]):
            Audio.CloseUI.Play(Agent)
            set Ref.OpeningAnim = true
            Sleep(0.5)
            PlayerUI.RemoveWidget(Ref)


    # Single combined refresh — handles name, desc, price, image, AND counter all at once
    # This prevents the double-write conflict between PopulateSlot and RefreshSlotCounter

    RefreshAllSlots(Agent : agent, Ref : UIStuff.TowersUI) : void =
        RefreshSlot(Agent, Ref, 0)
        RefreshSlot(Agent, Ref, 1)
        RefreshSlot(Agent, Ref, 2)
        RefreshSlot(Agent, Ref, 3)

    GetCurrentPurchaseCount(State : player_state, DefenderIndex : int) : int =
        var CurrentCount : int = 0
        if (Stored := State.DefenderPurchaseCounts[DefenderIndex]):
            set CurrentCount = Stored
        return CurrentCount

    GetCurrentPurchaseLimit(State : player_state, DefenderIndex : int) : int =
        # Limit = -1 means unlimited
        var Limit : int = -1
        var TotalPurchased : int = 0
        for (Idx -> Count : State.DefenderPurchaseCounts):
            set TotalPurchased += Count

        if (State.GlobalDefenderPurchaseLimit > 0):
            set Limit = State.GlobalDefenderPurchaseLimit
        else:
            if (PerDefLimit := State.DefenderPurchaseLimits[DefenderIndex]):
                set Limit = PerDefLimit

        return Limit

    GetCurrentPurchaseCountForLimit(State : player_state, DefenderIndex : int, Limit : int) : int =
        if (Limit = State.GlobalDefenderPurchaseLimit, State.GlobalDefenderPurchaseLimit > 0):
            var TotalPurchased : int = 0
            for (Idx -> Count : State.DefenderPurchaseCounts):
                set TotalPurchased += Count
            return TotalPurchased
        return GetCurrentPurchaseCount(State, DefenderIndex)

    RefreshSlot(Agent : agent, Ref : UIStuff.TowersUI, SlotIdx : int) : void =
        if (SlotIdx >= SlotConfigs.Length):
            return
        if (Slot := SlotConfigs[SlotIdx]):

            # ── Price from defender config ──
            var PriceStr : string = "$0"
            if (State := TowerDefenseController.States[Agent]):
                if (Slot.DefenderIndex >= 0, Slot.DefenderIndex < State.Config.Defenders.Length):
                    if (Defender := State.Config.Defenders[Slot.DefenderIndex]):
                        set PriceStr = "${Defender.ShopSettings.PurchaseCost}"

            # ── Counter + sold out logic ──
            var CurrentCount : int = 0
            var Limit : int = -1
            if (State := TowerDefenseController.States[Agent]):
                set Limit = GetCurrentPurchaseLimit(State, Slot.DefenderIndex)
                set CurrentCount = GetCurrentPurchaseCountForLimit(State, Slot.DefenderIndex, Limit)

            Remaining := Limit - CurrentCount
            var SoldOut : logic = false
            if (Limit >= 0, Remaining <= 0):
                set SoldOut = true

            var CounterStr : string = "{Remaining}/{Limit}"
            if (Limit < 0):
                set CounterStr = ""   # no counter shown if no limit
            if (SoldOut?):
                set CounterStr = "Sold Out"

            # ── Desc and price strings ──
            var DescStr : string = ""
            if (Slot.ShowDescription?):
                set DescStr = Slot.DefenderDescription

            var FinalPriceStr : string = ""
            if (Slot.ShowPrice?):
                set FinalPriceStr = PriceStr

            # ── Choose image ──
            var FinalImage : texture = Slot.AvailableImage
            if (SoldOut?):
                set FinalImage = Slot.SoldOutImage

            # ── Write all fields for this slot ──
            if (SlotIdx = 0):
                set Ref.TowerSlotName1        = S2M(Slot.DefenderName)
                set Ref.TowerSlotDescription1 = S2M(DescStr)
                set Ref.TowerSlotPrice1       = S2M(FinalPriceStr)
                set Ref.TowerSlotCount1       = S2M(CounterStr)
                if (SoldOut?):
                    set Ref.TowerSlotImage1 = Slot.SoldOutImage
                else:
                    set Ref.TowerSlotImage1 = Slot.AvailableImage
            else if (SlotIdx = 1):
                set Ref.TowerSlotName2        = S2M(Slot.DefenderName)
                set Ref.TowerSlotDescription2 = S2M(DescStr)
                set Ref.TowerSlotPrice2       = S2M(FinalPriceStr)
                set Ref.TowerSlotCount2       = S2M(CounterStr)
                if (SoldOut?):
                    set Ref.TowerSlotImage2 = Slot.SoldOutImage
                else:
                    set Ref.TowerSlotImage2 = Slot.AvailableImage
            else if (SlotIdx = 2):
                set Ref.TowerSlotName3        = S2M(Slot.DefenderName)
                set Ref.TowerSlotDescription3 = S2M(DescStr)
                set Ref.TowerSlotPrice3       = S2M(FinalPriceStr)
                set Ref.TowerSlotCount3       = S2M(CounterStr)
                if (SoldOut?):
                    set Ref.TowerSlotImage3 = Slot.SoldOutImage
                else:
                    set Ref.TowerSlotImage3 = Slot.AvailableImage
            else if (SlotIdx = 3):
                set Ref.TowerSlotName4        = S2M(Slot.DefenderName)
                set Ref.TowerSlotDescription4 = S2M(DescStr)
                set Ref.TowerSlotPrice4       = S2M(FinalPriceStr)
                set Ref.TowerSlotCount4       = S2M(CounterStr)
                if (SoldOut?):
                    set Ref.TowerSlotImage4 = Slot.SoldOutImage
                else:
                    set Ref.TowerSlotImage4 = Slot.AvailableImage


    WaitForButtons(Player : player, Ref : UIStuff.TowersUI)<suspends> : void =
        if (not Player.IsActive[]):
            return
        race:
            block:
                Ref.ExitButton.Await()
                spawn{RemoveUI(Player)}
            block:
                loop:
                    if (not Player.IsActive[]):
                        return
                    race:
                        block:
                            Ref.TowerSlotButton1.Await()
                            if (not Player.IsActive[]):
                                return
                            if (Agent := agent[Player]):
                                PurchaseDefender(Player, Agent, 0, Ref)
                        block:
                            Ref.TowerSlotButton2.Await()
                            if (not Player.IsActive[]):
                                return
                            if (Agent := agent[Player]):
                                PurchaseDefender(Player, Agent, 1, Ref)
                        block:
                            Ref.TowerSlotButton3.Await()
                            if (not Player.IsActive[]):
                                return
                            if (Agent := agent[Player]):
                                PurchaseDefender(Player, Agent, 2, Ref)
                        block:
                            Ref.TowerSlotButton4.Await()
                            if (not Player.IsActive[]):
                                return
                            if (Agent := agent[Player]):
                                PurchaseDefender(Player, Agent, 3, Ref)

    PurchaseDefender(Player : player, Agent : agent, SlotIdx : int, Ref : UIStuff.TowersUI) : void =
        if (not Player.IsActive[]):
            return
        if (State := TowerDefenseController.States[Agent]):
            if (SlotIdx >= 0, SlotIdx < SlotConfigs.Length):
                if (Slot := SlotConfigs[SlotIdx]):

                    PerDefCount := GetCurrentPurchaseCount(State, Slot.DefenderIndex)
                    Limit := GetCurrentPurchaseLimit(State, Slot.DefenderIndex)
                    CountForLimit := GetCurrentPurchaseCountForLimit(State, Slot.DefenderIndex, Limit)

                    if (Limit >= 0, CountForLimit >= Limit):
                        Audio.PurchaseFail.Play(Agent)
                        set Ref.ExtraMessage = S2M("Limit Reached!")
                        set Ref.ExtraTextColor = color{R:=1.0, G:=0.0, B:=0.0}
                        set Ref.ExtraOpeningAnim = false
                        spawn{ResetExtraMessage(Ref)}
                        return

                    if (Slot.DefenderIndex >= 0, Slot.DefenderIndex < State.Config.Defenders.Length):
                        if (Defender := State.Config.Defenders[Slot.DefenderIndex]):

                            CurrentCurrency := TowerDefenseController.EconomyManager.GetCurrencyAmount(Player, Defender.ShopSettings.CurrencyType)
                            if (CurrentCurrency < Defender.ShopSettings.PurchaseCost):
                                Audio.PurchaseFail.Play(Agent)
                                set Ref.ExtraMessage = S2M("Not Enough Currency!")
                                set Ref.ExtraTextColor = color{R:=1.0, G:=0.0, B:=0.0}
                                set Ref.ExtraOpeningAnim = false
                                spawn{ResetExtraMessage(Ref)}
                                return

                            TowerDefenseController.EconomyManager.AddCurrency(Player, Defender.ShopSettings.CurrencyType, -Defender.ShopSettings.PurchaseCost)

                            if (set State.DefenderPurchaseCounts[Slot.DefenderIndex] = PerDefCount + 1) {}
                            TowerDefenseController.TDPersistenceManager.UpdateDefenderPurchaseCount(Player, Slot.DefenderIndex, PerDefCount + 1)

                            if (Inv := TowerDefenseController.CharacterInventory?):
                                var DmgInt : int = 0
                                if (D := Floor[Defender.CombatSettings.Damage]):
                                    set DmgInt = D
                                Inv.AddTowerToInventory(Player, Defender.DefenderName, "Tower", DmgInt, Defender.DefenderImage)

                            Audio.PurchaseSuccess.Play(Agent)
                            set Ref.ExtraMessage = S2M("Purchase Successful!")
                            set Ref.ExtraTextColor = color{R:=0.0, G:=1.0, B:=0.0}
                            set Ref.ExtraOpeningAnim = false
                            spawn{ResetExtraMessage(Ref)}

                            RefreshAllSlotsForRef(Agent, Ref)

    ResetExtraMessage(Ref : UIStuff.TowersUI)<suspends> : void =
        Sleep(1.5)
        set Ref.ExtraOpeningAnim = true
