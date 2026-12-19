# AI Agent Guidelines: AppleScript

This document defines the strict rules and formatting standards for generating, modifying, and refactoring AppleScript code.

## Script Headers and Change Logs

**CRITICAL:** Every AppleScript file must include an `@Change Logs:` section in the file-level heading comment. `@Created` is not a substitute.

**CRITICAL:** Every **new** script must always include both the `@Purpose:` and `@Created:` tags in the file-level heading comment. `@Purpose:` states what the script is for; `@Created:` is the creation date and time in the same format as `@Last Modified:`. Never omit either one on a new file.

Every AI-authored change-log line — on a **new** file or an **existing** file — must use the prefix **AI:** after the date. Match the dated style already used in that file.

When AI creates a file, the first change-log line is that AI prefix line.

When AI modifies an existing file, prepend a new change-log line with the same AI prefix. Do not write a human-style summary that omits it.

**CRITICAL:** Consolidate same-day AI change-log lines. If the top `@Change Logs:` entry is already an **AI:** line for **today**, update that line (and `@Last Modified`) instead of stacking another entry. Rewrite it as one summary of the day's related work. Add a **separate** same-day line only when the new change is a clearly different scope (unrelated feature, different concern).

### **Correct (existing file — same-day related work, one line):**
```applescript
	@Change Logs:
		Sat, Dec 19, 2026, at 03:15:00 PM - AI: Open Tahoe Control Center by description prefix and skip AXIdentifier whose.
		Fri, Dec 18, 2026, at 04:40:00 PM - AI: Add isControlCenterPanelActive before activating the pane.
```

### **Incorrect (existing file — stacked same-day related lines):**
```applescript
	@Change Logs:
		Sat, Dec 19, 2026, at 03:17:00 PM - AI: Match Voice Control by description prefix.
		Sat, Dec 19, 2026, at 03:16:00 PM - AI: Match camera-in-use by description prefix.
		Sat, Dec 19, 2026, at 03:15:00 PM - AI: Click Control Center using description starts with.
		Fri, Dec 18, 2026, at 04:40:00 PM - AI: Add isControlCenterPanelActive before activating the pane.
```

### **Correct (existing file — same-day, different scope, separate lines):**
```applescript
	@Change Logs:
		Sat, Dec 19, 2026, at 03:17:00 PM - AI: Open Tahoe Sound pane via controlcenter-volume.
		Sat, Dec 19, 2026, at 03:15:00 PM - AI: Open Tahoe Control Center by description prefix and skip AXIdentifier whose.
		Fri, Dec 18, 2026, at 04:40:00 PM - AI: Add isControlCenterPanelActive before activating the pane.
```

### **Correct (new file):**
```applescript
(*
	@Purpose:
		Inspect a UI. It can more reliably trace the UI hierarchy than UI browser but with manual steps.

	@Project:
		applescript-core

	@Build:
		./scripts/build-lib.sh core/Level_2/ui-util

	@Created: Wed, Nov 18, 2026 at 09:02:00 AM
	@Last Modified: Wed, Nov 18, 2026 at 09:02:00 AM

	@Change Logs:
		Wed, Nov 18, 2026, at 09:02:00 AM - AI: Inspect UI hierarchy with recursive finders parameterized by process name.
*)
```

Do not set or update `@Built` when creating or editing a script, and do not add a change-log line for that stamp.

### **Incorrect (new file — missing `@Change Logs:`):**
```applescript
(*
	@Purpose:
		Inspect a UI. It can more reliably trace the UI hierarchy than UI browser but with manual steps.

	@Project:
		applescript-core

	@Build:
		./scripts/build-lib.sh core/Level_2/ui-util

	@Created: Wed, Nov 18, 2026 at 09:02:00 AM
	@Last Modified: Wed, Nov 18, 2026 at 09:02:00 AM
*)
```

### **Correct (existing file):**
```applescript
	@Change Logs:
		November 18, 2026 - AI: Add Edit console-switches.
		October 28, 2026 - Add Edit switches.plist...
```

### **Incorrect (existing file — AI prefix omitted):**
```applescript
	@Change Logs:
		November 18, 2026 - Add Edit console-switches.
		October 28, 2026 - Add Edit switches.plist...
```

## Rebuild After Script Changes

