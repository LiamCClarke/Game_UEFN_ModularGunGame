
using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /Fortnite.com/Marketplace }
using { /Verse.org/Assets }


FragmentPacksInfo<public> := module:

    Small_Fragment_Pack_Info<public> := module:
        Name<localizes><public> : message = "Small Fragments Pack"
        Description<localizes><public> : message = "A Small Fragment pack that contains 1000 Fragments that you can spend on Items and Upgrades"
        ShortDescription<localizes><public> : message = "Contains 1k Fragments"
        Icon<public> : texture = ImageTextureStuff.FragmentsCurrencyIconUEFN


    Medium_Fragment_Pack_Info<public> := module:
        Name<localizes><public> : message = "Medium Fragments Pack"
        Description<localizes><public> : message = "A Medium Fragment pack that contains 3000 Fragments that you can spend on Items and Upgrades"
        ShortDescription<localizes><public> : message = "Contains 3k Fragments"
        Icon<public> : texture = ImageTextureStuff.StackOfFragmentsIconUEFN


    Large_Fragment_Pack_Info<public> := module:
        Name<localizes><public> : message = "Large Fragments Pack"
        Description<localizes><public> : message = "A Large Fragment pack that contains 5000 Fragments that you can spend on Items and Upgrades"
        ShortDescription<localizes><public> : message = "Contains 5k Fragments"
        Icon<public> : texture = ImageTextureStuff.BagOfFragmentsIconUEFN


FragmentPackEntitlements<public> := module:
    using { FragmentPacksInfo }

    pack_entitlement<public> := class<abstract><castable>(entitlement){}

    Small_Fragment_Pack_Entitlement<public> := class<concrete>(pack_entitlement):
        var Name<override>:message= FragmentPacksInfo.Small_Fragment_Pack_Info.Name
        var Description<override>:message= FragmentPacksInfo.Small_Fragment_Pack_Info.Description
        var ShortDescription<override>:message= FragmentPacksInfo.Small_Fragment_Pack_Info.ShortDescription
        var Icon<override>: texture= FragmentPacksInfo.Small_Fragment_Pack_Info.Icon

        PaidRandomItem<override>:logic = false
        PaidArea<override>:logic = false

        ConsequentialToGameplay<override>:logic = true
        Consumable<override>:logic = true
        MaxCount<override>:int = 10000000


    Medium_Fragment_Pack_Entitlement<public> := class<concrete>(pack_entitlement):
        var Name<override>:message= FragmentPacksInfo.Medium_Fragment_Pack_Info.Name
        var Description<override>:message= FragmentPacksInfo.Medium_Fragment_Pack_Info.Description
        var ShortDescription<override>:message= FragmentPacksInfo.Medium_Fragment_Pack_Info.ShortDescription
        var Icon<override>: texture= FragmentPacksInfo.Medium_Fragment_Pack_Info.Icon
    
        PaidRandomItem<override>:logic = false
        PaidArea<override>:logic = false
    
        ConsequentialToGameplay<override>:logic = true
        Consumable<override>:logic = true
        MaxCount<override>:int = 10000000


    Large_Fragment_Pack_Entitlement<public> := class<concrete>(pack_entitlement):
        var Name<override>:message= FragmentPacksInfo.Large_Fragment_Pack_Info.Name
        var Description<override>:message= FragmentPacksInfo.Large_Fragment_Pack_Info.Description
        var ShortDescription<override>:message= FragmentPacksInfo.Large_Fragment_Pack_Info.ShortDescription
        var Icon<override>: texture= FragmentPacksInfo.Large_Fragment_Pack_Info.Icon
        
        PaidRandomItem<override>:logic = false
        PaidArea<override>:logic = false
        
        ConsequentialToGameplay<override>:logic = true
        Consumable<override>:logic = true
        MaxCount<override>:int = 10000000

