using { /Fortnite.com/Devices }
using { /Fortnite.com/UI }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Verse.org/Assets }

# Utility for string->message conversion (for text_block compatibility)
StringToMessage1<localizes>(InString : string) : message = "{InString}"
EM_S2M<localizes>(V : string) : message = "{V}"


# ===== Helpers (put these near the top of the file) =====
# “+/-X -> Total” message for HUD
CurrencyHUDMsg<localizes>(Name : string, Sign : string, Delta : string, Total : string) : message =
    "{Total}"

# int -> string (we’ll keep it simple; no abbreviations needed)
IntToString(Value:int):string = "{Value}"
FloatToInt(Value:float):int =
    if (AsInt := Int[Value]):
        return AsInt
    return 0

# Proxy for your Widget Blueprint. 
# In the WBP, expose the Text Block as a variable named `AmountText`.
currency_wbp := class:
    Root       : canvas     = canvas{}
    AmountText : text_block = text_block{}

CanvasTextWidget := class<concrete>:
    @editable Prefix : string = ""
    @editable Suffix : string = ""
    @editable Message : string = ""  
    @editable Color  : color = NamedColors.White
    @editable Justification : text_justification = text_justification.Left
    @editable TextSize : int = 22
    @editable Position : CanvasWidgetPosition = CanvasWidgetPosition{}


    GetNewWidget() : text_block =
        TB := text_block{
            DefaultText := StringToMessage1("{Prefix}{Message}{Suffix}")
            DefaultTextColor := Color
            DefaultTextSize := TextSize * 1.0
            DefaultJustification := Justification
        }
        return TB


CanvasWidgetPosition := class<concrete>:
    @editable MinimumAnchor : vector2 = vector2{X := 0.0, Y := 0.0}
    @editable MaximumAnchor : vector2 = vector2{X := 0.0, Y := 0.0}   # fixed px sizing
    @editable Alignment     : vector2 = vector2{X := 0.0, Y := 0.0}
    @editable Position      : vector2 = vector2{X := 0.0, Y := 0.0}   # Left/Top (px)
    @editable Size          : vector2 = vector2{X := 220.0, Y := 60.0}# Width/Height (px)
    @editable ZOrder        : type{_X : int where _X >= 0, _X <= 2147483647} = 0  

    MakeCanvasSlot(Widget : widget, UseNativeSize : logic) : canvas_slot =
        if (UseNativeSize = true):
            return canvas_slot{
                Widget := Widget
                Anchors := anchors{ Minimum := MinimumAnchor, Maximum := MaximumAnchor }
                Alignment := Alignment
                Offsets := margin{ Left := Position.X, Top := Position.Y }
                ZOrder := ZOrder  
            }
        else:
            return canvas_slot{
                Widget := Widget
                Anchors := anchors{ Minimum := MinimumAnchor, Maximum := MaximumAnchor }
                Alignment := Alignment
                Offsets := margin{
                    Left   := Position.X
                    Top    := Position.Y
                    Right  := Size.X
                    Bottom := Size.Y
                }
                ZOrder := ZOrder  
            }
    

CanvasImageWidget := class<concrete>:
    @editable Image    : texture = MasterAssets.Placeholder
    @editable Position : CanvasWidgetPosition = CanvasWidgetPosition{}

    GetNewWidget() : texture_block =
        TB := texture_block{ DefaultImage := Image }
        TB.SetDesiredSize(Position.Size)
        return TB

        
# === end helpers ===

# UI configuration for currency display
currency_ui_config := class<concrete>:
    @editable
    ShowAmount : logic = true
    @editable
    ShowBoostAmount : logic = false
    @editable
    ShowPopupImage : logic = false
    @editable BG : ?CanvasImageWidget = false
    @editable AmountText : ?CanvasTextWidget = false
    @editable HUDDevice : ?hud_message_device = false
    @editable PopupHUDDevice : ?hud_message_device = false 
    AmountText2 : text_block = text_block{}

currency := class<concrete>:
    @editable
    Name : string = ""
    @editable
    Prefix : string = ""
    @editable
    ShowOnStart : logic = false
    @editable
    BaseCollectionChance : float = 1.0
    @editable
    MinAmount : int = 0
    @editable
    MaxAmount : int = 100
    @editable
    UIConfig : currency_ui_config = currency_ui_config{}
    

