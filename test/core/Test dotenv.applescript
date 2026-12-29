(*!
	@header
	@abstract
		Unit tests for dotenv.

	@Purpose:
		Load a throwaway .env with controlled line endings and assert keys parse.

	@Created: Tue, Dec 29, 2026 at 11:55:00 AM
	@Last Modified: Tue, Dec 29, 2026 at 11:55:00 AM

	@Change Logs:
		Tue, Dec 29, 2026, at 11:55:00 AM - AI: Cover getValue and LF, CRLF, CR, and mixed .env line endings.
*)
use AppleScript
use scripting additions

use usrLib : script "core/user"

property parent : script "com.lifepillar/ASUnit"

---------------------------------------------------------------------------------------
property suitename : "dotenv"
property scriptName : "dotenv"
global sutScript
---------------------------------------------------------------------------------------

property TEST_ENV_PATH : "/tmp/applescript-core-dotenv-test.env"
property TopLevel : me
property suite : makeTestSuite(suitename)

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


script |getValue tests|
	property parent : TestSet(me)
	property sut : missing value

	on setUp()
		TopLevel's writeTestEnv("lf")
		set sut to sutScript's new(TopLevel's TEST_ENV_PATH)
	end setUp
	on tearDown()
		TopLevel's deleteTestEnv()
	end tearDown

	script |Unix LF with a leading comment still yields keys|
		property parent : UnitTest(me)
		assertEqual("bar", sut's getValue("FOO"))
	end script

	script |Keeps the value after the first equals|
		property parent : UnitTest(me)
		assertEqual("https://example.com/path?team=T1&id=D2", sut's getValue("URL"))
	end script

	script |Treats a trailing equals as an empty value|
		property parent : UnitTest(me)
		assertEqual("", sut's getValue("EMPTY"))
	end script

	script |Trims spaces around the key and value|
		property parent : UnitTest(me)
		assertEqual("value with spaces", sut's getValue("SPACED"))
	end script

	script |Unknown key returns missing value|
		property parent : UnitTest(me)
		assertMissing(sut's getValue("NO_SUCH_KEY"))
	end script

	script |Missing key name returns missing value|
		property parent : UnitTest(me)
		assertMissing(sut's getValue(missing value))
	end script

	script |Empty key name returns missing value|
		property parent : UnitTest(me)
		assertMissing(sut's getValue(""))
	end script
end script


script |line ending tests|
	property parent : TestSet(me)

	on tearDown()
		TopLevel's deleteTestEnv()
	end tearDown

	script |Unix linefeed|
		property parent : UnitTest(me)
		TopLevel's writeTestEnv("lf")
		set sut to sutScript's new(TopLevel's TEST_ENV_PATH)
		TopLevel's assertParsedKeys(me, sut)
	end script

	script |Windows CRLF|
		property parent : UnitTest(me)
		TopLevel's writeTestEnv("crlf")
		set sut to sutScript's new(TopLevel's TEST_ENV_PATH)
		TopLevel's assertParsedKeys(me, sut)
	end script

	script |Classic Mac CR|
		property parent : UnitTest(me)
		TopLevel's writeTestEnv("cr")
		set sut to sutScript's new(TopLevel's TEST_ENV_PATH)
		TopLevel's assertParsedKeys(me, sut)
	end script

	script |Mixed CR, LF, and CRLF|
		property parent : UnitTest(me)
		TopLevel's writeTestEnv("mixed")
		set sut to sutScript's new(TopLevel's TEST_ENV_PATH)
		TopLevel's assertParsedKeys(me, sut)
	end script
end script


script |new tests|
	property parent : TestSet(me)

	script |Missing file raises|
		property parent : UnitTest(me)
		TopLevel's deleteTestEnv()
		set didRaise to false
		try
			sutScript's new(TopLevel's TEST_ENV_PATH)
		on error errorMessage
			set didRaise to true
			ok(errorMessage contains "Dotenv file does not exist")
		end try
		ok(didRaise)
	end script
end script


on assertParsedKeys(testCase, sut)
	testCase's assertEqual("bar", sut's getValue("FOO"))
	testCase's assertEqual("https://example.com/path?team=T1&id=D2", sut's getValue("URL"))
	testCase's assertEqual("", sut's getValue("EMPTY"))
	testCase's assertEqual("value with spaces", sut's getValue("SPACED"))
end assertParsedKeys


on writeTestEnv(lineEnding)
	set pythonCode to "from pathlib import Path
ending = " & quoted form of lineEnding & "
body = '# heading comment\\nFOO=bar\\nURL=https://example.com/path?team=T1&id=D2\\nEMPTY=\\n# another\\nSPACED = value with spaces\\n'
if ending == 'lf':
    data = body
elif ending == 'crlf':
    data = body.replace('\\n', '\\r\\n')
elif ending == 'cr':
    data = body.replace('\\n', '\\r')
elif ending == 'mixed':
    data = '# heading comment\\r\\nFOO=bar\\nURL=https://example.com/path?team=T1&id=D2\\rEMPTY=\\n# another\\r\\nSPACED = value with spaces\\n'
else:
    raise SystemExit('unknown ending')
Path(" & quoted form of TEST_ENV_PATH & ").write_bytes(data.encode('utf-8'))
"
	do shell script "python3 -c " & quoted form of pythonCode
end writeTestEnv


on deleteTestEnv()
	do shell script "rm -f " & quoted form of TEST_ENV_PATH
end deleteTestEnv
