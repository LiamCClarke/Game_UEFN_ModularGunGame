
using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/UI }

shop_manager := class(creative_device):

    @editable
    GuiManager : gui_manager = gui_manager{}

    @editable
    PlayerDataManager : player_data_manager = player_data_manager{}

    @editable
    UpgradeShopCharacter : character_device = character_device{}

    @editable
    UpgradeShopMutatorZone : mutator_zone_device = mutator_zone_device{}

    @editable
    PermanentUpgradesCharacter : character_device = character_device{}

    @editable
    PermanentUpgradesMutatorZone : mutator_zone_device = mutator_zone_device{}

    @editable
    ScrapUpgradesCharacter : character_device = character_device{}

    @editable
    ScrapUpgradesMutatorZone : mutator_zone_device = mutator_zone_device{}

    OnBegin<override>()<suspends>:void=
        # Welcoming functions
        UpgradeShopMutatorZone.AgentEntersEvent.Subscribe(OnUpgradeShopMutatorEnter)
        PermanentUpgradesMutatorZone.AgentEntersEvent.Subscribe(OnPermanentUpgradesMutatorEnter)
        ScrapUpgradesMutatorZone.AgentEntersEvent.Subscribe(OnScrapUpgradesMutatorEnter)

        UpgradeShopCharacter.InteractedWithEvent.Subscribe(OnUpgradeShopCharacterInteractedWith)
        PermanentUpgradesCharacter.InteractedWithEvent.Subscribe(OnPurchaseSlotsCharacterInteractedWith)
        ScrapUpgradesCharacter.InteractedWithEvent.Subscribe(OnScrapUpgradesCharacterInteractedWith)

    OnUpgradeShopMutatorEnter(Agent : agent):void=
        UpgradeShopCharacter.PlayEmote()

    OnPermanentUpgradesMutatorEnter(Agent : agent):void=
        PermanentUpgradesCharacter.PlayEmote()

    OnScrapUpgradesMutatorEnter(Agent : agent):void=
        ScrapUpgradesCharacter.PlayEmote()

    OnUpgradeShopCharacterInteractedWith(Agent : agent):void=
        Print("Upgrade shop interacted with")

    OnPurchaseSlotsCharacterInteractedWith(Agent : agent):void=
        Print("Permanent Upgrades vendor interacted with")
        # I might move this to an event in the GuiManager
        PurchaseSlotsCanvas := GuiManager.CreatePurchaseSlotsShopCanvas(Agent)
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            if (Player := player[Agent], PlayerUI := GetPlayerUI[Player]):
                PlayerUI.AddWidget(PurchaseSlotsCanvas, player_ui_slot{InputMode := ui_input_mode.All})
                set AgentData.MaybePurchaseSlotsCanvas = option{ PurchaseSlotsCanvas }

    OnScrapUpgradesCharacterInteractedWith(Agent : agent):void=
        Print("Scrap Upgrades vendor interacted with")
        # I might move this to an event in the GuiManager
        ScrapUpgradeCanvas := GuiManager.CreateUpgradeScrapperShopCanvas(Agent)
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            if (Player := player[Agent], PlayerUI := GetPlayerUI[Player]):
                PlayerUI.AddWidget(ScrapUpgradeCanvas, player_ui_slot{InputMode := ui_input_mode.All})
                set AgentData.MaybeScrapperShopCanvas = option{ ScrapUpgradeCanvas }