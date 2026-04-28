using { /Fortnite.com/Devices }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Verse.org/Simulation }

# ====================================================================================================
# TOWER DEFENSE PERSISTENCE SYSTEM
# ====================================================================================================

saved_inventory_slot := class<final><persistable>:
    CharacterName : string = ""
    CharacterRarity : string = ""
    CharacterIncome : string = ""
    CharacterIncomeInt : int = 0
    CharacterUpgradeLevel : int = 0
    SlotType : string = "farm"

MakeSavedInventorySlot<constructor>(OldData : saved_inventory_slot)<transacts> := saved_inventory_slot:
    CharacterName := OldData.CharacterName
    CharacterRarity := OldData.CharacterRarity
    CharacterIncome := OldData.CharacterIncome
    CharacterIncomeInt := OldData.CharacterIncomeInt
    CharacterUpgradeLevel := OldData.CharacterUpgradeLevel
    SlotType := OldData.SlotType

# Persistable data for saved defender placements
saved_defender_placement := class<final><persistable>:
    PlacementID : int = 0
    DefenderTypeIndex : int = 0
    VariantLevel : int = 0
    PositionX : float = 0.0
    PositionY : float = 0.0
    PositionZ : float = 0.0

MakeSavedDefenderPlacement<constructor>(OldData : saved_defender_placement)<transacts> := saved_defender_placement:
    PlacementID := OldData.PlacementID
    DefenderTypeIndex := OldData.DefenderTypeIndex
    VariantLevel := OldData.VariantLevel
    PositionX := OldData.PositionX
    PositionY := OldData.PositionY
    PositionZ := OldData.PositionZ

# Persistable data for king route progress
king_route_progress := class<final><persistable>:
    RouteIndex : int = 0
    RebirthLevel : int = 0

MakeKingRouteProgress<constructor>(OldData : king_route_progress)<transacts> := king_route_progress:
    RouteIndex := OldData.RouteIndex
    RebirthLevel := OldData.RebirthLevel

# Persistable data for defender purchase counts
defender_purchase_count := class<final><persistable>:
    DefenderIndex : int = 0
    Count : int = 0

MakeDefenderPurchaseCount<constructor>(OldData : defender_purchase_count)<transacts> := defender_purchase_count:
    DefenderIndex := OldData.DefenderIndex
    Count := OldData.Count

# Persistable data for currency
player_currency_persistence := class<final><persistable>:
    CurrencyName : string = ""
    Amount : int = 0
    BoostAmount : float = 0.0
    ChanceBonus : int = 0

MakePlayerCurrencyPersistence<constructor>(OldData : player_currency_persistence)<transacts> := player_currency_persistence:
    CurrencyName := OldData.CurrencyName
    Amount := OldData.Amount
    BoostAmount := OldData.BoostAmount
    ChanceBonus := OldData.ChanceBonus

# Main player stats table for tower defense
player_stats_table := class<final><persistable>:
    # King Route Data
    SelectedKingRoute : int = -1
    KingRouteProgressData : []king_route_progress = array{}
    
    # Defender Data
    SavedDefenderPlacements : []saved_defender_placement = array{}
    DefenderPurchaseCounts : []defender_purchase_count = array{}
    
    # Currency Data
    CurrencyData : []player_currency_persistence = array{}

    #SLOTS
    FarmInventorySlots : []saved_inventory_slot = array{}
    TowerInventorySlots : []saved_inventory_slot = array{}
    
    # Game Progress
    CurrentRound : int = 0
    HighestRoundReached : int = 0

    CrateLevels : []int = array{}

    CropStates : []crop_state_data = array{}
    IndexDiscoveredKeys : []string = array{}
    IndexClaimedRewards : []string = array{}
    IndexCashRewardMultiplier : float = 1.0
    PinPadUsedCodeIDs : []string = array{}

# Global player map
var PlayerStatsMap : weak_map(player, player_stats_table) = map{}

