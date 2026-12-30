(*
	@Purpose:
		Control Center menu bar and pane access, including voice control and game mode.

	NOTE: This script requires accessibility access, grant when prompted.

	The position of the Focus checkbox in the control center pane important.  It must be the 2nd one. (To improve to make it more robust.)

	This script contains access to the other menu bar items as well like the voice control and game mode.

	@Project:
		applescript-core

	@Build:
		./scripts/build-lib.sh macOS-version/26-tahoe/control-center

	@Last Modified: Wed, Dec 30, 2026, at 10:25:51 AM

	@Change Logs:
		Wed, Dec 30, 2026, at 10:25:51 AM - AI: Skip unused keyboard; lazy-load retry until a Control Center click wait.
		Sat, Dec 19, 2026, at 03:18:22 PM - AI: Open and dismiss Tahoe Control Center by description prefix; skip AXAttributedDescription and AXIdentifier whose.
*)

use unic : script "core/unicodes"

use loggerFactory : script "core/logger-factory"

use retryLib : script "core/retry"

use decoratorNetwork : script "core/control-center_network"
use decoratorSound : script "core/control-center_sound"
use decoratorFocus : script "core/control-center_focus"
use decoratorBluetooth : script "core/control-center_bluetooth"
use decoratorWifi : script "core/control-center_wifi"

property logger : missing value

property retry : missing value

if {"Script Editor", "Script Debugger", "osascript"} contains the name of current application then spotCheck()

on spotCheck()
	loggerFactory's inject(me)
	logger's start()

	set listUtil to script "core/list"
	set cases to listUtil's splitAndTrimParagraphs("
		NOOP
		Manual: Show Widgets
		DND On
		Manual: DND On - From Work Focus
		DND Off

		Manual: Switch to AirPods (N/A, Happy, Already Selected)
		Manual: Is Mic In Use
		Manual: List of Hotspot (Maybe used to identify your hotpot key, mind the Unicode apostrophe, test no hotspot available)
		Manual: Join Hotspot (Not Joined, Already Joined, Not Found)
		Manual: Join WIFI (Not Joined, Already Joined, Not Found)

		Manual: Activate Control Center
		Manual: Voice Control: Start Listening
		Manual: Voice Control: Stop Listening

	")

	set spotScript to script "core/spot-test"
	set spotClass to spotScript's new()
	set spot to spotClass's new(me, cases)
	set {caseIndex, caseDesc} to spot's start()
	if caseIndex is 0 then
		logger's finish()
		return
	end if

	set sut to new()
	logger's infof("Voice Control is active: {}", sut's isVoiceControlActive())
	logger's infof("Voice Control is Awake: {}", sut's isVoiceControlAwake())
	logger's infof("Is Game mode Active: {}", sut's isGameModeActive())

	(* Manually check 3 cases: none, DND On, Other Focus *)

	if caseIndex is 1 then

	else if caseIndex is 2 then
		sut's showWidgets()

	else if caseIndex is 3 then
		sut's setDoNotDisturbOn()
		logger's infof("New DND Status: {}", sut's getDNDStatus())

	else if caseIndex is 4 then
		sut's setDoNotDisturbOn()
		logger's infof("New DND Status: {}", sut's getDNDStatus())

	else if caseIndex is 5 then
		sut's setDoNotDisturbOff()
		logger's infof("New DND Status: {}", sut's getDNDStatus())

	else if caseIndex is 6 then
		set switchResult to sut's switchAudioOutput("AirPods Pro")
		logger's infof("Switch Result: {}", switchResult)

	else if caseIndex is 7 then
		logger's infof("Handler Result: {}", sut's isMicInUse())

	else if caseIndex is 8 then
		set hotspots to getListOfAvailableHotspot()
		if the number of items in hotspots is 0 then
			logger's info("No hotspot found")
		else
			repeat with nextHotspot in hotspots
				logger's info(nextHotspot)
			end repeat
		end if

	else if caseIndex is 9 then
		(* Toggle below cases. *)
		sut's joinHotspot("iPhone")
		-- joinHotspot("Galaxy")

	else if caseIndex is 10 then
		(* Toggle below cases. *)
		sut's joinHotspot("Care")
		-- joinHotspot("Careless")

	else if caseIndex is 11 then
		sut's _activateControlCenter()

	else if caseIndex is 12 then
		sut's startListening()

	else if caseIndex is 13 then
		sut's stopListening()
	end if

	spot's finish()
	logger's finish()
