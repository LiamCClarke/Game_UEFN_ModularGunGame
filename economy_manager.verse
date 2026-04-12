
using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }

economy_manager := class(creative_device):
    @editable
    PlayerDataManager : player_data_manager = player_data_manager{}

    AddFragments(Agent : agent, Amount : int):void=
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            set AgentData.Fragments += Amount

    RemoveFragments(Agent : agent, Amount : int):void=
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            set AgentData.Fragments -= Amount

    HasEnoughFragments(Agent : agent, Amount : int):logic=
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            if (AgentData.Fragments >= Amount):
                return true
        return false