# Constructor for updating player stats table
MakePlayerStatsTable<constructor>(OldTable : player_stats_table)<transacts> := player_stats_table:
    SelectedKingRoute := OldTable.SelectedKingRoute
    KingRouteProgressData := OldTable.KingRouteProgressData
    SavedDefenderPlacements := OldTable.SavedDefenderPlacements
    DefenderPurchaseCounts := OldTable.DefenderPurchaseCounts
    CurrencyData := OldTable.CurrencyData
    CurrentRound := OldTable.CurrentRound
    HighestRoundReached := OldTable.HighestRoundReached
    CrateLevels := OldTable.CrateLevels
    CropStates := OldTable.CropStates 
    FarmInventorySlots := OldTable.FarmInventorySlots
    TowerInventorySlots := OldTable.TowerInventorySlots
    IndexDiscoveredKeys := OldTable.IndexDiscoveredKeys
    IndexClaimedRewards := OldTable.IndexClaimedRewards
    IndexCashRewardMultiplier := OldTable.IndexCashRewardMultiplier
    PinPadUsedCodeIDs := OldTable.PinPadUsedCodeIDs

# Base stat type
stat_type := class<computes><abstract>:
    Name : string

# Stat type definitions
StatType := module:
    selected_king_route<public> := class<computes>(stat_type):
    king_route_progress_data<public> := class<computes>(stat_type):
    saved_defender_placements<public> := class<computes>(stat_type):
    defender_purchase_counts<public> := class<computes>(stat_type):
    currency_data<public> := class<computes>(stat_type):
    current_round<public> := class<computes>(stat_type):
    highest_round_reached<public> := class<computes>(stat_type):
    
    SelectedKingRoute<public> : selected_king_route = selected_king_route{Name := "SelectedKingRoute"}
    KingRouteProgressData<public> : king_route_progress_data = king_route_progress_data{Name := "KingRouteProgressData"}
    SavedDefenderPlacements<public> : saved_defender_placements = saved_defender_placements{Name := "SavedDefenderPlacements"}
    DefenderPurchaseCounts<public> : defender_purchase_counts = defender_purchase_counts{Name := "DefenderPurchaseCounts"}
    CurrencyData<public> : currency_data = currency_data{Name := "CurrencyData"}
    CurrentRound<public> : current_round = current_round{Name := "CurrentRound"}
    HighestRoundReached<public> : highest_round_reached = highest_round_reached{Name := "HighestRoundReached"}

# Persistence Manager interface
TD_Persistence_Manager := interface():
    InitializePlayer(Player : player) : void
    GetPlayerStats(Player : player)<decides><transacts> : player_stats_table
    
    # King Route Methods
    UpdateSelectedKingRoute(Player : player, RouteIndex : int) : void
    UpdateKingRouteProgress(Player : player, RouteIndex : int, RebirthLevel : int) : void
    
    # Defender Methods
    SaveDefenderPlacement(Player : player, PlacementID : int, DefenderTypeIndex : int, VariantLevel : int, Position : vector3) : void
    RemoveDefenderPlacement(Player : player, PlacementID : int) : void
    UpdateDefenderPurchaseCount(Player : player, DefenderIndex : int, Count : int) : void
    ClearAllDefenderPurchaseCounts(Player : player) : void
    ClearAllDefenderPlacements(Player : player) : void
    
    # Currency Methods
    SaveCurrency(Player : player, CurrencyName : string, Amount : int, BoostAmount : float, ChanceBonus : int) : void
    LoadCurrencyData(Player : player) : []player_currency_persistence
    
    # Game Progress Methods
    UpdateCurrentRound(Player : player, RoundNumber : int) : void
    UpdateHighestRoundReached(Player : player, RoundNumber : int) : void

    # Crop/Farm Methods
    SaveCropStates(Player : player, CropStates : []crop_state_data) : void
    LoadCropStates(Player : player) : []crop_state_data
    ClearAllCropStates(Player : player) : void
    SaveIndexData(Player : player, DiscoveredKeys : []string, ClaimedRewards : []string, CashRewardMultiplier : float) : void
    LoadIndexDiscoveredKeys(Player : player) : []string
    LoadIndexClaimedRewards(Player : player) : []string
    LoadIndexCashRewardMultiplier(Player : player) : float

    # Pin Pad Methods
    SavePinPadUsedCodes(Player : player, UsedCodeIDs : []string) : void
    LoadPinPadUsedCodes(Player : player) : []string

    # Slot Methods 
    SaveFarmInventorySlots(Player : player, Slots : []saved_inventory_slot) : void
    SaveTowerInventorySlots(Player : player, Slots : []saved_inventory_slot) : void
    LoadFarmInventorySlots(Player : player) : []saved_inventory_slot
    LoadTowerInventorySlots(Player : player) : []saved_inventory_slot
    UpdateRebirthLevel(Player : player, Level : int) : void

