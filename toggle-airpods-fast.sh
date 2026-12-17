#!/bin/bash

# @raycast.schemaVersion 1
# @raycast.title Toggle AirPods Listening Mode
# @raycast.mode compact
# @raycast.description Toggle between Transparency and Noise Cancellation.

result=$(/usr/bin/osascript 2>&1 <<'APPLESCRIPT'
on scrollAreaOf(w)
	tell application "System Events"
		repeat with g in UI elements of w
			try
				repeat with e in UI elements of g
					if role of e is "AXScrollArea" then return e
				end repeat
			end try
		end repeat
	end tell
	return missing value
end scrollAreaOf

on isSoundItem(menuItem)
	tell application "System Events"
		try
			if (value of attribute "AXIdentifier" of menuItem) is "com.apple.menuextra.sound" then return true
		end try
		try
			return description of menuItem is "Sound"
		end try
	end tell
	return false
end isSoundItem

on listeningModeButton(panelArea, modeName)
	tell application "System Events"
		try
			return first checkbox of panelArea whose value of attribute "AXAttributedDescription" is modeName
		end try
		try
			return first checkbox of panelArea whose description is modeName
		end try
	end tell
	return missing value
end listeningModeButton

tell application "System Events"
	tell process "ControlCenter"
		if (count of windows) > 0 then
			key code 53
			repeat 50 times
				if (count of windows) is 0 then exit repeat
				delay 0.0001
			end repeat
		end if

	end tell

	set soundItem to missing value
	if exists process "MenuBarAgent" then
		tell process "MenuBarAgent"
			if exists menu bar 1 then
				repeat with menuGroup in groups of menu bar 1
					try
						set candidate to menu bar item 1 of menuGroup
						if my isSoundItem(candidate) then
							set soundItem to contents of candidate
							exit repeat
						end if
					end try
				end repeat
			end if
		end tell
	end if

	if soundItem is missing value then
		tell process "ControlCenter"
			repeat with mb in menu bars
				repeat with itm in menu bar items of mb
					try
						if my isSoundItem(itm) then
							set soundItem to itm
							exit repeat
						end if
					end try
				end repeat
				if soundItem is not missing value then exit repeat
			end repeat
		end tell
	end if
	if soundItem is missing value then error "Sound was not found in MenuBarAgent or Control Center. Check that its icon is visible."
	click soundItem

	tell process "ControlCenter"
		try
			set panelArea to missing value
			set itemCount to 0
			repeat 150 times
				if (count of windows) > 0 then
					set panelArea to my scrollAreaOf(window 1)
					if panelArea is not missing value then
						set itemCount to count of UI elements of panelArea
						if itemCount > 0 then exit repeat
					end if
				end if
				delay 0.001
			end repeat
			if itemCount is 0 then error "The Sound panel did not load."

			set deviceIndex to 0
			repeat with i from 1 to itemCount
				set deviceElement to UI element i of panelArea
				try
					if role of deviceElement is "AXDisclosureTriangle" then
						set deviceID to (value of attribute "AXIdentifier" of deviceElement) as text
						if deviceID contains "AirPods" then
							set deviceIndex to i as integer
							exit repeat
						end if
					end if
				end try
			end repeat
			if deviceIndex is 0 then error "AirPods were not found in the Sound panel. Connect them and try again."

			if ((value of UI element deviceIndex of panelArea) as integer) is 0 then
				click UI element deviceIndex of panelArea
				repeat 100 times
					if (count of UI elements of panelArea) > itemCount then exit repeat
					delay 0.001
				end repeat
			end if

			set transparencyButton to my listeningModeButton(panelArea, "Transparency")
			set cancellationButton to my listeningModeButton(panelArea, "Noise Cancellation")
			if transparencyButton is missing value or cancellationButton is missing value then error "Could not find both Transparency and Noise Cancellation by name in the Sound panel."

			if ((value of transparencyButton) as integer) is 1 then
				set targetButton to cancellationButton
				set targetMode to "Noise Cancellation"
			else
				set targetButton to transparencyButton
				set targetMode to "Transparency"
			end if

			try
				perform action "AXPress" of targetButton
			on error
				click targetButton
			end try
			repeat 50 times
				if ((value of targetButton) as integer) is 1 then
					key code 53
					return "AirPods: " & targetMode
				end if
				delay 0.001
			end repeat
			error "The Sound panel did not confirm the listening mode change."
		on error errorMessage number errorNumber
			try
				key code 53
			end try
			error errorMessage number errorNumber
		end try
	end tell
end tell
APPLESCRIPT
)
status=$?
printf '%s\n' "$result"
exit "$status"
