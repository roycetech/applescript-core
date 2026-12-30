(*
	@Purpose:
		This script provides bluetooth-related functionalities to the control-center library.


	@Version
		14. Sonoma

	@Project:
		applescript-core

	@Build:
		./scripts/build-lib.sh macOS-version/14-sonoma/control-center_bluetooth

	@Created:
		Tuesday, May 21, 2024 at 7:49:18 PM

	@Change Logs:
		Wed, Dec 30, 2026, at 10:25:51 AM - AI: Lazy-load keyboard, retry, and ui-util until a Bluetooth pane action.
*)
use scripting additions

use listUtil : script "core/list"
use textUtil : script "core/string"

use loggerFactory : script "core/logger-factory"

use loggerLib : script "core/logger"
use kbLib : script "core/keyboard"
use retryLib : script "core/retry"
use uiutilLib : script "core/ui-util"

property logger : missing value

property kb : missing value
property retry : missing value
property uiUtil : missing value

if {"Script Editor", "Script Debugger", "osascript"} contains the name of current application then spotCheck()

on spotCheck()
	loggerFactory's inject(me)
	logger's start()

	(*
		Re-run manual tests with the Microphone ON.
	*)
	set cases to listUtil's splitAndTrimParagraphs("
		NOOP:
		Turn Off
		Turn On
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

	logger's infof("Bluetooth Status: {}", sut's getBlueToothStatus())
	if caseIndex is 1 then

	else if caseIndex is 2 then
		sut's setBlueToothOff()

	else if caseIndex is 3 then
		sut's setBlueToothOn()

	end if

	spot's finish()
	logger's finish()
end spotCheck


(*  *)
on decorate(mainScript)
	loggerFactory's inject(me)

	script ControlCenterFocusDecorated
		property parent : mainScript

		on _kb()
			if kb is missing value then set kb to kbLib's new()
			kb
		end _kb

		(* This implementation will use shell script*)
		on getBlueToothStatus()
			set rawResult to do shell script "system_profiler SPBluetoothDataType | grep State | awk '{ print $2 }'"
			-- logger's debugf("rawResult: {}", rawResult)
			if rawResult is "On" then return 1

			0
		end

		(*
			@returns 0 if off, 1 if on, missing value on error.
		*)
		on getBlueToothStatus_Orig()
			set currentState to 0
			_activateControlCenter()

			set currentState to missing value
			tell application "System Events" to tell process "Control Center"
				try
					set currentState to value of first checkbox of group 1 of front window whose value of attribute "AXIdentifier" is "controlcenter-bluetooth"
				on error
					set currentState to missing value
				end try
			end tell

			my _kb()'s pressKey("esc")
			currentState
		end getBlueToothStatus


		on setBlueToothOn()
			_setBlueTooth(true)
		end setBlueToothOn

		on setBlueToothOff()
			_setBlueTooth(false)
		end setBlueToothOff


		(*
			Cases:
				Mic is Off
					1.a If Focus UI is unchecked, and new value is true then just click on the focus button.
				Mic is On
					2.a Set to ON
						Activate focus pane
						Get current state
						Click if different

			@newValue boolean true to activate DND, false to deactivate.
		*)
		on _setBlueTooth(newValue)
			_activateControlCenter()

			tell application "System Events" to tell process "Control Center"
				-- Duplicated code to get current state because the standalone getBlueToothStatus method will open and close the control center panel and we want to open and close it only once.
				set currentStatus to value of first checkbox of group 1 of front window whose value of attribute "AXIdentifier" is "controlcenter-bluetooth"

				if currentStatus is 0 and newValue is false or currentStatus is 1 and newValue is true then
					my _kb()'s pressKey("esc")
					return
				end if

				click (first checkbox of group 1 of front window whose value of attribute "AXIdentifier" is "controlcenter-bluetooth")
			end tell
		end _setBlueTooth
	end script
end decorate
