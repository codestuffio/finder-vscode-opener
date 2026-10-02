property editorBundleID : "com.microsoft.VSCode"

on run
	try
		tell application "Finder"
			set selectedItems to selection as alias list
			if (count of selectedItems) is 0 then
				if (count of Finder windows) > 0 then
					set selectedItems to {target of front Finder window as alias}
				else
					set selectedItems to {desktop as alias}
				end if
			end if
		end tell
		my openItems(selectedItems)
	on error errorMessage number errorNumber
		my showError(errorMessage, errorNumber)
	end try
end run

on open droppedItems
	try
		my openItems(droppedItems)
	on error errorMessage number errorNumber
		my showError(errorMessage, errorNumber)
	end try
end open

on openItems(itemsToOpen)
	set openCommand to "/usr/bin/open -b " & quoted form of editorBundleID
	repeat with anItem in itemsToOpen
		set openCommand to openCommand & " " & quoted form of POSIX path of (anItem as alias)
	end repeat
	do shell script openCommand
end openItems

on showError(errorMessage, errorNumber)
	if errorNumber is -1743 then
		display alert "Allow access to Finder" message "This launcher needs Finder access to read your selection or current folder. Enable Finder for the launcher in System Settings > Privacy & Security > Automation, then try again."
	else
		display alert "Could not open in VS Code" message errorMessage
	end if
end showError
