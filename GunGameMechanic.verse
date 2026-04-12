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

gun_game_device := class(creative_device):
    Logger:log = log{Channel:=log_gun_game_device}

    @editable
    PlayerDataManager : player_data_manager = player_data_manager{}
    @editable
    GuiManager : gui_manager = gui_manager{}
    @editable
    UpgradeManager : upgrade_manager = upgrade_manager{}
    @editable
    EconomyManager : economy_manager = economy_manager{}

    @editable
    PlayerSpawners : []player_spawner_device = array{}

    @editable GuardSpawner : []guard_spawner_device = array{}

    @editable
    WeaponGranter : item_granter_device = item_granter_device{}

    @editable
    RemoteGranter : item_granter_device = item_granter_device{}

    @editable
    ItemRemover : item_remover_device = item_remover_device{}

    @editable
    AmountOfWeapons : int = 0

    @editable
    InputOpenPendingUpgrade : input_trigger_device = input_trigger_device{}

    # <------------------ TESTING DEVICES ------------------> #

    @editable
    AddFragmentsButton : button_device = button_device{}

    @editable
    RemoveFragmentsButton : button_device = button_device{}

    #### UPGRADE SYSTEM DEPENDENCIES ####
    @editable
    ScoreManager_Player : score_manager_device = score_manager_device{}

    @editable
    ScoreManager_GuardEliminated : score_manager_device = score_manager_device{}

    OnBegin<override>()<suspends>:void=
        # <----- TESTING -----> #
        AddFragmentsButton.InteractedWithEvent.Subscribe(AddFragmentsButtonOnClick)
        RemoveFragmentsButton.InteractedWithEvent.Subscribe(RemoveFragmentsButtonOnClick)

        for (Spawner : PlayerSpawners):
            Spawner.SpawnedEvent.Subscribe(OnPlayerSpawned)
        for (Guard : GuardSpawner):
            Guard.EliminatedEvent.Subscribe(OnBotEliminated)

    # <----------- TESTING -----------> #
    # Should really use Economy manager functions for this
    AddFragmentsButtonOnClick(Agent : agent):void=
        EconomyManager.AddFragments(Agent, 100)

    RemoveFragmentsButtonOnClick(Agent : agent):void=
        EconomyManager.RemoveFragments(Agent, 100)
    # <-------------------------------> #

    OnScoreEarned(Agent : agent):void =
        Print("OnScoreEarned event triggered")
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            if (ScoreJump := GuiManager.UpgradeScoreJump[AgentData.UpgradeScoreJumpIndex]):
                var ScoreMinRange : int = AgentData.UpgradeScoreTarget - ScoreJump
                # If player score has reached target
                if (ScoreManager_Player.GetCurrentScore(Agent) >= AgentData.UpgradeScoreTarget):
                    Print("Player has reached score target. Awarding Upgrade...")
                    # Check the player is not at the maximum score jump
                    if (AgentData.UpgradeScoreJumpIndex <> GuiManager.UpgradeScoreJump.Length - 1):
                        set AgentData.UpgradeScoreJumpIndex += 1 # Add to the players index so their next score target increases
                    # Set new ScoreRangeMin
                    set ScoreMinRange = AgentData.UpgradeScoreTarget
                    # Set new ScoreTarget
                    if (ScoreJumpNext := GuiManager.UpgradeScoreJump[AgentData.UpgradeScoreJumpIndex]):
                        set AgentData.UpgradeScoreTarget += ScoreJumpNext
                    UpgradeManager.GeneratePlayerPendingUpgrade(Agent)
                    GuiManager.UpdateUpgradePendingUI(Agent)
                # Update UpgradeScoreTracker material min, max, and progress
                if (ScoreTrackerCanvas := AgentData.MaybeUpgradeTrackerCanvas?):
                        if (ScoreTrackerMaterialBlock := material_block[ScoreTrackerCanvas.Slots[0].Widget]): # Score tracker canvas
                            ScoreTrackerMaterial := ScoreTrackerMaterialBlock.GetImage()
                            if (RadialMeter := Materials.M_UI_RadialMeter_Inst[ScoreTrackerMaterial]):
                                set RadialMeter.Progress = ScoreManager_Player.GetCurrentScore(Agent) * 1.0
                                set RadialMeter.ProgressRangeMin = ScoreMinRange * 1.0
                                set RadialMeter.ProgressRangeMax = AgentData.UpgradeScoreTarget * 1.0

    OnPlayerSpawned(Agent : agent):void=
        # If they are already setup, get their data
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            Logger.Print("Found agent data for agent - OnPlayerSpawned")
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
                    if (set PlayerDataManager.AgentMap[Agent] = PlayerDataManager.AgentDataPersistentToTmp(PersistableAgentData)):
                        set bLoadDataSuccess = true

            if (bLoadDataSuccess = false):
                Logger.Print("Failed to load player data for agent, assigning default data")
                if (set PlayerDataManager.AgentMap[Agent] = agent_data{}){}
            
            if (AgentData := PlayerDataManager.AgentMap[Agent]):
                ScreenCanvas := GuiManager.CreateScreenCanvas(AgentData)
                InputOpenPendingUpgrade.PressedEvent.Subscribe(OnPlayerPressedOpenPendingUpgrade)
                if (StarterScoreTarget := GuiManager.UpgradeScoreJump[AgentData.UpgradeScoreJumpIndex]): # Index will be 0
                    set AgentData.UpgradeScoreTarget = StarterScoreTarget
                    UpgradeTrackerCanvas := GuiManager.CreateUpgradeTrackerCanvas(AgentData.UpgradeScoreTarget * 1.0)
                # KDCanvas := CreateKDCanvas()
                    if (Player := player[Agent], PlayerUI := GetPlayerUI[Player]):
                        PlayerUI.AddWidget(ScreenCanvas)
                        PlayerUI.AddWidget(UpgradeTrackerCanvas)

                    set AgentData.MaybeScreenCanvas = option{ ScreenCanvas }
                    set AgentData.MaybeUpgradeTrackerCanvas = option{ UpgradeTrackerCanvas }

                ScoreManager_Player.Enable(Agent)

                    #WeaponGranter.SetNextItem(AgentData.WeaponIndex)
                    #ItemRemover.Remove(Agent)
                    #WeaponGranter.GrantItem(Agent)
                spawn:
                    GrantTheRemote(Agent)

            UpdateUI(Agent)

            if (FortCharacter := Agent.GetFortCharacter[]):
                FortCharacter.DamagedEvent().Subscribe(OnPlayerDamaged)
                #FortCharacter.DamagedShieldEvent().Subscribe(OnPlayerDamaged)
                FortCharacter.EliminatedEvent().Subscribe(OnPlayerEliminated)

    OnPlayerDamaged(DamageResult : damage_result):void=
        <# I dont know what this does
        if (DamageSource := custom_game_action_causer[DamageResult.Source?]):
            return
        #>

        if (InstigatorFortCharacter := fort_character[DamageResult.Instigator?],
        InstigatorAgent := InstigatorFortCharacter.GetAgent[],
        TargetFortCharacter := fort_character[DamageResult.Target],
        TargetAgent := TargetFortCharacter.GetAgent[]):
            # If player injured themselves, ignore
            if (TargetAgent = InstigatorAgent):
                return

            if (TargetFortCharacter.GetHealth() > 0.0):
                # Check if instigating player has any OnHit upgrades and apply them
                if (InstigatorAgentData := PlayerDataManager.AgentMap[InstigatorAgent], TargetAgentData := PlayerDataManager.AgentMap[TargetAgent]):
                    if (MaybeUpgrade_SlowingBullets := InstigatorAgentData.MaybeUpgrade_SlowingBullets?):
                        Print("Instigating player has slowing bullets upgrade")
                        # Decrease targets player linear velocity
                    if (MaybeUpgrade_KnockbackBullets := InstigatorAgentData.MaybeUpgrade_KnockbackBullets?, OnHitChance := MaybeUpgrade_KnockbackBullets.OnHitChance?, OnHitMagnitude := MaybeUpgrade_KnockbackBullets.OnHitMagnitude?):
                        Print("Instigating player has knockback bullets upgrade")
                        Roll := GetRandomFloat(0.0, 1.0)
                        if (Roll <= OnHitChance):
                            # Knockback target player back
                            spawn { MakePlayerKnockback(TargetAgent, OnHitMagnitude) }
                    if (MaybeUpgrade_FloatingBullets := InstigatorAgentData.MaybeUpgrade_FloatingBullets?, OnHitChance := MaybeUpgrade_FloatingBullets.OnHitChance?, OnHitMagnitude := MaybeUpgrade_FloatingBullets.OnHitMagnitude?):
                        Print("Instigating player has floating bullets upgrade")
                        Roll := GetRandomFloat(0.0, 1.0)
                        if (Roll <= OnHitChance):
                            # Make target player float
                            spawn { MakePlayerFloat(TargetAgent, OnHitMagnitude) }
                    if (MaybeUpgrade_StasisBullets := InstigatorAgentData.MaybeUpgrade_StasisBullets?, OnHitChance := MaybeUpgrade_StasisBullets.OnHitChance?, OnHitMagnitude := MaybeUpgrade_StasisBullets.OnHitMagnitude?):
                        Print("Instigating player has stasis bullets upgrade")
                        Roll := GetRandomFloat(0.0, 1.0)
                        if (Roll <= OnHitChance):
                            # Stasis target player
                            spawn { MakePlayerStasis(TargetFortCharacter, OnHitMagnitude) }
                    if (MaybeUpgrade_WoundingBullets := InstigatorAgentData.MaybeUpgrade_WoundingBullets?, OnHitChance := MaybeUpgrade_WoundingBullets.OnHitChance?, OnHitMagnitude := MaybeUpgrade_WoundingBullets.OnHitMagnitude?):
                        Print("Instigating player has wounding bullets upgrade")
                        Roll := GetRandomFloat(0.0, 1.0)
                        if (Roll <= OnHitChance):
                            # Apply wounding to target player
                            spawn { StopPlayerHealing(TargetAgent, OnHitMagnitude) }
                    if (MaybeUpgrade_Evasion := TargetAgentData.MaybeUpgrade_Evasion?, OnHitChance := MaybeUpgrade_Evasion.OnHitChance?, OnHitMagnitude := MaybeUpgrade_Evasion.OnHitMagnitude?):
                        Print("Victim player has evasion upgrade")
                        Roll := GetRandomFloat(0.0, 1.0)
                        if (Roll <= OnHitChance):
                            # Make instigating player invisible
                            spawn { MakePlayerInvisible(TargetFortCharacter, OnHitMagnitude) }

                <# One shot code
                CustomGameActionCauser := custom_game_action_causer{}
                DamageArgs := damage_args{ Instigator := DamageResult.Instigator,
                Source := option{CustomGameActionCauser}, Amount := TargetFortCharacter.GetMaxHealth() }
                TargetFortCharacter.Damage(DamageArgs)
                #>
    MakePlayerSlow(TargetFortCharacter : fort_character, Duration : float)<suspends>:void=
        Print("Slowing player")
        # Check if the player has an active movement modulator, if so then save it, apply slowing movement modulator, and then after duration remove slowing modulator and reapply old modulator back
        # Could also just apply a force
    MakePlayerKnockback(Agent : agent, Duration : float)<suspends>:void=
        Print("Making player float")
        # Check if the player has an active movement modulator, if so then save it, apply knockback movement modulator, and then after duration remove knockback modulator and reapply old modulator back
        # Could also just apply a linear impulse backwards

    MakePlayerFloat(Agent : agent, Duration : float)<suspends>:void=
        Print("Making player float")
        # Check if the player has an active movement modulator, if so then save it, apply floating movement modulator, and then after duration remove floating modulator and reapply old modulator back
        # Could also just apply a vertical linear impulse upwards or a force

    MakePlayerStasis(TargetFortCharacter : fort_character, Duration : float)<suspends>:void=
        Print("Putting player into stasis")
        TargetFortCharacter.PutInStasis(stasis_args{AllowTurning := false, AllowFalling := true, AllowEmotes := true})
        Sleep(Duration)
        TargetFortCharacter.ReleaseFromStasis()

    StopPlayerHealing(Agent : agent, Duration : float)<suspends>:void=
        # I dont know how to do this yet
        # Maybe it only works if the player has health regen?
        Print("Stopping player healing")

    MakePlayerInvisible(AgentFortCharacter : fort_character, Magnitude : float)<suspends>:void=
        Print("Making player invisible")
        AgentFortCharacter.Hide()
        Sleep(Magnitude)
        AgentFortCharacter.Show()

    OnBotEliminated(EliminationResult : device_ai_interaction_result):void=
        Logger.Print("Bot eliminated event triggered")
        if (EliminatingAgent := EliminationResult.Source?,EliminatingAgentData := PlayerDataManager.AgentMap[EliminatingAgent]):
            <#
            if ((EliminatingAgentData.WeaponIndex+1) = AmountOfWeapons):
                set EliminatingAgentData.WeaponIndex = 0
                set EliminatingAgentData.Prestige += 1
            else:
                set EliminatingAgentData.WeaponIndex += 1
            #>
            set EliminatingAgentData.Kills += 1
            ScoreManager_Player.SetScoreAward(15)
            ScoreManager_Player.Activate(EliminatingAgent)
            OnScoreEarned(EliminatingAgent)
            #if (EliminatingAgentData.Speed < MovementModulators.Length):
            #    set EliminatingAgentData.Speed += 1

            if (EliminatingPlayer := player[EliminatingAgent]):
                if (set PersistentAgentMap[EliminatingPlayer] = PlayerDataManager.AgentDataTmpToPersistent(EliminatingAgentData)){}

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
        EliminatingAgentData := PlayerDataManager.AgentMap[EliminatingAgent],
        EliminatedAgentData := PlayerDataManager.AgentMap[EliminatedAgent]):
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
                if (set PersistentAgentMap[EliminatingPlayer] = PlayerDataManager.AgentDataTmpToPersistent(EliminatingAgentData)){}
                if (set PersistentAgentMap[EliminatedPlayer] = PlayerDataManager.AgentDataTmpToPersistent(EliminatedAgentData)){}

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
    OnPlayerPressedOpenPendingUpgrade(Agent : agent):void=
        Print("Player has pressed input to open pending upgrades")
        if (AgentData := PlayerDataManager.AgentMap[Agent]):
            if (AgentData.PendingUpgrades.Length > 0):
                Print("Player has pending upgrades, opening upgrade prompt...")
                GuiManager.GenerateUpgradePrompt(Agent)
            else:
                Print("Player tried to open pending upgrades but has no pending upgrades")

    UpdateUI(Agent : agent):void=
        if (AgentData := PlayerDataManager.AgentMap[Agent], ScreenCanvas := AgentData.MaybeScreenCanvas?):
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