end spotCheck


on new()
	loggerFactory's inject(me)

	script ControlCenterInstance
		on _retry()
			if retry is missing value then set retry to retryLib's new()
			retry
		end _retry
		on isGameModeActive()
			tell application "System Events" to tell process "SystemUIServer"
				exists (first menu item of menu "SystemUIServer" of menu bar item 3 of menu bar 1 whose title starts with "Game Mode: On")
			end tell
		end isGameModeActive

		on isCameraInUse()
			tell application "System Events" to tell process "Control Center"
				-- Tahoe: AXAttributedDescription throws; description includes status after the title.
				set controlCenterDescription to description of first menu bar item of menu bar 1 whose description starts with "Control Center"
			end tell
			controlCenterDescription contains "Camera and microphone are in use" or controlCenterDescription contains "Camera is in use"
		end isCameraInUse


		on isWindowActive()
			tell application "System Events" to tell process "ControlCenter"
				exists window 1
			end tell

		end isWindowActive

		(* Accomplished by clicking on the time in the menu bar items *)
		on showWidgets()
			tell application "System Events" to tell process "ControlCenter"
				try
					click (first menu bar item of first menu bar whose description is "Clock")
				end try
			end tell
		end showWidgets

		(*
			@returns true if Voice Control is active (regardless if listening or not.)
		*)
		on isVoiceControlActive()
			tell application "System Events" to tell process "Control Center"
				exists (first menu bar item of menu bar 1 whose description starts with "Voice Control")
			end tell
		end isVoiceControlActive


		on isVoiceControlAwake()
			tell application "System Events" to tell process "Control Center"
				exists (first menu bar item of menu bar 1 whose description starts with "Voice Control, Awake")
			end tell
		end isVoiceControlAwake


		on isVoiceControlAsleep()
			not isVoiceControlAwake()
		end isVoiceControlAsleep


		(*
			Sets the voice control to listen if it is active.
		*)
		on startListening()
			if not isVoiceControlActive() or isVoiceControlAwake() then return

			tell application "System Events" to tell process "Control Center"
				click (first menu bar item of menu bar 1 whose description starts with "Voice Control")
			end tell

			script EnsureClick
				tell application "System Events" to tell process "Control Center"
					click button 2 of group 1 of window 1 -- No nicer way to click this button other than the index.
				end tell
				true
			end script
			exec of my _retry() on result for 3
		end startListening


		(*
			Sets the voice control to listen if it is active.
		*)
		on stopListening()
			if not isVoiceControlActive() or isVoiceControlAsleep() then return

			tell application "System Events" to tell process "Control Center"
				click (first menu bar item of menu bar 1 whose description starts with "Voice Control")
			end tell

			script EnsureClick
				tell application "System Events" to tell process "Control Center"
					click button 1 of group 1 of window 1 -- No nicer way to click this button other than the index.
				end tell
				true
			end script
			exec of my _retry() on result for 3
		end stopListening


		-- Private Codes below =======================================================
		on _activateControlCenter()
			if isControlCenterPanelActive() then return

			script WindowWaiter
				tell application "System Events" to tell process "ControlCenter"
					if exists window 1 then return true -- Already present.

					-- Tahoe appends status to the description, e.g. "Control Center, Microphone is in use".
					-- whose AXIdentifier is broken on Tahoe; match description prefix instead.
					click (first menu bar item of menu bar 1 whose description starts with "Control Center")
					delay 0.5
					if exists window 1 then return true
				end tell
			end script
			exec of my _retry() on result for 3
		end _activateControlCenter


		on isControlCenterPanelActive()
			tell application "System Events" to tell process "ControlCenter"
				exists window 1
			end tell
		end isControlCenterPanelActive


		on dismissControlCenter()
			tell application "System Events" to tell process "ControlCenter"
				if not (exists window 1) then return -- Already absent.

				click (first menu bar item of menu bar 1 whose description starts with "Control Center")
			end tell
		end dismissControlCenter

	end script

	decoratorFocus's decorate(result)
	decoratorSound's decorate(result)
	decoratorNetwork's decorate(result)
	decoratorBluetooth's decorate(result)
	decoratorWifi's decorate(result)
end new