# Base persistence manager implementation
Base_TD_Persistence_Manager := class(TD_Persistence_Manager):
    
    InitializePlayer<override>(Player : player) : void =
        if:
            Player.IsActive[]
            not PlayerStatsMap[Player]
            set PlayerStatsMap[Player] = player_stats_table{}
    
    GetPlayerStats<override>(Player : player)<decides><transacts> : player_stats_table =
        var PlayerStats : player_stats_table = player_stats_table{}
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
            set PlayerStats = MakePlayerStatsTable(PlayerStatsTable)
        PlayerStats
    
    # ========== KING ROUTE METHODS ==========
    
    UpdateSelectedKingRoute<override>(Player : player, RouteIndex : int) : void =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    SelectedKingRoute := RouteIndex
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }
    
    UpdateKingRouteProgress<override>(Player : player, RouteIndex : int, RebirthLevel : int) : void =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            var UpdatedProgressData : []king_route_progress = array{}
            var Found : logic = false
            
            # Update existing or add new
            for (ProgressData : PlayerStatsTable.KingRouteProgressData):
                if (ProgressData.RouteIndex = RouteIndex):
                    set Found = true
                    NewProgressData := king_route_progress{
                        RouteIndex := RouteIndex
                        RebirthLevel := RebirthLevel
                    }
                    set UpdatedProgressData += array{NewProgressData}
                else:
                    set UpdatedProgressData += array{ProgressData}
            
            # Add new if not found
            if (not Found?):
                NewProgressData := king_route_progress{
                    RouteIndex := RouteIndex
                    RebirthLevel := RebirthLevel
                }
                set UpdatedProgressData += array{NewProgressData}
            
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    SelectedKingRoute := RouteIndex
                    KingRouteProgressData := UpdatedProgressData
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }
    
    # ========== DEFENDER PLACEMENT METHODS ==========
    
    SaveDefenderPlacement<override>(Player : player, PlacementID : int, DefenderTypeIndex : int, VariantLevel : int, Position : vector3) : void =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            var UpdatedPlacements : []saved_defender_placement = array{}
            var Found : logic = false
            
            for (Placement : PlayerStatsTable.SavedDefenderPlacements):
                if (Placement.PlacementID = PlacementID):
                    set Found = true
                    NewPlacement := saved_defender_placement{
                        PlacementID := PlacementID
                        DefenderTypeIndex := DefenderTypeIndex
                        VariantLevel := VariantLevel
                        PositionX := Position.X
                        PositionY := Position.Y
                        PositionZ := Position.Z
                    }
                    set UpdatedPlacements += array{NewPlacement}
                else:
                    set UpdatedPlacements += array{Placement}
            
            if (not Found?):
                NewPlacement := saved_defender_placement{
                    PlacementID := PlacementID
                    DefenderTypeIndex := DefenderTypeIndex
                    VariantLevel := VariantLevel
                    PositionX := Position.X
                    PositionY := Position.Y
                    PositionZ := Position.Z
                }
                set UpdatedPlacements += array{NewPlacement}
            
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    SavedDefenderPlacements := UpdatedPlacements
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }
    
    RemoveDefenderPlacement<override>(Player : player, PlacementID : int) : void =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            var UpdatedPlacements : []saved_defender_placement = array{}
            
            for (Placement : PlayerStatsTable.SavedDefenderPlacements):
                if (Placement.PlacementID <> PlacementID):
                    set UpdatedPlacements += array{Placement}
            
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    SavedDefenderPlacements := UpdatedPlacements
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)

                    
                }
    
    ClearAllDefenderPlacements<override>(Player : player) : void =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    SavedDefenderPlacements := array{}
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                            }
    # ========== DEFENDER PURCHASE COUNT METHODS ==========
    
    UpdateDefenderPurchaseCount<override>(Player : player, DefenderIndex : int, Count : int) : void =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            var UpdatedCounts : []defender_purchase_count = array{}
            var Found : logic = false
            
            # Update existing or add new
            for (CountData : PlayerStatsTable.DefenderPurchaseCounts):
                if (CountData.DefenderIndex = DefenderIndex):
                    set Found = true
                    NewCountData := defender_purchase_count{
                        DefenderIndex := DefenderIndex
                        Count := Count
                    }
                    set UpdatedCounts += array{NewCountData}
                else:
                    set UpdatedCounts += array{CountData}
            
            # Add new if not found
            if (not Found?):
                NewCountData := defender_purchase_count{
                    DefenderIndex := DefenderIndex
                    Count := Count
                }
                set UpdatedCounts += array{NewCountData}
            
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    DefenderPurchaseCounts := UpdatedCounts
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }
    
    ClearAllDefenderPurchaseCounts<override>(Player : player) : void =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    DefenderPurchaseCounts := array{}
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }
    
    # ========== CURRENCY METHODS ==========
    
    SaveCurrency<override>(Player : player, CurrencyName : string, Amount : int, BoostAmount : float, ChanceBonus : int) : void =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            var UpdatedCurrencyData : []player_currency_persistence = array{}
            var Found : logic = false
            
            # Update existing or add new
            for (CurrencyInfo : PlayerStatsTable.CurrencyData):
                if (CurrencyInfo.CurrencyName = CurrencyName):
                    set Found = true
                    NewCurrencyInfo := player_currency_persistence{
                        CurrencyName := CurrencyName
                        Amount := Amount
                        BoostAmount := BoostAmount
                        ChanceBonus := ChanceBonus
                    }
                    set UpdatedCurrencyData += array{NewCurrencyInfo}
                else:
                    set UpdatedCurrencyData += array{CurrencyInfo}
            
            # Add new if not found
            if (not Found?):
                NewCurrencyInfo := player_currency_persistence{
                    CurrencyName := CurrencyName
                    Amount := Amount
                    BoostAmount := BoostAmount
                    ChanceBonus := ChanceBonus
                }
                set UpdatedCurrencyData += array{NewCurrencyInfo}
            
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    CurrencyData := UpdatedCurrencyData
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }
    
    LoadCurrencyData<override>(Player : player) : []player_currency_persistence =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            return PlayerStatsTable.CurrencyData
        return array{}
    
    # ========== GAME PROGRESS METHODS ==========
    
    UpdateCurrentRound<override>(Player : player, RoundNumber : int) : void =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    CurrentRound := RoundNumber
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }
    
    UpdateHighestRoundReached<override>(Player : player, RoundNumber : int) : void =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            # Only update if new round is higher
            NewHighest := if (RoundNumber > PlayerStatsTable.HighestRoundReached) then RoundNumber else PlayerStatsTable.HighestRoundReached
            
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    HighestRoundReached := NewHighest
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }

    SaveCrateLevel(Player : player, CrateIndex : int, LevelIndex : int) : void =
        # CRITICAL: weak_map access requires active player checks.
        if (Player.IsActive[]):
            # Try to get existing stats (failure context)
            if (Existing := PlayerStatsMap[Player]):
                var UpdatedLevels : []int = Existing.CrateLevels
                loop:
                    if (UpdatedLevels.Length <= CrateIndex):
                        set UpdatedLevels += array{0}
                    else:
                        break
        
                var NewLevels : []int = array{}
                for (Index -> L : UpdatedLevels):
                    if (Index = CrateIndex):
                        set NewLevels += array{LevelIndex}
                    else:
                        set NewLevels += array{L}
        
                # Fields first, then constructor merge (constructor last)
                NewTable := player_stats_table{
                    CrateLevels := NewLevels
                    MakePlayerStatsTable<constructor>(Existing)
                }
        
                if (set PlayerStatsMap[Player] = NewTable) {}
            else:
                # First-time save path
                var BaseLevels : []int = array{}
                loop:
                    if (BaseLevels.Length <= CrateIndex):
                        set BaseLevels += array{0}
                    else:
                        break
        
                var Built : []int = array{}
                for (Index -> L : BaseLevels):
                    if (Index = CrateIndex):
                        set Built += array{LevelIndex}
                    else:
                        set Built += array{L}
        
                NewTable := player_stats_table{ CrateLevels := Built }
                if (set PlayerStatsMap[Player] = NewTable) {}
    
    SaveCropStates<override>(Player : player, CropStates : []crop_state_data) : void =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    CropStates := CropStates
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }
    
    LoadCropStates<override>(Player : player) : []crop_state_data =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            return PlayerStatsTable.CropStates
        return array{}
    
    ClearAllCropStates<override>(Player : player) : void =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    CropStates := array{}
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }

    SaveIndexData<override>(Player : player, DiscoveredKeys : []string, ClaimedRewards : []string, CashRewardMultiplier : float) : void =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    IndexDiscoveredKeys := DiscoveredKeys
                    IndexClaimedRewards := ClaimedRewards
                    IndexCashRewardMultiplier := CashRewardMultiplier
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }

    LoadIndexDiscoveredKeys<override>(Player : player) : []string =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            return PlayerStatsTable.IndexDiscoveredKeys
        return array{}

    LoadIndexClaimedRewards<override>(Player : player) : []string =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            return PlayerStatsTable.IndexClaimedRewards
        return array{}

    LoadIndexCashRewardMultiplier<override>(Player : player) : float =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            return PlayerStatsTable.IndexCashRewardMultiplier
        return 1.0


    SavePinPadUsedCodes<override>(Player : player, UsedCodeIDs : []string) : void =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    PinPadUsedCodeIDs := UsedCodeIDs
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }

    LoadPinPadUsedCodes<override>(Player : player) : []string =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            return PlayerStatsTable.PinPadUsedCodeIDs
        return array{}

    SaveFarmInventorySlots<override>(Player : player, Slots : []saved_inventory_slot) : void =
        # NOTE:
        # Do not gate this write on Player.IsActive[].
        # Tower defenders may be returned during leave cleanup, and those inventory writes can happen
        # after the player is no longer considered active.
        var ExistingStats : player_stats_table = player_stats_table{}
        if (PlayerStatsTable := PlayerStatsMap[Player]):
            set ExistingStats = MakePlayerStatsTable(PlayerStatsTable)
        if:
            set PlayerStatsMap[Player] = player_stats_table{
                FarmInventorySlots := Slots
                MakePlayerStatsTable<constructor>(ExistingStats)
            }

    SaveTowerInventorySlots<override>(Player : player, Slots : []saved_inventory_slot) : void =
        # NOTE:
        # Do not gate this write on Player.IsActive[].
        # Tower defenders may be returned during leave cleanup, and those inventory writes can happen
        # after the player is no longer considered active.
        var ExistingStats : player_stats_table = player_stats_table{}
        if (PlayerStatsTable := PlayerStatsMap[Player]):
            set ExistingStats = MakePlayerStatsTable(PlayerStatsTable)
        if:
            set PlayerStatsMap[Player] = player_stats_table{
                TowerInventorySlots := Slots
                MakePlayerStatsTable<constructor>(ExistingStats)
            }

    LoadFarmInventorySlots<override>(Player : player) : []saved_inventory_slot =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            return PlayerStatsTable.FarmInventorySlots
        return array{}

    LoadTowerInventorySlots<override>(Player : player) : []saved_inventory_slot =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            return PlayerStatsTable.TowerInventorySlots
        return array{}

    UpdateRebirthLevel<override>(Player : player, Level : int) : void =
        if:
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
            PlayerStatsTable.SelectedKingRoute >= 0
        then:
            UpdateKingRouteProgress(Player, PlayerStatsTable.SelectedKingRoute, Level)
