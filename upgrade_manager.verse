
using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /Verse.org/Random }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/UI }

log_upgrade_manager := class(log_channel){}

# <---------------------------- ENUMS ----------------------------> #

Rarities := enum<persistable>{
    Common,
    Uncommon,
    Rare,
    Epic,
    Legendary,
    Mythic
}

UpgradeTypes := enum<persistable>{
    Health,
    Damage,
    Speed,
    SlowingBullets,
    KnockbackBullets,
    FloatingBullets,
    StasisBullets,
    Evasion,
    WoundingBullets
}

UpgradeStyles := enum{
    Session,
    Persistent
}

# <---------------------------- STRUCTS ----------------------------> #

UpgradeDefinition := struct<persistable>:
    Id : int
    Name : string
    Rarity : Rarities
    Type : UpgradeTypes
    SubText : string
    OnHitMagnitude : ?float
    OnHitChance : ?float

UpgradeInstance := class:
    var Definition : UpgradeDefinition
    var UpgradeMeterProgress : float = 0.0
    var IsInPersistentSlot : logic = false

persistable_upgrade := class<final><persistable>():
    Definition : UpgradeDefinition
    UpgradeMeterProgress : float

upgrade_manager := class(creative_device):

    Logger:log = log{Channel:=log_upgrade_manager}
    @editable
    PlayerDataManager : player_data_manager = player_data_manager{}

    # <---------------------------- UPGRADE TYPES ----------------------------> #
    # Index 6 is the clear upgrade
    @editable
    HealthUpgrades : []health_powerup_device = array{}

    @editable
    DamageUpgrades : []damage_amplifier_powerup_device = array{}

    @editable
    SpeedUpgrades : []movement_modulator_device = array{}

    # <---------------------------- MAPS ----------------------------> #
    # Need to adjust these
    RarityWeights : [Rarities]int = map{
        Rarities.Common => 350,
        Rarities.Uncommon => 300,
        Rarities.Rare => 200,
        Rarities.Epic => 150,
        Rarities.Legendary => 75,
        Rarities.Mythic => 25
    }

    RarityToString : [Rarities]string = map{
        Rarities.Common => "Common",
        Rarities.Uncommon => "Uncommon",
        Rarities.Rare => "Rare",
        Rarities.Epic => "Epic",
        Rarities.Legendary => "Legendry",
        Rarities.Mythic => "Mythic"
    }

    RarityToTier : [Rarities]int = map{
        Rarities.Common => 0,
        Rarities.Uncommon => 1,
        Rarities.Rare => 2,
        Rarities.Epic => 3,
        Rarities.Legendary => 4,
        Rarities.Mythic => 5
    }

    # <---------------------------- EVENTS ----------------------------> #

    GeneratePlayerPendingUpgrade(Agent : agent):void =
        Logger.Print("Player has earned an upgrade. Generating their upgrade cards...")
        UpgradeCardsAmount : int = 3
        var SelectedUpgrades: []UpgradeDefinition = array{}

        for (Number := 1..UpgradeCardsAmount): 
            set SelectedUpgrades += array{RollUpgrade()}

        ShuffledUpgrades := Shuffle(SelectedUpgrades) # Shuffle the valid upgrades to ensure randomness in selection, since we will be taking the first X upgrades from the list
        if (Value := ShuffledUpgrades.Slice[0, UpgradeCardsAmount]):
            set SelectedUpgrades = Value

        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            set AgentData.PendingUpgrades += array{SelectedUpgrades} # Add the upgrades to the players pending upgrades.

    # RETURNS: A random rarity based on weights
    RollRarity():Rarities=
        var Total : int = 0
        # Calculate total weight of all rarities
        for (Weight : RarityWeights):
            set Total += Weight

        RandomRoll: int = GetRandomInt(0, Total)
        var Running : int = 0
        for (Rarity -> Weight : RarityWeights):
            set Running += Weight
            if (RandomRoll <= Running):
                if (RarityString := RarityToString[Rarity]):
                    Logger.Print("Rolled random rarity: {RarityString}, RandomRoll: {RandomRoll}, Running: {Running}, Total: {Total}")
                return Rarity

        Logger.Print("Failed to roll rarity, defaulting to common - RandomRoll: {RandomRoll}, Running: {Running}, Total: {Total}")
        return Rarities.Common

    FilterByRarity(Rarity : Rarities): []UpgradeDefinition =
        case(Rarity):
            Rarities.Common =>
                return CommonUpgrades
            Rarities.Uncommon =>
                return UncommonUpgrades
            Rarities.Rare =>
                return RareUpgrades
            Rarities.Epic =>
                return EpicUpgrades
            Rarities.Legendary =>
                return LegendaryUpgrades
            Rarities.Mythic =>
                return MythicUpgrades

    RollUpgrade():UpgradeDefinition =
        RolledRarity: Rarities := RollRarity() # Roll random rarity based on weights
        UpgradesOfRolledRarity: []UpgradeDefinition := FilterByRarity(RolledRarity) # Return all upgrades of that rarity

        RandomIndex: int = GetRandomInt(0, UpgradesOfRolledRarity.Length-1)
        if (RolledUpgrade: UpgradeDefinition = UpgradesOfRolledRarity[RandomIndex]):
            Logger.Print("Rolled upgrade: {RolledUpgrade.Name}")
            return RolledUpgrade
        
        return UpgradeDefinition{ Id := 999, Name := "Error Upgrade", Rarity := Rarities.Common, Type := UpgradeTypes.Damage, SubText := "Error Upgrade", OnHitMagnitude := false,OnHitChance := false } # This should never be reached, just here to satisfy the return type requirement
    
    IncreaseUpgradeTier(ExistingUpgrade : UpgradeInstance, Agent : agent, MaybeNextRarity : ?Rarities):void =
        var TargetRarity : Rarities = Rarities.Common

        # If rarity has been provided
        if (NextRarity : Rarities = MaybeNextRarity?):
            set TargetRarity = NextRarity
        else: #### Need to check this is being hit ####
            case(ExistingUpgrade.Definition.Rarity):
                Rarities.Common =>
                    set TargetRarity = Rarities.Uncommon
                Rarities.Uncommon =>
                    set TargetRarity = Rarities.Rare
                Rarities.Rare =>
                    set TargetRarity = Rarities.Epic
                Rarities.Epic =>
                    set TargetRarity = Rarities.Legendary
                Rarities.Legendary =>
                    set TargetRarity = Rarities.Mythic
                Rarities.Mythic =>
                    Print("Player attempted to upgrade a Mythic - Error: IncreaseUpgradeTier()")
            
        # Find new Upgrade definition
        # To get rid of looping we could just update the instances definition rarity but unsure if it would still be a comparable?
        UpgradePool := FilterByRarity(TargetRarity)
        for (Upgrade : UpgradePool):
            if (Upgrade.Type = ExistingUpgrade.Definition.Type):
                set ExistingUpgrade.Definition = Upgrade
                set ExistingUpgrade.UpgradeMeterProgress = 0.0
                # Apply new upgrade
                UpgradeApplicationInterface(Agent, Upgrade)
                return
    
    # I might just be able to handle the OnHit upgrades in here instead of functions
    UpgradeApplicationInterface(Agent : agent, Upgrade : UpgradeDefinition): void =
        case(Upgrade.Type):
            UpgradeTypes.Health =>
                UpgradeHealth(Agent, Upgrade.Rarity)
            UpgradeTypes.Damage =>
                UpgradeDamage(Agent, Upgrade.Rarity)
            UpgradeTypes.Speed =>
                UpgradeSpeed(Agent, Upgrade.Rarity)
            UpgradeTypes.SlowingBullets =>
                UpgradeSlowingBullets(Agent, Upgrade)
            UpgradeTypes.KnockbackBullets =>
                UpgradeKnockbackBullets(Agent, Upgrade)
            UpgradeTypes.FloatingBullets =>
                UpgradeFloatingBullets(Agent, Upgrade)
            UpgradeTypes.StasisBullets =>
                UpgradeStasisBullets(Agent, Upgrade)
            UpgradeTypes.Evasion =>
                UpgradeEvasion(Agent, Upgrade)
            UpgradeTypes.WoundingBullets =>
                UpgradeWoundingBullets(Agent, Upgrade)

    # <---------------------------- UPGRADE FUNCTIONS ----------------------------> #

    UpgradeHealth(Agent : agent, Rarity : Rarities) : void =
        HealthBoostPool := HealthUpgrades
        if (BoostToApply : health_powerup_device = HealthBoostPool[RarityToTier[Rarity]]):
            Print("Applied health boost to player")
            BoostToApply.Pickup(Agent)

    UpgradeDamage(Agent : agent, Rarity : Rarities) : void =
        DamageBoostPool := DamageUpgrades
        if (BoostToApply : damage_amplifier_powerup_device = DamageBoostPool[RarityToTier[Rarity]]):
            Print("Applied damage boost to player")
            BoostToApply.Pickup(Agent)
    
    UpgradeSpeed(Agent : agent, Rarity : Rarities) : void =
        SpeedBoostPool := SpeedUpgrades
        if (BoostToApply : movement_modulator_device = SpeedBoostPool[RarityToTier[Rarity]]):
            Print("Applied speed boost to player")
            BoostToApply.Activate(Agent)

    UpgradeSlowingBullets(Agent : agent, Upgrade : UpgradeDefinition) : void =
        Print("Applied slowing bullets upgrade to player")
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            set AgentData.MaybeUpgrade_SlowingBullets = option{Upgrade}

    UpgradeKnockbackBullets(Agent : agent, Upgrade : UpgradeDefinition) : void =
        Print("Applied knockback bullets upgrade to player")
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            set AgentData.MaybeUpgrade_KnockbackBullets = option{Upgrade}

    UpgradeFloatingBullets(Agent : agent, Upgrade : UpgradeDefinition) : void =
        Print("Applied floating bullets upgrade to player")
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            set AgentData.MaybeUpgrade_FloatingBullets = option{Upgrade}

    UpgradeStasisBullets(Agent : agent, Upgrade : UpgradeDefinition) : void =
        Print("Applied stasis bullets upgrade to player")
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            set AgentData.MaybeUpgrade_StasisBullets = option{Upgrade}

    UpgradeEvasion(Agent : agent, Upgrade : UpgradeDefinition) : void =
        Print("Applied evasion upgrade to player")
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            set AgentData.MaybeUpgrade_Evasion = option{Upgrade}

    UpgradeWoundingBullets(Agent : agent, Upgrade : UpgradeDefinition) : void =
        Print("Applied wounding bullets upgrade to player")
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            set AgentData.MaybeUpgrade_WoundingBullets = option{Upgrade}
    
    CommonUpgrades : []UpgradeDefinition = array{
        UpgradeDefinition{
            Id := 01,
            Name := "Damage Boost I",
            Rarity := Rarities.Common,
            Type := UpgradeTypes.Damage,
            SubText := "Attack Damage",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 11,
            Name := "Health Boost I",
            Rarity := Rarities.Common,
            Type := UpgradeTypes.Health,
            SubText := "Health Boost",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 21,
            Name := "Speed Boost I",
            Rarity := Rarities.Common,
            Type := UpgradeTypes.Speed,
            SubText := "Movement Speed",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 31,
            Name := "Slowing Bullets I",
            Rarity := Rarities.Common,
            Type := UpgradeTypes.SlowingBullets,
            SubText := "Slowing Bullets",
            OnHitMagnitude := option{ 0.1 },
            OnHitChance := option{ 0.03 }
        },
        UpgradeDefinition{
            Id := 41,
            Name := "Knockback Bullets I",
            Rarity := Rarities.Common,
            Type := UpgradeTypes.KnockbackBullets,
            SubText := "Knockback Bullets",
            OnHitMagnitude := false,
            OnHitChance := option{ 0.02 }
        },
        UpgradeDefinition{
            Id := 51,
            Name := "Floating Bullets I",
            Rarity := Rarities.Common,
            Type := UpgradeTypes.FloatingBullets,
            SubText := "Floating Bullets",
            OnHitMagnitude := option{ 1.0 },
            OnHitChance := option{ 0.04 }
        },
        UpgradeDefinition{
            Id := 61,
            Name := "Stasis Bullets I",
            Rarity := Rarities.Common,
            Type := UpgradeTypes.StasisBullets,
            SubText := "Stasis Bullets",
            OnHitMagnitude := option{ 0.5 },
            OnHitChance := option{ 0.01 }
        },
        UpgradeDefinition{
            Id := 71,
            Name := "Evasion I",
            Rarity := Rarities.Common,
            Type := UpgradeTypes.Evasion,
            SubText := "Evasion",
            OnHitMagnitude := option{ 0.5 },
            OnHitChance := option{ 0.02 }
        },
        UpgradeDefinition{
            Id := 81,
            Name := "Wounding Bullets I",
            Rarity := Rarities.Common,
            Type := UpgradeTypes.WoundingBullets,
            SubText := "Wounding Bullets",
            OnHitMagnitude := option{ 4.0 },
            OnHitChance := option{ 0.05 }
        }
    }

    UncommonUpgrades : []UpgradeDefinition = array{
        UpgradeDefinition{
            Id := 02,
            Name := "Damage Boost II",
            Rarity := Rarities.Uncommon,
            Type := UpgradeTypes.Damage,
            SubText := "Attack Damage",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 12,
            Name := "Health Boost II",
            Rarity := Rarities.Uncommon,
            Type := UpgradeTypes.Health,
            SubText := "Health Boost",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 22,
            Name := "Speed Boost II",
            Rarity := Rarities.Uncommon,
            Type := UpgradeTypes.Speed,
            SubText := "Movement Speed",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 32,
            Name := "Slowing Bullets II",
            Rarity := Rarities.Uncommon,
            Type := UpgradeTypes.SlowingBullets,
            SubText := "Slowing Bullets",
            OnHitMagnitude := option{ 0.15 },
            OnHitChance := option{ 0.06 }
        },
        UpgradeDefinition{
            Id := 42,
            Name := "Knockback Bullets II",
            Rarity := Rarities.Uncommon,
            Type := UpgradeTypes.KnockbackBullets,
            SubText := "Knockback Bullets",
            OnHitMagnitude := false,
            OnHitChance := option{ 0.04 }
        },
        UpgradeDefinition{
            Id := 52,
            Name := "Floating Bullets II",
            Rarity := Rarities.Uncommon,
            Type := UpgradeTypes.FloatingBullets,
            SubText := "Floating Bullets",
            OnHitMagnitude := option{ 1.5 },
            OnHitChance := option{ 0.06 }
        },
        UpgradeDefinition{
            Id := 62,
            Name := "Stasis Bullets II",
            Rarity := Rarities.Uncommon,
            Type := UpgradeTypes.StasisBullets,
            SubText := "Stasis Bullets",
            OnHitMagnitude := option{ 1.0 },
            OnHitChance := option{ 0.02 }
        },
        UpgradeDefinition{
            Id := 72,
            Name := "Evasion II",
            Rarity := Rarities.Uncommon,
            Type := UpgradeTypes.Evasion,
            SubText := "Evasion",
            OnHitMagnitude := option{ 1.0 },
            OnHitChance := option{ 0.04 }
        },
        UpgradeDefinition{
            Id := 82,
            Name := "Wounding Bullets II",
            Rarity := Rarities.Uncommon,
            Type := UpgradeTypes.WoundingBullets,
            SubText := "Wounding Bullets",
            OnHitMagnitude := option{ 6.0 },
            OnHitChance := option{ 0.1 }
        }
    }

    RareUpgrades : []UpgradeDefinition = array{
        UpgradeDefinition{
            Id := 03,
            Name := "Damage Boost III",
            Rarity := Rarities.Rare,
            Type := UpgradeTypes.Damage,
            SubText := "Attack Damage",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 13,
            Name := "Health Boost III",
            Rarity := Rarities.Rare,
            Type := UpgradeTypes.Health,
            SubText := "Health Boost",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 23,
            Name := "Speed Boost III",
            Rarity := Rarities.Rare,
            Type := UpgradeTypes.Speed,
            SubText := "Movement Speed",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 33,
            Name := "Slowing Bullets III",
            Rarity := Rarities.Rare,
            Type := UpgradeTypes.SlowingBullets,
            SubText := "Slowing Bullets",
            OnHitMagnitude := option{ 0.2 },
            OnHitChance := option{ 0.12 }
        },
        UpgradeDefinition{
            Id := 43,
            Name := "Knockback Bullets III",
            Rarity := Rarities.Rare,
            Type := UpgradeTypes.KnockbackBullets,
            SubText := "Knockback Bullets",
            OnHitMagnitude := false,
            OnHitChance := option{ 0.08 }
        },
        UpgradeDefinition{
            Id := 53,
            Name := "Floating Bullets III",
            Rarity := Rarities.Rare,
            Type := UpgradeTypes.FloatingBullets,
            SubText := "Floating Bullets",
            OnHitMagnitude := option{ 2.0 },
            OnHitChance := option{ 0.08 }
        },
        UpgradeDefinition{
            Id := 63,
            Name := "Stasis Bullets III",
            Rarity := Rarities.Rare,
            Type := UpgradeTypes.StasisBullets,
            SubText := "Stasis Bullets",
            OnHitMagnitude := option{ 1.5 },
            OnHitChance := option{ 0.03 }
        },
        UpgradeDefinition{
            Id := 73,
            Name := "Evasion III",
            Rarity := Rarities.Rare,
            Type := UpgradeTypes.Evasion,
            SubText := "Evasion",
            OnHitMagnitude := option{ 1.5 },
            OnHitChance := option{ 0.06 }
        },
        UpgradeDefinition{
            Id := 83,
            Name := "Wounding Bullets III",
            Rarity := Rarities.Rare,
            Type := UpgradeTypes.WoundingBullets,
            SubText := "Wounding Bullets",
            OnHitMagnitude := option{ 8.0 },
            OnHitChance := option{ 0.15 }
        }
    }

    EpicUpgrades : []UpgradeDefinition = array{
        UpgradeDefinition{
            Id := 04,
            Name := "Damage Boost IV",
            Rarity := Rarities.Epic,
            Type := UpgradeTypes.Damage,
            SubText := "Attack Damage",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 14,
            Name := "Health Boost IV",
            Rarity := Rarities.Epic,
            Type := UpgradeTypes.Health,
            SubText := "Health Boost",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 24,
            Name := "Speed Boost IV",
            Rarity := Rarities.Epic,
            Type := UpgradeTypes.Speed,
            SubText := "Movement Speed",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 34,
            Name := "Slowing Bullets IV",
            Rarity := Rarities.Epic,
            Type := UpgradeTypes.SlowingBullets,
            SubText := "Slowing Bullets",
            OnHitMagnitude := option{ 0.3 },
            OnHitChance := option{ 0.18 }
        },
        UpgradeDefinition{
            Id := 44,
            Name := "Knockback Bullets IV",
            Rarity := Rarities.Epic,
            Type := UpgradeTypes.KnockbackBullets,
            SubText := "Knockback Bullets",
            OnHitMagnitude := false,
            OnHitChance := option{ 0.12 }
        },
        UpgradeDefinition{
            Id := 54,
            Name := "Floating Bullets IV",
            Rarity := Rarities.Epic,
            Type := UpgradeTypes.FloatingBullets,
            SubText := "Floating Bullets",
            OnHitMagnitude := option{ 2.5 },
            OnHitChance := option{ 0.1 }
        },
        UpgradeDefinition{
            Id := 64,
            Name := "Stasis Bullets IV",
            Rarity := Rarities.Epic,
            Type := UpgradeTypes.StasisBullets,
            SubText := "Stasis Bullets",
            OnHitMagnitude := option{ 2.0 },
            OnHitChance := option{ 0.04 }
        },
        UpgradeDefinition{
            Id := 74,
            Name := "Evasion IV",
            Rarity := Rarities.Epic,
            Type := UpgradeTypes.Evasion,
            SubText := "Evasion",
            OnHitMagnitude := option{ 2.0 },
            OnHitChance := option{ 0.08 }
        },
        UpgradeDefinition{
            Id := 84,
            Name := "Wounding Bullets IV",
            Rarity := Rarities.Epic,
            Type := UpgradeTypes.WoundingBullets,
            SubText := "Wounding Bullets",
            OnHitMagnitude := option{ 10.0 },
            OnHitChance := option{ 0.2 }
        }
    }

    LegendaryUpgrades : []UpgradeDefinition = array{
        UpgradeDefinition{
            Id := 05,
            Name := "Damage Boost V",
            Rarity := Rarities.Legendary,
            Type := UpgradeTypes.Damage,
            SubText := "Attack Damage",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 15,
            Name := "Health Boost V",
            Rarity := Rarities.Legendary,
            Type := UpgradeTypes.Health,
            SubText := "Health Boost",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 25,
            Name := "Speed Boost V",
            Rarity := Rarities.Legendary,
            Type := UpgradeTypes.Speed,
            SubText := "Movement Speed",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 35,
            Name := "Slowing Bullets V",
            Rarity := Rarities.Legendary,
            Type := UpgradeTypes.SlowingBullets,
            SubText := "Slowing Bullets",
            OnHitMagnitude := option{ 0.4 },
            OnHitChance := option{ 0.24 }
        },
        UpgradeDefinition{
            Id := 45,
            Name := "Knockback Bullets V",
            Rarity := Rarities.Legendary,
            Type := UpgradeTypes.KnockbackBullets,
            SubText := "Knockback Bullets",
            OnHitMagnitude := false,
            OnHitChance := option{ 0.16 }
        },
        UpgradeDefinition{
            Id := 55,
            Name := "Floating Bullets V",
            Rarity := Rarities.Legendary,
            Type := UpgradeTypes.FloatingBullets,
            SubText := "Floating Bullets",
            OnHitMagnitude := option{ 3.0 },
            OnHitChance := option{ 0.12 }
        },
        UpgradeDefinition{
            Id := 65,
            Name := "Stasis Bullets V",
            Rarity := Rarities.Legendary,
            Type := UpgradeTypes.StasisBullets,
            SubText := "Stasis Bullets",
            OnHitMagnitude := option{ 2.5 },
            OnHitChance := option{ 0.05 }
        },
        UpgradeDefinition{
            Id := 75,
            Name := "Evasion V",
            Rarity := Rarities.Legendary,
            Type := UpgradeTypes.Evasion,
            SubText := "Evasion",
            OnHitMagnitude := option{ 2.5 },
            OnHitChance := option{ 0.10 }
        },
        UpgradeDefinition{
            Id := 85,
            Name := "Wounding Bullets V",
            Rarity := Rarities.Legendary,
            Type := UpgradeTypes.WoundingBullets,
            SubText := "Wounding Bullets",
            OnHitMagnitude := option{ 12.0 },
            OnHitChance := option{ 0.25 }
        }
    }

    MythicUpgrades : []UpgradeDefinition = array{
        UpgradeDefinition{
            Id := 06,
            Name := "Damage Boost VI",
            Rarity := Rarities.Mythic,
            Type := UpgradeTypes.Damage,
            SubText := "Attack Damage",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 16,
            Name := "Health Boost VI",
            Rarity := Rarities.Mythic,
            Type := UpgradeTypes.Health,
            SubText := "Health Boost",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 26,
            Name := "Speed Boost VI",
            Rarity := Rarities.Mythic,
            Type := UpgradeTypes.Speed,
            SubText := "Movement Speed",
            OnHitMagnitude := false,
            OnHitChance := false
        },
        UpgradeDefinition{
            Id := 36,
            Name := "Slowing Bullets VI",
            Rarity := Rarities.Mythic,
            Type := UpgradeTypes.SlowingBullets,
            SubText := "Slowing Bullets",
            OnHitMagnitude := option{ 0.5 },
            OnHitChance := option{ 0.30 }
        },
        UpgradeDefinition{
            Id := 46,
            Name := "Knockback Bullets VI",
            Rarity := Rarities.Mythic,
            Type := UpgradeTypes.KnockbackBullets,
            SubText := "Knockback Bullets",
            OnHitMagnitude := false,
            OnHitChance := option{ 0.2 }
        },
        UpgradeDefinition{
            Id := 56,
            Name := "Floating Bullets VI",
            Rarity := Rarities.Mythic,
            Type := UpgradeTypes.FloatingBullets,
            SubText := "Floating Bullets",
            OnHitMagnitude := option{ 3.5 },
            OnHitChance := option{ 0.14 }
        },
        UpgradeDefinition{
            Id := 66,
            Name := "Stasis Bullets VI",
            Rarity := Rarities.Mythic,
            Type := UpgradeTypes.StasisBullets,
            SubText := "Stasis Bullets",
            OnHitMagnitude := option{ 3.0 },
            OnHitChance := option{ 0.06 }
        },
        UpgradeDefinition{
            Id := 76,
            Name := "Evasion VI",
            Rarity := Rarities.Mythic,
            Type := UpgradeTypes.Evasion,
            SubText := "Evasion",
            OnHitMagnitude := option{ 3.0 },
            OnHitChance := option{ 0.12 }
        },
        UpgradeDefinition{
            Id := 86,
            Name := "Wounding Bullets VI",
            Rarity := Rarities.Mythic,
            Type := UpgradeTypes.WoundingBullets,
            SubText := "Wounding Bullets",
            OnHitMagnitude := option{ 14.0 },
            OnHitChance := option{ 0.3 }
        }
    }