**CRITICAL:** After modifying any library `.applescript` file, always rebuild it without being asked, using the command in the script's `@Build:` header (e.g. `./scripts/build-lib.sh core/Level_2/ui-util` or `./scripts/build-lib.sh macOS-version/26-tahoe/control-center`). The build writes to `~/Library/Script Libraries`, so it must run outside the sandbox.

## Relational Operators

**CRITICAL:** Never use Unicode symbols for relational operations (`≥`, `≤`, `≠`). Use the spelled-out AppleScript operators instead:

* `is greater than`
* `is less than`
* `is greater than or equal to`
* `is less than or equal to`
* `is not equal to`

Do not use `>=` or `<=` either; Script Editor often converts those to Unicode.

## Spelling in Names

**CRITICAL:** Spell handler, property, and variable names in full English. Do not clip words, drop vowels, or copy vendor slang just to save keystrokes. Identifiers are read far more often than they are typed.

Keep existing project names (`textUtil`, `listUtil`, `loggerFactory`) when you are calling them. Do not invent new clipped names.

### **Correct:**
```applescript
on formatSlackMarkdown(reportText)
```

### **Incorrect:**
```applescript
on formatSlackMrkdwn(reportText)
on fmtSlkMd(rptTxt)
```

## Local Handlers Inside `tell` Blocks: Use `my`

**CRITICAL:** When calling a handler defined in the current script (or its parent script) from inside a `tell` block, always prefix the call with `my`. Without it, AppleScript sends the command to the tell target, which fails at runtime with `process "Terminal" doesn't understand the "handlerName" message`.

Exception: when the `tell` target is the very script object that contains the handler (for example `tell sut` or `tell me`), call it without `my`.

This applies to one-line `tell ... to tell ...` forms and nested tells as well. Calls such as `logger's infof(...)` or `windowUtil's ...` are object references, not bare handler calls, and do not need `my`.

### **Correct:**
```applescript
tell application "System Events" to tell process "Terminal"
	set {w, h} to the size of window 1
	if h is less than 400 then my removeOverlapUnlessProtected(currentAppName, previousAppName)
end tell
```

```applescript
tell sut
	printLoggedInUser()
end tell
```

### **Incorrect:**
```applescript
tell application "System Events" to tell process "Terminal"
	if h is less than 400 then removeOverlapUnlessProtected(currentAppName, previousAppName)
end tell
```

## Main-Script Properties: Use `TopLevel` Only for Simple Values, Not Library Instances

**CRITICAL:** Do not use `my` to read simple properties of the file-level script (constants, flags, string suffixes, numbers) from a nested script object or a `tell` block. Define `property TopLevel : me` on the main script and reference those as `TopLevel's PROPERTY_NAME`.

`my` is only for **handler** calls inside `tell` blocks (see above). `TopLevel` is only for **simple** properties of the containing script.

**CRITICAL:** Never use `TopLevel` to reach a library instance (or other collaborator object). Use the instance property directly: `kb`, `retry`, `logger`, `windowUtil`. `TopLevel's retry` is wrong; `retry's exec(...)` is correct.

Place `property TopLevel : me` with the other file-level properties.

### **Correct:**
```applescript
property TAB_GROUP_REQUIREMENTS : "Requirements"
property TAB_TITLE_SUFFIX : "deploy"
property APP_SAFARI : "Safari"
property announcer : missing value
property TopLevel : me

if running of application (TopLevel's APP_SAFARI) is false then return false

tell application "System Events" to tell process (TopLevel's APP_SAFARI)
	set hasRequirements to exists (first window whose title starts with TopLevel's TAB_GROUP_REQUIREMENTS)
end tell

set autoTabTitle to emoji's BOT & space & TopLevel's TAB_TITLE_SUFFIX
announcer's announce("Server deployment completed")
```

### **Incorrect:**
```applescript
if running of application (my APP_SAFARI) is false then return false

tell application "System Events" to tell process (my APP_SAFARI)
	set hasRequirements to exists (first window whose title starts with my TAB_GROUP_REQUIREMENTS)
end tell

TopLevel's announcer's announce("Server deployment completed")
set workp1DevIp to TopLevel's dotenv's getValue(TopLevel's ENV_KEY_WORKP1_DEV_IP)
```

## Code Generation & Modification: Standard Additions

**CRITICAL:** You must explicitly declare the use of scripting additions whenever standard AppleScript commands that require them are utilized.

If your generated or modified AppleScript contains the keywords `current date`, `do shell script`, or `path to home folder`, you must include the following declaration at the top of the script:
`use scripting additions`

