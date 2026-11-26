(*!
	@header
	@abstract
		Unit tests for security-cli (keychain generic password wrapper).
	@discussion
		Uses a unique, throwaway keychain service name and removes it after each test.

		Build first: ./scripts/build-lib.sh libs/security-cli/security-cli

	@Created: Thursday, Nov 26, 2026 at 10:00:00 AM
*)
use AppleScript
use scripting additions

use usrLib : script "core/user"

property parent : script "com.lifepillar/ASUnit"

---------------------------------------------------------------------------------------
property suitename : "security-cli"
property scriptName : "security-cli" -- The name of the script to be tested
global sutScript -- The variable holding the script to be tested
---------------------------------------------------------------------------------------

property TopLevel : me
property suite : makeTestSuite(suitename)

property testService : "applescript-core-unit-test-service"
property testUsername : "unit-test-user"

autorun(suite)

---------------------------------------------------------------------------------------
-- Tests
---------------------------------------------------------------------------------------

script |Load script|
	property parent : TestSet(me)
	script |Loading the script|
		property parent : UnitTest(me)
		set usr to usrLib's new()
		if usr's getDeploymentType() is "computer" then
			set objectDomain to local domain
		else
			set objectDomain to user domain
		end if

		try
			tell application "Finder"
				set deploymentPath to ((path to library folder from objectDomain) as text) & "Script Libraries:core:"
			end tell

			set sutScript to load script (deploymentPath & scriptName & ".scpt") as alias
		end try
		assertInstanceOf(script, sutScript)
	end script
end script


script |createSecret tests|
	property parent : TestSet(me)

	script |New secret|
		property parent : UnitTest(me)
		set sut to sutScript's new()
		sut's deleteSecret(testService, testUsername)
		ok(sut's createSecret(testService, testUsername, "first"))
		assertEqual("first", sut's getSecret(testService, testUsername))
		sut's deleteSecret(testService, testUsername)
	end script

	script |Existing secret is not overwritten (add-only)|
		property parent : UnitTest(me)
		set sut to sutScript's new()
		sut's deleteSecret(testService, testUsername)
		sut's createSecret(testService, testUsername, "first")
		notOk(sut's createSecret(testService, testUsername, "second"))
		assertEqual("first", sut's getSecret(testService, testUsername))
		sut's deleteSecret(testService, testUsername)
	end script
end script


script |updateSecret tests|
	property parent : TestSet(me)

	script |Existing secret is replaced|
		property parent : UnitTest(me)
		set sut to sutScript's new()
		sut's deleteSecret(testService, testUsername)
		sut's createSecret(testService, testUsername, "first")
		ok(sut's updateSecret(testService, testUsername, "second"))
		assertEqual("second", sut's getSecret(testService, testUsername))
		sut's deleteSecret(testService, testUsername)
	end script

	script |Update twice keeps the latest value|
		property parent : UnitTest(me)
		set sut to sutScript's new()
		sut's deleteSecret(testService, testUsername)
		sut's createSecret(testService, testUsername, "first")
		sut's updateSecret(testService, testUsername, "second")
		ok(sut's updateSecret(testService, testUsername, "third"))
		assertEqual("third", sut's getSecret(testService, testUsername))
		sut's deleteSecret(testService, testUsername)
	end script

	script |Missing secret is created|
		property parent : UnitTest(me)
		set sut to sutScript's new()
		sut's deleteSecret(testService, testUsername)
		ok(sut's updateSecret(testService, testUsername, "fresh"))
		assertEqual("fresh", sut's getSecret(testService, testUsername))
		sut's deleteSecret(testService, testUsername)
	end script
end script


script |getSecret, getFirstUsername, getFirstSecret tests|
	property parent : TestSet(me)

	script |Unknown secret returns missing value|
		property parent : UnitTest(me)
		set sut to sutScript's new()
		sut's deleteSecret(testService, testUsername)
		assertMissing(sut's getSecret(testService, testUsername))
	end script

	script |First username|
		property parent : UnitTest(me)
		set sut to sutScript's new()
		sut's deleteSecret(testService, testUsername)
		sut's createSecret(testService, testUsername, "first")
		assertEqual(testUsername, sut's getFirstUsername(testService))
		sut's deleteSecret(testService, testUsername)
	end script

	script |First secret|
		property parent : UnitTest(me)
		set sut to sutScript's new()
		sut's deleteSecret(testService, testUsername)
		sut's createSecret(testService, testUsername, "first")
		assertEqual("first", sut's getFirstSecret(testService))
		sut's deleteSecret(testService, testUsername)
	end script
end script


script |deleteSecret tests|
	property parent : TestSet(me)

	script |Existing secret|
		property parent : UnitTest(me)
		set sut to sutScript's new()
		sut's deleteSecret(testService, testUsername)
		sut's createSecret(testService, testUsername, "first")
		ok(sut's deleteSecret(testService, testUsername))
		assertMissing(sut's getSecret(testService, testUsername))
	end script

	script |Missing secret|
		property parent : UnitTest(me)
		set sut to sutScript's new()
		sut's deleteSecret(testService, testUsername)
		notOk(sut's deleteSecret(testService, testUsername))
	end script
end script
