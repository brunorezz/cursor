# Cursor Theme Uninstallation Script by Jepri Creations

# Configuration
$Config = @{
    CursorPackName           = "W11 Cursor Concept HDPi"
    DefaultWindowsCursorName = "Windows Default"

    # Default Windows Cursor Paths
    DefaultWindowsCursor     = @{
        "AppStarting" = "%SystemRoot%\cursors\aero_working.ani"
        "Arrow"       = "%SystemRoot%\cursors\aero_arrow.cur"
        "Crosshair"   = ""  # Empty string will explicitly set to empty
        "Hand"        = "%SystemRoot%\cursors\aero_link.cur"
        "Help"        = "%SystemRoot%\cursors\aero_helpsel.cur"
        "IBeam"       = ""  # Empty string will explicitly set to empty
        "No"          = "%SystemRoot%\cursors\aero_unavail.cur"
        "NWPen"       = "%SystemRoot%\cursors\aero_pen.cur"
        "Person"      = "%SystemRoot%\cursors\aero_person.cur"
        "Pin"         = "%SystemRoot%\cursors\aero_pin.cur"
        "SizeAll"     = "%SystemRoot%\cursors\aero_move.cur"
        "SizeNESW"    = "%SystemRoot%\cursors\aero_nesw.cur"
        "SizeNS"      = "%SystemRoot%\cursors\aero_ns.cur"
        "SizeNWSE"    = "%SystemRoot%\cursors\aero_nwse.cur"
        "SizeWE"      = "%SystemRoot%\cursors\aero_ew.cur"
        "UpArrow"     = "%SystemRoot%\cursors\aero_up.cur"
        "Wait"        = "%SystemRoot%\cursors\aero_busy.ani"
    }
}

# Paths
$UserDir = [Environment]::GetFolderPath("UserProfile")
$global:CursorSchemesPath = "HKCU:\Control Panel\Cursors\Schemes"
$global:CursorRegistryPath = "HKCU:\Control Panel\Cursors"

# Function to safely uninstall a cursor theme
function Uninstall-CursorTheme {
    param (
        [string]$SchemeName
    )
    $CursorRegistryPath = $global:CursorRegistryPath
    $CursorSchemesPath = $global:cursorSchemesPath
    # Construct cursor directory path
    $CursorDir = Join-Path $UserDir -ChildPath "Cursors\$SchemeName"

    try {
        # Get the current default cursor scheme
        $CurrentDefaultScheme = (Get-ItemProperty -Path $CursorRegistryPath -Name "(Default)" -ErrorAction Stop)."(Default)"

        # Check if the current default matches the theme to be removed
        if ($CurrentDefaultScheme -eq $SchemeName) {
            Write-Host "Detected current theme as default. Resetting to Windows default cursor...`n" -ForegroundColor Yellow
            
            # Restore Windows default cursor
            $Config.DefaultWindowsCursor.GetEnumerator() | ForEach-Object {
                if ($null -ne $_.Value) {
                    # If value is an empty string, set to empty; otherwise set to the path
                    $cursorValue = if ($_.Value -eq "") { "" } else { $_.Value }
                    Set-ItemProperty -Path $CursorRegistryPath -Name $_.Key -Value $cursorValue -ErrorAction SilentlyContinue
                }
            }

            # Set the default cursor scheme
            Set-ItemProperty -Path $CursorRegistryPath -Name "(Default)" -Value $Config.DefaultWindowsCursorName -ErrorAction SilentlyContinue
            Set-ItemProperty -Path $cursorRegistryPath -Name "Scheme Source" -Value 2 -ErrorAction Stop

            # Force cursor update
            $signature = @'
[DllImport("user32.dll", SetLastError = true)]
public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, IntPtr pvParam, uint fWinIni);
'@
            
            $type = Add-Type -MemberDefinition $signature -Name CursorUpdate -Namespace Win32Functions -PassThru
            [void]$type::SystemParametersInfo(0x0057, 0, [IntPtr]::Zero, 0x02)
            
            Write-Host "Restored Windows default cursor settings." -ForegroundColor Green
        }

        # Remove the cursor scheme from registry
        if (Get-ItemProperty -Path $CursorSchemesPath | Select-Object -Property $SchemeName -ErrorAction SilentlyContinue) {
            Write-Host "Removing cursor scheme '$SchemeName' from registry..." -ForegroundColor Cyan
            Remove-ItemProperty -Path $CursorSchemesPath -Name $SchemeName -ErrorAction SilentlyContinue
        }
        else {
            Write-Host "Scheme '$SchemeName' not found in registry." -ForegroundColor Yellow
        }

        # Remove cursor files
        if (Test-Path $CursorDir) {
            Write-Host "Deleting cursor files at '$CursorDir'..." -ForegroundColor Cyan
            Remove-Item -Path $CursorDir -Recurse -Force -ErrorAction SilentlyContinue
        }
        else {
            Write-Host "No cursor files found for '$SchemeName'." -ForegroundColor Yellow
        }

        Write-Host "Successfully uninstalled cursor theme: $SchemeName`n" -ForegroundColor Green
    }
    catch {
        Write-Host "Error occurred while uninstalling cursor theme: $SchemeName" -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red
    }
}