**Placement Rules:**
*   The declaration must be placed at the very top of the executable code.
*   If the script includes file-level heading comments (e.g., script descriptions, author tags), the declaration must go immediately *below* those heading comments.
*   Do not duplicate the declaration if it already exists in the code.

### **Example of Incorrect Behavior:**
```applescript
(* 
   Script: Get System Info
   Author: Admin
*)

set today to current date
set sysInfo to do shell script "system_profiler SPSoftwareDataType"
```

## User Home Paths

**CRITICAL:** Never hardcode a macOS username in a filesystem path (`/Users/royce/...`, `/Users/anyone/...`). Build user-scoped paths at runtime from `path to home folder` so the same script works on any Mac.

`POSIX path of (path to home folder)` already ends with a slash. Append a suffix that does **not** start with `/`. Keep the part after home in a named suffix property when the path is reused; inline concatenation is fine in a spot-test case.

HFS (colon) paths use `(path to home folder as text)` the same way. A leading tilde is fine for APIs that expand it (`dotenvLib's new("~/.env")`). Do not expand `~` by baking in `/Users/<username>`.

This requires `use scripting additions`.

### **Correct:**
```applescript
property JSON_PATH_SUFFIX : ".rt-mission-control/daily-notes.json"
property CONTROL_CENTER_SCRIPT_PATH_SUFFIX : "Projects/@roycetech/applescript-core/macOS-version/26-tahoe/control-center.applescript"

set jsonPath to (POSIX path of (path to home folder)) & JSON_PATH_SUFFIX
set controlCenterScriptPath to POSIX path of (path to home folder) & CONTROL_CENTER_SCRIPT_PATH_SUFFIX
set sutFolder to (POSIX path of (path to home folder)) & "Projects/@roycetech/applescript-core"

finder's openPath((path to home folder as text) & "Library:Script Libraries:")
```

### **Incorrect:**
```applescript
set jsonPath to "/Users/royce/.rt-mission-control/daily-notes.json"
set sutFolder to "/Users/royce/Projects/@roycetech/applescript-core"
set sutFile to "/Users/royce/Projects/@roycetech/applescript-core/README.md"
```

## Logger Factory and Logger Property Spacing

Surround `use loggerFactory : script "core/logger-factory"` with blank lines so it sits in its own group, separate from other `use` lines. Surround `property logger : missing value` with blank lines so it sits in its own group, separate from other properties. These blank lines are a visual cue for where library types and property groups start.

Do not pack `loggerFactory` into a run of other `use` statements. Do not pack `property logger` into a run of other properties.

When `loggerFactory` is the only `use`, or `logger` is the only property, still keep a blank line above and below.

### **Correct:**
```applescript
use scripting additions

use textUtil : script "core/string"
use listUtil : script "core/list"

use loggerFactory : script "core/logger-factory"

use kbLib : script "core/keyboard"
use retryLib : script "core/retry"

property logger : missing value

property kb : missing value
property retry : missing value

property TopLevel : me
```

### **Incorrect:**
```applescript
use scripting additions
use textUtil : script "core/string"
use loggerFactory : script "core/logger-factory"
use kbLib : script "core/keyboard"

property logger : missing value
property kb : missing value
property TopLevel : me
```

## Spot-Test Cases Lists

When defining a `cases` list via `listUtil's splitAndTrimParagraphs(...)`, group case lines in sets of **5**, separated by a blank line. This improves human readability when scanning long case menus; blank lines are trimmed and do not affect case indexing.

### **Correct:**
```applescript
set cases to listUtil's splitAndTrimParagraphs("
		NOOP
		Manual: Show Widgets
		DND On
		Manual: DND On - From Work Focus
		DND Off

		Manual: Switch to AirPods (N/A, Happy, Already Selected)
		Manual: Is Mic In Use
		Manual: List of Hotspot
		Manual: Join Hotspot
		Manual: Join WIFI

		Manual: Activate Control Center
		Manual: Voice Control: Start Listening
		Manual: Voice Control: Stop Listening
	")
```

### **Incorrect:**
```applescript
set cases to listUtil's splitAndTrimParagraphs("
		NOOP
		Manual: Show Widgets
		DND On
		Manual: DND On - From Work Focus
		DND Off
		Manual: Switch to AirPods (N/A, Happy, Already Selected)
		Manual: Is Mic In Use
		Manual: List of Hotspot
		Manual: Join Hotspot
		Manual: Join WIFI
		Manual: Activate Control Center
		Manual: Voice Control: Start Listening
		Manual: Voice Control: Stop Listening
	")
```