player_currency_data := class:
    var Amount : int = 0
    var BoostAmount : float = 0.0
    var ChanceBonus : int = 0
    var PlayerCompletedTimes : [player][]float = map{}
    
    # ADD THESE NEW LINES:
    var EconomyManager : ?economy_manager = false
    
    # Room reward configuration
    var RoomRewards : []tuple(string, int, int) = array{
        ("Gold", 10, 25),      # Room 1: Gold 10-25
        ("Gold", 20, 40),      # Room 2: Gold 20-40
        ("Gold", 30, 60)       # Room 3: Gold 30-60
        # Add more as needed for your rooms
    }

    # Currency effect types for shop transactions
currency_effect_type := enum:
    Amount
    Boost
    Chance

# Define what player gains from shop
currency_gain := class<concrete>:
    @editable CurrencyName : string = ""
    @editable Amount : int = 1
    @editable Type : currency_effect_type = currency_effect_type.Amount

# Define what player must pay in shop
currency_cost := class<concrete>:
    @editable CurrencyName : string = ""
    @editable Amount : int = 1

currency_modifier := class<concrete>:
    var Manager : ?economy_manager = false  # Keep it optional
    
    @editable
    ActivateTrigger : trigger_device = trigger_device{}
    
    @editable
    SuccessTrigger : trigger_device = trigger_device{}
    
    @editable
    FailureTrigger : trigger_device = trigger_device{}
    
    @editable
    CurrencyGains : []currency_gain = array{}
    
    @editable
    CurrencyCosts : []currency_cost = array{}
    
    
    SetManager(EconManager : economy_manager):void =
        set Manager = option{EconManager}
        ActivateTrigger.TriggeredEvent.Subscribe(OnTriggered)
    
    OnTriggered(MAgent : ?agent):void =
        if(Agent := MAgent?):
            spawn{ProcessModification(Agent)}
    
    ProcessModification(Agent : agent)<suspends>:void =
        if (Player := player[Agent]):
            if (not Player.IsActive[]):  # ← ADD THIS
                return
            if (M := Manager?):
                CanAffordResult := M.CanAfford(Player, CurrencyCosts)
                if(CanAffordResult = true):
                    M.SpendCurrencies(Player, CurrencyCosts)
                    M.ApplyGains(Player, CurrencyGains)
                    SuccessTrigger.Trigger(Agent)
                else:
                    FailureTrigger.Trigger(Agent)

PopUpCreator := class():
    var PopUpCanvas : canvas = canvas{}

    InitializePopUp(Agent : agent) : void =
        if (Player := player[Agent], PlayerUI := GetPlayerUI[Player]):
            PlayerUI.AddWidget(PopUpCanvas)

    ShowCurrencyPopUp(Player : player, Manager : economy_manager, CurrencyName : string, Amount : float, HUD : hud_message_device) : void =
        if (Amount = 0.0):
            return

        Sign : string = if (Amount >= 0.0) { "+" } else { "-" }
        AbsF  : float  = if (Amount < 0.0) { -Amount } else { Amount }

        if (AbsInt := Int[AbsF]):
            # Call GetCurrencyByName OUTSIDE the if condition
            MaybeCur := Manager.GetCurrencyByName(CurrencyName)
            if (Cur := MaybeCur?):
                Msg := StringToMessage1("{Sign}{Cur.Prefix}{Manager.FormatNumberIntWithSuffix(AbsInt)}")
                HUD.SetText(Msg)
                HUD.SetDisplayTime(Manager.PopupDisplayTime)
                HUD.Show(Player)
        
                
