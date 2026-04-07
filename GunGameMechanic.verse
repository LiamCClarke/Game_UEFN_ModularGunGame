using { /Fortnite.com/UI }
using { /Fortnite.com/Game }
using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Verse.org/Colors }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /Verse.org/Random }
using { /Verse.org/Assets }

custom_game_action_causer := class(game_action_causer){}

log_gun_game_device := class(log_channel){}

ClassTypes := enum<persistable>{
    Unassigned,
    Assault,
    Sniper,
    Shotgun,
    SMG
}

Rarities := enum<persistable>{
    Common,
    Uncommon,
    Rare,
    Epic,
    Legendary,
    Mythic
}

AssaultWeaponTypes := enum{
    ScarCommon,
    ScarUncommon,
    ScarRare,
    ScarLegendary,
    ScarExotic
}

UpgradeTypes := enum<persistable>{
    Health,
    Damage,
    Speed
}

UpgradeStyles := enum{
    Session,
    Persistent
}

UpgradeHandler := class() {
    Device : gun_game_device
    UpgradeInst : Upgrade

    HandlerFunction(Message : widget_message) : void = {
        Device.UpgradeButtonOnClick(Message, UpgradeInst)
    }
}

DuplicateUpgradeHandler := class() {
    Device : gun_game_device
    ExisitingUpgrade : Upgrade
    NewUpgrade : Upgrade

    HandlerFunction(Message : widget_message) : void = {
        Device.DuplicateUpgradeButtonOnClick(Message, ExisitingUpgrade, NewUpgrade)
    }
}

persistable_agent_data := class<final><persistable>:
    #Prestige : int
    #WeaponIndex : int
    Speed : int
    Kills : int
    Deaths : int
    UpgradeSlots_Session : int
    UpgradeSlots_Persistent : int
    Persistent_Upgrades : []Upgrade

agent_data := class:
    #var Prestige : int = 0
    #var WeaponIndex : int = 0
    var Speed : int = 0
    var Kills : int = 0
    var Deaths : int = 0
    var Class : ClassTypes = ClassTypes.Assault # Default class type is Assault
    var Session_Upgrades : []Upgrade = array{}
    var Persistent_Upgrades : []Upgrade = array{}
    var UpgradeSlots_Session : int = 3
    var UpgradeSlots_Persistent : int = 1
    var MaybeScreenCanvas : ?overlay = false
    var MaybeKDCanvas : ?canvas = false
    var MaybeUpgradeCanvas : ?canvas = false

var PersistentAgentMap:weak_map(player, persistable_agent_data) = map{}

Upgrade := struct<persistable>:
        Id : int
        Name : string
        Rarity : Rarities
        Weight : int
        AllowedClasses : []ClassTypes
        #Apply : type{_(:agent, :int):void}
        #Apply : IUpgradeEffect.Apply()
        #Device : creative_device
        Type : UpgradeTypes
        SubText : string

upgrade_panel_ui := struct:
            Background : texture_block
            Image : texture_block
            RarityText : text_block
            SubText : string

IUpgradeEffect := interface():
    Apply(Agent : agent, Amount : int):void

damage_upgrade := class(IUpgradeEffect):
    Apply<override>(Agent : agent, Amount : int):void=
        Print("Applying damage upgrade")

