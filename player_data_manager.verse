
using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/UI }

player_data_manager := class(creative_device):
    var AgentMap<public> : [agent]agent_data = map{}

    AgentDataPersistentToTmp(PersistableAgentData : persistable_agent_data)<transacts>:agent_data=
        # Convert persisent upgrades data type to UpgradeInstance for temp data
        var ConvertedUpgrades : []UpgradeInstance = array{}
        for (Upgrade : PersistableAgentData.Persistent_Upgrades):
            set ConvertedUpgrades += array{UpgradeInstance{Definition := Upgrade.Definition, UpgradeMeterProgress := Upgrade.UpgradeMeterProgress, IsInPersistentSlot := true}}
        return agent_data
        {
            #Prestige := PersistableAgentData.Prestige,
            #WeaponIndex := PersistableAgentData.WeaponIndex,
            Fragments := PersistableAgentData.Fragments,
            Speed := PersistableAgentData.Speed,
            Kills := PersistableAgentData.Kills,
            Deaths := PersistableAgentData.Deaths,
            UnlockedUpgradeSlotsAmount_Session := PersistableAgentData.UnlockedUpgradeSlotsAmount_Session,
            UnlockedUpgradeSlotsAmount_Persistent := PersistableAgentData.UnlockedUpgradeSlotsAmount_Persistent,
            Persistent_Upgrades := ConvertedUpgrades
        }

    AgentDataTmpToPersistent(AgentData : agent_data)<transacts>:persistable_agent_data=
        # Convert AgentData persisent upgrades data type to persistable data type for saving
        var ConvertedUpgrades : []persistable_upgrade = array{}
        for (Upgrade : AgentData.Persistent_Upgrades):
            set ConvertedUpgrades += array{persistable_upgrade{Definition := Upgrade.Definition, UpgradeMeterProgress := Upgrade.UpgradeMeterProgress}}
        return persistable_agent_data
        {
            #Prestige := AgentData.Prestige,
            #WeaponIndex := AgentData.WeaponIndex,
            Fragments := AgentData.Fragments,
            Speed := AgentData.Speed,
            Kills := AgentData.Kills,
            Deaths := AgentData.Deaths,
            UnlockedUpgradeSlotsAmount_Session := AgentData.UnlockedUpgradeSlotsAmount_Session,
            UnlockedUpgradeSlotsAmount_Persistent := AgentData.UnlockedUpgradeSlotsAmount_Persistent,
            Persistent_Upgrades := ConvertedUpgrades
        }

persistable_agent_data := class<final><persistable>:
    #Prestige : int
    #WeaponIndex : int
    Fragments : int
    Speed : int
    Kills : int
    Deaths : int
    UnlockedUpgradeSlotsAmount_Session : int
    UnlockedUpgradeSlotsAmount_Persistent : int
    Persistent_Upgrades : []persistable_upgrade

agent_data := class:
    #var Prestige : int = 0
    #var WeaponIndex : int = 0
    var Fragments : int = 0 # Currency
    var Speed : int = 0
    var Kills : int = 0
    var Deaths : int = 0
    var PendingUpgrades : [][]UpgradeDefinition = array{}
    var Session_Upgrades : []UpgradeInstance = array{}
    var Persistent_Upgrades : []UpgradeInstance = array{}
    var SessionUpgradeSlots : []stack_box_slot = array{}
    var PersistentUpgradeSlots : []stack_box_slot = array{}
    var UnlockedUpgradeSlotsAmount_Session : int = 3
    var UnlockedUpgradeSlotsAmount_Persistent : int = 1
    var UpgradeScoreJumpIndex : int = 0
    var UpgradeScoreTarget : int = 0
    # <----------- GUI TRACKERS -----------> #
    var MaybeScreenCanvas : ?overlay = false
    var MaybeUpgradeTrackerCanvas : ?canvas = false
    var MaybeKDCanvas : ?canvas = false
    var MaybeUpgradeCanvas : ?canvas = false
    var MaybeScrapperShopCanvas : ?overlay = false
    var MaybePurchaseSlotsCanvas : ?overlay = false
    var MaybeNotEnoughFragmentsCanvas : ?overlay = false
    var MaybeUpgradePendingCanvas : ?overlay = false
    # Upgrades
    #var MaybeUpgrade_Health : ?health_powerup_device = false
    #var MaybeUpgrade_Damage : ?damage_amplifier_powerup_device = false
    #var MaybeUpgrade_Speed : ?movement_modulator_device = false
    # On Hit Effects
    var MaybeUpgrade_SlowingBullets : ?UpgradeDefinition = false
    var MaybeUpgrade_KnockbackBullets : ?UpgradeDefinition = false
    var MaybeUpgrade_FloatingBullets : ?UpgradeDefinition = false
    var MaybeUpgrade_StasisBullets : ?UpgradeDefinition = false
    var MaybeUpgrade_Evasion : ?UpgradeDefinition = false
    var MaybeUpgrade_WoundingBullets : ?UpgradeDefinition = false

var PersistentAgentMap:weak_map(player, persistable_agent_data) = map{}