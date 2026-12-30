(*
	@Purpose:
		This decorator contains the handlers that are used around sound settings.

	@Project:
		applescript-core

	@Build:
		./scripts/build-lib.sh macOS-version/26-tahoe/control-center_sound

	@Migrated:
		September 25, 2023 11:35 AM

	@Last Modified: Wed, Dec 30, 2026, at 10:25:51 AM

	@Change Logs:
		Wed, Dec 30, 2026, at 10:25:51 AM - AI: Lazy-load keyboard and retry until a sound-pane click wait.
		Sat, Dec 19, 2026, at 03:47:05 PM - AI: Wait for Bluetooth outputs like AirPods to appear before switching.
		Sat, Dec 19, 2026, at 03:18:22 PM - AI: Open Tahoe Sound via controlcenter-volume; detect mic in use from menu descriptions.
		Thu, Feb 19, 2026, at 11:07:15 AM - Fixed switch noise cancelling mode.
*)
use textUtil : script "core/string"

use loggerFactory : script "core/logger-factory"

use kbLib : script "core/keyboard"
use retryLib : script "core/retry"

property logger : missing value

property kb : missing value
property retry : missing value

if {"Script Editor", "Script Debugger", "osascript"} contains the name of current application then spotCheck()

on spotCheck()
	loggerFactory's inject(me)
	logger's start()

	set listUtil to script "core/list"
	set cases to listUtil's splitAndTrimParagraphs("
		NOOP
		Manual: Switch to AirPods (N/A, Happy, Already Selected)
		Manual: Switch to Default (Happy, Already Selected)
		Manual: Audio Output Name
		Manual: WIP: Activate AirPods Noise Cancellation
	")

	set spotScript to script "core/spot-test"
	set spotClass to spotScript's new()
	set spot to spotClass's new(me, cases)
	set {caseIndex, caseDesc} to spot's start()
	if caseIndex is 0 then
		logger's finish()
		return
	end if

	-- activate application ""
	set ccLib to script "core/control-center"
	set cc to ccLib's new()
	set sut to decorate(cc)

	(*
		Is "Mic In Use" cases:
			Off
			Mic only
			Mic and Camera
	*)
	logger's infof("Is mic in use: {}", sut's isMicInUse())
	logger's infof("Sound panel active: {}", sut's isSoundPaneActive())

	if caseIndex is 2 then
		set switchResult to sut's switchAudioOutput("AirPods Pro")
		logger's infof("Switch Result: {}", switchResult)

	else if caseIndex is 3 then
		set switchResult to sut's switchAudioOutput("MacBook Pro Speakers")
		logger's infof("Switch Result: {}", switchResult)

	else if caseIndex is 4 then
		logger's infof("Audio output: {}", sut's getAudioOutputName())

	else if caseIndex is 5 then
		set sutTarget to "unicorn"
		set sutTarget to "Off" -- Doesn't work, use Transparency instead.
		set sutTarget to "Transparency"
		-- set sutTarget to "Adaptive"
		set sutTarget to "Noise Cancellation"

		logger's debugf("sutTarget: {}", sutTarget)
		set switchResult to sut's switchNoiseControl(sutTarget)


	else

	end if

	spot's finish()
	logger's finish()
end spotCheck


(*  *)
on decorate(mainScript)
	loggerFactory's inject(me)

	script ControlCenterSoundDecorator
		property parent : mainScript

		on _kb()
			if kb is missing value then set kb to kbLib's new()
			kb
		end _kb

		on _retry()
			if retry is missing value then set retry to retryLib's new()
			retry
		end _retry

		on isMicInUse()
			tell application "System Events" to tell process "Control Center"
				repeat with menuBarItem in menu bar items of menu bar 1
					try
						set itemDescription to description of menuBarItem as text
						if itemDescription contains "Microphone is in use" or itemDescription contains "Camera and microphone are in use" then return true
					end try
				end repeat
			end tell
			false
		end isMicInUse


		(*
			NOTE: Hard-coding checkboxes 3-5. No identifying attribute or ID is accessible.
			@newValue - Transparency, Adaptive, or Noise Cancellation.  Note that "Off" doesn't work.
		*)
		on switchNoiseControl(newValue)
			_activateControlCenter()
			_activateSoundPane()

			set audioOutputName to getAudioOutputName()
			logger's debugf("#switchNoiseControl: Audio output name: {}", audioOutputName)

			if newValue is "Off" then
				logger's infof("{} is no longer supported.", newValue)

			else if newValue is "Transparency" then
				set idx to 3

			else if newValue is "Adaptive" then
				set idx to 4

			else if newValue is "Noise Cancellation" then
				set idx to 5
			else
				logger's warnf("{} unrecognized.", newValue)
				return
			end if

			tell application "System Events" to tell process "ControlCenter"
				try
					click checkbox idx of scroll area 1 of group 1 of window 1
				end try -- AirPods not connected.
			end tell
		end switchNoiseControl


		on getAudioOutputName()
			_activateControlCenter()
			_activateSoundPane()

			tell application "System Events" to tell process "ControlCenter"
				first checkbox of scroll area 1 of group 1 of first window whose value is 1
				value of attribute "AXIdentifier" of result
			end tell
			textUtil's stringAfter(result, "sound-device-")
		end getAudioOutputName


		(* @returns true if the output is found. *)
		on switchAudioOutput(outputName)
			_activateControlCenter()
			_activateSoundPane()

			-- Bluetooth devices (AirPods) appear after the Sound pane's first paint.
			script OutputWaiter
				tell application "System Events" to tell process "ControlCenter"
					if not (exists window 1) then return missing value
					if not (exists scroll area 1 of group 1 of window 1) then return missing value
					set soundScroll to scroll area 1 of group 1 of window 1
					repeat with i from 1 to count of checkboxes of soundScroll
						try
							set nextCheckbox to checkbox i of soundScroll
							if (value of attribute "AXIdentifier" of nextCheckbox as text) contains outputName then
								if value of nextCheckbox is 0 then click nextCheckbox
								return true
							end if
						end try
					end repeat
				end tell
				missing value
			end script
			set clickResult to exec of my _retry() on result for 15 by 0.2
			if clickResult is missing value then set clickResult to false

			my _kb()'s pressKey("esc")
			clickResult
		end switchAudioOutput


		on isSoundPaneActive()
			tell application "System Events" to tell process "ControlCenter"
				if not (exists window 1) then return false
				exists static text "Sound" of group 1 of window 1
			end tell
		end isSoundPaneActive


		on _activateSoundPane()
			if isSoundPaneActive() then return

			_activateControlCenter()
			if isSoundPaneActive() then return

			-- Tahoe: whose AXIdentifier fails on the main Control Center buttons.
			tell application "System Events" to tell process "ControlCenter"
				repeat with nextButton in buttons of group 1 of window 1
					try
						if (value of attribute "AXIdentifier" of nextButton as text) is "controlcenter-volume" then
							click nextButton
							exit repeat
						end if
					end try
				end repeat
			end tell

			script SoundPanelWaiter
				tell application "System Events" to tell process "ControlCenter"
					if not (exists window 1) then return false
					if exists static text "Sound" of group 1 of window 1 then return true
				end tell
			end script
			exec of my _retry() on result for 10 by 0.2
		end _activateSoundPane
	end script
end decorate