gun_game_device := class(creative_device):
    Logger:log = log{Channel:=log_gun_game_device}

    @editable
    PlayerSpawners : []player_spawner_device = array{}

    @editable GuardSpawner : []guard_spawner_device = array{}

    @editable
    MovementModulators : []movement_modulator_device = array{}

    @editable
    WeaponGranter : item_granter_device = item_granter_device{}

    @editable
    RemoteGranter : item_granter_device = item_granter_device{}

    @editable
    ItemRemover : item_remover_device = item_remover_device{}

    @editable
    AmountOfWeapons : int = 0

    #### UPGRADE SYSTEM DEPENDENCIES ####
    @editable
    Tracker_FirstPlayerUpgrade : tracker_device = tracker_device{}

    @editable
    Tracker_SecondPlayerUpgrade : tracker_device = tracker_device{}

    @editable
    Tracker_ThirdPlayerUpgrade : tracker_device = tracker_device{}

    @editable
    Tracker_RecurringPlayerUpgrade : tracker_device = tracker_device{}

    @editable
    ScoreManager_PlayerEliminated : score_manager_device = score_manager_device{}

    @editable
    ScoreManager_GuardEliminated : score_manager_device = score_manager_device{}

    #### UPGRADE TYPES ####
    @editable
    HealthUpgrades : []health_powerup_device = array{}

    @editable
    DamageUpgrades : []damage_amplifier_powerup_device = array{}

    @editable
    SpeedUpgrades : []movement_modulator_device = array{} # Needs tobe changede to modulator devices or whatever
    
    TextForUI<localizes>(InText : string) : message = "{InText}"
    TextForUIPlayer<localizes>(InPlayer : player) : message = "{InPlayer}"

    MAX_SESSION_SLOTS : int = 4
    MAX_PERSISTENT_SLOTS : int = 3

    var AgentMap : [agent]agent_data = map{}

    #### UI DEPENDENCIES ####
    var UIBackgroundColours : [Rarities]color = map{
        Rarities.Common => color{ R := 1.0, G := 1.0, B := 1.0 }, # White
        Rarities.Uncommon => color{ R := 0.1, G := 0.5, B := 0.56 }, # Green
        Rarities.Rare => color{ R := 0.06, G := 0.08, B := 0.5 }, # Blue
        Rarities.Epic => color{ R := 0.43, G := 0.05, B := 0.29 }, # Purple
        Rarities.Legendary => color{ R := 1.0, G := 0.45, B := 0.003 }, # Orange
        Rarities.Mythic => color{ R := 0.97, G := 1.0, B := 0.05 } # Yellow
    }

    var UIBackgroundTextures : [Rarities]texture_block = map{
        Rarities.Common => texture_block{
            DefaultImage := Textures.CommonRarityUpgradeCard
            DefaultDesiredSize := vector2{ X := 400.0, Y := 650.0}
        }
        Rarities.Uncommon => texture_block{
            DefaultImage := Textures.UncommonRarityUpgradeCard
            DefaultDesiredSize := vector2{ X := 400.0, Y := 650.0}
        }
        Rarities.Rare => texture_block{
            DefaultImage := Textures.RareRarityUpgradeCard
            DefaultDesiredSize := vector2{ X := 400.0, Y := 650.0}
        }
        Rarities.Epic => texture_block{
            DefaultImage := Textures.EpicRarityUpgradeCard
            DefaultDesiredSize := vector2{ X := 400.0, Y := 650.0}
        }
        Rarities.Legendary => texture_block{
            DefaultImage := Textures.LegendaryRarityUpgradeCard
            DefaultDesiredSize := vector2{ X := 400.0, Y := 650.0}
        }
        Rarities.Mythic => texture_block{
            DefaultImage := Textures.MythicRarityUpgradeCard
            DefaultDesiredSize := vector2{ X := 400.0, Y := 650.0}
        }
    }

    var UIIconBoxTextures : [Rarities]texture_block = map{
        Rarities.Common => texture_block{
            DefaultImage := Textures.Common_RarityIconBorder
        }
        Rarities.Uncommon => texture_block{
            DefaultImage := Textures.Uncommon_RarityIconBorder
        }
        Rarities.Rare => texture_block{
            DefaultImage := Textures.Rare_RarityIconBorder
        }
        Rarities.Epic => texture_block{
            DefaultImage := Textures.Epic_RarityIconBorder
        }
        Rarities.Legendary => texture_block{
            DefaultImage := Textures.Legendary_RarityIconBorder
        }
        Rarities.Mythic => texture_block{
            DefaultImage := Textures.Mythic_RarityIconBorder
        }
    }

    var UIIconContainerColours : [Rarities]color = map{
        Rarities.Common => color{ R := 1.0, G := 1.0, B := 1.0 }, # White
        Rarities.Uncommon => color{ R := 0.43, G := 1.0, B := 0.33 }, # Green
        Rarities.Rare => color{ R := 0.24, G := 0.48, B := 1.0 }, # Blue
        Rarities.Epic => color{ R := 1.0, G := 0.27, B := 0.8 }, # Purple
        Rarities.Legendary => color{ R := 1.0, G := 0.63, B := 0.22 }, # Orange
        Rarities.Mythic => color{ R := 1.0, G := 0.87, B := 0.22 } # Yellow
    }
    var UIUpgradeIcons : [UpgradeTypes]texture_block = map{
        UpgradeTypes.Health => texture_block{
            DefaultImage := Textures.health
            DefaultDesiredSize := vector2{ X := 120.0, Y := 120.0 }
        },
        UpgradeTypes.Damage => texture_block{
            DefaultImage := Textures.Damage
            DefaultDesiredSize := vector2{ X := 120.0, Y := 120.0 }
        },
        UpgradeTypes.Speed => texture_block{
            DefaultImage := Textures.boots
            DefaultDesiredSize := vector2{ X := 120.0, Y := 120.0 }}
    }
    <#
        var UIBorderColours : [Rarities]color = map{
        Rarities.Common => MakeColorFromHex("FFFFFFBF"),
        Rarities.Uncommon => MakeColorFromHex("A2FF66BF"),
        Rarities.Rare => MakeColorFromHex("5385FFBF"),
        Rarities.Legendary => MakeColorFromHex("D356B1BF"),
        Rarities.Exotic => MakeColorFromHex("FFF222BF")
    }

    #>

    # Need to adjust these
    var UIUpgradeAmounts : [Rarities]string = map{
        Rarities.Common => "5",
        Rarities.Uncommon => "10",
        Rarities.Rare => "15",
        Rarities.Epic => "20",
        Rarities.Legendary => "25",
        Rarities.Mythic => "30"
    }
    # Need to adjust these
    var RarityWeights : [Rarities]int = map{
        Rarities.Common => 350,
        Rarities.Uncommon => 300,
        Rarities.Rare => 200,
        Rarities.Epic => 150,
        Rarities.Legendary => 75,
        Rarities.Mythic => 25
    }

    var RarityToString : [Rarities]string = map{
        Rarities.Common => "Common",
        Rarities.Uncommon => "Uncommon",
        Rarities.Rare => "Rare",
        Rarities.Epic => "Epic",
        Rarities.Legendary => "Legendry",
        Rarities.Mythic => "Mythic"
    }
    OnBegin<override>()<suspends>:void=
        # I might not need this
        #KillTracker_100.CompleteEvent.Subscribe(KillTargetReached100)
        Tracker_FirstPlayerUpgrade.CompleteEvent.Subscribe(UpgradeTrackerOnComplete_FirstUpgrade)
        Tracker_SecondPlayerUpgrade.CompleteEvent.Subscribe(UpgradeTrackerOnComplete_SecondUpgrade)
        Tracker_ThirdPlayerUpgrade.CompleteEvent.Subscribe(UpgradeTrackerOnComplete_ThirdUpgrade)
        Tracker_RecurringPlayerUpgrade.CompleteEvent.Subscribe(UpgradeTrackerOnComplete_RecurringUpgrade)

        for (Spawner : PlayerSpawners):
            Spawner.SpawnedEvent.Subscribe(OnPlayerSpawned)
            # These were originally nested
        for (Guard : GuardSpawner):
            Guard.EliminatedEvent.Subscribe(OnBotEliminated)
        
    OnPlayerAdded(Agent : agent):void=
        Logger.Print("Player added to the game - Setting up their data and UI")
    
    # Messages
    StringToMessage<localizes>(text : string): message = "{text}"
    TestForUI<localizes> : message = "Test Text"
    SessionUpgradeMessage<localizes> : message = "Session Upgrades" # No longer in use
    PersistentUpgradeMessage<localizes> : message = "Persistent Upgrades" # No longer in use
    UpgradeMaxLevel<localizes> : message = "Max Level"
    NofreeSlots<localizes> : message = "No Slots"

    CreateUpgradePanelInput(Agent : agent, UpgradeInstance : Upgrade):stack_box_slot=
        if (AgentData := AgentMap[Agent]):
            var DuplicateUpgradeIsMax : logic = false
            for (PlayerUpgrade : AgentData.Session_Upgrades):
                # Is the upgrade a duplicate?
                if (PlayerUpgrade.Type = UpgradeInstance.Type):
                    PlayerDuplicateUpgrade := PlayerUpgrade
                    # Is the duplicate upgrade max level
                    if (PlayerUpgrade.Rarity = Rarities.Mythic):
                        set DuplicateUpgradeIsMax = true
                    Print("Player already has this upgrade")
                    if (DuplicateUpgradeIsMax = true):
                        Print("Duplicate upgrade is already max")
                        return stack_box_slot:
                            Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                            HorizontalAlignment := horizontal_alignment.Center
                            VerticalAlignment := vertical_alignment.Bottom
                            Widget := text_block{
                                DefaultText := UpgradeMaxLevel
                                DefaultTextSize := 32.0
                            }
                    else:
                        Print("Duplicate upgrade is not max level")
                        DuplicateUpgradeButton := button_regular{DefaultText := StringToMessage("Upgrade Duplicate")}
                        DuplicateUpgradeButton.OnClick().Subscribe(DuplicateUpgradeHandler{Device:=Self, ExisitingUpgrade := PlayerDuplicateUpgrade, NewUpgrade := UpgradeInstance}.HandlerFunction)
                        return stack_box_slot:
                            Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                            HorizontalAlignment := horizontal_alignment.Center
                            VerticalAlignment := vertical_alignment.Bottom
                            Widget := DuplicateUpgradeButton
            # No Duplicates, Is there free slots?
            if (AgentData.Session_Upgrades.Length < AgentData.UpgradeSlots_Session):
                Print("Player has free upgrade slot available")
                UpgradeButton := button_regular{DefaultText := StringToMessage("Upgrade")}
                UpgradeButton.OnClick().Subscribe(UpgradeHandler{Device:=Self, UpgradeInst := UpgradeInstance}.HandlerFunction)
                return stack_box_slot:
                    Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Bottom
                    Widget := UpgradeButton
            else:
                # No free slots
                return stack_box_slot:
                    Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Bottom
                    Widget := text_block{
                        DefaultText := NofreeSlots
                        DefaultTextSize := 32.0
                    }
        ErrorStackBox := stack_box_slot:
            Widget := overlay:
        return ErrorStackBox

    CreateUpgradeCanvas(Agent : agent, Upgrades : []Upgrade):canvas=
        Logger.Print("Creating upgrade canvas")
        
        var UpgradeStackBoxSlots : []stack_box_slot = array{}

        for (UpgradeInstance : Upgrades):
            if (BackgroundTexture := UIBackgroundTextures[UpgradeInstance.Rarity]):
                if (IconBoxTexture := UIIconBoxTextures[UpgradeInstance.Rarity]):
                    if (Icon := UIUpgradeIcons[UpgradeInstance.Type]):
                        if (RarityString := RarityToString[UpgradeInstance.Rarity]):
                            RarityMessage := StringToMessage(RarityString)
                            if (UpgradeAmount := UIUpgradeAmounts[UpgradeInstance.Rarity]):
                                SubText := "+" + UpgradeAmount + "% " + UpgradeInstance.SubText
                                UpgradeButton := button_regular{DefaultText := StringToMessage("Upgrade")}
                                UpgradeButton.OnClick().Subscribe(UpgradeHandler{Device:=Self, UpgradeInst := UpgradeInstance}.HandlerFunction)
                                set UpgradeStackBoxSlots += array{
                                    stack_box_slot:
                                        Padding := margin{ Top := 10.0, Left := 10.0, Right := 10.0, Bottom := 10.0 }
                                        HorizontalAlignment := horizontal_alignment.Center
                                        VerticalAlignment := vertical_alignment.Fill
                                        Widget := overlay:
                                            Slots := array{
                                                # Panel Background
                                                overlay_slot:
                                                    Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                                    HorizontalAlignment := horizontal_alignment.Fill
                                                    VerticalAlignment := vertical_alignment.Center
                                                    Widget := BackgroundTexture
                                                # Panel Content
                                                overlay_slot:
                                                    Padding := margin{ Top := 35.0, Left := 35.0, Right := 35.0, Bottom := 35.0 }
                                                    HorizontalAlignment := horizontal_alignment.Fill
                                                    VerticalAlignment := vertical_alignment.Fill
                                                    Widget := stack_box:
                                                        Orientation := orientation.Vertical
                                                        Slots := array{
                                                            # Icon Container
                                                            stack_box_slot:
                                                                Padding := margin{ Top := 40.0, Left := 40.0, Right := 40.0, Bottom := 0.0 }
                                                                HorizontalAlignment := horizontal_alignment.Fill
                                                                VerticalAlignment := vertical_alignment.Fill # Maybe center here when wee specify stack_blox allocation
                                                                Distribution := option{0.30}
                                                                Widget := overlay:
                                                                    Slots := array{
                                                                        # Container Background
                                                                        overlay_slot:
                                                                            Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                                                            HorizontalAlignment := horizontal_alignment.Fill
                                                                            VerticalAlignment := vertical_alignment.Fill
                                                                            Widget := IconBoxTexture
                                                                        # Icon
                                                                        overlay_slot:
                                                                            Padding := margin{ Top := 40.0, Left := 57.5, Right := 57.5, Bottom := 75.0 }
                                                                            HorizontalAlignment := horizontal_alignment.Fill
                                                                            VerticalAlignment := vertical_alignment.Fill
                                                                            Widget := Widget := Icon
                                                                    }
                                                            # Upgrade Text
                                                            stack_box_slot:
                                                                Padding := margin{ Top := 20.0, Left := 0.0, Right := 0.0, Bottom := 20.0 }
                                                                HorizontalAlignment := horizontal_alignment.Fill
                                                                VerticalAlignment := vertical_alignment.Fill
                                                                Distribution := option{0.3}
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
                                                                                DefaultText := StringToMessage(UpgradeInstance.Name)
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
                                                                            VerticalAlignment := vertical_alignment.Center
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
                                                            CreateUpgradePanelInput(Agent, UpgradeInstance)
                                                        }
                                            }
                                }

        UpgradeCanvas : canvas = canvas:
            Slots := array{
                canvas_slot:
                    Anchors := anchors{ Minimum := vector2{ X := 0.5, Y := 0.5 }, Maximum := vector2{ X := 0.5, Y := 0.5 } }
                    Offsets := margin{ Top := 0.0, Left := 0.0, Right := 1185.0, Bottom := 660.0 }
                    Alignment := vector2{ X := 0.5, Y := 0.5 }
                    SizeToContent := false
                    # Think I will need to give a size value here
                    ZOrder := 1
                    Widget := stack_box:
                        Orientation := orientation.Horizontal
                        Slots := UpgradeStackBoxSlots
                            
            }

        return UpgradeCanvas

    UpgradeTrackerOnComplete_FirstUpgrade(Agent:agent):void=
        Logger.Print("First Upgrade Tracker Complete")
         GenerateUpgradePrompt(Agent)
        # Assign Player to second tracker
        Tracker_SecondPlayerUpgrade.Assign(Agent)
        # Remove Player from this tracker
        Tracker_FirstPlayerUpgrade.Remove(Agent)
    
    UpgradeTrackerOnComplete_SecondUpgrade(Agent:agent):void=
        Logger.Print("Second Upgrade Tracker Complete")
        GenerateUpgradePrompt(Agent)
        # Assign Player to third tracker
        Tracker_ThirdPlayerUpgrade.Assign(Agent)
        # Remove Player from this tracker
        Tracker_SecondPlayerUpgrade.Remove(Agent)

    UpgradeTrackerOnComplete_ThirdUpgrade(Agent:agent):void=
        Logger.Print("Third Upgrade Tracker Complete")
        GenerateUpgradePrompt(Agent)
        # Assign Player to recurring tracker
        Tracker_RecurringPlayerUpgrade.Assign(Agent)
        # Remove Player from this tracker
        Tracker_ThirdPlayerUpgrade.Remove(Agent)

    UpgradeTrackerOnComplete_RecurringUpgrade(Agent:agent):void=
        Logger.Print("Recurring Upgrade Tracker Complete")
        GenerateUpgradePrompt(Agent)
        Tracker_RecurringPlayerUpgrade.Reset(Agent)

    GenerateUpgradePrompt(Agent : agent):void =
        upgradeCardsAmount : int = 3
        var SelectedUpgrades: []Upgrade = array{}

        Logger.Print("Number of Agents in map: {AgentMap.Length}")


        if (AgentData := AgentMap[Agent]): # Get agent data
            Logger.Print("Found agent data for agent, checking for valid upgrades")
            AgentClass := AgentData.Class # Get agents class

            ValidUpgrades: []Upgrade = GetValidUpgradesForClass(AgentClass)
            Logger.Print("There are {ValidUpgrades.Length} valid upgrades")

            Shuffle(ValidUpgrades) # Shuffle the valid upgrades to ensure randomness in selection, since we will be taking the first X upgrades from the list
            if (Value := ValidUpgrades.Slice[0, upgradeCardsAmount]):
                set SelectedUpgrades = Value
            
            <# OLD SYSTEM
            set SelectedUpgrades = array{RollUpgrade(ValidUpgrades)} # Select 1 upgrade for now
            # loop to ensure no upgrade cards are duplicates
            loop:
                Logger.Print("Selected upgrades count: {SelectedUpgrades.Length}")
                if (SelectedUpgrades.Length < upgradeCardsAmount):
                    RolledUpgrade: Upgrade = RollUpgrade(ValidUpgrades)
                    var IsDuplicate: logic = false
                    for (UpgradeInstance : SelectedUpgrades):
                        if (UpgradeInstance.Name = RolledUpgrade.Name):
                            set IsDuplicate = true
                    if (IsDuplicate = false):
                        set SelectedUpgrades = SelectedUpgrades + array{RolledUpgrade}
                else:
                    break
            #>

        # Show upgrade GUI with the selected upgrades (this will probably involve creating a custom canvas with buttons for each upgrade, and binding those buttons to functions that apply the upgrades when clicked)
        UpgradeCanvas := CreateUpgradeCanvas(Agent, SelectedUpgrades)

        if (Player := player[Agent], PlayerUI := GetPlayerUI[Player]):
                # Adds the UI to the players screen and switches control from character to Upgrade UI
                PlayerUI.AddWidget(UpgradeCanvas, player_ui_slot{InputMode := ui_input_mode.All})
                if (set AgentMap[Player].MaybeUpgradeCanvas = option{UpgradeCanvas}) {} # Store a reference of the UI in the agent data so we can remove it later
        # Bind an activation remote to that upgrade instance (canvas/ui)
        # Once chosen destroy canvas and remote
        # Update stats
    
    GetValidUpgradesForClass(Class : ClassTypes): []Upgrade = # This is gonna need checking
        var ValidUpgrades : []Upgrade = array{}

        for (UpgradeInstance : AllUpgrades):
            var AllowLoop:logic = true
            for (AllowedClass : UpgradeInstance.AllowedClasses, AllowLoop?): #.contains() is experimental so we have to do it this way
                if (AllowedClass = Class):
                    set ValidUpgrades = ValidUpgrades + array{UpgradeInstance}
                    set AllowLoop = false

        return ValidUpgrades

    RollRarity():Rarities=

        var Total : int = 0
        # Calculate total weight of all rarities
        for (Weight : RarityWeights):
            set Total += Weight

        RandomRoll: int = GetRandomInt(0, Total) # Hard coded to match the total weight of all rarities, can be changed if we want to adjust rarity chances without changing the weights by just changing the range of the random roll
        var Running : int = 0
        for (Rarity -> Weight : RarityWeights):
            set Running += Weight
            if (RandomRoll <= Running):
                return Rarity

        Print("Failed to roll rarity, defaulting to common - RandomRoll: {RandomRoll}, Running: {Running}, Total: {Total}")
        return Rarities.Common
        
    FilterByRarity(Upgrades : []Upgrade, Rarity : Rarities): []Upgrade=
        var FilteredUpgrades : []Upgrade = array{}

        for (UpgradeInstance : Upgrades):
            if (UpgradeInstance.Rarity = Rarity):
                set FilteredUpgrades = FilteredUpgrades + array{UpgradeInstance}

        return FilteredUpgrades

    RollUpgrade(UpgradePool: []Upgrade):Upgrade =

        RolledRarity: Rarities := RollRarity() # Roll random rarity based on weights
        UpgradesOfRolledRarity: []Upgrade := FilterByRarity(UpgradePool, RolledRarity) # Return all upgrades of that rarity from the pool

        if (UpgradesOfRolledRarity.Length > 0):
            # If there are upgrades of that rarity, roll a random one from that sub pool
            RandomIndex: int = GetRandomInt(0, UpgradesOfRolledRarity.Length-1)
            if (RolledUpgrade: Upgrade = UpgradesOfRolledRarity[RandomIndex]):
                Logger.Print("Rolled upgrade: {RolledUpgrade.Name}")
                return RolledUpgrade
        else:
            # If there are no upgrades of that rarity, just roll a random upgrade from the original pool (could also choose to reroll the rarity or choose the closest rarity with available upgrades instead)
            RandomIndex: int = GetRandomInt(0, UpgradePool.Length-1)
            if (RolledUpgrade: Upgrade = UpgradePool[RandomIndex]):
                Logger.Print("Rolled upgrade: {RolledUpgrade.Name}(rolled rarity had no available upgrades)")
                return RolledUpgrade
        
        return Upgrade{ Id := 999, Name := "Error Upgrade", Rarity := Rarities.Common, Weight := 0, AllowedClasses := array{}, Type := UpgradeTypes.Damage, SubText := "Error Upgrade" } # This should never be reached, just here to satisfy the return type requirement

    #### UPGRADE FUNCTIONS ####
    # I could use a single powerup here and modify the value of the upgrade based on the rarity but I am worried about the code hogging a single device when someone else tried to upgrade
    UpgradeHealth(Agent : agent, Rarity : Rarities) : void =
        HealthBoostPool := HealthUpgrades
        if (var BoostToApply : health_powerup_device = HealthBoostPool[0]):
            case(Rarity):
                Rarities.Common =>
                    if (Value := HealthBoostPool[0]):
                        set BoostToApply = Value
                Rarities.Uncommon =>
                    if (Value := HealthBoostPool[1]):
                        set BoostToApply = Value
                Rarities.Rare =>
                    if (Value := HealthBoostPool[2]):
                        set BoostToApply = Value
                Rarities.Epic =>
                    if (Value := HealthBoostPool[3]):
                        set BoostToApply = Value
                Rarities.Legendary =>
                    if (Value := HealthBoostPool[4]):
                        set BoostToApply = Value
                Rarities.Mythic =>
                    if (Value := HealthBoostPool[5]):
                        set BoostToApply = Value
            Print("Applied health boost to player")
            BoostToApply.Pickup(Agent)
    
    UpgradeDamage(Agent : agent, Rarity : Rarities) : void =
        DamageBoostPool := DamageUpgrades
        if (var BoostToApply : damage_amplifier_powerup_device = DamageBoostPool[0]):
                    case(Rarity):
                        Rarities.Common =>
                            if (Value := DamageBoostPool[0]):
                                set BoostToApply = Value
                        Rarities.Uncommon =>
                            if (Value := DamageBoostPool[1]):
                                set BoostToApply = Value
                        Rarities.Rare =>
                            if (Value := DamageBoostPool[2]):
                                set BoostToApply = Value
                        Rarities.Epic =>
                            if (Value := DamageBoostPool[3]):
                                set BoostToApply = Value
                        Rarities.Legendary =>
                            if (Value := DamageBoostPool[4]):
                                set BoostToApply = Value
                        Rarities.Mythic =>
                            if (Value := DamageBoostPool[5]):
                                set BoostToApply = Value
                    Print("Applied health boost to player")
                    BoostToApply.Pickup(Agent)

    UpgradeSpeed(Agent : agent, Rarity : Rarities) : void =
        SpeedBoostPool := SpeedUpgrades
        if (var BoostToApply : movement_modulator_device = SpeedBoostPool[0]):
                    case(Rarity):
                        Rarities.Common =>
                            if (Value := SpeedBoostPool[0]):
                                set BoostToApply = Value
                        Rarities.Uncommon =>
                            if (Value := SpeedBoostPool[1]):
                                set BoostToApply = Value
                        Rarities.Rare =>
                            if (Value := SpeedBoostPool[2]):
                                set BoostToApply = Value
                        Rarities.Epic =>
                            if (Value := SpeedBoostPool[3]):
                                set BoostToApply = Value
                        Rarities.Legendary =>
                            if (Value := SpeedBoostPool[4]):
                                set BoostToApply = Value
                        Rarities.Mythic =>
                            if (Value := SpeedBoostPool[5]):
                                set BoostToApply = Value
                    Print("Applied health boost to player")
                    BoostToApply.Activate(Agent)

    UpgradeButtonOnClick(Message : widget_message, UpgradeInstance : Upgrade) : void =
        Print("Upgrade chosen: {UpgradeInstance.Name}")

        if (PlayerUI := GetPlayerUI[Message.Player], AgentData := AgentMap[Message.Player], SelectedButton := text_button_base[Message.Source]):
            if (MaybeUpgradeCanvas := AgentData.MaybeUpgradeCanvas?):
                PlayerUI.RemoveWidget(MaybeUpgradeCanvas)
            if (MaybeScreenCanvas := AgentData.MaybeScreenCanvas?):
                Print("Found Screen Canvas")
                set AgentData.Session_Upgrades += array{UpgradeInstance} # Add upgrade to player data
                    # Update Upgrade stack_box_slot
                    if (UpgradeIndex : int = AgentData.Session_Upgrades.Find[UpgradeInstance]):
                        Print("Upgrade Index: {UpgradeIndex}")
                        if (FirstStackBox := stack_box[MaybeScreenCanvas.Slots[0].Widget]):
                            Print("Found First")
                            if (SecondStackBox := stack_box[FirstStackBox.Slots[0].Widget]):
                                Print("Found Second")
                                if (ThirdStackBox := stack_box[SecondStackBox.Slots[1].Widget]):
                                    Print("Found Third")
                                    EmptyUpgradeSlots : int = MAX_SESSION_SLOTS - AgentData.UpgradeSlots_Session
                                    UpgradeSlots := AgentData.UpgradeSlots_Session
                                    SessionUpgrades := AgentData.Session_Upgrades
                                    NewSlots : []stack_box_slot = CreateSessionUpgradeStackBoxSlots(UpgradeSlots, EmptyUpgradeSlots, ?MaybeOccupiedUpgradeSlots := option{SessionUpgrades})
                                    # Clear all stack_box_slots
                                    for (Child : ThirdStackBox.Slots):
                                        ThirdStackBox.RemoveWidget(Child.Widget)
                                    # Add new slots
                                    for (Slot : NewSlots):
                                        ThirdStackBox.AddWidget(Slot)

                    
            set AgentData.MaybeUpgradeCanvas = false

        # Award player the boost.
        case(UpgradeInstance.Type):
            UpgradeTypes.Health =>
                UpgradeHealth(Message.Player, UpgradeInstance.Rarity)
            UpgradeTypes.Damage =>
                UpgradeDamage(Message.Player, UpgradeInstance.Rarity)
            UpgradeTypes.Speed =>
                UpgradeSpeed(Message.Player, UpgradeInstance.Rarity)

    DuplicateUpgradeButtonOnClick(Message : widget_message, ExisitingUpgrade : Upgrade, NewUpgrade : Upgrade): void =
        Print("Upgrading Duplicate Upgrade")

    <# OLD SYSTEM
    RollUpgrade(UpgradePool: []Upgrade):void =
        #Boost = Boost or 1
        var TotalWeight : int = 0
        # Calculate total weight of the upgrade pool
        for (UpgradeInstance : UpgradePool):
            set TotalWeight += UpgradeInstance.Weight
        
        # Roll a random number between 0 and total weight
        RandomRoll := GetRandomInt(0, TotalWeight-1)

        var Running:int = 0
        for (UpgradeInstance : UpgradePool):
            if (RandomRoll >= Running and RandomRoll < (Running + UpgradeInstance.Weight)):
                # This is the upgrade we rolled
                Logger.Print("Rolled upgrade: {UpgradeInstance.Name}")
                # Give the player the upgrade here (store it in their data, bind it to a remote, etc.)
                # We can also use UpgradeInstance.Type to determine what kind of upgrade it is (health, damage, speed, etc.) and apply the appropriate effect
                # For example:
                # if (UpgradeInstance.Type = UpgradeTypes.Damage):
                #     UpgradePlayerDamage(Agent, Amount) # Amount would depend on the specific upgrade
                return
            else:
                set Running += UpgradeInstance.Weight
    #>

    #### UPGRADE FUNCTIONS ####
    UpgradePlayerDamage(Agent : agent, Amount : int):void=
        Logger.Print("")

    var AllUpgrades : []Upgrade = array{
        Upgrade{
            Id := 1,
            Name := "Damage Boost I",
            Rarity := Rarities.Common,
            Weight := 50,
            AllowedClasses := array{ClassTypes.Assault, ClassTypes.Sniper, ClassTypes.Shotgun, ClassTypes.SMG},
            # store the UpgradePlayerDamage function in the variable Apply, so that it can be called when the player selects this upgrade from the upgrade screen
            #Apply := IUpgradeEffect.Apply(Agent:agent, Amount:int)
            #Device := DamageUpgrades[0]
            Type := UpgradeTypes.Damage,
            SubText := "Attack Damage"
        },
        Upgrade{
            Id := 2,
            Name := "Damage Boost II",
            Rarity := Rarities.Uncommon,
            Weight := 50,
            AllowedClasses := array{ClassTypes.Assault, ClassTypes.Sniper, ClassTypes.Shotgun, ClassTypes.SMG},
            Type := UpgradeTypes.Damage,
            SubText := "Attack Damage"
        },
        Upgrade{
            Id := 3,
            Name := "Health Boost I",
            Rarity := Rarities.Common,
            Weight := 50,
            AllowedClasses := array{ClassTypes.Assault, ClassTypes.Sniper, ClassTypes.Shotgun, ClassTypes.SMG},
            Type := UpgradeTypes.Health,
            SubText := "Health Boost"
        },
        Upgrade{
            Id := 4,
            Name := "Health Boost II",
            Rarity := Rarities.Uncommon,
            Weight := 50,
            AllowedClasses := array{ClassTypes.Assault, ClassTypes.Sniper, ClassTypes.Shotgun, ClassTypes.SMG},
            Type := UpgradeTypes.Health,
            SubText := "Health Boost"
        },
        Upgrade{
            Id := 5,
            Name := "Speed Boost I",
            Rarity := Rarities.Common,
            Weight := 50,
            AllowedClasses := array{ClassTypes.Assault, ClassTypes.Sniper, ClassTypes.Shotgun, ClassTypes.SMG},
            Type := UpgradeTypes.Speed,
            SubText := "Movement Speed"
        },
        Upgrade{
            Id := 6,
            Name := "Speed Boost II",
            Rarity := Rarities.Uncommon,
            Weight := 50,
            AllowedClasses := array{ClassTypes.Assault, ClassTypes.Sniper, ClassTypes.Shotgun, ClassTypes.SMG},
            Type := UpgradeTypes.Speed,
            SubText := "Movement Speed"
        }
    }

    OnPlayerSpawned(Agent : agent):void=
        # If they are already setup, get their data
        if (AgentData := AgentMap[Agent]):
            Logger.Print("Found agent data for agent")
            # If they have an KD gui, remove it
            if (KDCanvas := AgentData.MaybeKDCanvas?, Player := player[Agent], PlayerUI := GetPlayerUI[Player]):
                PlayerUI.RemoveWidget(KDCanvas)

            #WeaponGranter.SetNextItem(AgentData.WeaponIndex)       Might not need this
            #ItemRemover.Remove(Agent)      Dont know what this is
            #WeaponGranter.GrantItem(Agent)     Might not need this
            spawn:
                GrantTheRemote(Agent) # A remote to go back to the lobby

        else:
            # Failed to load player data, assign them data now
            var bLoadDataSuccess : logic = false
            if (Player := player[Agent]):
                if (PersistableAgentData := PersistentAgentMap[Player]):
                    Logger.Print("Found persistent agent data for player, loading it")
                    if (set AgentMap[Agent] = AgentDataPersistentToTmp(PersistableAgentData)):
                        set bLoadDataSuccess = true

            if (bLoadDataSuccess = false):
                Logger.Print("Failed to load player data for agent, assigning default data")
                if (set AgentMap[Agent] = agent_data{}){}
            
            if (AgentData := AgentMap[Agent]):
                ScreenCanvas := CreateScreenCanvas(AgentData.UpgradeSlots_Session, AgentData.UpgradeSlots_Persistent, AgentData.Persistent_Upgrades)
                # KDCanvas := CreateKDCanvas()

                if (Player := player[Agent], PlayerUI := GetPlayerUI[Player]):
                    PlayerUI.AddWidget(ScreenCanvas)

                #if (AgentData := AgentMap[Agent]):
                set AgentData.MaybeScreenCanvas = option{ ScreenCanvas }
                    # set AgentData.MaybeKDCanvas = option{ KDCanvas }

                    #WeaponGranter.SetNextItem(AgentData.WeaponIndex)
                    #ItemRemover.Remove(Agent)
                    #WeaponGranter.GrantItem(Agent)
                spawn:
                    GrantTheRemote(Agent)

            UpdateUI(Agent)

            if (FortCharacter := Agent.GetFortCharacter[]):
                #FortCharacter.DamagedEvent().Subscribe(OnPlayerDamaged)
                #FortCharacter.DamagedShieldEvent().Subscribe(OnPlayerDamaged)
                FortCharacter.EliminatedEvent().Subscribe(OnPlayerEliminated)

    OnBotEliminated(EliminationResult : device_ai_interaction_result):void=
        Logger.Print("Bot eliminated event triggered")
        if (EliminatingAgent := EliminationResult.Source?,EliminatingAgentData := AgentMap[EliminatingAgent]):
            <#
            if ((EliminatingAgentData.WeaponIndex+1) = AmountOfWeapons):
                set EliminatingAgentData.WeaponIndex = 0
                set EliminatingAgentData.Prestige += 1
            else:
                set EliminatingAgentData.WeaponIndex += 1
            #>
            set EliminatingAgentData.Kills += 1
            ScoreManager_GuardEliminated.Activate(EliminatingAgent)
            #if (EliminatingAgentData.Speed < MovementModulators.Length):
            #    set EliminatingAgentData.Speed += 1

            if (EliminatingPlayer := player[EliminatingAgent]):
                if (set PersistentAgentMap[EliminatingPlayer] = AgentDataTmpToPersistent(EliminatingAgentData)){}

            #if (MovementModulator := MovementModulators[EliminatingAgentData.Speed-1]):
            #    MovementModulator.Activate(EliminatingAgent)

            UpdateUI(EliminatingAgent)

            #WeaponGranter.SetNextItem(EliminatingAgentData.WeaponIndex)
            #ItemRemover.Remove(EliminatingAgent)
            #WeaponGranter.GrantItem(EliminatingAgent)
            spawn:
                GrantTheRemote(EliminatingAgent)

    OnPlayerEliminated(EliminationResult : elimination_result):void= 
        if (EliminatingFortCharacter := EliminationResult.EliminatingCharacter?,
        EliminatingAgent := EliminatingFortCharacter.GetAgent[],
        EliminatedAgent := EliminationResult.EliminatedCharacter.GetAgent[],
        EliminatingAgentData := AgentMap[EliminatingAgent],
        EliminatedAgentData := AgentMap[EliminatedAgent]):
            if (EliminatingAgent = EliminatedAgent): # cuh suicided
                return
            <#
            if ((EliminatingAgentData.WeaponIndex+1) = AmountOfWeapons):
                set EliminatingAgentData.WeaponIndex = 0
                set EliminatingAgentData.Prestige += 1
            else:
                set EliminatingAgentData.WeaponIndex += 1
            #>
            set EliminatingAgentData.Kills += 1
            #if (EliminatingAgentData.Speed < MovementModulators.Length):
            #    set EliminatingAgentData.Speed += 1
            # Reset victims speed and add a death
            #set EliminatedAgentData.Speed = 0
            set EliminatedAgentData.Deaths += 1

            if (EliminatingPlayer := player[EliminatingAgent], EliminatedPlayer := player[EliminatedAgent]):
                if (set PersistentAgentMap[EliminatingPlayer] = AgentDataTmpToPersistent(EliminatingAgentData)){}
                if (set PersistentAgentMap[EliminatedPlayer] = AgentDataTmpToPersistent(EliminatedAgentData)){}

            #if (MovementModulator := MovementModulators[EliminatingAgentData.Speed-1]):
            #    MovementModulator.Activate(EliminatingAgent)

            UpdateUI(EliminatingAgent)
            UpdateUI(EliminatedAgent)
            #ShowKD(EliminatedAgent, EliminatingAgent)

            #WeaponGranter.SetNextItem(EliminatingAgentData.WeaponIndex)
            #ItemRemover.Remove(EliminatingAgent)
            #WeaponGranter.GrantItem(EliminatingAgent)
            spawn:
                GrantTheRemote(EliminatingAgent)

    AgentDataPersistentToTmp(PersistableAgentData : persistable_agent_data)<transacts>:agent_data=
        return agent_data
        {
            #Prestige := PersistableAgentData.Prestige,
            #WeaponIndex := PersistableAgentData.WeaponIndex,
            Speed := PersistableAgentData.Speed,
            Kills := PersistableAgentData.Kills,
            Deaths := PersistableAgentData.Deaths,
            UpgradeSlots_Session := PersistableAgentData.UpgradeSlots_Session,
            UpgradeSlots_Persistent := PersistableAgentData.UpgradeSlots_Persistent,
            Persistent_Upgrades := PersistableAgentData.Persistent_Upgrades
        }

    AgentDataTmpToPersistent(AgentData : agent_data)<transacts>:persistable_agent_data=
        return persistable_agent_data
        {
            #Prestige := AgentData.Prestige,
            #WeaponIndex := AgentData.WeaponIndex,
            Speed := AgentData.Speed,
            Kills := AgentData.Kills,
            Deaths := AgentData.Deaths,
            UpgradeSlots_Session := AgentData.UpgradeSlots_Session,
            UpgradeSlots_Persistent := AgentData.UpgradeSlots_Persistent,
            Persistent_Upgrades := AgentData.Persistent_Upgrades
        }

    CreateLockedUpgradeSlot(LockedStyle : UpgradeStyles): stack_box_slot =
        case(LockedStyle):
            UpgradeStyles.Session => 
                return CreateUpgradeSlotSingleTemplate(texture_block{DefaultImage := Textures.Empty_Locked_RarityIconBorder, DefaultDesiredSize := vector2{ X := 110.0, Y := 110.0}})
            UpgradeStyles.Persistent =>
                return CreateUpgradeSlotSingleTemplate(texture_block{DefaultImage := Textures.Persistant_RarityIconBorder, DefaultDesiredSize := vector2{ X := 110.0, Y := 110.0}})

    CreateEmptyUpgradeSlot(LockedStyle : UpgradeStyles): stack_box_slot =
        case(LockedStyle):
            UpgradeStyles.Session => 
                return CreateUpgradeSlotSingleTemplate(texture_block{DefaultImage := Textures.Empty_RarityIconBorder, DefaultDesiredSize := vector2{ X := 110.0, Y := 110.0}})
            UpgradeStyles.Persistent =>
                return CreateUpgradeSlotSingleTemplate(texture_block{DefaultImage := Textures.Persistant_Available_RarityIconBorder, DefaultDesiredSize := vector2{ X := 110.0, Y := 110.0}})

    CreateUpgradeSlotSingleTemplate(UpgradeBackground : texture_block): stack_box_slot =
        return stack_box_slot:
            Padding := margin{ Top := 5.0, Left := 5.0, Right := 5.0, Bottom := 5.0 }
            HorizontalAlignment := horizontal_alignment.Fill
            VerticalAlignment := vertical_alignment.Fill
            Widget := overlay:
                Slots := array{
                    # Upgrade background
                    overlay_slot:
                        Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Center
                        Widget := UpgradeBackground
                }

    CreateUpgradeSlot(UpgradeRarity : Rarities, UpgradeType : UpgradeTypes): stack_box_slot =
        if (IconBox := UIIconBoxTextures[UpgradeRarity]):
            IconBox.SetDesiredSize(vector2{ X := 110.0, Y := 110.0})
            if (Icon := UIUpgradeIcons[UpgradeType]):
                Icon.SetDesiredSize(vector2{ X := 55.0, Y := 55.0})
                return stack_box_slot:
                    Padding := margin{ Top := 5.0, Left := 5.0, Right := 5.0, Bottom := 5.0 }
                    HorizontalAlignment := horizontal_alignment.Fill
                    VerticalAlignment := vertical_alignment.Fill
                    Widget := overlay:
                        Slots := array{
                            # Upgrade background
                            overlay_slot:
                                Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                HorizontalAlignment := horizontal_alignment.Center
                                VerticalAlignment := vertical_alignment.Center
                                Widget := IconBox
                            # Upgrade icon
                            overlay_slot:
                                Padding := margin{ Top := 15.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                                HorizontalAlignment := horizontal_alignment.Center
                                VerticalAlignment := vertical_alignment.Top
                                Widget := Icon
                        }
        # Return statement incase if statements cant be reached
        return stack_box_slot:
            Widget := overlay:

    CreatePersistentUpgradeSlot(UpgradeType : UpgradeTypes): stack_box_slot =
        if (Icon := UIUpgradeIcons[UpgradeType]):
            Icon.SetDesiredSize(vector2{ X := 55.0, Y := 55.0})
            return stack_box_slot:
                Padding := margin{ Top := 5.0, Left := 5.0, Right := 5.0, Bottom := 5.0 }
                HorizontalAlignment := horizontal_alignment.Fill
                VerticalAlignment := vertical_alignment.Fill
                Widget := overlay:
                    Slots := array{
                        # Upgrade background
                        overlay_slot:
                            Padding := margin{ Top := 0.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                            HorizontalAlignment := horizontal_alignment.Center
                            VerticalAlignment := vertical_alignment.Center
                            Widget := texture_block{
                                DefaultImage := Textures.Persistant_Used_RarityIconBorder
                                DefaultDesiredSize := vector2{ X := 110.0, Y := 110.0}
                            }
                        # Upgrade icon
                        overlay_slot:
                            Padding := margin{ Top := 15.0, Left := 0.0, Right := 0.0, Bottom := 0.0 }
                            HorizontalAlignment := horizontal_alignment.Center
                            VerticalAlignment := vertical_alignment.Top
                            Widget := Icon
                    }
        # Return statement incase if statements cant be reached
        return stack_box_slot:
            Widget := overlay:

    CreateSessionUpgradeStackBoxSlots(PlayerUpgradeSlots : int, LockedUpgradeSlots : int, ?MaybeOccupiedUpgradeSlots : ?[]Upgrade = false):[]stack_box_slot=

        var SessionUpgradeStackBoxSlots : []stack_box_slot = array{}
        var EmptySessionUpgradeSlots : int = PlayerUpgradeSlots
        # Create occupied session slots
        if (OccupiedSlots : []Upgrade = MaybeOccupiedUpgradeSlots?):
            EmptySessionUpgradeSlots - OccupiedSlots.Length
            for(UpgradeInst : OccupiedSlots):
                set SessionUpgradeStackBoxSlots += array{
                    CreateUpgradeSlot(UpgradeInst.Rarity, UpgradeInst.Type)
                }

        # Create empty session slots
        for(Number := 1..EmptySessionUpgradeSlots):
            set SessionUpgradeStackBoxSlots += array{
                CreateEmptyUpgradeSlot(UpgradeStyles.Session)
            }

        # Create locked session slots
        for(Number := 1..LockedUpgradeSlots):
            set SessionUpgradeStackBoxSlots += array{
                CreateLockedUpgradeSlot(UpgradeStyles.Session)
            }
        return SessionUpgradeStackBoxSlots

    CreateScreenCanvas(UpgradeSlots_Session : int, UpgradeSlots_Persistent : int, Upgrades_Persistent : []Upgrade):overlay=
        var PersistentUpgradeStackBoxSlots : []stack_box_slot = array{}

        OccupiedPersistentSlots := Upgrades_Persistent.Length
        EmptyPersistentSlots := UpgradeSlots_Persistent - OccupiedPersistentSlots
        LockedPersistentSlots := MAX_PERSISTENT_SLOTS - (OccupiedPersistentSlots + EmptyPersistentSlots)
        LockedSessionSlots := MAX_SESSION_SLOTS - UpgradeSlots_Session

        SessionUpgradeStackBoxSlots : []stack_box_slot = CreateSessionUpgradeStackBoxSlots(UpgradeSlots_Session, LockedSessionSlots)
        # Create occupied persistent slots
        for(Number := 1..PersistentUpgradeStackBoxSlots.Length):
            if (UpgradeType := Upgrades_Persistent[Number].Type):
                set PersistentUpgradeStackBoxSlots += array{
                    CreatePersistentUpgradeSlot(UpgradeType)
                }
        
        # Create unoccupied persistent slots
        for(Number := 1..EmptyPersistentSlots):
            set PersistentUpgradeStackBoxSlots += array{
                CreateEmptyUpgradeSlot(UpgradeStyles.Persistent)
            }

        # Create locked persistent slots
        for(Number := 1..LockedPersistentSlots):
            set PersistentUpgradeStackBoxSlots += array{
                CreateLockedUpgradeSlot(UpgradeStyles.Persistent)
            }

        CustomCanvas : overlay = overlay:
            Slots := array{
                # Players Upgrades
                overlay_slot:
                    Padding := margin{ Top := 0.0, Left := 375.0, Right := 525.0, Bottom := 20.0 }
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
                                                Slots := SessionUpgradeStackBoxSlots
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
                                                Slots := PersistentUpgradeStackBoxSlots
                                    }
                        }
            }

        return CustomCanvas

    UpdateUI(Agent : agent):void=
        if (AgentData := AgentMap[Agent], ScreenCanvas := AgentData.MaybeScreenCanvas?):
            PrestigeTextBlockIndex := 3
            WeaponTextBlockIndex := 4
            SpeedTextBlockIndex := 5

            #if (PrestigeTextBlock := text_block[ScreenCanvas.Slots[PrestigeTextBlockIndex].Widget]):
            #    PrestigeTextBlock.SetText(TextForUI("Prestige: {AgentData.Prestige}"))

            #if (WeaponTextBlock := text_block[ScreenCanvas.Slots[WeaponTextBlockIndex].Widget]):
            #    WeaponTextBlock.SetText(TextForUI("Weapon: {AgentData.WeaponIndex+1}/{AmountOfWeapons}"))

            #if (SpeedTextBlock := text_block[ScreenCanvas.Slots[SpeedTextBlockIndex].Widget]):
            #    SpeedTextBlock.SetText(TextForUI("Speed: {AgentData.Speed}/{MovementModulators.Length}"))
    <#
    ShowKD(AgentToShow : agent, EliminatingAgent : agent):void=
        if (EliminatingPlayer := player[EliminatingAgent], EliminatingAgentData := AgentMap[EliminatingAgent],
        AgentToShowData := AgentMap[AgentToShow], KDCanvas := AgentToShowData.MaybeKDCanvas?,
        PlayerToShow := player[AgentToShow], PlayerUI := GetPlayerUI[PlayerToShow]):

            PlayerNameTextBlockIndex := 1
            KillsTextBlockIndex := 2
            DeathsTextBlockIndex := 3
            KDTextBlockIndex := 4

            Deaths : int = if (EliminatingAgentData.Deaths = 0)
            then 1
            else EliminatingAgentData.Deaths

            KDValue := (EliminatingAgentData.Kills * 1.0) / (Deaths * 1.0)
            var KDValueString : string = ""
            if (KDValueInt := Int[KDValue], KDValueFraction1 := Mod[Int[KDValue*10.0], 10],
            KDValueFraction2 := Mod[Int[KDValue*100.0], 10]):
                set KDValueString = "{KDValueInt}.{KDValueFraction1}{KDValueFraction2}"

            if (PlayerNameTextBlock := text_block[KDCanvas.Slots[PlayerNameTextBlockIndex].Widget]):
                PlayerNameTextBlock.SetText(TextForUIPlayer(EliminatingPlayer))

            if (KillsTextBlock := text_block[KDCanvas.Slots[KillsTextBlockIndex].Widget]):
                KillsTextBlock.SetText(TextForUI("{EliminatingAgentData.Kills}"))

            if (DeathsTextBlock := text_block[KDCanvas.Slots[DeathsTextBlockIndex].Widget]):
                DeathsTextBlock.SetText(TextForUI("{EliminatingAgentData.Deaths}"))

            if (KDTextBlock := text_block[KDCanvas.Slots[KDTextBlockIndex].Widget]):
                KDTextBlock.SetText(TextForUI(KDValueString))

            PlayerUI.AddWidget(KDCanvas)
    #>
    GrantTheRemote(A:agent)<suspends>:void=
                Sleep(0.25)
                RemoteGranter.GrantItem(A)
    <#
    KillTargetReached100(Agent:agent):void =
        Logger.Print("kill target reached")
        # Assigns the 500 Elimation tracker to the player
        KillTracker_500.Assign(Agent)
    #>