using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Assets }
using { /Verse.org/Colors }
using { /Verse.org/Random }

#──────────────────────────────────────────────────────────────
#  RARITY ENUM  (mirrors crop_rarity in farm manager)
#──────────────────────────────────────────────────────────────
seed_rarity := enum:
    Common
    Rare
    Epic
    Legendary
    Mythic
    BrainrotGod
    Secret
    OG

GetRarityString(Rarity : seed_rarity) : string =
    if (Rarity = seed_rarity.Common):
        return "Common"
    else if (Rarity = seed_rarity.Rare):
        return "Rare"
    else if (Rarity = seed_rarity.Epic):
        return "Epic"
    else if (Rarity = seed_rarity.Legendary):
        return "Legendary"
    else if (Rarity = seed_rarity.Mythic):
        return "Mythic"
    else if (Rarity = seed_rarity.BrainrotGod):
        return "Brainrot God"
    else if (Rarity = seed_rarity.Secret):
        return "Secret"
    else:
        return "OG"

GetRarityColor(Rarity : seed_rarity) : color =
    if (Rarity = seed_rarity.Common):
        return color{R:=0.1, G:=0.8, B:=0.1}
    else if (Rarity = seed_rarity.Rare):
        return color{R:=0.1, G:=0.3, B:=1.0}
    else if (Rarity = seed_rarity.Epic):
        return color{R:=0.6, G:=0.0, B:=1.0}
    else if (Rarity = seed_rarity.Legendary):
        return color{R:=1.0, G:=0.75, B:=0.0}
    else if (Rarity = seed_rarity.Mythic):
        return color{R:=1.0, G:=0.3, B:=0.0}
    else if (Rarity = seed_rarity.BrainrotGod):
        return color{R:=1.0, G:=0.0, B:=0.5}
    else if (Rarity = seed_rarity.Secret):
        return color{R:=0.9, G:=0.9, B:=0.9}
    else:
        return color{R:=0.76, G:=0.6, B:=0.42}

IsRainbowRarity(Rarity : seed_rarity) : logic =
    if (Rarity = seed_rarity.BrainrotGod):
        return true
    return false

#──────────────────────────────────────────────────────────────
#  RARITY WEIGHT CONFIG
#──────────────────────────────────────────────────────────────
seed_rarity_weight_config := class<concrete>:
    @editable WeightCommon      : int = 40
    @editable WeightRare        : int = 25
    @editable WeightEpic        : int = 15
    @editable WeightLegendary   : int = 10
    @editable WeightMythic      : int = 5
    @editable WeightBrainrotGod : int = 3
    @editable WeightSecret      : int = 1
    @editable WeightOG          : int = 1

    @editable StockMinCommon      : int = 5
    @editable StockMaxCommon      : int = 10
    @editable StockMinRare        : int = 3
    @editable StockMaxRare        : int = 7
    @editable StockMinEpic        : int = 2
    @editable StockMaxEpic        : int = 5
    @editable StockMinLegendary   : int = 1
    @editable StockMaxLegendary   : int = 3
    @editable StockMinMythic      : int = 1
    @editable StockMaxMythic      : int = 2
    @editable StockMinBrainrotGod : int = 1
    @editable StockMaxBrainrotGod : int = 1
    @editable StockMinSecret      : int = 1
    @editable StockMaxSecret      : int = 1
    @editable StockMinOG          : int = 1
    @editable StockMaxOG          : int = 2

#──────────────────────────────────────────────────────────────
#  PER-SLOT CONFIG  (up to 8 slots total, shown 2 per page)
#──────────────────────────────────────────────────────────────
seed_shop_slot_config := class<concrete>:
    @editable SeedName             : string         = "Mystery Seed"
    @editable SeedCurrencyName     : string         = "CarrotSeed"
    @editable Rarity               : seed_rarity    = seed_rarity.Common
    @editable RandomRarity         : logic          = false
    @editable BlacklistedRarities  : []seed_rarity  = array{}
    # Fixed price: MinPrice = MaxPrice. Market: MinPrice < MaxPrice, rolls each reset.
    @editable MinPrice             : int            = 25
    @editable MaxPrice             : int            = 25
    @editable SeedImage            : texture        = UIStuff.Random

