using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/UI }
using { /Fortnite.com/UI }
using { /Verse.org/Colors }
using { /Verse.org/Assets }
using { /Verse.org/Colors/NamedColors }

# TOWER DEFENSE SCOREBOARD MANAGER
# 4-slot WBP-based leaderboard sorted by rounds (high to low).
# Each player gets their own LeaderboardUI instance.
# Their own name is highlighted light blue.

SB_S2M<localizes>(V : string) : message = "{V}"
SB_LightBlue : color = MakeColorFromHex("5BB8F5FF")

sb_player_pair := class:
    Player : player
    Rounds : int

UI_Scoreboard_Manager := class(creative_device):

    @editable TDPersistenceManager : Base_TD_Persistence_Manager = Base_TD_Persistence_Manager{}
    @editable EconomyManager       : economy_manager              = economy_manager{}
    @editable ResourceCurrencyName : string                       = ""

    var PlayerWidgetMap : [player]UIStuff.LeaderboardUI = map{}

    var PrevCash1 : int = 0
    var PrevCash2 : int = 0
    var PrevCash3 : int = 0
    var PrevCash4 : int = 0

    OnBegin<override>()<suspends> : void =
        for (Player : GetPlayspace().GetPlayers()):
            InitPlayer(Player)
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerAdded)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)
        RunUpdateLoop()

    OnPlayerAdded(Agent : agent) : void =
        if (Player := player[Agent]):
            InitPlayer(Player)

    OnPlayerRemoved(Agent : agent) : void =
        if (Player := player[Agent], Cleaned := PlayerWidgetMap.WithRemovedKey(Player)?):
            set PlayerWidgetMap = Cleaned

    InitPlayer(Player : player) : void =
        if (not Player.IsActive[]):
            return
        if (PlayerWidgetMap[Player]):
            return  # already has a widget
        if (PlayerUI := GetPlayerUI[Player]):
            NewWidget := UIStuff.LeaderboardUI{}
            if (set PlayerWidgetMap[Player] = NewWidget) {}
            PlayerUI.AddWidget(NewWidget, player_ui_slot{InputMode := ui_input_mode.None})

    RunUpdateLoop()<suspends> : void =
        loop:
            Sleep(0.5)
            UpdateAllScoreboards()

    UpdateAllScoreboards() : void =
        Sorted := GetSortedPlayers()
        for (Player -> Widget : PlayerWidgetMap):
            if (Player.IsActive[]):
                UpdateWidgetForPlayer(Player, Widget, Sorted)

    UpdateWidgetForPlayer(LocalPlayer : player, Widget : UIStuff.LeaderboardUI, Sorted : []sb_player_pair) : void =
        var Idx : int = 0
        for (Pair : Sorted):
            WriteSlot(Idx, Pair.Player, Idx + 1, LocalPlayer, Widget)
            set Idx += 1
    
        loop:
            if (Idx > 3):
                break
            ClearSlot(Idx, Widget)
            set Idx += 1
    
    WriteSlot(SlotIdx : int, DisplayPlayer : player, Rank : int, LocalPlayer : player, Widget : UIStuff.LeaderboardUI) : void =
        Rounds   := GetRoundsDisplay(DisplayPlayer)
        Rebirths := GetRebirthDisplay(DisplayPlayer)
        Cash     := GetCashDisplay(DisplayPlayer)
        CashRaw  := GetCashRaw(DisplayPlayer)
        var NameColor : color = White
        if (DisplayPlayer = LocalPlayer):
            set NameColor = SB_LightBlue
    
        if (SlotIdx = 0):
            set Widget.PlayerName1      = MasterA2M(DisplayPlayer)
            set Widget.PlayerRounds1    = MasterS2M(Rounds)
            set Widget.PlayerRebirths1  = MasterS2M(Rebirths)
            set Widget.PlayerCash1      = MasterS2M(Cash)
            set Widget.PlayerNameColor1 = NameColor
            if (CashRaw > PrevCash1):
                set Widget.PlayCashPosAnim1 = 1.0
                spawn{ResetCashAnim1(Widget)}
            else if (CashRaw < PrevCash1):
                set Widget.PlayCashNegAnim1 = 1.0
                spawn{ResetCashAnim1(Widget)}
            set PrevCash1 = CashRaw
        else if (SlotIdx = 1):
            set Widget.PlayerName2      = MasterA2M(DisplayPlayer)
            set Widget.PlayerRounds2    = MasterS2M(Rounds)
            set Widget.PlayerRebirths2  = MasterS2M(Rebirths)
            set Widget.PlayerCash2      = MasterS2M(Cash)
            set Widget.PlayerNameColor2 = NameColor
            if (CashRaw > PrevCash2):
            else if (CashRaw < PrevCash2):
            set PrevCash2 = CashRaw
        else if (SlotIdx = 2):
            set Widget.PlayerName3      = MasterA2M(DisplayPlayer)
            set Widget.PlayerRounds3    = MasterS2M(Rounds)
            set Widget.PlayerRebirths3  = MasterS2M(Rebirths)
            set Widget.PlayerCash3      = MasterS2M(Cash)
            set Widget.PlayerNameColor3 = NameColor
            if (CashRaw > PrevCash3):
            else if (CashRaw < PrevCash3):
            set PrevCash3 = CashRaw
        else if (SlotIdx = 3):
            set Widget.PlayerName4      = MasterA2M(DisplayPlayer)
            set Widget.PlayerRounds4    = MasterS2M(Rounds)
            set Widget.PlayerRebirths4  = MasterS2M(Rebirths)
            set Widget.PlayerCash4      = MasterS2M(Cash)
            set Widget.PlayerNameColor4 = NameColor
            if (CashRaw > PrevCash4):
            else if (CashRaw < PrevCash4):
            set PrevCash4 = CashRaw
    
    ClearSlot(SlotIdx : int, Widget : UIStuff.LeaderboardUI) : void =
        if (SlotIdx = 0):
            set Widget.PlayerName1      = MasterS2M("")
            set Widget.PlayerRounds1    = MasterS2M("")
            set Widget.PlayerRebirths1  = MasterS2M("")
            set Widget.PlayerCash1      = MasterS2M("")
            set Widget.PlayerNameColor1 = White
        else if (SlotIdx = 1):
            set Widget.PlayerName2      = MasterS2M("")
            set Widget.PlayerRounds2    = MasterS2M("")
            set Widget.PlayerRebirths2  = MasterS2M("")
            set Widget.PlayerCash2      = MasterS2M("")
            set Widget.PlayerNameColor2 = White
        else if (SlotIdx = 2):
            set Widget.PlayerName3      = MasterS2M("")
            set Widget.PlayerRounds3    = MasterS2M("")
            set Widget.PlayerRebirths3  = MasterS2M("")
            set Widget.PlayerCash3      = MasterS2M("")
            set Widget.PlayerNameColor3 = White
        else if (SlotIdx = 3):
            set Widget.PlayerName4      = MasterS2M("")
            set Widget.PlayerRounds4    = MasterS2M("")
            set Widget.PlayerRebirths4  = MasterS2M("")
            set Widget.PlayerCash4      = MasterS2M("")
            set Widget.PlayerNameColor4 = White

    # ── Data helpers ────────────────────────────────────────────────────────

    GetRoundsValue(Player : player)<transacts> : int =
        if (Player.IsActive[], Stats := TDPersistenceManager.GetPlayerStats[Player]):
            if (Stats.CurrentRound > 0):
                return Stats.CurrentRound
            return Stats.HighestRoundReached
        return 0

    GetRoundsDisplay(Player : player)<transacts> : string =
        return "{GetRoundsValue(Player)}"

    GetCashDisplay(Player : player) : string =
        if (ResourceCurrencyName <> ""):
            Amount := EconomyManager.GetCurrencyAmount(Player, ResourceCurrencyName)
            return EconomyManager.FormatNumberIntWithSuffix(Amount)
        return ""

    GetRebirthDisplay(Player : player)<transacts> : string =
        if (Player.IsActive[], Stats := TDPersistenceManager.GetPlayerStats[Player]):
            if (Stats.SelectedKingRoute >= 0):
                for (RouteProgress : Stats.KingRouteProgressData):
                    if (RouteProgress.RouteIndex = Stats.SelectedKingRoute):
                        return "{RouteProgress.RebirthLevel}"
            var BestRebirth : int = 0
            for (RouteProgress : Stats.KingRouteProgressData):
                if (RouteProgress.RebirthLevel > BestRebirth):
                    set BestRebirth = RouteProgress.RebirthLevel
            return "{BestRebirth}"
        return "0"

    GetSortedPlayers() : []sb_player_pair =
        var Pairs : []sb_player_pair = array{}
        for (P : GetPlayspace().GetPlayers()):
            if (P.IsActive[]):
                set Pairs += array{sb_player_pair{Player := P, Rounds := GetRoundsValue(P)}}

        # Bubble sort descending by rounds
        for (I := 0..Pairs.Length - 1):
            for (J := 0..Pairs.Length - I - 2):
                if (A := Pairs[J], B := Pairs[J + 1], A.Rounds < B.Rounds):
                    if:
                        set Pairs[J]     = B
                        set Pairs[J + 1] = A

        return Pairs

    GetCashRaw(Player : player) : int =
        if (ResourceCurrencyName <> ""):
            return EconomyManager.GetCurrencyAmount(Player, ResourceCurrencyName)
        return 0

    ResetCashAnim1(Widget : UIStuff.LeaderboardUI)<suspends> : void =
        Sleep(0.2)
        set Widget.PlayCashPosAnim1 = 0.0
        set Widget.PlayCashNegAnim1 = 0.0