economy_manager := class(creative_device):

    @editable
    var Currencies : []currency = array{}

    @editable
    ShopModifiers : []currency_modifier = array{}  # Make it an array with 's' at the end

    @editable
    ShowLegacyCurrencyCanvasUI : logic = false

    @editable
    PopupHUDPool : []hud_message_device = array{}   # <- assign 3–5 popup devices in UEFN
    
    @editable
    PopupDisplayTime : float = 0.9                  # seconds; tweak in Details panel

    @editable
    RebirthPopupDisplayTime : float = 1.35

    @editable
    IncomePopupDisplayTime : float = 1.45

    @editable
    TDPersistenceManager : Base_TD_Persistence_Manager = Base_TD_Persistence_Manager{}



    var PlayerCurrencyData : [player][string]player_currency_data = map{}
    var PlayerWidgetMap : [player]UIStuff.MainResourceWBP = map{}
    var PlayerRebirthLevel : [player]int = map{}

    # Pop-up system
    var PlayerPopUps : [player]PopUpCreator = map{}

    var NextPopupIdx : [player]int = map{}          # per-player index for pool rotation
    var PendingPositive : [player]float = map{}
    var PendingNegative : [player]float = map{}
    var PopUpRunning : [player]logic = map{}
    var PopUpNegRunning : [player]logic = map{}
    var NextWidgetPopupSlot : [player]int = map{}
    var ActiveGoldPopupCount : [player]int = map{}

    NumberSuffixes : []string = array{
        "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No",
        "Dc", "Ud", "Dd", "Td", "Qad", "Qid", "Sxd", "Spd", "Ocd", "Nod",
        "Vg", "Uvg", "Dvg", "Tvg", "Qavg", "Qivg", "Sxvg", "Spvg", "Ocvg", "Novg",
        "Tg", "Utg", "Dtg"
    }

    OnBegin<override>()<suspends>:void =
        for (Shop : ShopModifiers):
            Shop.SetManager(Self)  # Initialize each shop
        for (Player : GetPlayspace().GetPlayers()):
            if (Player.IsActive[]):
                InitializePlayer(Player)
        spawn{ForceResetAllPlayerPopupState()}
        GetPlayspace().PlayerAddedEvent().Subscribe(InitializePlayer)
        GetPlayspace().PlayerRemovedEvent().Subscribe(CleanupPlayer)
        
    ForceResetAllPlayerPopupState()<suspends> : void =
        # Re-apply popup defaults over a short window so WBP construct/default anim state
        # cannot leave popup channels visually active at round start.
        loop:
            Sleep(0.10)
            var ActiveCount : int = 0
            for (Player : GetPlayspace().GetPlayers()):
                if (Player.IsActive[]):
                    set ActiveCount = ActiveCount + 1
                    if (Widget := PlayerWidgetMap[Player]):
                        ResetMainWidgetPopups(Widget)
            if (ActiveCount <= 0):
                break
            Sleep(0.10)
            for (Player : GetPlayspace().GetPlayers()):
                if (Player.IsActive[]):
                    if (Widget := PlayerWidgetMap[Player]):
                        ResetMainWidgetPopups(Widget)
            Sleep(1.0)
            for (Player : GetPlayspace().GetPlayers()):
                if (Player.IsActive[]):
                    if (Widget := PlayerWidgetMap[Player]):
                        ResetMainWidgetPopups(Widget)
            break

    GetPopupHUD(Player : player, Cur : currency) : ?hud_message_device =
        # Prefer the pool if provided; else fall back to the per-currency PopupHUDDevice
        Len : int = PopupHUDPool.Length
        if (Len > 0):
            # read current per-player index (default 0)
            var idx : int = 0
            if (Prev := NextPopupIdx[Player]):
                set idx = Prev
    
            # wrap without modulus
            if (idx >= Len):
                set idx = 0
    
            # ARRAY ACCESS MUST BE IN A FAILURE CONTEXT (decides):
            if (Dev := PopupHUDPool[idx]):
                # advance & wrap for next time
                var next : int = idx + 1
                if (next >= Len):
                    set next = 0
                if (set NextPopupIdx[Player] = next) {}
    
                return option{Dev}
        
        # ✅ ONLY use PopupHUDDevice - don't fall back to main HUD
        if (D := Cur.UIConfig.PopupHUDDevice?):
            return option{D}
    
        # ❌ REMOVED THE FALLBACK TO HUDDevice - this was causing the bug!
        return false
        
    
        
    

    ShowDeltaPopup(Player : player, Cur : currency, Delta : int) : void =
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        if (Delta = 0):
            return
    
        DevOpt : ?hud_message_device = Self.GetPopupHUD(Player, Cur)   # <- call OUTSIDE failure context
        if (Dev := DevOpt?):                                           # <- now safe to unwrap
            if (PopUp := PlayerPopUps[Player]):
                PopUp.ShowCurrencyPopUp(Player, Self, Cur.Name, Delta * 1.0, Dev)
        
        

        
    ShowTotalHUD(Player : player, Cur : currency) : void =
        if (not Player.IsActive[]):
            return
        if (Dev := Cur.UIConfig.HUDDevice?):
            Total : int = Self.GetCurrencyAmount(Player, Cur.Name)
            # ADD Currency.Prefix HERE:
            Dev.SetText(StringToMessage1("{Cur.Prefix}{Self.FormatNumberIntWithSuffix(Total)}"))
            Dev.Show(Player)
                

    ResetMainWidgetPopups(Widget : UIStuff.MainResourceWBP) : void =
        set Widget.GoldTextPopUp = EM_S2M("")
        set Widget.GoldTextNegativePopUp = EM_S2M("")
        set Widget.RebirthPopUpText = EM_S2M("")
        set Widget.GoldImage = false
        set Widget.RebirthImage = false
        set Widget.PopUpPositive = 0.0
        set Widget.PopUpNegative = 0.0
        set Widget.PopUpPositive2 = 0.0
        set Widget.PopUpPositive3 = 0.0
        set Widget.PopUpPositive4 = 0.0
        set Widget.PopUpPositive5 = 0.0
        set Widget.RebirthPopUp = 0.0

    ResetMainWidgetPopupsDeferred(Player : player)<suspends> : void =
        Sleep(0.05)
        if (Widget := PlayerWidgetMap[Player]):
            ResetMainWidgetPopups(Widget)

    ResetMainWidgetPopupsLongDeferred(Player : player)<suspends> : void =
        Sleep(1.0)
        if (Widget := PlayerWidgetMap[Player]):
            ResetMainWidgetPopups(Widget)

    WarmupPopupChannels(Player : player)<suspends> : void =
        Sleep(0.20)
        if (Widget := PlayerWidgetMap[Player]):
            set Widget.GoldTextPopUp = EM_S2M("")
            set Widget.GoldTextNegativePopUp = EM_S2M("")
            set Widget.RebirthPopUpText = EM_S2M("")
            set Widget.PopUpPositive = 1.0
            set Widget.PopUpNegative = 1.0
            set Widget.PopUpPositive2 = 1.0
            set Widget.PopUpPositive3 = 1.0
            set Widget.PopUpPositive4 = 1.0
            set Widget.PopUpPositive5 = 1.0
            set Widget.RebirthPopUp = 1.0
            Sleep(0.01)
            set Widget.PopUpPositive = 0.0
            set Widget.PopUpNegative = 0.0
            set Widget.PopUpPositive2 = 0.0
            set Widget.PopUpPositive3 = 0.0
            set Widget.PopUpPositive4 = 0.0
            set Widget.PopUpPositive5 = 0.0
            set Widget.RebirthPopUp = 0.0


    GetOrCreatePlayerWidget(Player : player) : ?UIStuff.MainResourceWBP =
        if (Widget := PlayerWidgetMap[Player]):
            return option{Widget}
        if (PlayerUI := GetPlayerUI[Player]):
            NewWidget := UIStuff.MainResourceWBP{}
            if (set PlayerWidgetMap[Player] = NewWidget) {}
            ResetMainWidgetPopups(NewWidget)
            PlayerUI.AddWidget(NewWidget, player_ui_slot{InputMode := ui_input_mode.None})
            spawn{ResetMainWidgetPopupsDeferred(Player)}
            spawn{ResetMainWidgetPopupsLongDeferred(Player)}
            spawn{WarmupPopupChannels(Player)}
            return option{NewWidget}
        return false

    SetPlayerRebirthLevel(Player : player, RebirthLevel : int, ShowPopUp : logic) : void =
        if (not Player.IsActive[]):
            return
        if (set PlayerRebirthLevel[Player] = RebirthLevel) {}
        MaybeWidget := GetOrCreatePlayerWidget(Player)
        if (Widget := MaybeWidget?):
            set Widget.RebirthText = EM_S2M("{RebirthLevel}")
            if (ShowPopUp?):
                set Widget.RebirthPopUpText = EM_S2M("+1 Rebirth")
                set Widget.RebirthImage = true
                set Widget.RebirthPopUp = 1.0
                spawn{HideRebirthPopup(Player)}

    HideRebirthPopup(Player : player)<suspends> : void =
        var RebirthDur : float = RebirthPopupDisplayTime
        if (RebirthDur <= 0.0):
            set RebirthDur = PopupDisplayTime
        Sleep(RebirthDur)
        if (Widget := PlayerWidgetMap[Player]):
            set Widget.RebirthPopUp = 0.0
            set Widget.RebirthImage = false

    UpdatePlayerBoostText(Player : player, CurrencyData : player_currency_data) : void =
        if (Widget := PlayerWidgetMap[Player]):
            if (CurrencyData.BoostAmount * 1.0 > 0.0):
                set Widget.TextBoost = EM_S2M("x{FormatTwoDecimals(CurrencyData.BoostAmount * 1.0 + 1.0)}")
            else:
                set Widget.TextBoost = EM_S2M("")

    FormatTwoDecimals(Value : float) : string =
        Sign := if (Value < 0.0){ "-"} else { "" }
        var AbsValue : float = Abs(Value)
        var ScaledInt : int = 0
        if (V := Floor[AbsValue * 100.0 + 0.5]):
            set ScaledInt = V
        var Whole : int = 0
        if (W := Floor[ScaledInt * 1.0 / 100.0]):
            set Whole = W
        var Fraction : int = ScaledInt - (Whole * 100)
        FractionStr := if (Fraction < 10) then "0{Fraction}" else "{Fraction}"
        return "{Sign}{Whole}.{FractionStr}"

    HandlePositivePopUp(Player : player, Final : float)<suspends> : void =
        if (Widget := PlayerWidgetMap[Player]):
            FinalInt := FloatToInt(Final)
            set Widget.GoldTextPopUp = EM_S2M("+{FormatNumberIntWithSuffix(FinalInt)}")
            CurrentCount := if (Count := ActiveGoldPopupCount[Player]) { Count } else { 0 }
            if (set ActiveGoldPopupCount[Player] = CurrentCount + 1) {}
            set Widget.GoldImage = true

            CurrentSlot := if (Prev := NextWidgetPopupSlot[Player]) { Prev } else { 1 }
            var SlotIdx : int = CurrentSlot
            if (SlotIdx < 1 or SlotIdx > 5):
                set SlotIdx = 1

            if (SlotIdx = 1):
                set Widget.PopUpPositive = 1.0
            else if (SlotIdx = 2):
                set Widget.PopUpPositive2 = 1.0
            else if (SlotIdx = 3):
                set Widget.PopUpPositive3 = 1.0
            else if (SlotIdx = 4):
                set Widget.PopUpPositive4 = 1.0
            else:
                set Widget.PopUpPositive5 = 1.0

            spawn{HidePositiveSlot(Player, SlotIdx)}

            var NextSlot : int = SlotIdx + 1
            if (NextSlot > 5):
                set NextSlot = 1
            if (set NextWidgetPopupSlot[Player] = NextSlot) {}

    HidePositiveSlot(Player : player, SlotIdx : int)<suspends> : void =
        var IncomeDur : float = IncomePopupDisplayTime
        if (IncomeDur <= 0.0):
            set IncomeDur = PopupDisplayTime
        Sleep(IncomeDur)
        if (Widget := PlayerWidgetMap[Player]):
            if (SlotIdx = 1):
                set Widget.PopUpPositive = 0.0
            else if (SlotIdx = 2):
                set Widget.PopUpPositive2 = 0.0
            else if (SlotIdx = 3):
                set Widget.PopUpPositive3 = 0.0
            else if (SlotIdx = 4):
                set Widget.PopUpPositive4 = 0.0
            else if (SlotIdx = 5):
                set Widget.PopUpPositive5 = 0.0
            CurrentCount := if (Count := ActiveGoldPopupCount[Player]) { Count } else { 0 }
            var NextCount : int = CurrentCount - 1
            if (NextCount < 0):
                set NextCount = 0
            if (set ActiveGoldPopupCount[Player] = NextCount) {}
            if (NextCount = 0):
                set Widget.GoldImage = false

    HandleResourcePopUp(Player : player, Delta : float)<suspends> : void =
        if (Delta > 0.0):
            spawn{HandlePositivePopUp(Player, Delta)}
        else if (Delta < 0.0):
            Current := if (V := PendingNegative[Player]) { V } else { 0.0 }
            if (set PendingNegative[Player] = Current + Delta) {}
            IsRunning := if (R := PopUpNegRunning[Player]) { R } else { false }
            if (not IsRunning?):
                if (set PopUpNegRunning[Player] = true) {}
                loop:
                    Sleep(0.08)
                    Final := if (V := PendingNegative[Player]) { V } else { 0.0 }
                    if (Final >= 0.0):
                        break
                    if (set PendingNegative[Player] = 0.0) {}
                    FinalInt := FloatToInt(Final)
                    if (Widget := PlayerWidgetMap[Player]):
                        set Widget.GoldTextNegativePopUp = EM_S2M("{FormatNumberIntWithSuffix(FinalInt)}")
                        set Widget.GoldImage = true
                        set Widget.PopUpNegative = 1.0
                        var IncomeDur : float = IncomePopupDisplayTime
                        if (IncomeDur <= 0.0):
                            set IncomeDur = PopupDisplayTime
                        Sleep(IncomeDur)
                        set Widget.PopUpNegative = 0.0
                        if (not (Widget.PopUpPositive > 0.0 or Widget.PopUpPositive2 > 0.0 or Widget.PopUpPositive3 > 0.0 or Widget.PopUpPositive4 > 0.0 or Widget.PopUpPositive5 > 0.0)):
                            set Widget.GoldImage = false
                    Next := if (V := PendingNegative[Player]) { V } else { 0.0 }
                    if (Next >= 0.0):
                        break
                if (set PopUpNegRunning[Player] = false) {}

    InitializePlayer(Player : player) : void =
        if (not Player.IsActive[]):
            return
        var CurrencyMap : [string]player_currency_data = map{}

        for (Currency : Currencies):
            if (set CurrencyMap[Currency.Name] = player_currency_data{}) {}

        if (set PlayerCurrencyData[Player] = CurrencyMap) {}

        TDPersistenceManager.InitializePlayer(Player)
        SavedCurrencies := TDPersistenceManager.LoadCurrencyData(Player)
        for (SavedCurrency : SavedCurrencies):
            if (var PlayerData : [string]player_currency_data = PlayerCurrencyData[Player]):
                if (CurrencyData := PlayerData[SavedCurrency.CurrencyName]):
                    NewData := player_currency_data{
                        Amount := SavedCurrency.Amount
                        BoostAmount := SavedCurrency.BoostAmount
                        ChanceBonus := SavedCurrency.ChanceBonus
                    }
                    if (set PlayerData[SavedCurrency.CurrencyName] = NewData) {}
                    if (set PlayerCurrencyData[Player] = PlayerData) {}

        NewPopUp := PopUpCreator{}
        if (set PlayerPopUps[Player] = NewPopUp) {}
        NewPopUp.InitializePopUp(Player)

        MaybeWidget := GetOrCreatePlayerWidget(Player)
        if (Widget := MaybeWidget?):
            ResetMainWidgetPopups(Widget)
            spawn{ResetMainWidgetPopupsDeferred(Player)}
            spawn{ResetMainWidgetPopupsLongDeferred(Player)}
            spawn{WarmupPopupChannels(Player)}
            if (Stats := TDPersistenceManager.GetPlayerStats[Player]):
                var LoadedRebirth : int = 0
                if (Stats.SelectedKingRoute >= 0):
                    for (RouteProgress : Stats.KingRouteProgressData):
                        if (RouteProgress.RouteIndex = Stats.SelectedKingRoute):
                            set LoadedRebirth = RouteProgress.RebirthLevel
                SetPlayerRebirthLevel(Player, LoadedRebirth, false)

        for (Currency : Currencies):
            if (Currency.ShowOnStart = true):
                CreateCurrencyUI(Player, Currency)
                Self.ShowTotalHUD(Player, Currency)
                UpdateCurrencyUI(Player, Currency.Name)

    CreateCurrencyUI(Player : player, Currency : currency) : void =
        if (not Player.IsActive[]):
            return
        if (ShowLegacyCurrencyCanvasUI = true):
            if (PlayerUI := GetPlayerUI[Player]):
                MainCanvas := canvas{}
                if (Bg := Currency.UIConfig.BG?):
                    BgWidget := Bg.GetNewWidget()
                    MainCanvas.AddWidget(Bg.Position.MakeCanvasSlot(BgWidget, false))
                if (TextCfg := Currency.UIConfig.AmountText?):
                    AmountTB := TextCfg.GetNewWidget()
                    MainCanvas.AddWidget(TextCfg.Position.MakeCanvasSlot(AmountTB, false))
                PlayerUI.AddWidget(MainCanvas)
        GetOrCreatePlayerWidget(Player)

    UpdateCurrencyUI(Player : player, CurrencyName : string) : void =
        if (not Player.IsActive[]):
            return
        if (CurrencyName <> "Gold"):
            return
        if (PlayerData := PlayerCurrencyData[Player]):
            if (CurrencyData := PlayerData[CurrencyName]):
                MaybeCurrency := GetCurrencyByName(CurrencyName)
                if (Currency := MaybeCurrency?):
                    MaybeWidget := GetOrCreatePlayerWidget(Player)
                    if (Widget := MaybeWidget?):
                        set Widget.GoldText = EM_S2M("{Currency.Prefix}{FormatNumberIntWithSuffix(CurrencyData.Amount)}")
                        UpdatePlayerBoostText(Player, CurrencyData)

    RemoveCurrencyUI(Player : player, CurrencyName : string) : void =
        if (not Player.IsActive[]):
            return

    # Remove all currency UIs for a player (on leave, or by trigger)
    CleanupPlayer(Player : player) : void =
        if (Widget := PlayerWidgetMap[Player], PlayerUI := GetPlayerUI[Player]):
            PlayerUI.RemoveWidget(Widget)

        var NewWidgetMapOuter : [player]UIStuff.MainResourceWBP = map{}
        for (K -> V : PlayerWidgetMap, K <> Player):
            if (set NewWidgetMapOuter[K] = V) {}
        set PlayerWidgetMap = NewWidgetMapOuter

        var NewCurrencyData : [player][string]player_currency_data = map{}
        for (K -> V : PlayerCurrencyData, K <> Player):
            if (set NewCurrencyData[K] = V) {}
        set PlayerCurrencyData = NewCurrencyData

        var NewPopupMap : [player]PopUpCreator = map{}
        for (K -> V : PlayerPopUps, K <> Player):
            if (set NewPopupMap[K] = V) {}
        set PlayerPopUps = NewPopupMap

        var NewPopupIdx : [player]int = map{}
        for (K -> V : NextPopupIdx, K <> Player):
            if (set NewPopupIdx[K] = V) {}
        set NextPopupIdx = NewPopupIdx

        var NewWidgetSlotIdx : [player]int = map{}
        for (K -> V : NextWidgetPopupSlot, K <> Player):
            if (set NewWidgetSlotIdx[K] = V) {}
        set NextWidgetPopupSlot = NewWidgetSlotIdx

        var NewGoldPopupCount : [player]int = map{}
        for (K -> V : ActiveGoldPopupCount, K <> Player):
            if (set NewGoldPopupCount[K] = V) {}
        set ActiveGoldPopupCount = NewGoldPopupCount

        var NewRebirth : [player]int = map{}
        for (K -> V : PlayerRebirthLevel, K <> Player):
            if (set NewRebirth[K] = V) {}
        set PlayerRebirthLevel = NewRebirth

    AddCurrency(Player : player, CurrencyName : string, Amount : int) : void =
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        if (var PlayerData : [string]player_currency_data = PlayerCurrencyData[Player]):
            if (CurrencyData := PlayerData[CurrencyName]):
                # Create new data
                NewData := player_currency_data{
                    Amount := CurrencyData.Amount + Amount
                    BoostAmount := CurrencyData.BoostAmount  
                    ChanceBonus := CurrencyData.ChanceBonus
                }
                # Update the inner map
                if (set PlayerData[CurrencyName] = NewData) {}
                # Update the outer map
                if (set PlayerCurrencyData[Player] = PlayerData) {}
                
                # ✅ SAVE TO PERSISTENCE
                TDPersistenceManager.SaveCurrency(Player, CurrencyName, NewData.Amount, NewData.BoostAmount, NewData.ChanceBonus)
                
                # Now update UI
                UpdateCurrencyUI(Player, CurrencyName)
    
                if (CurrencyName = "Gold"):
                    MaybeCur := GetCurrencyByName(CurrencyName)  # returns ?currency
                    if (Cur := MaybeCur?):
                        spawn{HandleResourcePopUp(Player, Amount * 1.0)}
                        Self.ShowTotalHUD(Player, Cur)

    AddCurrencyBoost(Player : player, CurrencyName : string, BoostAmount : float) : void =
        if (not Player.IsActive[]):
            return
        if (var PlayerData : [string]player_currency_data = PlayerCurrencyData[Player]):
            if (CurrencyData := PlayerData[CurrencyName]):
                NewData := player_currency_data{
                    Amount := CurrencyData.Amount
                    BoostAmount := CurrencyData.BoostAmount + BoostAmount
                    ChanceBonus := CurrencyData.ChanceBonus
                }
                if (set PlayerData[CurrencyName] = NewData) {}
                if (set PlayerCurrencyData[Player] = PlayerData) {}
                TDPersistenceManager.SaveCurrency(Player, CurrencyName, NewData.Amount, NewData.BoostAmount, NewData.ChanceBonus)
                UpdateCurrencyUI(Player, CurrencyName)
                    
    # Safely get player's currency amount
    GetCurrencyAmount(Player : player, CurrencyName : string) : int =
        if (PlayerData := PlayerCurrencyData[Player]):
            if (CurrencyData := PlayerData[CurrencyName]):
                return CurrencyData.Amount
        return 0
    # Check if player can afford multiple currency costs
    CanAfford(Player : player, Costs : []currency_cost) : logic =
        for (Cost : Costs):
            CurrentAmount := GetCurrencyAmount(Player, Cost.CurrencyName)
            if (CurrentAmount < Cost.Amount):
                return false
        return true

    # Spend currencies (subtract amounts)
    SpendCurrencies(Player : player, Costs : []currency_cost) : void =
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        for (Cost : Costs):
            AddCurrency(Player, Cost.CurrencyName, -Cost.Amount)

    # Apply currency gains (add amounts)
    ApplyGains(Player : player, Gains : []currency_gain) : void =
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        for (Gain : Gains):
            AddCurrency(Player, Gain.CurrencyName, Gain.Amount)

                # Helper to get currency configuration by name
    GetCurrencyByName(Name : string) : ?currency =
        for (Currency : Currencies):
            if (Currency.Name = Name):
                return option{Currency}
        return false

