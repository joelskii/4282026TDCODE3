using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Assets }

inventory_slot_data := class:
    var CharacterName : string = ""
    var CharacterRarity : string = ""
    var CharacterIncome : string = "0/s"
    var CharacterImage : texture = ExtraUIStuff.EmptySlot
    var CharacterIncomeInt : int = 0
    var CharacterUpgradeLevel : int = 0
    var SlotType : string = "farm"

inventory_player_state := class:
    var ActiveTab : int = 0
    var Slot1  : ?inventory_slot_data = false
    var Slot2  : ?inventory_slot_data = false
    var Slot3  : ?inventory_slot_data = false
    var Slot4  : ?inventory_slot_data = false
    var Slot5  : ?inventory_slot_data = false
    var Slot6  : ?inventory_slot_data = false
    var Slot7  : ?inventory_slot_data = false
    var Slot8  : ?inventory_slot_data = false
    var Slot9  : ?inventory_slot_data = false
    var Slot10 : ?inventory_slot_data = false
    var Slot11 : ?inventory_slot_data = false
    var Slot12 : ?inventory_slot_data = false
    var Slot13 : ?inventory_slot_data = false
    var Slot14 : ?inventory_slot_data = false
    var Slot15 : ?inventory_slot_data = false
    var Slot16 : ?inventory_slot_data = false
    var Slot17 : ?inventory_slot_data = false
    var Slot18 : ?inventory_slot_data = false
    var Slot19 : ?inventory_slot_data = false
    var Slot20 : ?inventory_slot_data = false
    var TowerSlot1  : ?inventory_slot_data = false
    var TowerSlot2  : ?inventory_slot_data = false
    var TowerSlot3  : ?inventory_slot_data = false
    var TowerSlot4  : ?inventory_slot_data = false
    var TowerSlot5  : ?inventory_slot_data = false
    var TowerSlot6  : ?inventory_slot_data = false
    var TowerSlot7  : ?inventory_slot_data = false
    var TowerSlot8  : ?inventory_slot_data = false
    var TowerSlot9  : ?inventory_slot_data = false
    var TowerSlot10 : ?inventory_slot_data = false
    var TowerSlot11 : ?inventory_slot_data = false
    var TowerSlot12 : ?inventory_slot_data = false
    var TowerSlot13 : ?inventory_slot_data = false
    var TowerSlot14 : ?inventory_slot_data = false
    var TowerSlot15 : ?inventory_slot_data = false
    var TowerSlot16 : ?inventory_slot_data = false
    var TowerSlot17 : ?inventory_slot_data = false
    var TowerSlot18 : ?inventory_slot_data = false
    var TowerSlot19 : ?inventory_slot_data = false
    var TowerSlot20 : ?inventory_slot_data = false