# Main Uninstallation Process
function Start-CursorUninstallation {
    $CursorSchemesPath = $global:cursorSchemesPath

    # Verify registry path exists
    if (-not (Test-Path $CursorSchemesPath)) {
        Write-Host "Cursor schemes registry path not found." -ForegroundColor Red
        return
    }

    # Get available cursor schemes that start with the CursorPackName
    $AvailableSchemes = Get-ItemProperty -Path $CursorSchemesPath | 
    Select-Object -Property * | 
    Get-Member -MemberType NoteProperty | 
    Select-Object -ExpandProperty Name | 
    Where-Object { $_ -like "$($Config.CursorPackName)*" }

   
    if ($AvailableSchemes) {
        Write-Host "Please select an option:`n"
        # Use ForEach-Object with index to handle single and multiple items correctly
        $AvailableSchemes | ForEach-Object -Begin { $i = 1 } -Process {
            Write-Host "$($i). $_"
            $i++
        }
        Write-Host "$($i). Remove All" # Option to remove all schemes
        Write-Host "$($i + 1). Cancel" # Option to cancel
    }
    else {
        Write-Host "No custom installed cursor schemes found." -ForegroundColor Yellow
        return
    }

    # Get valid user input
    do {
        $Choice = Read-Host "`nEnter the number corresponding to your choice"
        # Ensure $Choice is a valid integer
        $IsNumeric = [int]::TryParse($Choice.Trim(), [ref]$null)
        $IsValidChoice = $IsNumeric -and `
        ($Choice -as [int]) -ge 1 -and `
        ($Choice -as [int]) -le ($AvailableSchemes.Count + 2)

        if (-not $IsValidChoice) {
            Write-Host "Invalid choice. Please enter a number between 1 and $($AvailableSchemes.Count + 2)." -ForegroundColor Red
        }
    } while (-not $IsValidChoice)

    # Perform uninstallation
    if ($Choice -eq $AvailableSchemes.Count + 2) {
        Write-Host "Uninstallation cancelled." -ForegroundColor Yellow
        return
    }
    elseif ($Choice -eq $AvailableSchemes.Count + 1) {
        # Remove all schemes
        Write-Host "`nRemoving all custom cursor schemes..." -ForegroundColor Cyan
        @($AvailableSchemes) | ForEach-Object {
            Uninstall-CursorTheme -SchemeName $_
        }
    }
    else {
        # Remove the selected scheme
        $SelectedScheme = @($AvailableSchemes)[$Choice - 1]
        Uninstall-CursorTheme -SchemeName $SelectedScheme
    }

    Write-Host "`nUninstallation complete!" -ForegroundColor Green
}


Write-Host "You are about to Uninstall the cursor pack: $($Config.CursorPackName) by Jepri Creations`n" -ForegroundColor Cyan
# Execute the uninstallation process
Start-CursorUninstallation
Read-Host "Press Enter or close the window to exit"