# ---------- Number formatting helpers ----------
    FormatNumberWithSuffix(Number : float) : string =
        if (Number = 0.0):
            return "0"
        Sign := if (Number < 0.0){ "-"} else { "" }
        var NormalizedNumber : float = Abs(Number)
        var SuffixIndex : int = 0
        if (NormalizedNumber >= 1000.0):
            if (Magnitude := Floor[Log(10.0, NormalizedNumber) / 3.0]):
                set SuffixIndex = Magnitude
                if (SuffixIndex >= NumberSuffixes.Length):
                    set SuffixIndex = NumberSuffixes.Length - 1
                set NormalizedNumber = NormalizedNumber / Pow(10.0, Magnitude * 3.0)
        if (NormalizedNumber >= 1000.0 and SuffixIndex < NumberSuffixes.Length - 1):
            set NormalizedNumber = NormalizedNumber / 1000.0
            set SuffixIndex += 1
        if (NormalizedNumber >= 1000.0 and SuffixIndex < NumberSuffixes.Length - 1):
            set NormalizedNumber = NormalizedNumber / 1000.0
            set SuffixIndex += 1
        if (NormalizedNumber >= 1000.0 and SuffixIndex < NumberSuffixes.Length - 1):
            set NormalizedNumber = NormalizedNumber / 1000.0
            set SuffixIndex += 1
        if (NormalizedNumber >= 1000.0 and SuffixIndex < NumberSuffixes.Length - 1):
            set NormalizedNumber = NormalizedNumber / 1000.0
            set SuffixIndex += 1
        if (NormalizedNumber >= 1000.0 and SuffixIndex < NumberSuffixes.Length - 1):
            set NormalizedNumber = NormalizedNumber / 1000.0
            set SuffixIndex += 1
        var FormattedNumber : string = ""
        if (NormalizedNumber < 100.0):
            if (IntPart := Int[NormalizedNumber]):
                if (DecimalPart := Int[(NormalizedNumber - (IntPart * 1.0)) * 10.0]):
                    if (DecimalPart > 0):
                        set FormattedNumber = "{IntPart}.{DecimalPart}"
                    else:
                        set FormattedNumber = "{IntPart}"
                else:
                    set FormattedNumber = "{IntPart}"
            else:
                set FormattedNumber = "0"
        else:
            if (IntPart := Int[NormalizedNumber]):
                set FormattedNumber = "{IntPart}"
            else:
                set FormattedNumber = "0"
        if (Suffix := NumberSuffixes[SuffixIndex]):
            return "{Sign}{FormattedNumber}{Suffix}"
        else:
            return "{Sign}{FormattedNumber}"

    FormatNumberIntWithSuffix(N : int) : string = FormatNumberWithSuffix(N * 1.0)