## Spot-Test: Prefer `caseIndex`

When adding a new spot-test branch, match on `caseIndex`. Parse parameters from `caseDesc` **inside** that branch.

Use `caseDesc` in the `if` only when it is more compelling: several cases share a prefix (`Dummy: Run Script:`), or you strip `Manual: ` from the description.

### **Correct:**
```applescript
	if caseIndex is 1 then

	else if caseIndex is 2 then
		sut's printLoggedInUser()

	else if caseIndex is 3 then
		set dotenv to dotenvLib's new("~/.env.personal")
		set username to dotenv's getValue("github_username")
		logger's infof("Switch result: {}", sut's switchByUsername(username))
```

### **Incorrect:**
```applescript
	else if caseDesc is "Print Logged In User" then
		sut's printLoggedInUser()

	else if caseDesc starts with "Manual: Switch By Username:" then
		set username to textUtil's trim(textUtil's stringAfter(caseDesc, "Manual: Switch By Username:"))
```

## Spot-Test: Print Getters Outside Case Boundaries

**CRITICAL:** After `set sut to new()` (or decorate), log getter / inspect values **before** the `if caseIndex is 1` chain. Do not add a dedicated case whose only job is to print a getter.

Cases are for actions: `NOOP`, print dumps, switches, navigation. Copy `core/Level_2/ui-util.applescript` and `libs/security-cli/security-cli.applescript`.

If `new()` returns `missing value`, finish the spot test and return. Do not wrap the getter log in extra config checks that `new()` already performed.

**CRITICAL:** Join lists before passing them to `infof`. The `{}` placeholder does not print an AppleScript list. Use `textUtil's join(theList, ", ")`.

Log the object that owns the getter. After `set sut to new()`, instance handlers are `sut's getX()`. Script-level collaborators assigned in `new()` (`kb`, `retry`, and similar) are logged on that property (`kb's ...`), not via `sut's kb's ...`.

### **Correct:**
```applescript
	set sut to new()
	if sut is missing value then
		spot's finish()
		logger's finish()
		return
	end if

	logger's infof("Voice Control is active: {}", sut's isVoiceControlActive())
	logger's infof("Is mic in use: {}", sut's isMicInUse())
	if caseIndex is 1 then

	else if caseIndex is 2 then
		sut's showWidgets()
```

### **Incorrect:**
```applescript
	set sut to new()
	if caseIndex is 1 then

	else if caseIndex is 2 then
		logger's infof("Voice Control is active: {}", sut's isVoiceControlActive())
```

```applescript
	set sut to new()
	logger's infof("Retry delay: {}", sut's retry's getTimeout())
```

## Required Config and CLI Paths: Check in `new()`

**CRITICAL:** If a library needs a path from `config-system.plist` (or similar), read it once in `new()`. Warn with the plist name, return `missing value`, and store a successful path on the instance. Do not re-check in every handler.

Name keys like the existing ones: `"jq CLI"`, `"yq CLI"`, `"gh CLI"`.

### **Correct:**
```applescript
on new()
	loggerFactory's inject(me)
	set configSystem to configLib's new("system")
	set ghCliPath to configSystem's getValue("gh CLI")
	if ghCliPath is missing value or ghCliPath is "" then
		logger's warn("gh CLI was not set up in config-system.plist")
		return missing value
	end if

	script GhUtilInstance
		property ghCli : ghCliPath
```

### **Incorrect:**
```applescript
		on getLoggedInUsername()
			if isGhCliConfigured() is false then return missing value
```

## External CLI Setup Scripts

When a library shells out to a Homebrew (or other) CLI, do not hardcode `/opt/homebrew/bin/...`.

Follow `scripts/setup-applescript-core-project-path.applescript` / `scripts/setup-apps-applescript-path.applescript`:

1. Add `scripts/setup-<cli>-cli-path.applescript` that stores `"<cli> CLI"` in `~/applescript-core/config-system.plist`.
2. Document `@Requires` on the library, pointing at that setup script.
3. Add a Makefile target that runs the setup script.
4. Call that target from `make install` **only when the CLI is on `PATH`** (`command -v`). If it is not installed, skip and say so; do not fail install.
