
using { /Fortnite.com/Devices }
using { /Fortnite.com/UI }
using { /Verse.org/Simulation }
using { /Verse.org/Assets }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }

log_gui_manager := class(log_channel){}

# <---------------------------- ENUMS ----------------------------> #

SlotPurpose := enum{
    HUD,
    Shop
}

SlotType := enum{
    Session,
    Persistent
}

# <---------------------------- HELPER CLASSES ----------------------------> #

UpgradeHandler := class() {
    Device : gui_manager
    Upgrade : UpgradeDefinition

    HandlerFunction(Message : widget_message) : void = {
        Device.UpgradeButtonOnClick(Message, Upgrade)
    }
}

DuplicateUpgradeHandler := class() {
    Device : gui_manager
    ExistingUpgrade : UpgradeInstance
    NewUpgrade : UpgradeDefinition

    HandlerFunction(Message : widget_message) : void = {
        Device.DuplicateUpgradeButtonOnClick(Message, ExistingUpgrade, NewUpgrade)
    }
}

PanelButtonHoveredHandler := class() {
    Device : gui_manager
    Outline : Materials.MI_UEFN_UI_Button_Outline
    Button : button
    Hovered : logic

    HandlerFunction(Message : widget_message) : void = {
        Device.OnPanelButtonHovered(Outline, Button, Hovered)
    }
}

IconButtonHoveredHandler := class() {
    Device : gui_manager
    Outline : Materials.MI_UEFN_UI_Button_Outline_BorderSlots
    Hovered : logic

    HandlerFunction(Message : widget_message) : void = {
        Device.OnIconButtonHovered(Outline, Hovered)
    }
}

PurchaseSlotsHandler := class() {
    Device : gui_manager
    Type : SlotType
    Cost : int

    HandlerFunction(Message : widget_message) : void = {
        Device.UnlockSlotUpgradeButtonOnClick(Message, Type, Cost)
    }
}