InventoryManager := class(creative_device):

    var MainRef : ExtraUIStuff.InventoryUIWBP = ExtraUIStuff.InventoryUIWBP{}
    var PlayerMainRefs : [player]ExtraUIStuff.InventoryUIWBP = map{}
    var PlayerUIOpen : [player]logic = map{}
    var CurrentUIPlayer : ?player = false
    var PlayerData : [player]inventory_player_state = map{}

    @editable
    HotbarManagerRef : ?hotbar_inventory_manager = false

    @editable
    OpenButton : button_device = button_device{}

    @editable
    TDControllerRef : ?tower_defense_controller = false

    @editable
    TDPersistenceManagerRef : ?Base_TD_Persistence_Manager = false

    @editable
    OpenSound : audio_player_device = audio_player_device{}

    @editable
    CloseSound : audio_player_device = audio_player_device{}

    @editable
    AssignToHotbarSound : audio_player_device = audio_player_device{}

    @editable
    ReturnToInventorySound : audio_player_device = audio_player_device{}

    @editable
    InventoryFullHud : hud_message_device = hud_message_device{}

    var ActiveTab : int = 0  # 0 = Farm, 1 = Towers

    var IsUIOpen : logic = false


    #INVENTORY SLOTS
    var Slot1  : ?inventory_slot_data = false
    var Slot2  : ?inventory_slot_data = false
    var Slot3  : ?inventory_slot_data = false
    var Slot4  : ?inventory_slot_data = false
    var Slot5  : ?inventory_slot_data = false
    var Slot6  : ?inventory_slot_data = false
    var Slot7  : ?inventory_slot_data = false
    var Slot8  : ?inventory_slot_data = false
    var Slot9  : ?inventory_slot_data = false
    var Slot10 : ?inventory_slot_data = false
    var Slot11 : ?inventory_slot_data = false
    var Slot12 : ?inventory_slot_data = false
    var Slot13 : ?inventory_slot_data = false
    var Slot14 : ?inventory_slot_data = false
    var Slot15 : ?inventory_slot_data = false
    var Slot16 : ?inventory_slot_data = false
    var Slot17 : ?inventory_slot_data = false
    var Slot18 : ?inventory_slot_data = false
    var Slot19 : ?inventory_slot_data = false
    var Slot20 : ?inventory_slot_data = false


    # Tower slots (mirror of farm slots)
    var TowerSlot1  : ?inventory_slot_data = false
    var TowerSlot2  : ?inventory_slot_data = false
    var TowerSlot3  : ?inventory_slot_data = false
    var TowerSlot4  : ?inventory_slot_data = false
    var TowerSlot5  : ?inventory_slot_data = false
    var TowerSlot6  : ?inventory_slot_data = false
    var TowerSlot7  : ?inventory_slot_data = false
    var TowerSlot8  : ?inventory_slot_data = false
    var TowerSlot9  : ?inventory_slot_data = false
    var TowerSlot10 : ?inventory_slot_data = false
    var TowerSlot11 : ?inventory_slot_data = false
    var TowerSlot12 : ?inventory_slot_data = false
    var TowerSlot13 : ?inventory_slot_data = false
    var TowerSlot14 : ?inventory_slot_data = false
    var TowerSlot15 : ?inventory_slot_data = false
    var TowerSlot16 : ?inventory_slot_data = false
    var TowerSlot17 : ?inventory_slot_data = false
    var TowerSlot18 : ?inventory_slot_data = false
    var TowerSlot19 : ?inventory_slot_data = false
    var TowerSlot20 : ?inventory_slot_data = false


    X : string = "X"
    S2M1<localizes>(Value : string) : message = "{Value}"

    EnsurePlayerData(Player : player) : inventory_player_state =
        if (Data := PlayerData[Player]):
            return Data
        NewData := inventory_player_state{}
        if (set PlayerData[Player] = NewData) {}
        return NewData

    LoadWorkingState(Player : player) : void =
        Data := EnsurePlayerData(Player)
        set ActiveTab = Data.ActiveTab
        set Slot1 = Data.Slot1
        set Slot2 = Data.Slot2
        set Slot3 = Data.Slot3
        set Slot4 = Data.Slot4
        set Slot5 = Data.Slot5
        set Slot6 = Data.Slot6
        set Slot7 = Data.Slot7
        set Slot8 = Data.Slot8
        set Slot9 = Data.Slot9
        set Slot10 = Data.Slot10
        set Slot11 = Data.Slot11
        set Slot12 = Data.Slot12
        set Slot13 = Data.Slot13
        set Slot14 = Data.Slot14
        set Slot15 = Data.Slot15
        set Slot16 = Data.Slot16
        set Slot17 = Data.Slot17
        set Slot18 = Data.Slot18
        set Slot19 = Data.Slot19
        set Slot20 = Data.Slot20
        set TowerSlot1 = Data.TowerSlot1
        set TowerSlot2 = Data.TowerSlot2
        set TowerSlot3 = Data.TowerSlot3
        set TowerSlot4 = Data.TowerSlot4
        set TowerSlot5 = Data.TowerSlot5
        set TowerSlot6 = Data.TowerSlot6
        set TowerSlot7 = Data.TowerSlot7
        set TowerSlot8 = Data.TowerSlot8
        set TowerSlot9 = Data.TowerSlot9
        set TowerSlot10 = Data.TowerSlot10
        set TowerSlot11 = Data.TowerSlot11
        set TowerSlot12 = Data.TowerSlot12
        set TowerSlot13 = Data.TowerSlot13
        set TowerSlot14 = Data.TowerSlot14
        set TowerSlot15 = Data.TowerSlot15
        set TowerSlot16 = Data.TowerSlot16
        set TowerSlot17 = Data.TowerSlot17
        set TowerSlot18 = Data.TowerSlot18
        set TowerSlot19 = Data.TowerSlot19
        set TowerSlot20 = Data.TowerSlot20

    SaveWorkingState(Player : player) : void =
        Data := EnsurePlayerData(Player)
        set Data.ActiveTab = ActiveTab
        set Data.Slot1 = Slot1
        set Data.Slot2 = Slot2
        set Data.Slot3 = Slot3
        set Data.Slot4 = Slot4
        set Data.Slot5 = Slot5
        set Data.Slot6 = Slot6
        set Data.Slot7 = Slot7
        set Data.Slot8 = Slot8
        set Data.Slot9 = Slot9
        set Data.Slot10 = Slot10
        set Data.Slot11 = Slot11
        set Data.Slot12 = Slot12
        set Data.Slot13 = Slot13
        set Data.Slot14 = Slot14
        set Data.Slot15 = Slot15
        set Data.Slot16 = Slot16
        set Data.Slot17 = Slot17
        set Data.Slot18 = Slot18
        set Data.Slot19 = Slot19
        set Data.Slot20 = Slot20
        set Data.TowerSlot1 = TowerSlot1
        set Data.TowerSlot2 = TowerSlot2
        set Data.TowerSlot3 = TowerSlot3
        set Data.TowerSlot4 = TowerSlot4
        set Data.TowerSlot5 = TowerSlot5
        set Data.TowerSlot6 = TowerSlot6
        set Data.TowerSlot7 = TowerSlot7
        set Data.TowerSlot8 = TowerSlot8
        set Data.TowerSlot9 = TowerSlot9
        set Data.TowerSlot10 = TowerSlot10
        set Data.TowerSlot11 = TowerSlot11
        set Data.TowerSlot12 = TowerSlot12
        set Data.TowerSlot13 = TowerSlot13
        set Data.TowerSlot14 = TowerSlot14
        set Data.TowerSlot15 = TowerSlot15
        set Data.TowerSlot16 = TowerSlot16
        set Data.TowerSlot17 = TowerSlot17
        set Data.TowerSlot18 = TowerSlot18
        set Data.TowerSlot19 = TowerSlot19
        set Data.TowerSlot20 = TowerSlot20

    OnBegin<override>()<suspends> : void =
        OpenButton.InteractedWithEvent.Subscribe(OpenInventory)
        GetPlayspace().PlayerRemovedEvent().Subscribe(HandlePlayerRemoved)
        InitializeEmptySlots(MainRef)

    HandlePlayerRemoved(Player : player) : void =
        spawn{OnPlayerRemoved(Player)}
        
    InitializeEmptySlots(Ref : ExtraUIStuff.InventoryUIWBP) : void =
        set Ref.CharacterImageButton1  = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton1   = S2M1("Empty")
        set Ref.CharacterTypeButton1   = S2M1("")
        set Ref.CharacterIncomeTextButton1 = S2M1("")

        set Ref.CharacterImageButton2  = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton2   = S2M1("Empty")
        set Ref.CharacterTypeButton2   = S2M1("")
        set Ref.CharacterIncomeTextButton2 = S2M1("")

        set Ref.CharacterImageButton3  = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton3   = S2M1("Empty")
        set Ref.CharacterTypeButton3   = S2M1("")
        set Ref.CharacterIncomeTextButton3 = S2M1("")

        set Ref.CharacterImageButton4  = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton4   = S2M1("Empty")
        set Ref.CharacterTypeButton4   = S2M1("")
        set Ref.CharacterIncomeTextButton4 = S2M1("")

        set Ref.CharacterImageButton5  = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton5   = S2M1("Empty")
        set Ref.CharacterTypeButton5   = S2M1("")
        set Ref.CharacterIncomeTextButton5 = S2M1("")

        set Ref.CharacterImageButton6  = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton6   = S2M1("Empty")
        set Ref.CharacterTypeButton6   = S2M1("")
        set Ref.CharacterIncomeTextButton6 = S2M1("")

        set Ref.CharacterImageButton7  = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton7   = S2M1("Empty")
        set Ref.CharacterTypeButton7   = S2M1("")
        set Ref.CharacterIncomeTextButton7 = S2M1("")

        set Ref.CharacterImageButton8  = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton8   = S2M1("Empty")
        set Ref.CharacterTypeButton8   = S2M1("")
        set Ref.CharacterIncomeTextButton8 = S2M1("")

        set Ref.CharacterImageButton9  = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton9   = S2M1("Empty")
        set Ref.CharacterTypeButton9   = S2M1("")
        set Ref.CharacterIncomeTextButton9 = S2M1("")

        set Ref.CharacterImageButton10 = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton10  = S2M1("Empty")
        set Ref.CharacterTypeButton10  = S2M1("")
        set Ref.CharacterIncomeTextButton10 = S2M1("")

        set Ref.CharacterImageButton11 = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton11  = S2M1("Empty")
        set Ref.CharacterTypeButton11  = S2M1("")
        set Ref.CharacterIncomeTextButton11 = S2M1("")

        set Ref.CharacterImageButton12 = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton12  = S2M1("Empty")
        set Ref.CharacterTypeButton12  = S2M1("")
        set Ref.CharacterIncomeTextButton12 = S2M1("")

        set Ref.CharacterImageButton13 = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton13  = S2M1("Empty")
        set Ref.CharacterTypeButton13  = S2M1("")
        set Ref.CharacterIncomeTextButton13 = S2M1("")

        set Ref.CharacterImageButton14 = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton14  = S2M1("Empty")
        set Ref.CharacterTypeButton14  = S2M1("")
        set Ref.CharacterIncomeTextButton14 = S2M1("")

        set Ref.CharacterImageButton15 = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton15  = S2M1("Empty")
        set Ref.CharacterTypeButton15  = S2M1("")
        set Ref.CharacterIncomeTextButton15 = S2M1("")

        set Ref.CharacterImageButton16 = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton16  = S2M1("Empty")
        set Ref.CharacterTypeButton16  = S2M1("")
        set Ref.CharacterIncomeTextButton16 = S2M1("")

        set Ref.CharacterImageButton17 = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton17  = S2M1("Empty")
        set Ref.CharacterTypeButton17  = S2M1("")
        set Ref.CharacterIncomeTextButton17 = S2M1("")

        set Ref.CharacterImageButton18 = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton18  = S2M1("Empty")
        set Ref.CharacterTypeButton18  = S2M1("")
        set Ref.CharacterIncomeTextButton18 = S2M1("")

        set Ref.CharacterImageButton19 = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton19  = S2M1("Empty")
        set Ref.CharacterTypeButton19  = S2M1("")
        set Ref.CharacterIncomeTextButton19 = S2M1("")

        set Ref.CharacterImageButton20 = ExtraUIStuff.EmptySlot
        set Ref.CharacterTextButton20  = S2M1("Empty")
        set Ref.CharacterTypeButton20  = S2M1("")
        set Ref.CharacterIncomeTextButton20 = S2M1("")

    AddToInventory(Player : player, CropName : string, CropRarity : string, IncomePerSecond : int, CropImage : texture) : void =
        LoadWorkingState(Player)
        var IncomeStr : string = "${IncomePerSecond}/s"
        NewSlot := inventory_slot_data{
            CharacterName := CropName,
            CharacterRarity := CropRarity,
            CharacterIncome := IncomeStr,
            CharacterImage := CropImage,
            CharacterIncomeInt := IncomePerSecond
        }
        if (not Slot1?):        
            set Slot1  = option{NewSlot}
        else if (not Slot2?):   
            set Slot2  = option{NewSlot}
        else if (not Slot3?):   
            set Slot3  = option{NewSlot}
        else if (not Slot4?):   
            set Slot4  = option{NewSlot}
        else if (not Slot5?):   
            set Slot5  = option{NewSlot}
        else if (not Slot6?):   
            set Slot6  = option{NewSlot}
        else if (not Slot7?):   
            set Slot7  = option{NewSlot}
        else if (not Slot8?):   
            set Slot8  = option{NewSlot}
        else if (not Slot9?):   
            set Slot9  = option{NewSlot}
        else if (not Slot10?):  
            set Slot10 = option{NewSlot}
        else if (not Slot11?):  
            set Slot11 = option{NewSlot}
        else if (not Slot12?):  
            set Slot12 = option{NewSlot}
        else if (not Slot13?):  
            set Slot13 = option{NewSlot}
        else if (not Slot14?):  
            set Slot14 = option{NewSlot}
        else if (not Slot15?):  
            set Slot15 = option{NewSlot}
        else if (not Slot16?):  
            set Slot16 = option{NewSlot}
        else if (not Slot17?):  
            set Slot17 = option{NewSlot}
        else if (not Slot18?):  
            set Slot18 = option{NewSlot}
        else if (not Slot19?):  
            set Slot19 = option{NewSlot}
        else if (not Slot20?):  
            set Slot20 = option{NewSlot}
        else:
            Print("⚠️ Inventory full")
            ShowInventoryFullMessage(Player)

        SaveInventoryToPersistence(Player)

    ShowInventoryFullMessage(Player : player) : void =
        if (Agent := agent[Player]):
            InventoryFullHud.SetText(S2M1("Inventory is full (20 slots)."))
            InventoryFullHud.Show(Agent)

    # REPLACE the broken one with this
    UpdateTabButtonText() : void =
        return  # leave empty for now, add WBP text binding later if you want

    SetSlotUI(SlotData : ?inventory_slot_data, NameField : message, TypeField : message, IncomeField : message, ImageField : texture) : void =
        # Helper to reduce repetition - but since WBP fields are individual
        # we still call RefreshUI directly
        return

    RefreshUI() : void =
        if (ActiveTab = 0):
            # Slot 1
            if (S := Slot1?):
                set MainRef.CharacterTextButton1  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton1  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton1 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton1 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton1  = S2M1("Empty")
                set MainRef.CharacterTypeButton1  = S2M1("")
                set MainRef.CharacterIncomeTextButton1 = S2M1("")
                set MainRef.CharacterImageButton1 = ExtraUIStuff.EmptySlot
            # Slot 2
            if (S := Slot2?):
                set MainRef.CharacterTextButton2  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton2  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton2 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton2 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton2  = S2M1("Empty")
                set MainRef.CharacterTypeButton2  = S2M1("")
                set MainRef.CharacterIncomeTextButton2 = S2M1("")
                set MainRef.CharacterImageButton2 = ExtraUIStuff.EmptySlot
            # Slot 3
            if (S := Slot3?):
                set MainRef.CharacterTextButton3  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton3  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton3 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton3 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton3  = S2M1("Empty")
                set MainRef.CharacterTypeButton3  = S2M1("")
                set MainRef.CharacterIncomeTextButton3 = S2M1("")
                set MainRef.CharacterImageButton3 = ExtraUIStuff.EmptySlot
            # Slot 4
            if (S := Slot4?):
                set MainRef.CharacterTextButton4  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton4  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton4 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton4 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton4  = S2M1("Empty")
                set MainRef.CharacterTypeButton4  = S2M1("")
                set MainRef.CharacterIncomeTextButton4 = S2M1("")
                set MainRef.CharacterImageButton4 = ExtraUIStuff.EmptySlot
            # Slot 5
            if (S := Slot5?):
                set MainRef.CharacterTextButton5  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton5  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton5 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton5 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton5  = S2M1("Empty")
                set MainRef.CharacterTypeButton5  = S2M1("")
                set MainRef.CharacterIncomeTextButton5 = S2M1("")
                set MainRef.CharacterImageButton5 = ExtraUIStuff.EmptySlot
            # Slot 6
            if (S := Slot6?):
                set MainRef.CharacterTextButton6  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton6  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton6 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton6 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton6  = S2M1("Empty")
                set MainRef.CharacterTypeButton6  = S2M1("")
                set MainRef.CharacterIncomeTextButton6 = S2M1("")
                set MainRef.CharacterImageButton6 = ExtraUIStuff.EmptySlot
            # Slot 7
            if (S := Slot7?):
                set MainRef.CharacterTextButton7  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton7  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton7 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton7 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton7  = S2M1("Empty")
                set MainRef.CharacterTypeButton7  = S2M1("")
                set MainRef.CharacterIncomeTextButton7 = S2M1("")
                set MainRef.CharacterImageButton7 = ExtraUIStuff.EmptySlot
            # Slot 8
            if (S := Slot8?):
                set MainRef.CharacterTextButton8  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton8  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton8 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton8 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton8  = S2M1("Empty")
                set MainRef.CharacterTypeButton8  = S2M1("")
                set MainRef.CharacterIncomeTextButton8 = S2M1("")
                set MainRef.CharacterImageButton8 = ExtraUIStuff.EmptySlot
            # Slot 9
            if (S := Slot9?):
                set MainRef.CharacterTextButton9  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton9  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton9 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton9 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton9  = S2M1("Empty")
                set MainRef.CharacterTypeButton9  = S2M1("")
                set MainRef.CharacterIncomeTextButton9 = S2M1("")
                set MainRef.CharacterImageButton9 = ExtraUIStuff.EmptySlot
            # Slot 10
            if (S := Slot10?):
                set MainRef.CharacterTextButton10  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton10  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton10 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton10 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton10  = S2M1("Empty")
                set MainRef.CharacterTypeButton10  = S2M1("")
                set MainRef.CharacterIncomeTextButton10 = S2M1("")
                set MainRef.CharacterImageButton10 = ExtraUIStuff.EmptySlot
            # Slot 11
            if (S := Slot11?):
                set MainRef.CharacterTextButton11  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton11  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton11 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton11 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton11  = S2M1("Empty")
                set MainRef.CharacterTypeButton11  = S2M1("")
                set MainRef.CharacterIncomeTextButton11 = S2M1("")
                set MainRef.CharacterImageButton11 = ExtraUIStuff.EmptySlot
            # Slot 12
            if (S := Slot12?):
                set MainRef.CharacterTextButton12  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton12  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton12 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton12 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton12  = S2M1("Empty")
                set MainRef.CharacterTypeButton12  = S2M1("")
                set MainRef.CharacterIncomeTextButton12 = S2M1("")
                set MainRef.CharacterImageButton12 = ExtraUIStuff.EmptySlot
            # Slot 13
            if (S := Slot13?):
                set MainRef.CharacterTextButton13  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton13  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton13 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton13 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton13  = S2M1("Empty")
                set MainRef.CharacterTypeButton13  = S2M1("")
                set MainRef.CharacterIncomeTextButton13 = S2M1("")
                set MainRef.CharacterImageButton13 = ExtraUIStuff.EmptySlot
            # Slot 14
            if (S := Slot14?):
                set MainRef.CharacterTextButton14  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton14  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton14 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton14 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton14  = S2M1("Empty")
                set MainRef.CharacterTypeButton14  = S2M1("")
                set MainRef.CharacterIncomeTextButton14 = S2M1("")
                set MainRef.CharacterImageButton14 = ExtraUIStuff.EmptySlot
            # Slot 15
            if (S := Slot15?):
                set MainRef.CharacterTextButton15  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton15  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton15 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton15 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton15  = S2M1("Empty")
                set MainRef.CharacterTypeButton15  = S2M1("")
                set MainRef.CharacterIncomeTextButton15 = S2M1("")
                set MainRef.CharacterImageButton15 = ExtraUIStuff.EmptySlot
            # Slot 16
            if (S := Slot16?):
                set MainRef.CharacterTextButton16  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton16  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton16 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton16 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton16  = S2M1("Empty")
                set MainRef.CharacterTypeButton16  = S2M1("")
                set MainRef.CharacterIncomeTextButton16 = S2M1("")
                set MainRef.CharacterImageButton16 = ExtraUIStuff.EmptySlot
            # Slot 17
            if (S := Slot17?):
                set MainRef.CharacterTextButton17  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton17  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton17 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton17 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton17  = S2M1("Empty")
                set MainRef.CharacterTypeButton17  = S2M1("")
                set MainRef.CharacterIncomeTextButton17 = S2M1("")
                set MainRef.CharacterImageButton17 = ExtraUIStuff.EmptySlot
            # Slot 18
            if (S := Slot18?):
                set MainRef.CharacterTextButton18  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton18  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton18 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton18 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton18  = S2M1("Empty")
                set MainRef.CharacterTypeButton18  = S2M1("")
                set MainRef.CharacterIncomeTextButton18 = S2M1("")
                set MainRef.CharacterImageButton18 = ExtraUIStuff.EmptySlot
            # Slot 19
            if (S := Slot19?):
                set MainRef.CharacterTextButton19  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton19  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton19 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton19 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton19  = S2M1("Empty")
                set MainRef.CharacterTypeButton19  = S2M1("")
                set MainRef.CharacterIncomeTextButton19 = S2M1("")
                set MainRef.CharacterImageButton19 = ExtraUIStuff.EmptySlot
            # Slot 20
            if (S := Slot20?):
                set MainRef.CharacterTextButton20  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton20  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton20 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton20 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton20  = S2M1("Empty")
                set MainRef.CharacterTypeButton20  = S2M1("")
                set MainRef.CharacterIncomeTextButton20 = S2M1("")
                set MainRef.CharacterImageButton20 = ExtraUIStuff.EmptySlot
        else:
            # Tower tab - exact same pattern but reading TowerSlot variables
            if (S := TowerSlot1?):
                set MainRef.CharacterTextButton1  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton1  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton1 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton1 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton1  = S2M1("Empty")
                set MainRef.CharacterTypeButton1  = S2M1("")
                set MainRef.CharacterIncomeTextButton1 = S2M1("")
                set MainRef.CharacterImageButton1 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot2?):
                set MainRef.CharacterTextButton2  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton2  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton2 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton2 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton2  = S2M1("Empty")
                set MainRef.CharacterTypeButton2  = S2M1("")
                set MainRef.CharacterIncomeTextButton2 = S2M1("")
                set MainRef.CharacterImageButton2 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot3?):
                set MainRef.CharacterTextButton3  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton3  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton3 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton3 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton3  = S2M1("Empty")
                set MainRef.CharacterTypeButton3  = S2M1("")
                set MainRef.CharacterIncomeTextButton3 = S2M1("")
                set MainRef.CharacterImageButton3 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot4?):
                set MainRef.CharacterTextButton4  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton4  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton4 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton4 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton4  = S2M1("Empty")
                set MainRef.CharacterTypeButton4  = S2M1("")
                set MainRef.CharacterIncomeTextButton4 = S2M1("")
                set MainRef.CharacterImageButton4 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot5?):
                set MainRef.CharacterTextButton5  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton5  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton5 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton5 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton5  = S2M1("Empty")
                set MainRef.CharacterTypeButton5  = S2M1("")
                set MainRef.CharacterIncomeTextButton5 = S2M1("")
                set MainRef.CharacterImageButton5 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot6?):
                set MainRef.CharacterTextButton6  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton6  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton6 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton6 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton6  = S2M1("Empty")
                set MainRef.CharacterTypeButton6  = S2M1("")
                set MainRef.CharacterIncomeTextButton6 = S2M1("")
                set MainRef.CharacterImageButton6 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot7?):
                set MainRef.CharacterTextButton7  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton7  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton7 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton7 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton7  = S2M1("Empty")
                set MainRef.CharacterTypeButton7  = S2M1("")
                set MainRef.CharacterIncomeTextButton7 = S2M1("")
                set MainRef.CharacterImageButton7 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot8?):
                set MainRef.CharacterTextButton8  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton8  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton8 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton8 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton8  = S2M1("Empty")
                set MainRef.CharacterTypeButton8  = S2M1("")
                set MainRef.CharacterIncomeTextButton8 = S2M1("")
                set MainRef.CharacterImageButton8 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot9?):
                set MainRef.CharacterTextButton9  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton9  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton9 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton9 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton9  = S2M1("Empty")
                set MainRef.CharacterTypeButton9  = S2M1("")
                set MainRef.CharacterIncomeTextButton9 = S2M1("")
                set MainRef.CharacterImageButton9 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot10?):
                set MainRef.CharacterTextButton10  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton10  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton10 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton10 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton10  = S2M1("Empty")
                set MainRef.CharacterTypeButton10  = S2M1("")
                set MainRef.CharacterIncomeTextButton10 = S2M1("")
                set MainRef.CharacterImageButton10 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot11?):
                set MainRef.CharacterTextButton11  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton11  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton11 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton11 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton11  = S2M1("Empty")
                set MainRef.CharacterTypeButton11  = S2M1("")
                set MainRef.CharacterIncomeTextButton11 = S2M1("")
                set MainRef.CharacterImageButton11 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot12?):
                set MainRef.CharacterTextButton12  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton12  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton12 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton12 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton12  = S2M1("Empty")
                set MainRef.CharacterTypeButton12  = S2M1("")
                set MainRef.CharacterIncomeTextButton12 = S2M1("")
                set MainRef.CharacterImageButton12 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot13?):
                set MainRef.CharacterTextButton13  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton13  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton13 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton13 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton13  = S2M1("Empty")
                set MainRef.CharacterTypeButton13  = S2M1("")
                set MainRef.CharacterIncomeTextButton13 = S2M1("")
                set MainRef.CharacterImageButton13 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot14?):
                set MainRef.CharacterTextButton14  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton14  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton14 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton14 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton14  = S2M1("Empty")
                set MainRef.CharacterTypeButton14  = S2M1("")
                set MainRef.CharacterIncomeTextButton14 = S2M1("")
                set MainRef.CharacterImageButton14 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot15?):
                set MainRef.CharacterTextButton15  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton15  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton15 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton15 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton15  = S2M1("Empty")
                set MainRef.CharacterTypeButton15  = S2M1("")
                set MainRef.CharacterIncomeTextButton15 = S2M1("")
                set MainRef.CharacterImageButton15 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot16?):
                set MainRef.CharacterTextButton16  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton16  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton16 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton16 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton16  = S2M1("Empty")
                set MainRef.CharacterTypeButton16  = S2M1("")
                set MainRef.CharacterIncomeTextButton16 = S2M1("")
                set MainRef.CharacterImageButton16 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot17?):
                set MainRef.CharacterTextButton17  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton17  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton17 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton17 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton17  = S2M1("Empty")
                set MainRef.CharacterTypeButton17  = S2M1("")
                set MainRef.CharacterIncomeTextButton17 = S2M1("")
                set MainRef.CharacterImageButton17 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot18?):
                set MainRef.CharacterTextButton18  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton18  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton18 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton18 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton18  = S2M1("Empty")
                set MainRef.CharacterTypeButton18  = S2M1("")
                set MainRef.CharacterIncomeTextButton18 = S2M1("")
                set MainRef.CharacterImageButton18 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot19?):
                set MainRef.CharacterTextButton19  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton19  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton19 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton19 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton19  = S2M1("Empty")
                set MainRef.CharacterTypeButton19  = S2M1("")
                set MainRef.CharacterIncomeTextButton19 = S2M1("")
                set MainRef.CharacterImageButton19 = ExtraUIStuff.EmptySlot
            if (S := TowerSlot20?):
                set MainRef.CharacterTextButton20  = S2M1(S.CharacterName)
                set MainRef.CharacterTypeButton20  = S2M1(S.CharacterRarity)
                set MainRef.CharacterIncomeTextButton20 = S2M1(S.CharacterIncome)
                set MainRef.CharacterImageButton20 = S.CharacterImage
            else:
                set MainRef.CharacterTextButton20  = S2M1("Empty")
                set MainRef.CharacterTypeButton20  = S2M1("")
                set MainRef.CharacterIncomeTextButton20 = S2M1("")
                set MainRef.CharacterImageButton20 = ExtraUIStuff.EmptySlot

    AddTowerToInventory(Player : player, TowerName : string, TowerRarity : string, TowerDamage : int, TowerImage : texture, ?UpgradeLevel : int = 0) : void =
        LoadWorkingState(Player)
        NewSlot := inventory_slot_data{
            CharacterName := TowerName,
            CharacterRarity := TowerRarity,
            CharacterIncome := "{TowerDamage} DMG",
            CharacterImage := TowerImage,
            CharacterIncomeInt := TowerDamage,
            CharacterUpgradeLevel := UpgradeLevel,
            SlotType := "tower"
        }
        if (not TowerSlot1?):        
            set TowerSlot1  = option{NewSlot}
        else if (not TowerSlot2?):   
            set TowerSlot2  = option{NewSlot}
        else if (not TowerSlot3?):   
            set TowerSlot3  = option{NewSlot}
        else if (not TowerSlot4?):   
            set TowerSlot4  = option{NewSlot}
        else if (not TowerSlot5?):   
            set TowerSlot5  = option{NewSlot}
        else if (not TowerSlot6?):   
            set TowerSlot6  = option{NewSlot}
        else if (not TowerSlot7?):   
            set TowerSlot7  = option{NewSlot}
        else if (not TowerSlot8?):   
            set TowerSlot8  = option{NewSlot}
        else if (not TowerSlot9?):   
            set TowerSlot9  = option{NewSlot}
        else if (not TowerSlot10?):  
            set TowerSlot10 = option{NewSlot}
        else if (not TowerSlot11?):  
            set TowerSlot11 = option{NewSlot}
        else if (not TowerSlot12?):  
            set TowerSlot12 = option{NewSlot}
        else if (not TowerSlot13?):  
            set TowerSlot13 = option{NewSlot}
        else if (not TowerSlot14?):  
            set TowerSlot14 = option{NewSlot}
        else if (not TowerSlot15?):  
            set TowerSlot15 = option{NewSlot}
        else if (not TowerSlot16?):  
            set TowerSlot16 = option{NewSlot}
        else if (not TowerSlot17?):  
            set TowerSlot17 = option{NewSlot}
        else if (not TowerSlot18?):  
            set TowerSlot18 = option{NewSlot}
        else if (not TowerSlot19?):  
            set TowerSlot19 = option{NewSlot}
        else if (not TowerSlot20?):  
            set TowerSlot20 = option{NewSlot}
        else:
            Print("⚠️ Tower Inventory full")
            ShowInventoryFullMessage(Player)

        SaveInventoryToPersistence(Player)

    GetOrCreatePlayerRef(Player : player) : ExtraUIStuff.InventoryUIWBP =
        if (Existing := PlayerMainRefs[Player]):
            return Existing
        NewRef := ExtraUIStuff.InventoryUIWBP{}
        InitializeEmptySlots(NewRef)
        if (set PlayerMainRefs[Player] = NewRef) {}
        return NewRef

    RefreshUIForRef(Ref : ExtraUIStuff.InventoryUIWBP) : void =
        set MainRef = Ref
        RefreshUI()

    OpenInventory(Agent : agent) : void =
        if (Player := player[Agent]):
            if (not Player.IsActive[]):
                return
            if (Other := CurrentUIPlayer?, Other <> Player):
                # Global slot state is currently being edited by another player.
                # Prevent overlapping writes until full per-player slot refactor is complete.
                return
            if (Open := PlayerUIOpen[Player], Open?):
                return
            if (PlayerUI := GetPlayerUI[Player]):
                LoadWorkingState(Player)
                Ref := GetOrCreatePlayerRef(Player)
                set IsUIOpen = true
                set CurrentUIPlayer = option{Player}
                if (set PlayerUIOpen[Player] = true) {}
                OpenSound.Play(Agent)
                set Ref.IsOpening = false
                set Ref.ExitButtonText = S2M1(X)
                PlayerUI.AddWidget(Ref, player_ui_slot{InputMode := ui_input_mode.All})
                PlayerUI.SetFocus(Ref)
                RefreshUIForRef(Ref)
                SaveInventoryToPersistence(Player)
                spawn{WaitForButtons(Player, Ref)}

    WaitForButtons(Player : player, Ref : ExtraUIStuff.InventoryUIWBP)<suspends> : void =
        if (not Player.IsActive[]):
            return
        LoadWorkingState(Player)
        race:
            block:
                Ref.ExitButtonME.Await()
                spawn{CloseInventoryUI(Player)}
            block:
                loop:
                    if (not Player.IsActive[]):
                        return
                    race:
                        block:
                            Ref.NormalButton.Await()
                            set ActiveTab = 0
                            set Ref.NormalIndexLogic = true
                            set Ref.NormalIndexOpen = false
                            Sleep(0.1)
                            RefreshUIForRef(Ref)
                            SaveInventoryToPersistence(Player)
                            set Ref.NormalIndexOpen = true
                        block:
                            Ref.SeedsButtonE.Await()
                            set ActiveTab = 2
                            set Ref.NormalIndexLogic = true
                            set Ref.NormalIndexOpen = false
                            Sleep(0.1)
                            ShowSeedTabUI(Player)
                            SaveInventoryToPersistence(Player)
                            set Ref.NormalIndexOpen = true
                        block:
                            Ref.TowersButtonE.Await()
                            set ActiveTab = 1
                            set Ref.NormalIndexLogic = true
                            set Ref.NormalIndexOpen = false
                            Sleep(0.1)
                            RefreshUIForRef(Ref)
                            SaveInventoryToPersistence(Player)
                            set Ref.NormalIndexOpen = true
                        block:
                            Ref.CharacterButton1.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot1?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot1 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot1?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot1 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton2.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot2?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot2 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot2?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot2 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton3.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot3?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot3 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot3?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot3 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton4.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot4?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot4 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot4?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot4 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton5.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot5?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot5 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot5?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot5 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton6.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot6?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot6 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot6?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot6 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton7.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot7?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot7 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot7?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot7 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton8.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot8?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot8 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot8?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot8 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton9.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot9?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot9 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot9?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot9 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton10.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot10?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot10 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot10?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot10 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton11.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot11?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot11 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot11?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot11 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton12.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot12?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot12 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot12?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot12 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton13.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot13?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot13 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot13?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot13 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton14.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot14?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot14 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot14?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot14 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton15.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot15?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot15 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot15?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot15 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton16.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot16?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot16 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot16?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot16 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton17.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot17?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot17 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot17?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot17 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton18.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot18?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot18 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot18?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot18 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton19.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot19?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot19 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot19?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot19 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                        block:
                            Ref.CharacterButton20.Await()
                            if (ActiveTab = 0):
                                if (HotbarMgr := HotbarManagerRef?, Slot := Slot20?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set Slot20 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)
                            else if (ActiveTab = 1):
                                if (HotbarMgr := HotbarManagerRef?, Slot := TowerSlot20?, Agent := agent[Player]):
                                    AssignToHotbarSound.Play(Agent)
                                    HotbarMgr.AssignToHotbar(Player, Slot)
                                    set TowerSlot20 = false
                                    RefreshUIForRef(Ref)
                                    SaveInventoryToPersistence(Player)

    CloseInventoryUI(Player : player)<suspends> : void =
        SaveWorkingState(Player)
        set IsUIOpen = false
        if (Editing := CurrentUIPlayer?, Editing = Player):
            set CurrentUIPlayer = false
        if (set PlayerUIOpen[Player] = false) {}
        if (Ref := PlayerMainRefs[Player], PlayerUI := GetPlayerUI[Player], Agent := agent[Player]):
            CloseSound.Play(Agent)
            set Ref.IsOpening = true
            Sleep(0.5)
            PlayerUI.RemoveWidget(Ref)

    OnPlayerRemoved(Player : player)<suspends> : void =
        CloseInventoryUI(Player)
        var NewRefs : [player]ExtraUIStuff.InventoryUIWBP = map{}
        for (K -> V : PlayerMainRefs, K <> Player):
            if (set NewRefs[K] = V) {}
        set PlayerMainRefs = NewRefs

        var NewUIOpen : [player]logic = map{}
        for (K -> V : PlayerUIOpen, K <> Player):
            if (set NewUIOpen[K] = V) {}
        set PlayerUIOpen = NewUIOpen

        var NewPlayerData : [player]inventory_player_state = map{}
        for (K -> V : PlayerData, K <> Player):
            if (set NewPlayerData[K] = V) {}
        set PlayerData = NewPlayerData

    GetAllFarmSlots(Player : player) : []inventory_slot_data =
        LoadWorkingState(Player)
        var Result : []inventory_slot_data = array{}
        if (S := Slot1?):  
            set Result += array{S}
        if (S := Slot2?):  
            set Result += array{S}
        if (S := Slot3?):  
            set Result += array{S}
        if (S := Slot4?):  
            set Result += array{S}
        if (S := Slot5?):  
            set Result += array{S}
        if (S := Slot6?):  
            set Result += array{S}
        if (S := Slot7?):  
            set Result += array{S}
        if (S := Slot8?):  
            set Result += array{S}
        if (S := Slot9?):  
            set Result += array{S}
        if (S := Slot10?): 
            set Result += array{S}
        if (S := Slot11?): 
            set Result += array{S}
        if (S := Slot12?): 
            set Result += array{S}
        if (S := Slot13?): 
            set Result += array{S}
        if (S := Slot14?): 
            set Result += array{S}
        if (S := Slot15?): 
            set Result += array{S}
        if (S := Slot16?): 
            set Result += array{S}
        if (S := Slot17?): 
            set Result += array{S}
        if (S := Slot18?): 
            set Result += array{S}
        if (S := Slot19?): 
            set Result += array{S}
        if (S := Slot20?): 
            set Result += array{S}
        return Result

    GetAllFarmSlotsReadonly(Player : player)<transacts> : []inventory_slot_data =
        var Result : []inventory_slot_data = array{}
        if (Data := PlayerData[Player]):
            if (S := Data.Slot1?): 
                set Result += array{S}
            if (S := Data.Slot2?): 
                set Result += array{S}
            if (S := Data.Slot3?): 
                set Result += array{S}
            if (S := Data.Slot4?): 
                set Result += array{S}
            if (S := Data.Slot5?): 
                set Result += array{S}
            if (S := Data.Slot6?): 
                set Result += array{S}
            if (S := Data.Slot7?): 
                set Result += array{S}
            if (S := Data.Slot8?): 
                set Result += array{S}
            if (S := Data.Slot9?): 
                set Result += array{S}
            if (S := Data.Slot10?): 
                set Result += array{S}
            if (S := Data.Slot11?): 
                set Result += array{S}
            if (S := Data.Slot12?): 
                set Result += array{S}
            if (S := Data.Slot13?): 
                set Result += array{S}
            if (S := Data.Slot14?): 
                set Result += array{S}
            if (S := Data.Slot15?): 
                set Result += array{S}
            if (S := Data.Slot16?): 
                set Result += array{S}
            if (S := Data.Slot17?): 
                set Result += array{S}
            if (S := Data.Slot18?): 
                set Result += array{S}
            if (S := Data.Slot19?): 
                set Result += array{S}
            if (S := Data.Slot20?): 
                set Result += array{S}
        return Result

    GetAllTowerSlotsReadonly(Player : player)<transacts> : []inventory_slot_data =
        var Result : []inventory_slot_data = array{}
        if (Data := PlayerData[Player]):
            if (S := Data.TowerSlot1?): 
                set Result += array{S}
            if (S := Data.TowerSlot2?): 
                set Result += array{S}
            if (S := Data.TowerSlot3?): 
                set Result += array{S}
            if (S := Data.TowerSlot4?): 
                set Result += array{S}
            if (S := Data.TowerSlot5?): 
                set Result += array{S}
            if (S := Data.TowerSlot6?): 
                set Result += array{S}
            if (S := Data.TowerSlot7?): 
                set Result += array{S}
            if (S := Data.TowerSlot8?): 
                set Result += array{S}
            if (S := Data.TowerSlot9?): 
                set Result += array{S}
            if (S := Data.TowerSlot10?): 
                set Result += array{S}
            if (S := Data.TowerSlot11?): 
                set Result += array{S}
            if (S := Data.TowerSlot12?): 
                set Result += array{S}
            if (S := Data.TowerSlot13?): 
                set Result += array{S}
            if (S := Data.TowerSlot14?): 
                set Result += array{S}
            if (S := Data.TowerSlot15?): 
                set Result += array{S}
            if (S := Data.TowerSlot16?): 
                set Result += array{S}
            if (S := Data.TowerSlot17?): 
                set Result += array{S}
            if (S := Data.TowerSlot18?): 
                set Result += array{S}
            if (S := Data.TowerSlot19?): 
                set Result += array{S}
            if (S := Data.TowerSlot20?): 
                set Result += array{S}
        return Result
    
    GetAllTowerSlots(Player : player) : []inventory_slot_data =
        LoadWorkingState(Player)
        var Result : []inventory_slot_data = array{}
        if (S := TowerSlot1?):  
            set Result += array{S}
        if (S := TowerSlot2?):  
            set Result += array{S}
        if (S := TowerSlot3?):  
            set Result += array{S}
        if (S := TowerSlot4?):  
            set Result += array{S}
        if (S := TowerSlot5?):  
            set Result += array{S}
        if (S := TowerSlot6?):  
            set Result += array{S}
        if (S := TowerSlot7?):  
            set Result += array{S}
        if (S := TowerSlot8?):  
            set Result += array{S}
        if (S := TowerSlot9?):  
            set Result += array{S}
        if (S := TowerSlot10?): 
            set Result += array{S}
        if (S := TowerSlot11?): 
            set Result += array{S}
        if (S := TowerSlot12?): 
            set Result += array{S}
        if (S := TowerSlot13?): 
            set Result += array{S}
        if (S := TowerSlot14?): 
            set Result += array{S}
        if (S := TowerSlot15?): 
            set Result += array{S}
        if (S := TowerSlot16?): 
            set Result += array{S}
        if (S := TowerSlot17?): 
            set Result += array{S}
        if (S := TowerSlot18?): 
            set Result += array{S}
        if (S := TowerSlot19?): 
            set Result += array{S}
        if (S := TowerSlot20?): 
            set Result += array{S}
        return Result
    
    LoadFarmSlots(Player : player, Slots : []inventory_slot_data) : void =
        LoadWorkingState(Player)
        var Idx : int = 0
        for (S : Slots):
            if (Idx = 0):  
                set Slot1  = option{S}
            else if (Idx = 1):  
                set Slot2  = option{S}
            else if (Idx = 2):  
                set Slot3  = option{S}
            else if (Idx = 3):  
                set Slot4  = option{S}
            else if (Idx = 4):  
                set Slot5  = option{S}
            else if (Idx = 5):  
                set Slot6  = option{S}
            else if (Idx = 6):  
                set Slot7  = option{S}
            else if (Idx = 7):  
                set Slot8  = option{S}
            else if (Idx = 8):  
                set Slot9  = option{S}
            else if (Idx = 9):  
                set Slot10 = option{S}
            else if (Idx = 10): 
                set Slot11 = option{S}
            else if (Idx = 11): 
                set Slot12 = option{S}
            else if (Idx = 12): 
                set Slot13 = option{S}
            else if (Idx = 13): 
                set Slot14 = option{S}
            else if (Idx = 14): 
                set Slot15 = option{S}
            else if (Idx = 15): 
                set Slot16 = option{S}
            else if (Idx = 16): 
                set Slot17 = option{S}
            else if (Idx = 17): 
                set Slot18 = option{S}
            else if (Idx = 18): 
                set Slot19 = option{S}
            else if (Idx = 19): 
                set Slot20 = option{S}
            set Idx += 1
        RefreshUI()
        SaveWorkingState(Player)
    
    LoadTowerSlots(Player : player, Slots : []inventory_slot_data) : void =
        LoadWorkingState(Player)
        var Idx : int = 0
        for (S : Slots):
            if (Idx = 0):  
                set TowerSlot1  = option{S}
            else if (Idx = 1):  
                set TowerSlot2  = option{S}
            else if (Idx = 2):  
                set TowerSlot3  = option{S}
            else if (Idx = 3):  
                set TowerSlot4  = option{S}
            else if (Idx = 4):  
                set TowerSlot5  = option{S}
            else if (Idx = 5):  
                set TowerSlot6  = option{S}
            else if (Idx = 6):  
                set TowerSlot7  = option{S}
            else if (Idx = 7):  
                set TowerSlot8  = option{S}
            else if (Idx = 8):  
                set TowerSlot9  = option{S}
            else if (Idx = 9):  
                set TowerSlot10 = option{S}
            else if (Idx = 10): 
                set TowerSlot11 = option{S}
            else if (Idx = 11): 
                set TowerSlot12 = option{S}
            else if (Idx = 12): 
                set TowerSlot13 = option{S}
            else if (Idx = 13): 
                set TowerSlot14 = option{S}
            else if (Idx = 14): 
                set TowerSlot15 = option{S}
            else if (Idx = 15): 
                set TowerSlot16 = option{S}
            else if (Idx = 16): 
                set TowerSlot17 = option{S}
            else if (Idx = 17): 
                set TowerSlot18 = option{S}
            else if (Idx = 18): 
                set TowerSlot19 = option{S}
            else if (Idx = 19): 
                set TowerSlot20 = option{S}
            set Idx += 1
        RefreshUI()
        SaveWorkingState(Player)

    ShowSeedTabUI(Player : player) : void =
        InitializeEmptySlots(MainRef)

        CommonSeeds := if (TD := TDControllerRef?) then TD.EconomyManager.GetCurrencyAmount(Player, "Common Seed") else 0
        RareSeeds := if (TD := TDControllerRef?) then TD.EconomyManager.GetCurrencyAmount(Player, "Rare Seed") else 0
        EpicSeeds := if (TD := TDControllerRef?) then TD.EconomyManager.GetCurrencyAmount(Player, "Epic Seed") else 0
        LegendarySeeds := if (TD := TDControllerRef?) then TD.EconomyManager.GetCurrencyAmount(Player, "Legendary Seed") else 0
        MythicSeeds := if (TD := TDControllerRef?) then TD.EconomyManager.GetCurrencyAmount(Player, "Mythic Seed") else 0
        BrainrotSeeds := if (TD := TDControllerRef?) then TD.EconomyManager.GetCurrencyAmount(Player, "BrainrotGod Seed") else 0
        SecretSeeds := if (TD := TDControllerRef?) then TD.EconomyManager.GetCurrencyAmount(Player, "Secret Seed") else 0
        OGSeeds := if (TD := TDControllerRef?) then TD.EconomyManager.GetCurrencyAmount(Player, "OG Seed") else 0

        set MainRef.CharacterTextButton1 = S2M1("Common Seed")
        set MainRef.CharacterTypeButton1 = S2M1("Seeds")
        set MainRef.CharacterIncomeTextButton1 = S2M1("Owned: {CommonSeeds}")

        set MainRef.CharacterTextButton2 = S2M1("Rare Seed")
        set MainRef.CharacterTypeButton2 = S2M1("Seeds")
        set MainRef.CharacterIncomeTextButton2 = S2M1("Owned: {RareSeeds}")

        set MainRef.CharacterTextButton3 = S2M1("Epic Seed")
        set MainRef.CharacterTypeButton3 = S2M1("Seeds")
        set MainRef.CharacterIncomeTextButton3 = S2M1("Owned: {EpicSeeds}")

        set MainRef.CharacterTextButton4 = S2M1("Legendary Seed")
        set MainRef.CharacterTypeButton4 = S2M1("Seeds")
        set MainRef.CharacterIncomeTextButton4 = S2M1("Owned: {LegendarySeeds}")

        set MainRef.CharacterTextButton5 = S2M1("Mythic Seed")
        set MainRef.CharacterTypeButton5 = S2M1("Seeds")
        set MainRef.CharacterIncomeTextButton5 = S2M1("Owned: {MythicSeeds}")

        set MainRef.CharacterTextButton6 = S2M1("BrainrotGod Seed")
        set MainRef.CharacterTypeButton6 = S2M1("Seeds")
        set MainRef.CharacterIncomeTextButton6 = S2M1("Owned: {BrainrotSeeds}")

        set MainRef.CharacterTextButton7 = S2M1("Secret Seed")
        set MainRef.CharacterTypeButton7 = S2M1("Seeds")
        set MainRef.CharacterIncomeTextButton7 = S2M1("Owned: {SecretSeeds}")

        set MainRef.CharacterTextButton8 = S2M1("OG Seed")
        set MainRef.CharacterTypeButton8 = S2M1("Seeds")
        set MainRef.CharacterIncomeTextButton8 = S2M1("Owned: {OGSeeds}")

    SaveInventoryToPersistenceFromStoredState(Player : player) : void =
        if (PMgr := TDPersistenceManagerRef?):
            var FarmSlots : []saved_inventory_slot = array{}
            for (S : GetAllFarmSlotsReadonly(Player)):
                set FarmSlots += array{saved_inventory_slot{
                    CharacterName := S.CharacterName,
                    CharacterRarity := S.CharacterRarity,
                    CharacterIncome := S.CharacterIncome,
                    CharacterIncomeInt := S.CharacterIncomeInt,
                    CharacterUpgradeLevel := S.CharacterUpgradeLevel,
                    SlotType := S.SlotType
                }}

            var TowerSlots : []saved_inventory_slot = array{}
            for (S : GetAllTowerSlotsReadonly(Player)):
                set TowerSlots += array{saved_inventory_slot{
                    CharacterName := S.CharacterName,
                    CharacterRarity := S.CharacterRarity,
                    CharacterIncome := S.CharacterIncome,
                    CharacterIncomeInt := S.CharacterIncomeInt,
                    CharacterUpgradeLevel := S.CharacterUpgradeLevel,
                    SlotType := S.SlotType
                }}

            PMgr.SaveFarmInventorySlots(Player, FarmSlots)
            PMgr.SaveTowerInventorySlots(Player, TowerSlots)

    SaveInventoryToPersistence(Player : player) : void =
        # Persist latest in-memory edits for this player into PlayerData first.
        SaveWorkingState(Player)
        SaveInventoryToPersistenceFromStoredState(Player)