FragmentPackOffers<public> := module:
    using { FragmentPacksInfo }
    using { FragmentPackEntitlements }

    Small_Fragment_Pack<public> := class(entitlement_offer):
        var Name<override>:message= FragmentPacksInfo.Small_Fragment_Pack_Info.Name
        var Description<override>:message= FragmentPacksInfo.Small_Fragment_Pack_Info.Description
        var ShortDescription<override>:message= FragmentPacksInfo.Small_Fragment_Pack_Info.ShortDescription
        var Icon<override>: texture= FragmentPacksInfo.Small_Fragment_Pack_Info.Icon

        EntitlementType<override> : concrete_subtype(entitlement) = FragmentPackEntitlements.Small_Fragment_Pack_Entitlement
        Price<override> : price_dimension = MakePriceVBucks(100.0)


    Medium_Fragment_Pack<public> := class(entitlement_offer):
        var Name<override>:message= FragmentPacksInfo.Medium_Fragment_Pack_Info.Name
        var Description<override>:message= FragmentPacksInfo.Medium_Fragment_Pack_Info.Description
        var ShortDescription<override>:message= FragmentPacksInfo.Medium_Fragment_Pack_Info.ShortDescription
        var Icon<override>: texture= FragmentPacksInfo.Medium_Fragment_Pack_Info.Icon
    
        EntitlementType<override> : concrete_subtype(entitlement) = FragmentPackEntitlements.Medium_Fragment_Pack_Entitlement
        Price<override> : price_dimension = MakePriceVBucks(250.0)


    Large_Fragment_Pack<public> := class(entitlement_offer):
        var Name<override>:message= FragmentPacksInfo.Large_Fragment_Pack_Info.Name
        var Description<override>:message= FragmentPacksInfo.Large_Fragment_Pack_Info.Description
        var ShortDescription<override>:message= FragmentPacksInfo.Large_Fragment_Pack_Info.ShortDescription
        var Icon<override>: texture= FragmentPacksInfo.Large_Fragment_Pack_Info.Icon
        
        EntitlementType<override> : concrete_subtype(entitlement) = FragmentPackEntitlements.Large_Fragment_Pack_Entitlement
        Price<override> : price_dimension = MakePriceVBucks(500.0)


using { FragmentPackEntitlements }
fragment_packs_store<public> := class:

    @editable Button : button_device = button_device{}
    @editable Fragment_1K : item_granter_device = item_granter_device{}
    @editable Fragment_3K : item_granter_device = item_granter_device{}
    @editable Fragment_5K : item_granter_device = item_granter_device{}

    OnEntitlementChanged(Result : tuple(player,[]entitlement_change(entitlement))):void=
        
        for(ChangedOffer : Result(1), PlayerRef := Result(0)):

            EntitlementType := ChangedOffer.Entitlement
            ProductChange := ChangedOffer.Change
            TotalOwnedQuantity := ChangedOffer.Quantity

            if(Small_Fragment_Pack_Entitlement[EntitlementType]):
                spawn. ConsumeFragmentPack(PlayerRef, FragmentPackEntitlements.Small_Fragment_Pack_Entitlement, ProductChange)

            else if(Medium_Fragment_Pack_Entitlement[EntitlementType]):
                spawn. ConsumeFragmentPack(PlayerRef, FragmentPackEntitlements.Medium_Fragment_Pack_Entitlement, ProductChange)

            else if(Large_Fragment_Pack_Entitlement[EntitlementType]):
                spawn. ConsumeFragmentPack(PlayerRef, FragmentPackEntitlements.Large_Fragment_Pack_Entitlement, ProductChange)


    ValidateFragmentPackPurchases<public>(PlayerRef : player, FragmentPackPurchases : []tuple(pack_entitlement, int))<suspends>:void=
        for(OwnedFragmentPack : FragmentPackPurchases):

            if(Small_Fragment_Pack_Entitlement[OwnedFragmentPack(0)]):
                Print("Player owns [{OwnedFragmentPack(1)}] Small Fragment Pack")

            if(Medium_Fragment_Pack_Entitlement[OwnedFragmentPack(0)]):
                Print("Player owns [{OwnedFragmentPack(1)}] Medium Fragment Pack")

            if(Large_Fragment_Pack_Entitlement[OwnedFragmentPack(0)]):
                Print("Player owns [{OwnedFragmentPack(1)}] Large Fragment Pack")
            

            
    ConsumeFragmentPack(PlayerRef : player, Entitlement : concrete_subtype(entitlement), NumberConsuming : int)<suspends>:void=
        Result := ConsumeEntitlement(PlayerRef, Entitlement, ?Count := NumberConsuming)
        for(I := 0..NumberConsuming-1, Result?). Fragment_1K.GrantItem(PlayerRef)
        for(I := 0..NumberConsuming-1, Result?). Fragment_3K.GrantItem(PlayerRef)
        for(I := 0..NumberConsuming-1, Result?). Fragment_5K.GrantItem(PlayerRef)


    OpenStore(Agent : agent):void=
        if(PlayerRef := player[Agent]):
            spawn. OpenFragmentPacks(PlayerRef)

    OpenFragmentPacks<public>(PlayerRef : player)<suspends>:void=

        ShowOffersDialog(PlayerRef,array{
            FragmentPackOffers.Small_Fragment_Pack{}
            FragmentPackOffers.Medium_Fragment_Pack{}
            FragmentPackOffers.Large_Fragment_Pack{}
        })

        