gui_manager := class(creative_device):

    Logger:log = log{Channel:=log_gui_manager}

    @editable
    PlayerDataManager : player_data_manager = player_data_manager{}
    @editable
    UpgradeManager : upgrade_manager = upgrade_manager{}
    @editable
    EconomyManager : economy_manager = economy_manager{}

    MAX_SESSION_SLOTS : int = 4
    MAX_PERSISTENT_SLOTS : int = 3

    UpgradeScoreJump : []int = array{50, 100, 150, 200, 250} # Each element will be that much score from the last. The last one will repeat

    # <---------------------------- MAPS ----------------------------> #

    UIBackgroundTexture : [Rarities]texture = map{
        Rarities.Common => Textures.CommonRarityUpgradeCard
        Rarities.Uncommon => Textures.UncommonRarityUpgradeCard
        Rarities.Rare => Textures.RareRarityUpgradeCard
        Rarities.Epic => Textures.EpicRarityUpgradeCard
        Rarities.Legendary => Textures.LegendaryRarityUpgradeCard
        Rarities.Mythic => Textures.MythicRarityUpgradeCard
    }

    Session_UIIconBoxTexture : [Rarities]texture = map{
        Rarities.Common => Textures.Common_RarityIconBorder
        Rarities.Uncommon => Textures.Uncommon_RarityIconBorder
        Rarities.Rare => Textures.Rare_RarityIconBorder
        Rarities.Epic => Textures.Epic_RarityIconBorder
        Rarities.Legendary => Textures.Legendary_RarityIconBorder
        Rarities.Mythic => Textures.Mythic_RarityIconBorder
    }

    Persistent_UIIconBoxTexture : [Rarities]texture = map{
        Rarities.Common => Textures.Common_RarityIconBorder
        Rarities.Uncommon => Textures.Uncommon_RarityIconBorder
        Rarities.Rare => Textures.Rare_RarityIconBorder
        Rarities.Epic => Textures.Epic_RarityIconBorder
        Rarities.Legendary => Textures.Legendary_RarityIconBorder
        Rarities.Mythic => Textures.Mythic_RarityIconBorder
    }

    UIUpgradeIconTexture : [UpgradeTypes]texture = map{
        UpgradeTypes.Health => Textures.health
        UpgradeTypes.Damage => Textures.Damage
        UpgradeTypes.Speed => Textures.boots
        UpgradeTypes.SlowingBullets => Textures.SlowingBullets
        UpgradeTypes.KnockbackBullets => Textures.KnockbackBullets
        UpgradeTypes.FloatingBullets => Textures.FloatingBullets
        UpgradeTypes.StasisBullets => Textures.FloatingBullets
        UpgradeTypes.Evasion => Textures.InvisibleBullets
        UpgradeTypes.WoundingBullets => Textures.WoundingBullets
    }

    # Need to adjust these
    UIUpgradeAmounts : [Rarities]string = map{
        Rarities.Common => "5",
        Rarities.Uncommon => "10",
        Rarities.Rare => "15",
        Rarities.Epic => "20",
        Rarities.Legendary => "25",
        Rarities.Mythic => "30"
    }

    # I am going to use these for the max values as well
    RarityUpgradeMeterAmounts : [Rarities]float = map{
        Rarities.Common => 1.0,
        Rarities.Uncommon => 2.0,
        Rarities.Rare => 4.0,
        Rarities.Epic => 8.0,
        Rarities.Legendary => 16.0,
        Rarities.Mythic => 32.0
    }

    PendingUpgradeTextures : [int]texture = map{
        1 => Textures.T_OneUpgradeAvailable
        2 => Textures.T_TwoUpgradesAvailable
        3 => Textures.T_ThreeUpgradesAvailable
        4 => Textures.T_ThreePlusUpgradesAvailable
    }

    # <---------------------------- GUI HELPER FUNCTIONS ----------------------------> #

    StringToMessage<localizes>(text : string): message = "{text}"
    IntToMessage<localizes>(text : int): message = "{text}"

    CreateUpgradeSlotOverlay(Style : UpgradeStyles, UpgradeRarity : Rarities, UpgradeType : UpgradeTypes, UpgradeMeterProgress : float, TileSize : vector2, IconSize : vector2, IncludeProgress : logic): overlay =
        case(Style):
            UpgradeStyles.Session => 
                if (IconBox := Session_UIIconBoxTexture[UpgradeRarity]):
                    return CreateUpgradeSlotTemplate(IconBox, UpgradeRarity, UpgradeType, UpgradeMeterProgress, TileSize, IconSize, IncludeProgress)
            UpgradeStyles.Persistent =>
                if (IconBox := Persistent_UIIconBoxTexture[UpgradeRarity]):
                    return CreateUpgradeSlotTemplate(IconBox, UpgradeRarity, UpgradeType, UpgradeMeterProgress, TileSize, IconSize, IncludeProgress)
        # To satisfy compiler
        return overlay{}

    CreateLockedUpgradeOverlay(LockedStyle : UpgradeStyles, TileSize : vector2): overlay =
        case(LockedStyle):
            UpgradeStyles.Session => 
                return CreateUpgradeSlotSingleTemplate(texture_block{DefaultImage := Textures.Empty_Locked_RarityIconBorder, DefaultDesiredSize := TileSize})
            UpgradeStyles.Persistent =>
                return CreateUpgradeSlotSingleTemplate(texture_block{DefaultImage := Textures.Persistant_RarityIconBorder, DefaultDesiredSize := TileSize})

    CreateEmptyUpgradeOverlay(LockedStyle : UpgradeStyles, TileSize : vector2): overlay =
        case(LockedStyle):
            UpgradeStyles.Session => 
                return CreateUpgradeSlotSingleTemplate(texture_block{DefaultImage := Textures.Empty_RarityIconBorder, DefaultDesiredSize := TileSize})
            UpgradeStyles.Persistent =>
                return CreateUpgradeSlotSingleTemplate(texture_block{DefaultImage := Textures.Persistant_Available_RarityIconBorder, DefaultDesiredSize := TileSize})

    # RETURN: An array of stack_box_slots for players upgrades
    CreateUpgradeStackBoxSlots(
    Style : UpgradeStyles,
    UnlockedUpgradeSlots : int,
    LockedUpgradeSlots : int,
    Purpose : SlotPurpose,
    ?MaybeOccupiedUpgradeSlots : ?[]UpgradeInstance = false):[]stack_box_slot=
        var UpgradeStackBoxSlots : []stack_box_slot = array{}
        var EmptyUpgradeSlots : int = UnlockedUpgradeSlots
        # Defaults for HUD
        var TileSize : vector2 = vector2{ X := 110.0, Y := 110.0}
        var IconSize : vector2 = vector2{ X := 55.0, Y := 55.0}
        var IncludeProgressBar : logic = true
        if (Purpose = SlotPurpose.Shop):
            set TileSize = vector2{ X := 170.0, Y := 170.0}
            set IconSize = vector2{ X := 85.0, Y := 85.0}
            set IncludeProgressBar = false

        # Create occupied slots
        if (OccupiedSlots : []UpgradeInstance = MaybeOccupiedUpgradeSlots?):
            set EmptyUpgradeSlots -= OccupiedSlots.Length
            for(Upgrade : OccupiedSlots):
                UpgradeSlotOverlay := CreateUpgradeSlotOverlay(Style, Upgrade.Definition.Rarity, Upgrade.Definition.Type, Upgrade.UpgradeMeterProgress, TileSize, IconSize, IncludeProgressBar)
                set UpgradeStackBoxSlots += array{
                    CreateUpgradeSlot(Purpose, UpgradeSlotOverlay)                    
                }
        # Create empty slots
        for(Number := 1..EmptyUpgradeSlots):
            set UpgradeStackBoxSlots += array{
                stack_box_slot:
                    Padding := margin{ Top := 5.0, Left := 5.0, Right := 5.0, Bottom := 5.0 }
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Center
                    Widget := CreateEmptyUpgradeOverlay(Style, TileSize)
            }
        # Create locked slots
        for(Number := 1..LockedUpgradeSlots):
            set UpgradeStackBoxSlots += array{
                stack_box_slot:
                    Padding := margin{ Top := 5.0, Left := 5.0, Right := 5.0, Bottom := 5.0 }
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Center
                    Widget := CreateLockedUpgradeOverlay(Style, TileSize)
            }
        return UpgradeStackBoxSlots

    # RETURNS: an the duplicate upgrade instance if upgrade is a duplicate, false if not a duplicate
    IsUpgradeDuplicate(Agent : agent, NewUpgrade : UpgradeDefinition):?UpgradeInstance =
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            for (PlayerUpgrade : AgentData.Session_Upgrades):
                # Is the upgrade a duplicate?
                if (PlayerUpgrade.Definition.Type = NewUpgrade.Type):
                    return option{PlayerUpgrade}
            for (PlayerUpgrade : AgentData.Persistent_Upgrades):
                # Is the upgrade a duplicate?
                if (PlayerUpgrade.Definition.Type = NewUpgrade.Type):
                    return option{PlayerUpgrade}
        return false

    RedrawPlayerSessionUpgradeSlots(PlayerScreenCanvas : overlay, AgentData : agent_data):void = 
        Print("Redrawing players Session Upgrade slots")
        # Find players stack_box_slots
        if (SessionUpgrades_StackBox := stack_box[stack_box[stack_box[PlayerScreenCanvas.Slots[0].Widget].Slots[0].Widget].Slots[1].Widget]):
            # Clear all stack_box_slots
            for (Slot : AgentData.SessionUpgradeSlots):
                SessionUpgrades_StackBox.RemoveWidget(Slot.Widget)
            # Add new slots
            LockedUpgradeSlots : int = MAX_SESSION_SLOTS - AgentData.UnlockedUpgradeSlotsAmount_Session
            SessionUpgrades := AgentData.Session_Upgrades
            set AgentData.SessionUpgradeSlots = CreateUpgradeStackBoxSlots(UpgradeStyles.Session, AgentData.UnlockedUpgradeSlotsAmount_Session,
                LockedUpgradeSlots,
                SlotPurpose.HUD,
                ?MaybeOccupiedUpgradeSlots := option{SessionUpgrades})
            for (Slot : AgentData.SessionUpgradeSlots):
                SessionUpgrades_StackBox.AddWidget(Slot)

    RedrawPlayerPersistentUpgradeSlots(PlayerScreenCanvas : overlay, AgentData : agent_data):void = 
        Print("Redrawing players Persistent Upgrade slots")
        # Find players stack_box_slots
        if (PersistentUpgrades_StackBox := stack_box[stack_box[stack_box[PlayerScreenCanvas.Slots[0].Widget].Slots[1].Widget].Slots[1].Widget]):
            # Clear all stack_box_slots
            for (Slot : AgentData.PersistentUpgradeSlots):
                PersistentUpgrades_StackBox.RemoveWidget(Slot.Widget)
            # Add new slots
            LockedUpgradeSlots : int = MAX_PERSISTENT_SLOTS - AgentData.UnlockedUpgradeSlotsAmount_Persistent
            PersistentUpgrades := AgentData.Persistent_Upgrades
            set AgentData.PersistentUpgradeSlots = CreateUpgradeStackBoxSlots(UpgradeStyles.Persistent, AgentData.UnlockedUpgradeSlotsAmount_Persistent,
                LockedUpgradeSlots,
                SlotPurpose.HUD,
                ?MaybeOccupiedUpgradeSlots := option{PersistentUpgrades})
            for (Slot : AgentData.PersistentUpgradeSlots):
                PersistentUpgrades_StackBox.AddWidget(Slot)

    GenerateUpgradePrompt(Agent : agent):void =
        if (AgentData := PlayerDataManager.AgentMap[Agent], PendingUpgrade := AgentData.PendingUpgrades[0]):
            UpgradeCanvas := CreateUpgradeCanvas(Agent, PendingUpgrade)

            if (Player := player[Agent], PlayerUI := GetPlayerUI[Player]):
                # Adds the UI to the players screen and switches control from character to Upgrade UI
                PlayerUI.AddWidget(UpgradeCanvas, player_ui_slot{InputMode := ui_input_mode.All})
                if (set PlayerDataManager.AgentMap[Player].MaybeUpgradeCanvas = option{UpgradeCanvas}) {} # Store a reference of the UI in the agent data so we can remove it later

    # <---------------------------- EVENT HANDLERS ----------------------------> #

    OnPanelButtonHovered(OutlineMaterial : Materials.MI_UEFN_UI_Button_Outline, Button : button, Hovered : logic):void=
        if (PanelBackground := texture_block[overlay[overlay[Button.Slot.Widget].Slots[1].Widget].Slots[0].Widget]):
            if (Hovered = true):
                set OutlineMaterial.Trans_Hovered = 1.0
                PanelBackground.SetDesiredSize(vector2{ X := 400.0, Y := 648.0})
            else:
                set OutlineMaterial.Trans_Hovered = 0.0
                PanelBackground.SetDesiredSize(vector2{ X := 370.0, Y := 600.0})
    
    OnIconButtonHovered(OutlineMaterial : Materials.MI_UEFN_UI_Button_Outline_BorderSlots, Hovered : logic):void=
        if (Hovered = true):
            set OutlineMaterial.Trans_Hovered = 1.0
        else:
            set OutlineMaterial.Trans_Hovered = 0.0

    UpgradeButtonOnClick(Message : widget_message, Upgrade : UpgradeDefinition) : void =
        Print("Upgrade chosen: {Upgrade.Name}")
        if (PlayerUI := GetPlayerUI[Message.Player], AgentData := PlayerDataManager.AgentMap[Message.Player]):
            if (MaybeUpgradeCanvas := AgentData.MaybeUpgradeCanvas?):
                PlayerUI.RemoveWidget(MaybeUpgradeCanvas)
                set AgentData.MaybeUpgradeCanvas = false
            if (MaybeScreenCanvas := AgentData.MaybeScreenCanvas?):
                Print("Found Screen Canvas")
                set AgentData.Session_Upgrades += array{UpgradeInstance{Definition := Upgrade, UpgradeMeterProgress := 0.0}} # Add upgrade to player data
                # Remove the upgrade from pending upgrades
                if (Value := AgentData.PendingUpgrades.Slice[1, AgentData.PendingUpgrades.Length]):
                    set AgentData.PendingUpgrades = Value
                else:
                    set AgentData.PendingUpgrades = array{}
                RedrawPlayerSessionUpgradeSlots(MaybeScreenCanvas, AgentData)
                UpdateUpgradePendingUI(Message.Player)

        # Award player the boost.
        UpgradeManager.UpgradeApplicationInterface(Message.Player, Upgrade)

    ScrapUpgradeButtonOnClick(Message : widget_message):void=
        Print("Player has tried to scrap upgrade")

    UnlockSlotUpgradeButtonOnClick(Message : widget_message, Type : SlotType, Cost : int):void=
        Print("Player has tried to buy an upgrade slot")
        HasEnough : logic = EconomyManager.HasEnoughFragments(Message.Player, Cost)
        if (HasEnough = true):
            Print("Player has enough fragments. Unlocking slot...")
            if (AgentData := PlayerDataManager.AgentMap[Message.Player]):
                case(Type):
                    SlotType.Session =>
                        set AgentData.UnlockedUpgradeSlotsAmount_Session += 1
                        if (MaybeScreenCanvas := AgentData.MaybeScreenCanvas?):
                            RedrawPlayerSessionUpgradeSlots(MaybeScreenCanvas, AgentData)
                    SlotType.Persistent =>
                        set AgentData.UnlockedUpgradeSlotsAmount_Persistent += 1
                        if (MaybeScreenCanvas := AgentData.MaybeScreenCanvas?):
                            RedrawPlayerPersistentUpgradeSlots(MaybeScreenCanvas, AgentData)
                # Redraw UI
                if (PlayerUI := GetPlayerUI[Message.Player], MaybePurchaseSlotsCanvas := AgentData.MaybePurchaseSlotsCanvas?):
                    EconomyManager.RemoveFragments(Message.Player, Cost)
                    UpdatedCanvas := CreatePurchaseSlotsShopCanvas(Message.Player)
                    PlayerUI.AddWidget(UpdatedCanvas, player_ui_slot{InputMode := ui_input_mode.All})
                    PlayerUI.RemoveWidget(MaybePurchaseSlotsCanvas)
                    set AgentData.MaybePurchaseSlotsCanvas = option{UpdatedCanvas}
        else:
            Print("Player does not have enough fragments. Showing Not Enough UI...")
            spawn{ ShowNotEnoughFragmentsCanvas(Message.Player) }

    DuplicateUpgradeButtonOnClick(Message : widget_message, ExistingUpgrade : UpgradeInstance, DuplicateUpgrade : UpgradeDefinition): void =
        Print("Upgrading Duplicate Upgrade: {ExistingUpgrade.Definition.Name} with: {DuplicateUpgrade.Name}")
        if (AgentData := PlayerDataManager.AgentMap[Message.Player]):
            # Remove Upgrade UI
            if (PlayerUI := GetPlayerUI[Message.Player], MaybeUpgradeCanvas := AgentData.MaybeUpgradeCanvas?):
                PlayerUI.RemoveWidget(MaybeUpgradeCanvas)
            # If the new upgrade is rarer than current, give new
            if (UpgradeManager.RarityWeights[DuplicateUpgrade.Rarity] < UpgradeManager.RarityWeights[ExistingUpgrade.Definition.Rarity]): # Could be simplified if I store a "Tier" var in upgrade instance
                UpgradeManager.IncreaseUpgradeTier(ExistingUpgrade, Message.Player, option{DuplicateUpgrade.Rarity})
            # If upgrades are of same rarity, give rarity above
            else if (ExistingUpgrade.Definition.Rarity = DuplicateUpgrade.Rarity):
                UpgradeManager.IncreaseUpgradeTier(ExistingUpgrade, Message.Player, false)
            # Duplicate upgrade rarity is below existing
            else:
                Print("Adding to the upgrades meter progress")
                if (set ExistingUpgrade.UpgradeMeterProgress += RarityUpgradeMeterAmounts[DuplicateUpgrade.Rarity]) {}
                # If the upgrade meter has filled then award next tier
                if (ExistingUpgrade.UpgradeMeterProgress >= RarityUpgradeMeterAmounts[ExistingUpgrade.Definition.Rarity]):
                    Print("Upgrade meter full, upgrading upgrade to next tier")
                    UpgradeManager.IncreaseUpgradeTier(ExistingUpgrade, Message.Player, false)
            # Remove the upgrade from pending upgrades
            if (Value := AgentData.PendingUpgrades.Slice[1, AgentData.PendingUpgrades.Length]):
                set AgentData.PendingUpgrades = Value
            else:
                set AgentData.PendingUpgrades = array{}
            UpdateUpgradePendingUI(Message.Player)

            if (PlayerScreenCanvas := AgentData.MaybeScreenCanvas?):
                RedrawPlayerSessionUpgradeSlots(PlayerScreenCanvas, AgentData)

    ScrapperShopCloseButtonOnClick(Message : widget_message):void=
        if (AgentData := PlayerDataManager.AgentMap[Message.Player]):
            if (Player := player[Message.Player], PlayerUI := GetPlayerUI[Player], MaybeScrapShopCanvas := AgentData.MaybeScrapperShopCanvas?):
                PlayerUI.RemoveWidget(MaybeScrapShopCanvas)
                set AgentData.MaybeScrapperShopCanvas = false

    PurchaseSlotsShopCloseButtonOnClick(Message : widget_message):void=
        if (AgentData := PlayerDataManager.AgentMap[Message.Player]):
            if (Player := player[Message.Player], PlayerUI := GetPlayerUI[Player], MaybePurchaseSlotsCanvas := AgentData.MaybePurchaseSlotsCanvas?):
                PlayerUI.RemoveWidget(MaybePurchaseSlotsCanvas)
                set AgentData.MaybePurchaseSlotsCanvas = false

    UpdateUpgradePendingUI(Agent : agent):void=
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            if (Player := player[Agent], PlayerUI := GetPlayerUI[Player]):
                if (AgentData.PendingUpgrades.Length = 0):
                    if (MaybeUpgradePendingCanvas := AgentData.MaybeUpgradePendingCanvas?):
                        PlayerUI.RemoveWidget(MaybeUpgradePendingCanvas)
                    set AgentData.MaybeUpgradePendingCanvas = false
                    return
                else if (AgentData.PendingUpgrades.Length >= 5):
                    # No change needed, player will already have the correct UI
                    return
                else:
                    if (NewTexture := PendingUpgradeTextures[AgentData.PendingUpgrades.Length]):
                        if (MaybeUpgradePendingCanvas := AgentData.MaybeUpgradePendingCanvas?):
                            # Modify the image in the canvas
                            if (UpgradePendingTextureBlock : texture_block = texture_block[MaybeUpgradePendingCanvas.Slots[0].Widget]):
                                UpgradePendingTextureBlock.SetImage(NewTexture)
                                # TODO: See if it updates
                        else:
                            # Create the canvas as they done have one yet
                            UpgradePendingCanvas : overlay = overlay:
                                Slots := array{
                                    overlay_slot:
                                        Padding := margin{ Top := 0.0, Left := 25.0, Right := 0.0, Bottom := 190.0 }
                                        HorizontalAlignment := horizontal_alignment.Left
                                        VerticalAlignment := vertical_alignment.Bottom
                                        Widget := texture_block{
                                            DefaultImage := NewTexture
                                            DefaultDesiredSize := vector2{ X := 300.0, Y := 81.0}
                                        }
                                }
                            PlayerUI.AddWidget(UpgradePendingCanvas)
                            set AgentData.MaybeUpgradePendingCanvas = option{UpgradePendingCanvas}



    # <---------------------------- USER INTERFACE ----------------------------> #

    CreateUpgradeCanvas(Agent : agent, Upgrades : []UpgradeDefinition):canvas=
        Logger.Print("Creating upgrade canvas")
        
        var UpgradeStackBoxSlots : []stack_box_slot = array{}

        for (upgrade : Upgrades):
            if (BackgroundTexture := UIBackgroundTexture[upgrade.Rarity]):
                if (IconBoxTexture := Session_UIIconBoxTexture[upgrade.Rarity]):
                    if (Icon := UIUpgradeIconTexture[upgrade.Type]):
                        if (RarityString := UpgradeManager.RarityToString[upgrade.Rarity]):
                            RarityMessage := StringToMessage(RarityString)
                            if (UpgradeAmount := UIUpgradeAmounts[upgrade.Rarity]):
                                SubText := "+" + UpgradeAmount + "% " + upgrade.SubText
                                ButtonOutline : Materials.MI_UEFN_UI_Button_Outline = Materials.MI_UEFN_UI_Button_Outline{}
                                UpgradeButton := button:
                                    Slot := button_slot{
                                        Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                        HorizontalAlignment := horizontal_alignment.Fill
                                        VerticalAlignment := vertical_alignment.Fill
                                        Widget := overlay:
                                            Slots := array{
                                                # Button Outline
                                                overlay_slot:
                                                    Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                                    HorizontalAlignment := horizontal_alignment.Fill
                                                    VerticalAlignment := vertical_alignment.Fill
                                                    Widget := material_block{
                                                        DefaultImage := ButtonOutline
                                                    }
                                                # Content Container
                                                overlay_slot:
                                                    Padding := margin{ Top := 15.0, Left := 15.0, Right := 15.0, Bottom := 15.0 }
                                                    HorizontalAlignment := horizontal_alignment.Fill
                                                    VerticalAlignment := vertical_alignment.Fill
                                                    Widget := overlay:
                                                        Slots := array{
                                                            # Panel Background
                                                            overlay_slot:
                                                                Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                                                HorizontalAlignment := horizontal_alignment.Fill
                                                                VerticalAlignment := vertical_alignment.Center
                                                                Widget := texture_block{
                                                                    DefaultImage := BackgroundTexture
                                                                    DefaultDesiredSize := vector2{ X := 370.0, Y := 600.0}
                                                                }
                                                            # Panel Content
                                                            overlay_slot:
                                                                Padding := margin{ Top := 25.0, Left := 25.0, Right := 25.0, Bottom := 25.0 }
                                                                HorizontalAlignment := horizontal_alignment.Fill
                                                                VerticalAlignment := vertical_alignment.Fill
                                                                Widget := stack_box:
                                                                    Orientation := orientation.Vertical
                                                                    Slots := array{
                                                                        # Icon Container
                                                                        stack_box_slot:
                                                                            Padding := margin{ Top := 40.0, Left := 40.0, Right := 40.0, Bottom := 0.0 }
                                                                            HorizontalAlignment := horizontal_alignment.Fill
                                                                            VerticalAlignment := vertical_alignment.Fill # Maybe center here when we specify stack_blox allocation
                                                                            Widget := overlay:
                                                                                Slots := array{
                                                                                    # Container Background
                                                                                    overlay_slot:
                                                                                        Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                                                                        HorizontalAlignment := horizontal_alignment.Center
                                                                                        VerticalAlignment := vertical_alignment.Center
                                                                                        Widget := texture_block{
                                                                                            DefaultImage := IconBoxTexture
                                                                                            DefaultDesiredSize := vector2{ X := 240.0, Y := 240.0}
                                                                                        }
                                                                                    # Icon
                                                                                    overlay_slot:
                                                                                        Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 30.0 }
                                                                                        HorizontalAlignment := horizontal_alignment.Center
                                                                                        VerticalAlignment := vertical_alignment.Center
                                                                                        Widget := texture_block{
                                                                                            DefaultImage := Icon
                                                                                            DefaultDesiredSize := vector2{ X := 120.0, Y := 120.0}
                                                                                        }
                                                                                }
                                                                        # Upgrade Text
                                                                        stack_box_slot:
                                                                            Padding := margin{ Top := 20.0, Left := 0.0, Right := 0.0, Bottom := 20.0 }
                                                                            HorizontalAlignment := horizontal_alignment.Fill
                                                                            VerticalAlignment := vertical_alignment.Fill
                                                                            Widget := stack_box:
                                                                                Orientation := orientation.Vertical
                                                                                Slots := array{
                                                                                    # Rarity Text
                                                                                    stack_box_slot:
                                                                                        Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                                                                        HorizontalAlignment := horizontal_alignment.Fill
                                                                                        VerticalAlignment := vertical_alignment.Top
                                                                                        Widget := text_block:
                                                                                            DefaultText := RarityMessage
                                                                                            DefaultTextColor := color{ R := 1.0, G := 1.0, B := 1.0 } # White
                                                                                            DefaultTextOpacity := 1.0
                                                                                            DefaultTextSize := 32.0
                                                                                            DefaultJustification := text_justification.Center
                                                                                            # Shadow
                                                                                            DefaultShadowColor := color{ R := 0.0, G := 0.0, B := 0.0 } # Black
                                                                                            DefaultShadowOpacity := 1.0
                                                                                            DefaultShadowOffset := option{ vector2{ X := 1.0, Y := 2.0 } }
                                                                                    # Title Text
                                                                                    stack_box_slot:
                                                                                        Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                                                                        HorizontalAlignment := horizontal_alignment.Fill
                                                                                        VerticalAlignment := vertical_alignment.Center
                                                                                        Widget := text_block:
                                                                                            DefaultText := StringToMessage(upgrade.Name)
                                                                                            DefaultTextColor := color{ R := 1.0, G := 1.0, B := 1.0 } # White
                                                                                            DefaultTextOpacity := 1.0
                                                                                            DefaultTextSize := 32.0
                                                                                            DefaultJustification := text_justification.Center
                                                                                            # Shadow
                                                                                            DefaultShadowColor := color{ R := 0.0, G := 0.0, B := 0.0 } # Black
                                                                                            DefaultShadowOpacity := 1.0
                                                                                            DefaultShadowOffset := option{ vector2{ X := 1.0, Y := 1.0 } }
                                                                                    # Details Text
                                                                                    stack_box_slot:
                                                                                        Padding := margin{ Top := 20.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                                                                        HorizontalAlignment := horizontal_alignment.Fill
                                                                                        VerticalAlignment := vertical_alignment.Bottom
                                                                                        Widget := text_block:
                                                                                            DefaultText := StringToMessage(SubText)
                                                                                            DefaultTextColor := color{ R := 0.4, G := 1.0, B := 0.28 } # Green
                                                                                            DefaultTextOpacity := 1.0
                                                                                            DefaultTextSize := 26.0
                                                                                            DefaultJustification := text_justification.Center
                                                                                            # Shadow
                                                                                            DefaultShadowColor := color{ R := 0.0, G := 0.0, B := 0.0 } # Black
                                                                                            DefaultShadowOpacity := 0.5
                                                                                            DefaultShadowOffset := option{ vector2{ X := 1.0, Y := 1.0 } }

                                                                                }
                                                                    }
                                                        }
                                            }
                                    }
                                UpgradeButton.HighlightEvent().Subscribe(PanelButtonHoveredHandler{Device:=Self, Outline := ButtonOutline, Button := UpgradeButton, Hovered := true}.HandlerFunction)
                                UpgradeButton.UnhighlightEvent().Subscribe(PanelButtonHoveredHandler{Device:=Self, Outline := ButtonOutline, Button := UpgradeButton, Hovered := false}.HandlerFunction)
                                IsDuplicate : ?UpgradeInstance = IsUpgradeDuplicate(Agent, upgrade)
                                if (Duplicate := IsDuplicate?):
                                    # TODO: I need to check if existing is max and then grey out and disable button
                                    UpgradeButton.OnClick().Subscribe(DuplicateUpgradeHandler{Device:=Self, ExistingUpgrade := Duplicate, NewUpgrade := upgrade}.HandlerFunction)
                                else:
                                    UpgradeButton.OnClick().Subscribe(UpgradeHandler{Device:=Self, Upgrade := upgrade}.HandlerFunction)
                                set UpgradeStackBoxSlots += array{
                                    stack_box_slot:
                                        Padding := margin{ Top := 10.0, Left := 10.0, Right := 10.0, Bottom := 10.0 }
                                        HorizontalAlignment := horizontal_alignment.Center
                                        VerticalAlignment := vertical_alignment.Center
                                        Widget := UpgradeButton
                                }

        UpgradeCanvas : canvas = canvas:
            Slots := array{
                canvas_slot:
                    Anchors := anchors{ Minimum := vector2{ X := 0.5, Y := 0.5 }, Maximum := vector2{ X := 0.5, Y := 0.5 } }
                    Offsets := margin{ Top := 0.0, Left := 0.0, Right := 1185.0, Bottom := 660.0 }
                    Alignment := vector2{ X := 0.5, Y := 0.5 }
                    SizeToContent := true
                    ZOrder := 1
                    Widget := stack_box:
                        Orientation := orientation.Horizontal
                        Slots := UpgradeStackBoxSlots
                            
            }

        return UpgradeCanvas

    CreateUpgradeSlotSingleTemplate(UpgradeBackground : texture_block): overlay =
        return overlay:
                Slots := array{
                    # Upgrade background
                    overlay_slot:
                        Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Center
                        Widget := UpgradeBackground
                }

    CreateUpgradeSlotTemplate(IconBox : texture, UpgradeRarity : Rarities, UpgradeType : UpgradeTypes, UpgradeMeterProgress : float, TileSize : vector2, IconSize : vector2, IncludeProgress : logic): overlay =
        var OverlaySlots : []overlay_slot = array{}
        if (Icon := UIUpgradeIconTexture[UpgradeType]):
            if (UpgradeMeterMax := RarityUpgradeMeterAmounts[UpgradeRarity]):
                set OverlaySlots = array{
                    # Upgrade background
                    overlay_slot:
                        Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Center
                        Widget := texture_block{
                            DefaultImage := IconBox
                            DefaultDesiredSize := TileSize
                        }
                    # Upgrade icon
                    overlay_slot:
                        Padding := margin{ Top := 17.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Top
                        Widget := texture_block{
                            DefaultImage := Icon
                            DefaultDesiredSize := IconSize
                        }
                }
                if (IncludeProgress = true):
                    set OverlaySlots += array{
                        # Upgrade meter
                        overlay_slot:
                            Padding := margin{ Top := 4.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                            HorizontalAlignment := horizontal_alignment.Center
                            VerticalAlignment := vertical_alignment.Top
                            Widget := material_block{
                                DefaultImage := Materials.M_UI_LinearMeter_Inst{ProgressIsNormalized := 0.0,
                                    Progress := UpgradeMeterProgress,
                                    ProgressRangeMin := 0.0,
                                    ProgressRangeMax := UpgradeMeterMax,
                                    CornerRoundnessBottomLeft := 0.6,
                                    CornerRoundnessBottomRight := 0.6,
                                    CornerRoundnessTopLeft := 0.6,
                                    CornerRoundnessTopRight := 0.6
                                } # Need to set the colour to the upgrade maybe?
                                DefaultDesiredSize := vector2{ X := 80.0, Y := 8.0}
                            }
                    }
        return overlay{ Slots := OverlaySlots }

    CreateUpgradeTrackerCanvas(ProgressMax : float, ?progress : float = 0.0):canvas =
        Print("Creating Upgrade Tracker Canvas")
        if (ProgressScoreMax := UpgradeScoreJump[0]):
            return UpgradeTrackerCanvas : canvas = canvas:
                Slots := array{
                    canvas_slot:
                        Anchors := anchors{ Minimum := vector2{ X := 0.5, Y := 0.5 }, Maximum := vector2{ X := 0.5, Y := 0.5 } }
                        Offsets := margin{ Top := 0.0, Left := 0.0, Right := 100.0, Bottom := 100.0 }
                        Alignment := vector2{ X := 0.5, Y := 0.5 }
                        SizeToContent := false
                        ZOrder := 1
                        Widget := material_block{
                            DefaultImage := Materials.M_UI_RadialMeter_Inst{Progress := progress,
                                ProgressIsNormalized := 0.0,
                                ProgressRangeMin := 0.0,
                                ProgressRangeMax := ProgressScoreMax * 1.0,
                                PositionBegin := 0.2,
                                PositionEnd := 0.53,
                                EmptyColor := color{ R := 0.361, G := 0.361, B := 0.361}}
                        }
                }
        return canvas:

    CreateScreenCanvas(AgentData : agent_data):overlay=
        OccupiedPersistentSlots := AgentData.Persistent_Upgrades.Length
        EmptyPersistentSlots := AgentData.UnlockedUpgradeSlotsAmount_Persistent - OccupiedPersistentSlots
        LockedPersistentSlots := MAX_PERSISTENT_SLOTS - AgentData.UnlockedUpgradeSlotsAmount_Persistent
        LockedSessionSlots := MAX_SESSION_SLOTS - AgentData.UnlockedUpgradeSlotsAmount_Session

        set AgentData.SessionUpgradeSlots = CreateUpgradeStackBoxSlots(UpgradeStyles.Session, AgentData.UnlockedUpgradeSlotsAmount_Session, LockedSessionSlots, SlotPurpose.HUD)
        set AgentData.PersistentUpgradeSlots = CreateUpgradeStackBoxSlots(UpgradeStyles.Persistent, AgentData.UnlockedUpgradeSlotsAmount_Persistent, LockedPersistentSlots, SlotPurpose.HUD, ?MaybeOccupiedUpgradeSlots := option{AgentData.Persistent_Upgrades})

        CustomCanvas : overlay = overlay:
            Slots := array{
                # Players Upgrades
                overlay_slot:
                    Padding := margin{ Top := 0.0, Left := 475.0, Right := 600.0, Bottom := 60.0 }
                    HorizontalAlignment := horizontal_alignment.Fill
                    VerticalAlignment := vertical_alignment.Bottom
                    Widget := stack_box: # First
                        Orientation := orientation.Horizontal
                        Slots := array{
                            # Session Upgrades
                            stack_box_slot:
                                Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                HorizontalAlignment := horizontal_alignment.Left
                                VerticalAlignment := vertical_alignment.Fill
                                Distribution := option{0.6}
                                Widget := stack_box: # Second
                                    Orientation := orientation.Vertical
                                    Slots := array{
                                        # Upgrade type text
                                        stack_box_slot:
                                            Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                            HorizontalAlignment := horizontal_alignment.Center
                                            VerticalAlignment := vertical_alignment.Top
                                            Widget := texture_block{
                                                DefaultImage := Textures.SessionUpgradesText
                                                DefaultDesiredSize := vector2{ X := 100.0, Y := 20.0}
                                            }
                                        # Session upgrade cards
                                        stack_box_slot:
                                            Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                            HorizontalAlignment := horizontal_alignment.Left
                                            VerticalAlignment := vertical_alignment.Bottom
                                            Widget := stack_box: # Third
                                                Orientation := orientation.Horizontal
                                                Slots := AgentData.SessionUpgradeSlots
                                    }
                            # Persistent Upgrades
                            stack_box_slot:
                                Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                HorizontalAlignment := horizontal_alignment.Right
                                VerticalAlignment := vertical_alignment.Fill
                                Distribution := option{0.4}
                                Widget := stack_box:
                                    Orientation := orientation.Vertical
                                    Slots := array{
                                        # Upgrade type text
                                        stack_box_slot:
                                            Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                            HorizontalAlignment := horizontal_alignment.Center
                                            VerticalAlignment := vertical_alignment.Top
                                            Widget := texture_block{
                                                DefaultImage := Textures.PermanentUpgradesText
                                                DefaultDesiredSize := vector2{ X := 100.0, Y := 20.0}
                                            }
                                        # Session upgrade cards
                                        stack_box_slot:
                                            Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                            HorizontalAlignment := horizontal_alignment.Right
                                            VerticalAlignment := vertical_alignment.Bottom
                                            Widget := stack_box:
                                                Orientation := orientation.Horizontal
                                                Slots := AgentData.PersistentUpgradeSlots
                                    }
                        }
            }
        return CustomCanvas

    CreateUpgradeScrapperShopCanvas(Agent : agent):overlay =
        var ProcessedPersistentUpgradeStackBoxSlots : []stack_box_slot = array{}
        var ProcessedSessionUpgradeStackBoxSlots : []stack_box_slot = array{}
        var PlayerFragmentAmount : int = 0
        CloseButton : button_loud = button_loud{DefaultText := StringToMessage("Close")}
        CloseButton.OnClick().Subscribe(ScrapperShopCloseButtonOnClick)

        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            set PlayerFragmentAmount = AgentData.Fragments
            # Data needed for creating session slots
            OccupiedPersistentSlots := AgentData.Persistent_Upgrades.Length
            EmptyPersistentSlots := AgentData.UnlockedUpgradeSlotsAmount_Persistent - OccupiedPersistentSlots
            LockedPersistentSlots := MAX_PERSISTENT_SLOTS - AgentData.UnlockedUpgradeSlotsAmount_Persistent
            LockedSessionSlots := MAX_SESSION_SLOTS - AgentData.UnlockedUpgradeSlotsAmount_Session

            # Creates the session slots with the shop modifications
            var SessionUpgradeStackBoxSlots : []stack_box_slot = CreateUpgradeStackBoxSlots(
                UpgradeStyles.Session,
                AgentData.UnlockedUpgradeSlotsAmount_Session,
                LockedSessionSlots,
                SlotPurpose.Shop,
                ?MaybeOccupiedUpgradeSlots := option{AgentData.Session_Upgrades})
            # Creates the persistent slots with the shop modifications
            var PersistentUpgradeStackBoxSlots : []stack_box_slot = CreateUpgradeStackBoxSlots(
                UpgradeStyles.Persistent,
                AgentData.UnlockedUpgradeSlotsAmount_Persistent,
                LockedPersistentSlots,
                SlotPurpose.Shop,
                ?MaybeOccupiedUpgradeSlots := option{AgentData.Persistent_Upgrades})
            
            for(SessionSlot : SessionUpgradeStackBoxSlots):
                UpgradeButton : button = button:
                    Slot := button_slot:
                        Widget := SessionSlot.Widget
                UpgradeButton.OnClick().Subscribe(ScrapUpgradeButtonOnClick)
                if (ButtonMaterial := material_block[overlay[SessionSlot.Widget].Slots[0].Widget]):
                    MaterialImage := ButtonMaterial.GetImage()
                    if (ButtonOutline := Materials.MI_UEFN_UI_Button_Outline_BorderSlots[MaterialImage]):
                        UpgradeButton.HighlightEvent().Subscribe(IconButtonHoveredHandler{Device:=Self, Outline := ButtonOutline, Hovered := true}.HandlerFunction)
                        UpgradeButton.UnhighlightEvent().Subscribe(IconButtonHoveredHandler{Device:=Self, Outline := ButtonOutline, Hovered := false}.HandlerFunction)
                StackBoxSlot : stack_box_slot = stack_box_slot:
                    Padding := margin{ Top := 10.0, Left := 10.0, Right := 10.0, Bottom := 10.0 }
                    HorizontalAlignment := horizontal_alignment.Fill
                    VerticalAlignment := vertical_alignment.Fill
                    Widget := UpgradeButton
                set ProcessedSessionUpgradeStackBoxSlots += array{StackBoxSlot}
            for(PermanentSlot : PersistentUpgradeStackBoxSlots):
                UpgradeButton : button = button:
                    Slot := button_slot:
                        Widget := PermanentSlot.Widget
                StackBoxSlot : stack_box_slot = stack_box_slot:
                    Padding := margin{ Top := 10.0, Left := 10.0, Right := 10.0, Bottom := 10.0 }
                    HorizontalAlignment := horizontal_alignment.Fill
                    VerticalAlignment := vertical_alignment.Fill
                    Widget := UpgradeButton
                set ProcessedPersistentUpgradeStackBoxSlots += array{StackBoxSlot}

        return overlay:
            Slots := array{
                # Background Image
                overlay_slot:
                    Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                    HorizontalAlignment := horizontal_alignment.Fill
                    VerticalAlignment := vertical_alignment.Fill
                    Widget := texture_block{
                        DefaultImage := Shop_UI.Upgrade_remover__3_
                    }
                # Session Upgrades
                overlay_slot:
                    Padding := margin{ Top := -210.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Center
                    Widget := stack_box:
                        Orientation := orientation.Horizontal
                        Slots := ProcessedSessionUpgradeStackBoxSlots
                # Permanent Upgrades
                overlay_slot:
                    Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Center
                    Widget := stack_box:
                        Orientation := orientation.Horizontal
                        Slots := ProcessedPersistentUpgradeStackBoxSlots
                # Fragments Amount Text
                overlay_slot:
                    Padding := margin{ Top := 102.5, Left := 0.0, Right := 300.0, Bottom := 0.0 }
                    HorizontalAlignment := horizontal_alignment.Right
                    VerticalAlignment := vertical_alignment.Top
                    Widget := text_block{
                        AutoWrap := false
                        DefaultJustification := text_justification.Right
                        DefaultText := IntToMessage(PlayerFragmentAmount)
                        DefaultTextSize := 32.0
                        DefaultTextColor := color{ R := 1.0, G := 1.0, B := 1.0 }
                    }
                # Close Button
                overlay_slot:
                    Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 160.0 }
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Bottom
                    Widget := CloseButton
            }

    CreatePurchaseSlotsShopCanvas(Agent : agent):overlay =
        var PersistentUpgradeStackBoxSlots : []stack_box_slot = array{}
        var SessionUpgradeStackBoxSlots : []stack_box_slot = array{}
        var PlayerFragmentAmount : int = 0
        CloseButton : button_loud = button_loud{DefaultText := StringToMessage("Close")}
        CloseButton.OnClick().Subscribe(PurchaseSlotsShopCloseButtonOnClick)

        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            set PlayerFragmentAmount = AgentData.Fragments
            # Data needed for creating session slots
            OccupiedPersistentSlots := AgentData.Persistent_Upgrades.Length
            EmptyPersistentSlots := AgentData.UnlockedUpgradeSlotsAmount_Persistent - OccupiedPersistentSlots
            LockedPersistentSlots := MAX_PERSISTENT_SLOTS - AgentData.UnlockedUpgradeSlotsAmount_Persistent
            LockedSessionSlots := MAX_SESSION_SLOTS - AgentData.UnlockedUpgradeSlotsAmount_Session

            # Creates the session slots
            set SessionUpgradeStackBoxSlots = CreateUpgradeStackBoxSlots(
                UpgradeStyles.Session,
                AgentData.UnlockedUpgradeSlotsAmount_Session,
                LockedSessionSlots,
                SlotPurpose.HUD,
                ?MaybeOccupiedUpgradeSlots := option{AgentData.Session_Upgrades})
            # Creates the persistent slots
            set PersistentUpgradeStackBoxSlots = CreateUpgradeStackBoxSlots(
                UpgradeStyles.Persistent,
                AgentData.UnlockedUpgradeSlotsAmount_Persistent,
                LockedPersistentSlots,
                SlotPurpose.HUD,
                ?MaybeOccupiedUpgradeSlots := option{AgentData.Persistent_Upgrades})
    
            if (LockedSessionSlots >= 1):
                SlotValue : int = 500 # This needs a var
                # This is the index in the array of slots that is the next locked slot
                NextLockedSlotIndex := AgentData.UnlockedUpgradeSlotsAmount_Session
                LargerIconOverlay := CreateLockedUpgradeOverlay(UpgradeStyles.Session, vector2{ X := 170.0, Y := 170.0})

                # Create slot value Gui
                SlotValueOverlaySlot : overlay_slot = overlay_slot:
                    Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 10.0 }
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Bottom
                    Widget := stack_box:
                        Orientation := orientation.Horizontal
                        Slots := array{
                            stack_box_slot:
                                Padding := margin{ Top := 0.0, Left := 0.0, Right := 6.0, Bottom := 0.0 }
                                HorizontalAlignment := horizontal_alignment.Left
                                VerticalAlignment := vertical_alignment.Center
                                Widget := texture_block{
                                    DefaultImage := ImageTextureStuff.FragmentsCurrencyIconUEFN
                                    DefaultDesiredSize := vector2{ X := 25.0, Y := 25.0}
                                }
                            stack_box_slot:
                                Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                HorizontalAlignment := horizontal_alignment.Right
                                VerticalAlignment := vertical_alignment.Center
                                Widget := text_block{
                                    AutoWrap := false,
                                    DefaultText := StringToMessage("{SlotValue}"),
                                    DefaultTextColor := color{ R := 1.0, G := 1.0, B := 1.0 },
                                    DefaultTextSize := 22.0
                                }
                        }
                # Add Slot value UI to slot overlay
                LargerIconOverlay.AddWidget(SlotValueOverlaySlot)

                ButtonOutline := Materials.MI_UEFN_UI_Button_Outline_BorderSlots{}
                UpgradeButton : button = button:
                    Slot := button_slot:
                        Widget := overlay:
                            Slots := array{
                                # Button Outline
                                overlay_slot:
                                    Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                    HorizontalAlignment := horizontal_alignment.Fill
                                    VerticalAlignment := vertical_alignment.Fill
                                    Widget := material_block{
                                        DefaultImage := ButtonOutline
                                    }
                                # Upgrade Overlay
                                overlay_slot:
                                    Padding := margin{ Top := 8.0, Left := 8.0, Right := 8.0, Bottom := 8.0 }
                                    HorizontalAlignment := horizontal_alignment.Fill
                                    VerticalAlignment := vertical_alignment.Fill
                                    Widget := LargerIconOverlay
                            }
                UpgradeButton.OnClick().Subscribe(PurchaseSlotsHandler{Device:=Self, Type := SlotType.Session, Cost := SlotValue}.HandlerFunction)
                UpgradeButton.HighlightEvent().Subscribe(IconButtonHoveredHandler{Device:=Self, Outline := ButtonOutline, Hovered := true}.HandlerFunction)
                UpgradeButton.UnhighlightEvent().Subscribe(IconButtonHoveredHandler{Device:=Self, Outline := ButtonOutline, Hovered := false}.HandlerFunction)

                ReplacementSlot : stack_box_slot = stack_box_slot:
                    Padding := margin{ Top := 5.0, Left := 5.0, Right := 5.0, Bottom := 5.0 }
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Center
                    Widget := UpgradeButton
                
                if (set SessionUpgradeStackBoxSlots[NextLockedSlotIndex] = ReplacementSlot, set SessionUpgradeStackBoxSlots = SessionUpgradeStackBoxSlots){}
            if (LockedPersistentSlots >= 1):
                SlotValue : int = 500 # This needs a var
                # This is the index in the array of slots that is the next locked slot
                NextLockedSlotIndex := AgentData.UnlockedUpgradeSlotsAmount_Persistent
                LargerIconOverlay := CreateLockedUpgradeOverlay(UpgradeStyles.Persistent, vector2{ X := 170.0, Y := 170.0})

                # Create slot value Gui
                SlotValueOverlaySlot : overlay_slot = overlay_slot:
                    Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 10.0 }
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Bottom
                    Widget := stack_box:
                        Orientation := orientation.Horizontal
                        Slots := array{
                            stack_box_slot:
                                Padding := margin{ Top := 0.0, Left := 0.0, Right := 6.0, Bottom := 0.0 }
                                HorizontalAlignment := horizontal_alignment.Left
                                VerticalAlignment := vertical_alignment.Center
                                Widget := texture_block{
                                    DefaultImage := ImageTextureStuff.FragmentsCurrencyIconUEFN
                                    DefaultDesiredSize := vector2{ X := 25.0, Y := 25.0}
                                }
                            stack_box_slot:
                                Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                HorizontalAlignment := horizontal_alignment.Right
                                VerticalAlignment := vertical_alignment.Center
                                Widget := text_block{
                                    AutoWrap := false,
                                    DefaultText := StringToMessage("{SlotValue}"),
                                    DefaultTextColor := color{ R := 1.0, G := 1.0, B := 1.0 },
                                    DefaultTextSize := 22.0
                                }
                        }
                # Add Slot value UI to slot overlay
                LargerIconOverlay.AddWidget(SlotValueOverlaySlot)

                ButtonOutline := Materials.MI_UEFN_UI_Button_Outline_BorderSlots{}
                UpgradeButton : button = button:
                    Slot := button_slot:
                        Widget := overlay:
                            Slots := array{
                                # Button Outline
                                overlay_slot:
                                    Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                    HorizontalAlignment := horizontal_alignment.Fill
                                    VerticalAlignment := vertical_alignment.Fill
                                    Widget := material_block{
                                        DefaultImage := ButtonOutline
                                    }
                                # Upgrade Overlay
                                overlay_slot:
                                    Padding := margin{ Top := 8.0, Left := 8.0, Right := 8.0, Bottom := 8.0 }
                                    HorizontalAlignment := horizontal_alignment.Fill
                                    VerticalAlignment := vertical_alignment.Fill
                                    Widget := LargerIconOverlay
                            }
                UpgradeButton.OnClick().Subscribe(PurchaseSlotsHandler{Device:=Self, Type := SlotType.Persistent, Cost := SlotValue}.HandlerFunction)
                UpgradeButton.HighlightEvent().Subscribe(IconButtonHoveredHandler{Device:=Self, Outline := ButtonOutline, Hovered := true}.HandlerFunction)
                UpgradeButton.UnhighlightEvent().Subscribe(IconButtonHoveredHandler{Device:=Self, Outline := ButtonOutline, Hovered := false}.HandlerFunction)

                ReplacementSlot : stack_box_slot = stack_box_slot:
                    Padding := margin{ Top := 5.0, Left := 5.0, Right := 5.0, Bottom := 5.0 }
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Center
                    Widget := UpgradeButton
                
                if (set PersistentUpgradeStackBoxSlots[NextLockedSlotIndex] = ReplacementSlot, set PersistentUpgradeStackBoxSlots = PersistentUpgradeStackBoxSlots){}

        return overlay:
            Slots := array{
                # Background Image
                overlay_slot:
                    Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                    HorizontalAlignment := horizontal_alignment.Fill
                    VerticalAlignment := vertical_alignment.Fill
                    Widget := texture_block{
                        DefaultImage := Shop_UI.Slot_unlocker__2_
                    }
                # Session Upgrades
                overlay_slot:
                    Padding := margin{ Top := 0.0, Left := 430.0, Right := 0.0, Bottom := 160.0 }
                    HorizontalAlignment := horizontal_alignment.Left
                    VerticalAlignment := vertical_alignment.Center
                    Widget := stack_box:
                        Orientation := orientation.Horizontal
                        Slots := SessionUpgradeStackBoxSlots
                # Permanent Upgrades
                overlay_slot:
                    Padding := margin{ Top := 0.0, Left := 0.0, Right := 400.0, Bottom := 160.0 }
                    HorizontalAlignment := horizontal_alignment.Right
                    VerticalAlignment := vertical_alignment.Center
                    Widget := stack_box:
                        Orientation := orientation.Horizontal
                        Slots := PersistentUpgradeStackBoxSlots
                # Fragments Amount Text
                overlay_slot:
                    Padding := margin{ Top := 102.5, Left := 0.0, Right := 300.0, Bottom := 0.0 }
                    HorizontalAlignment := horizontal_alignment.Right
                    VerticalAlignment := vertical_alignment.Top
                    Widget := text_block{
                        AutoWrap := false
                        DefaultJustification := text_justification.Right
                        DefaultText := IntToMessage(PlayerFragmentAmount)
                        DefaultTextColor := color{ R := 1.0, G := 1.0, B := 1.0 }
                        DefaultTextSize := 32.0
                    }
                # Close Button
                overlay_slot:
                    Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 160.0 }
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Bottom
                    Widget := CloseButton
            }
    
    CreateUpgradeSlot(Purpose : SlotPurpose, UpgradeSlotOverlay : overlay):stack_box_slot =
        case(Purpose):
            SlotPurpose.HUD =>
                return stack_box_slot:
                    Padding := margin{ Top := 5.0, Left := 5.0, Right := 5.0, Bottom := 5.0 }
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Center
                    Widget := UpgradeSlotOverlay
            SlotPurpose.Shop =>
            # Might not need a var for this
                #ButtonOutline : Materials.MI_UEFN_UI_Button_Outline_BorderSlots = Materials.MI_UEFN_UI_Button_Outline_BorderSlots{}
                return stack_box_slot:
                    Padding := margin{ Top := 10.0, Left := 10.0, Right := 10.0, Bottom := 10.0 }
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Center
                    Widget := overlay:
                        Slots := array{
                            overlay_slot:
                                Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                HorizontalAlignment := horizontal_alignment.Fill
                                VerticalAlignment := vertical_alignment.Fill
                                Widget := material_block{
                                    DefaultImage := Materials.MI_UEFN_UI_Button_Outline_BorderSlots{}
                                }
                            overlay_slot:
                                Padding := margin{ Top := 8.0, Left := 8.0, Right := 8.0, Bottom := 8.0 }
                                HorizontalAlignment := horizontal_alignment.Fill
                                VerticalAlignment := vertical_alignment.Fill
                                Widget := UpgradeSlotOverlay
                        }
    ShowNotEnoughFragmentsCanvas(Agent : agent)<suspends>:void =
        Overlay : overlay = overlay:
            Slots := array{
                overlay_slot:
                    Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Center
                    Widget := texture_block{
                        DefaultImage := Shop_UI.Not_enough_v2
                    }
            }
        if (AgentData := PlayerDataManager.AgentMap[Agent], Player := player[Agent], PlayerUI := GetPlayerUI[Player]):
            PlayerUI.AddWidget(Overlay)
            if (set PlayerDataManager.AgentMap[Player].MaybeNotEnoughFragmentsCanvas = option{Overlay}) {}
            Sleep(3.5)
            PlayerUI.RemoveWidget(Overlay)
            if (set PlayerDataManager.AgentMap[Player].MaybeNotEnoughFragmentsCanvas = false) {}