#──────────────────────────────────────────────────────────────
#  AUDIO CONFIG
#──────────────────────────────────────────────────────────────
seed_shop_audio_config := class<concrete>:
    @editable OpenUI          : audio_player_device = audio_player_device{}
    @editable CloseUI         : audio_player_device = audio_player_device{}
    @editable PurchaseSuccess : audio_player_device = audio_player_device{}
    @editable PurchaseFail    : audio_player_device = audio_player_device{}
    @editable ShopReset       : audio_player_device = audio_player_device{}

#──────────────────────────────────────────────────────────────
#  PER-PLAYER RUNTIME STATE
#──────────────────────────────────────────────────────────────
seed_shop_player_state := class:
    var SlotStock    : []int  = array{0, 0, 0, 0, 0, 0, 0, 0}
    var CurrentPrice : []int  = array{0, 0, 0, 0, 0, 0, 0, 0}
    var IsUIOpen     : logic  = false
    var CurrentPage  : int    = 0   # 0-based page index

#──────────────────────────────────────────────────────────────
#  MAIN MANAGER
#──────────────────────────────────────────────────────────────
seed_shop_ui_manager := class(creative_device):

    # 2-slot paged UI
    var MainRef : UIStuff.SeedShopUI2 = UIStuff.SeedShopUI2{}
    var PlayerMainRefs : [player]UIStuff.SeedShopUI2 = map{}


    @editable
    EconomyManager : economy_manager = economy_manager{}

    @editable
    GoldCurrencyName : string = "Gold"

    @editable
    OpenShopTrigger  : trigger_device = trigger_device{}
    @editable
    CloseShopTrigger : trigger_device = trigger_device{}

    @editable
    Audio : seed_shop_audio_config = seed_shop_audio_config{}

    @editable SeedPurchaseAccoladeCommon : accolades_device = accolades_device{}
    @editable SeedPurchaseAccoladeRare : accolades_device = accolades_device{}
    @editable SeedPurchaseAccoladeEpic : accolades_device = accolades_device{}
    @editable SeedPurchaseAccoladeLegendary : accolades_device = accolades_device{}
    @editable SeedPurchaseAccoladeMythic : accolades_device = accolades_device{}
    @editable SeedPurchaseAccoladeBrainrotGod : accolades_device = accolades_device{}
    @editable SeedPurchaseAccoladeSecret : accolades_device = accolades_device{}
    @editable SeedPurchaseAccoladeOG : accolades_device = accolades_device{}

    @editable
    RarityWeights : seed_rarity_weight_config = seed_rarity_weight_config{}

    # Up to 8 slots. Pages show 2 at a time.
    # Page 0 = slots 0-1, Page 1 = slots 2-3, Page 2 = slots 4-5, Page 3 = slots 6-7.
    @editable SlotConfigs : []seed_shop_slot_config = array{}

    @editable ResetIntervalMinutes : float = 5.0
    @editable TimerHUDMessage : hud_message_device = hud_message_device{}
    @editable EnableTimerHUDUpdates : logic = true

    var PlayerStates : [agent]seed_shop_player_state = map{}
    var SecondsRemaining : float = 0.0
    var LastBroadcastSecond : int = -1

    SlotsPerPage : int = 2

    OnBegin<override>()<suspends> : void =
        set SecondsRemaining = ResetIntervalMinutes * 60.0
        OpenShopTrigger.TriggeredEvent.Subscribe(OnOpenTriggered)
        CloseShopTrigger.TriggeredEvent.Subscribe(OnCloseTriggered)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)
        spawn{RunResetTimer()}

    OnPlayerRemoved(Player : player) : void =
        var LeavingAgent : ?agent = false
        if (A := agent[Player]):
            set LeavingAgent = option{A}
        if (A := LeavingAgent?):
            spawn{RemoveUIForDisconnect(Player, A)}

            var NewStates : [agent]seed_shop_player_state = map{}
            for (K -> V : PlayerStates, K <> A):
                if (set NewStates[K] = V) {}
            set PlayerStates = NewStates

        var NewRefs : [player]UIStuff.SeedShopUI2 = map{}
        for (K -> V : PlayerMainRefs, K <> Player):
            if (set NewRefs[K] = V) {}
        set PlayerMainRefs = NewRefs

    #──────────────────────────────
    #  PAGE HELPERS
    #──────────────────────────────

    GetTotalPages() : int =
        Total := SlotConfigs.Length
        if (Total <= 0):
            return 1
        var Pages : int = 1
        if (P := Floor((Total + SlotsPerPage - 1) / SlotsPerPage)):
            set Pages = P
        if (Pages < 1):
            return 1
        return Pages

    GetSlotIndex(Page : int, LocalSlot : int) : int =
        return (Page * SlotsPerPage) + LocalSlot

    #──────────────────────────────
    #  TIMER LOOP
    #──────────────────────────────
    RunResetTimer()<suspends> : void =
        loop:
            Sleep(1.0)
            if (SecondsRemaining > 0.0):
                set SecondsRemaining = SecondsRemaining - 1.0
                MaybeBroadcastTimerUpdate()
            if (SecondsRemaining <= 0.0):
                ResetShopForAllPlayers()
                set SecondsRemaining = ResetIntervalMinutes * 60.0
                set LastBroadcastSecond = -1
                BroadcastToAllPlayers("🌱 Seed shop updated! New stock is live.")

    ResetShopForAllPlayers() : void =
        for (Agent -> State : PlayerStates):
            RollNewStock(Agent, State)
        Audio.ShopReset.Play()
        for (Agent -> State : PlayerStates):
            if (State.IsUIOpen?):
                if (Player := player[Agent]):
                    RefreshCurrentPage(Agent)
                    RefreshTimer()

    MaybeBroadcastTimerUpdate() : void =
        if (EnableTimerHUDUpdates = false):
            return
        if (Secs := Floor[SecondsRemaining]):
            if (Secs = LastBroadcastSecond):
                return
            var IsMinuteMark : logic = false
            if (Mins := Floor(Secs / 60)):
                if ((Mins * 60) = Secs):
                    set IsMinuteMark = true
            if (IsMinuteMark? or Secs = 30 or Secs = 10 or Secs <= 5):
                set LastBroadcastSecond = Secs
                var MinutesLeft : int = 0
                if (M := Floor(Secs / 60)):
                    set MinutesLeft = M
                SecondsLeft := Secs - (MinutesLeft * 60)
                var TimerText : string = "🌱 Seed shop refresh in {MinutesLeft}m {SecondsLeft}s"
                BroadcastToAllPlayers(TimerText)

    BroadcastToAllPlayers(Text:string) : void =
        if (EnableTimerHUDUpdates = false):
            return
        TimerHUDMessage.SetText(S2M(Text))
        for (Plr : GetPlayspace().GetPlayers()):
            TimerHUDMessage.Show(Plr)

    RollNewStock(Agent : agent, State : seed_shop_player_state) : void =
        var Idx : int = 0
        loop:
            if (Idx >= 8):
                break
            var Stock : int = 0
            var Price : int = 0
            if (Idx < SlotConfigs.Length):
                if (Cfg := SlotConfigs[Idx]):
                    Appears := RollRarityAppears(Cfg.Rarity)
                    if (Appears?):
                        set Stock = RollStockAmount(Cfg.Rarity)
                    if (Cfg.MaxPrice > Cfg.MinPrice):
                        set Price = GetRandomInt(Cfg.MinPrice, Cfg.MaxPrice)
                    else:
                        set Price = Cfg.MinPrice
            if (Idx < State.SlotStock.Length):
                if (set State.SlotStock[Idx] = Stock) {}
            if (Idx < State.CurrentPrice.Length):
                if (set State.CurrentPrice[Idx] = Price) {}
            set Idx = Idx + 1

    RollRarityAppears(Rarity : seed_rarity) : logic =
        Roll := GetRandomInt(1, 100)
        var Threshold : int = 100
        if (Rarity = seed_rarity.Common):
            set Threshold = 100
        else if (Rarity = seed_rarity.Rare):
            set Threshold = 75
        else if (Rarity = seed_rarity.Epic):
            set Threshold = 50
        else if (Rarity = seed_rarity.Legendary):
            set Threshold = 20
        else if (Rarity = seed_rarity.Mythic):
            set Threshold = 10
        else if (Rarity = seed_rarity.BrainrotGod):
            set Threshold = 4
        else if (Rarity = seed_rarity.Secret):
            set Threshold = 3
        else:
            set Threshold = 2
        if (Roll <= Threshold):
            return true
        return false

    RollStockAmount(Rarity : seed_rarity) : int =
        if (Rarity = seed_rarity.Common):
            return GetRandomInt(RarityWeights.StockMinCommon, RarityWeights.StockMaxCommon)
        else if (Rarity = seed_rarity.Rare):
            return GetRandomInt(RarityWeights.StockMinRare, RarityWeights.StockMaxRare)
        else if (Rarity = seed_rarity.Epic):
            return GetRandomInt(RarityWeights.StockMinEpic, RarityWeights.StockMaxEpic)
        else if (Rarity = seed_rarity.Legendary):
            return GetRandomInt(RarityWeights.StockMinLegendary, RarityWeights.StockMaxLegendary)
        else if (Rarity = seed_rarity.Mythic):
            return GetRandomInt(RarityWeights.StockMinMythic, RarityWeights.StockMaxMythic)
        else if (Rarity = seed_rarity.BrainrotGod):
            return GetRandomInt(RarityWeights.StockMinBrainrotGod, RarityWeights.StockMaxBrainrotGod)
        else if (Rarity = seed_rarity.Secret):
            return GetRandomInt(RarityWeights.StockMinSecret, RarityWeights.StockMaxSecret)
        else:
            return GetRandomInt(RarityWeights.StockMinOG, RarityWeights.StockMaxOG)

    IsBlacklisted(Rarity : seed_rarity, Blacklist : []seed_rarity) : logic =
        for (B : Blacklist):
            if (B = Rarity):
                return true
        return false

    AwardSeedPurchaseAccolade(Agent : agent, Rarity : seed_rarity) : void =
        if (Rarity = seed_rarity.Common):
            SeedPurchaseAccoladeCommon.Award(Agent)
        else if (Rarity = seed_rarity.Rare):
            SeedPurchaseAccoladeRare.Award(Agent)
        else if (Rarity = seed_rarity.Epic):
            SeedPurchaseAccoladeEpic.Award(Agent)
        else if (Rarity = seed_rarity.Legendary):
            SeedPurchaseAccoladeLegendary.Award(Agent)
        else if (Rarity = seed_rarity.Mythic):
            SeedPurchaseAccoladeMythic.Award(Agent)
        else if (Rarity = seed_rarity.BrainrotGod):
            SeedPurchaseAccoladeBrainrotGod.Award(Agent)
        else if (Rarity = seed_rarity.Secret):
            SeedPurchaseAccoladeSecret.Award(Agent)
        else:
            SeedPurchaseAccoladeOG.Award(Agent)

    RollWeightedRarity(Blacklist : []seed_rarity) : seed_rarity =
        NotCommon      := IsBlacklisted(seed_rarity.Common,      Blacklist)
        NotRare        := IsBlacklisted(seed_rarity.Rare,        Blacklist)
        NotEpic        := IsBlacklisted(seed_rarity.Epic,        Blacklist)
        NotLegendary   := IsBlacklisted(seed_rarity.Legendary,   Blacklist)
        NotMythic      := IsBlacklisted(seed_rarity.Mythic,      Blacklist)
        NotBrainrotGod := IsBlacklisted(seed_rarity.BrainrotGod, Blacklist)
        NotSecret      := IsBlacklisted(seed_rarity.Secret,      Blacklist)
        NotOG          := IsBlacklisted(seed_rarity.OG,          Blacklist)

        var Total : int = 0
        if (not NotCommon?):
            set Total = Total + RarityWeights.WeightCommon
        if (not NotRare?):
            set Total = Total + RarityWeights.WeightRare
        if (not NotEpic?):
            set Total = Total + RarityWeights.WeightEpic
        if (not NotLegendary?):
            set Total = Total + RarityWeights.WeightLegendary
        if (not NotMythic?):
            set Total = Total + RarityWeights.WeightMythic
        if (not NotBrainrotGod?):
            set Total = Total + RarityWeights.WeightBrainrotGod
        if (not NotSecret?):
            set Total = Total + RarityWeights.WeightSecret
        if (not NotOG?):
            set Total = Total + RarityWeights.WeightOG

        if (Total <= 0):
            return seed_rarity.Common
        Roll := GetRandomInt(1, Total)
        var Cumulative : int = 0
        if (not NotCommon?):
            set Cumulative = Cumulative + RarityWeights.WeightCommon
            if (Roll <= Cumulative):
                return seed_rarity.Common
        if (not NotRare?):
            set Cumulative = Cumulative + RarityWeights.WeightRare
            if (Roll <= Cumulative):
                return seed_rarity.Rare
        if (not NotEpic?):
            set Cumulative = Cumulative + RarityWeights.WeightEpic
            if (Roll <= Cumulative):
                return seed_rarity.Epic
        if (not NotLegendary?):
            set Cumulative = Cumulative + RarityWeights.WeightLegendary
            if (Roll <= Cumulative):
                return seed_rarity.Legendary
        if (not NotMythic?):
            set Cumulative = Cumulative + RarityWeights.WeightMythic
            if (Roll <= Cumulative):
                return seed_rarity.Mythic
        if (not NotBrainrotGod?):
            set Cumulative = Cumulative + RarityWeights.WeightBrainrotGod
            if (Roll <= Cumulative):
                return seed_rarity.BrainrotGod
        if (not NotSecret?):
            set Cumulative = Cumulative + RarityWeights.WeightSecret
            if (Roll <= Cumulative):
                return seed_rarity.Secret
        return seed_rarity.OG

    #──────────────────────────────
    #  OPEN / CLOSE
    #──────────────────────────────
    OnOpenTriggered(MaybeAgent : ?agent) : void =
        if (Agent := MaybeAgent?, Player := player[Agent]):
            if (not Player.IsActive[]):
                return
            EnsurePlayerState(Agent)
            ShowUI(Player, Agent)

    OnCloseTriggered(MaybeAgent : ?agent) : void =
        if (Agent := MaybeAgent?, Player := player[Agent]):
            if (not Player.IsActive[]):
                return
            spawn{RemoveUI(Player, Agent)}

    EnsurePlayerState(Agent : agent) : void =
        if (not PlayerStates[Agent]):
            NewState := seed_shop_player_state{}
            RollNewStock(Agent, NewState)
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
                set State.CurrentPage = 0
                Audio.OpenUI.Play(Agent)
                set Ref.SeedShopOpeningAnim = false
                set Ref.ExitButtonSeedShopText = S2M("X")
                set MainRef = Ref
                RefreshCurrentPage(Agent)
                RefreshTimer()
                PlayerUI.AddWidget(Ref, player_ui_slot{InputMode := ui_input_mode.All})
                PlayerUI.SetFocus(Ref)
                spawn{WaitForButtons(Player, Agent, Ref)}
                spawn{LiveTimerTick(State)}

    GetOrCreatePlayerRef(Player : player) : UIStuff.SeedShopUI2 =
        if (Ref := PlayerMainRefs[Player]):
            return Ref
        NewRef := UIStuff.SeedShopUI2{}
        if (set PlayerMainRefs[Player] = NewRef) {}
        return NewRef

    RemoveUI(Player : player, Agent : agent)<suspends> : void =
        if (not Player.IsActive[]):
            return
        if (State := PlayerStates[Agent]):
            set State.IsUIOpen = false
        if (PlayerUI := GetPlayerUI[Player], Ref := PlayerMainRefs[Player]):
            Audio.CloseUI.Play(Agent)
            set Ref.SeedShopOpeningAnim = true
            Sleep(0.5)
            PlayerUI.RemoveWidget(Ref)

    RemoveUIForDisconnect(Player : player, Agent : agent)<suspends> : void =
        if (State := PlayerStates[Agent]):
            set State.IsUIOpen = false
        if (PlayerUI := GetPlayerUI[Player], Ref := PlayerMainRefs[Player]):
            set Ref.SeedShopOpeningAnim = true
            Sleep(0.1)
            PlayerUI.RemoveWidget(Ref)


    LiveTimerTick(State : seed_shop_player_state)<suspends> : void =
        loop:
            if (not State.IsUIOpen?):
                break
            Sleep(1.0)
            if (not State.IsUIOpen?):
                break
            RefreshTimer()

    #──────────────────────────────
    #  PAGE REFRESH
    #──────────────────────────────

    # Repopulates the 2 visible slots for the player's current page
    # and updates the page counter text (e.g. "1/4")
    RefreshCurrentPage(Agent : agent) : void =
        if (State := PlayerStates[Agent]):
            Page := State.CurrentPage
            TotalPages := GetTotalPages()
            DisplayPage := Page + 1
            set MainRef.SeedShopPageText = S2M("{DisplayPage}/{TotalPages}")
            RefreshVisibleSlot(Agent, 0, GetSlotIndex(Page, 0))
            RefreshVisibleSlot(Agent, 1, GetSlotIndex(Page, 1))

    # Populates one of the 2 visible UI slots using a global slot index.
    # If the global index is out of range (odd-count last page), writes blank.
    RefreshVisibleSlot(Agent : agent, VisualSlot : int, GlobalSlotIdx : int) : void =
        if (GlobalSlotIdx >= SlotConfigs.Length):
            WriteBlankSlot(VisualSlot)
            return
        if (Cfg := SlotConfigs[GlobalSlotIdx]):
            var Stock : int = 0
            if (State := PlayerStates[Agent]):
                if (GlobalSlotIdx < State.SlotStock.Length):
                    if (S := State.SlotStock[GlobalSlotIdx]):
                        set Stock = S

            var SoldOut : logic = false
            if (Stock <= 0):
                set SoldOut = true

            var RarityStr : string = GetRarityString(Cfg.Rarity)
            var RarityCol : color  = GetRarityColor(Cfg.Rarity)
            var IsRainbow : logic  = IsRainbowRarity(Cfg.Rarity)
            if (Cfg.RandomRarity?):
                set RarityStr = "???"
                set RarityCol = color{R:=1.0, G:=1.0, B:=1.0}
                set IsRainbow = false

            StockStr := "x{Stock} Stock"

            var ActivePrice : int = Cfg.MinPrice
            if (State := PlayerStates[Agent]):
                if (GlobalSlotIdx < State.CurrentPrice.Length):
                    if (P := State.CurrentPrice[GlobalSlotIdx]):
                        set ActivePrice = P
            var PriceStr   : string = "${EconomyManager.FormatNumberIntWithSuffix(ActivePrice)}"
            var PriceColor : color  = color{R:=0.0, G:=0.9, B:=0.2}
            if (SoldOut?):
                set PriceStr   = "0 STOCK"
                set PriceColor = color{R:=1.0, G:=0.0, B:=0.0}

            WriteSlot(VisualSlot, Cfg.SeedName, RarityStr, RarityCol, IsRainbow, StockStr, PriceStr, PriceColor, Cfg.SeedImage)

    WriteBlankSlot(VisualSlot : int) : void =
        WriteSlot(VisualSlot, "---", "", color{R:=0.3, G:=0.3, B:=0.3}, false, "---", "---", color{R:=0.3, G:=0.3, B:=0.3}, UIStuff.Random)

    # Writes into visual slot 1 or slot 2 on the WBP
    WriteSlot(VisualSlot : int, Name : string, RarityStr : string, RarityCol : color, IsRainbow : logic, StockStr : string, PriceStr : string, PriceColor : color, Img : texture) : void =
        if (VisualSlot = 0):
            set MainRef.SeedSlotName1        = S2M(Name)
            set MainRef.SeedSlotRarity1      = S2M(RarityStr)
            set MainRef.SeedSlotRarityColor1 = RarityCol
            set MainRef.SeedSlotStock1       = S2M(StockStr)
            set MainRef.SeedSlotPrice1       = S2M(PriceStr)
            set MainRef.SeedSlotPriceColor1  = PriceColor
            set MainRef.SeedSlotImage1       = Img
        else if (VisualSlot = 1):
            set MainRef.SeedSlotName2        = S2M(Name)
            set MainRef.SeedSlotRarity2      = S2M(RarityStr)
            set MainRef.SeedSlotRarityColor2 = RarityCol
            set MainRef.SeedSlotStock2       = S2M(StockStr)
            set MainRef.SeedSlotPrice2       = S2M(PriceStr)
            set MainRef.SeedSlotPriceColor2  = PriceColor
            set MainRef.SeedSlotImage2       = Img

    #──────────────────────────────
    #  TIMER DISPLAY
    #──────────────────────────────
    RefreshTimer() : void =
        var Mins : int = 0
        var Secs : int = 0

        if (TotalSecs := Floor[SecondsRemaining]):
            if (M := TotalSecs / 60):
                set Mins = Floor(M)
                set Secs = TotalSecs - (Mins * 60)

        var SecsStr : string = "{Secs}"
        if (Secs < 10):
            set SecsStr = "0{Secs}"
        set MainRef.SeedTimer = S2M("New Seeds in {Mins}:{SecsStr}")

    #──────────────────────────────
    #  BUTTON LOOP
    #──────────────────────────────
    WaitForButtons(Player : player, Agent : agent, Ref : UIStuff.SeedShopUI2)<suspends> : void =
        if (not Player.IsActive[]):
            return
        race:
            block:
                MainRef.ExitButtonSeedShop.Await()
                spawn{RemoveUI(Player, Agent)}
            block:
                loop:
                    if (not Player.IsActive[]):
                        return
                    race:
                        block:
                            # Slot 1 — left slot on current page
                            Ref.SeedSlotButtonEvent1.Await()
                            if (not Player.IsActive[]):
                                return
                            if (State := PlayerStates[Agent]):
                                TryPurchaseSeed(Player, Agent, GetSlotIndex(State.CurrentPage, 0), Ref)
                        block:
                            # Slot 2 — right slot on current page
                            Ref.SeedSlotButtonEvent2.Await()
                            if (not Player.IsActive[]):
                                return
                            if (State := PlayerStates[Agent]):
                                TryPurchaseSeed(Player, Agent, GetSlotIndex(State.CurrentPage, 1), Ref)
                        block:
                            # Next page — wraps around
                            Ref.SeedShopNextPageButton.Await()
                            if (not Player.IsActive[]):
                                return
                            if (State := PlayerStates[Agent]):
                                TotalPages := GetTotalPages()
                                var Next : int = State.CurrentPage + 1
                                if (Next >= TotalPages):
                                    set Next = 0
                                set State.CurrentPage = Next
                                set MainRef = Ref
                                RefreshCurrentPage(Agent)
                        block:
                            # Previous page — wraps around
                            Ref.SeedShopLastPageButton.Await()
                            if (not Player.IsActive[]):
                                return
                            if (State := PlayerStates[Agent]):
                                TotalPages := GetTotalPages()
                                var Prev : int = State.CurrentPage - 1
                                if (Prev < 0):
                                    set Prev = TotalPages - 1
                                set State.CurrentPage = Prev
                                RefreshCurrentPage(Agent)

    #──────────────────────────────
    #  PURCHASE LOGIC
    #──────────────────────────────
    TryPurchaseSeed(Player : player, Agent : agent, GlobalSlotIdx : int, Ref : UIStuff.SeedShopUI2) : void =
        if (not Player.IsActive[]):
            return
        if (GlobalSlotIdx >= SlotConfigs.Length):
            return
        if (Cfg := SlotConfigs[GlobalSlotIdx]):
            if (State := PlayerStates[Agent]):

                var CurrentStock : int = 0
                if (GlobalSlotIdx < State.SlotStock.Length):
                    if (S := State.SlotStock[GlobalSlotIdx]):
                        set CurrentStock = S

                var OutOfStock : logic = false
                if (CurrentStock <= 0):
                    set OutOfStock = true

                if (OutOfStock?):
                    Audio.PurchaseFail.Play(Agent)
                    set Ref.XtraMessage     = S2M("None in stock!")
                    set Ref.XtraTextColor   = color{R:=1.0, G:=0.0, B:=0.0}
                    set Ref.XtraOpeningAnim = false
                    spawn{ResetXtraMessage(Ref)}
                    return

                var ActivePrice : int = Cfg.MinPrice
                if (GlobalSlotIdx < State.CurrentPrice.Length):
                    if (P := State.CurrentPrice[GlobalSlotIdx]):
                        set ActivePrice = P

                PlayerGold : int = EconomyManager.GetCurrencyAmount(Player, GoldCurrencyName)
                var NotEnoughGold : logic = false
                if (PlayerGold < ActivePrice):
                    set NotEnoughGold = true

                if (NotEnoughGold?):
                    Audio.PurchaseFail.Play(Agent)
                    set Ref.XtraMessage     = S2M("Not enough gold!")
                    set Ref.XtraTextColor   = color{R:=1.0, G:=0.0, B:=0.0}
                    set Ref.XtraOpeningAnim = false
                    spawn{ResetXtraMessage(Ref)}
                    return

                EconomyManager.AddCurrency(Player, GoldCurrencyName, -ActivePrice)

                NewStock := CurrentStock - 1
                if (GlobalSlotIdx < State.SlotStock.Length):
                    if (set State.SlotStock[GlobalSlotIdx] = NewStock) {}

                # RandomRarity: give the rolled rarity seed currency instead of the fixed one
                var SuccessMsg : string = "Seed Purchased!"
                var ActualCurrencyName : string = Cfg.SeedCurrencyName
                var AwardRarity : seed_rarity = Cfg.Rarity
                if (Cfg.RandomRarity?):
                    RolledRarity := RollWeightedRarity(Cfg.BlacklistedRarities)
                    RarityStr := GetRarityString(RolledRarity)
                    set SuccessMsg = "Got {RarityStr} {Cfg.SeedName}!"
                    set ActualCurrencyName = "{RarityStr} Seed"
                    set AwardRarity = RolledRarity
                EconomyManager.AddCurrency(Player, ActualCurrencyName, 1)
                AwardSeedPurchaseAccolade(Agent, AwardRarity)

                Audio.PurchaseSuccess.Play(Agent)
                set Ref.XtraMessage     = S2M(SuccessMsg)
                set Ref.XtraTextColor   = color{R:=0.0, G:=1.0, B:=0.2}
                set Ref.XtraOpeningAnim = false
                spawn{ResetXtraMessage(Ref)}

                set MainRef = Ref
                RefreshCurrentPage(Agent)
                RefreshTimer()

    ResetXtraMessage(Ref : UIStuff.SeedShopUI2)<suspends> : void =
        Sleep(1.5)
        set Ref.XtraOpeningAnim = true
