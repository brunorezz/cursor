# Custom Cursor Installation Script by Jepri Creations

# Configuration Settings
$Config = @{
    CursorPackName   = "W11 Cursor Concept HDPi"
    
    # Path to cursor files relative to the script directory
    CursorSourcePath = "../assets"
    
    # Detailed Cursor File Mappings with explicit system cursor names
    CursorFiles      = @{
        "Arrow"       = @("arrow.cur", 0)           # Default arrow cursor
        "Help"        = @("help.cur", 1 )           # Help/query cursor
        "AppStarting" = @("appstarting.ani", 2)     # Loading/working state cursor
        "Wait"        = @("wait.ani", 3)            # Waiting/busy cursor
        "Crosshair"   = @("crosshair.cur", 4)       # Precision selection cursor
        "IBeam"       = @("ibeam.cur", 5)           # Text selection cursor
        "NWPen"       = @("nwpen.cur", 6)           # Pen/drawing cursor
        "No"          = @("no.cur", 7)              # Unavailable/prohibited action
        "SizeNS"      = @("sizens.cur", 8)          # Vertical resize
        "SizeWE"      = @("sizewe.cur", 9)          # Horizontal resize
        "SizeNWSE"    = @("sizenwse.cur", 10)       # Diagonal resize (NW-SE)
        "SizeNESW"    = @("sizenesw.cur", 11)       # Diagonal resize (NE-SW)
        "SizeAll"     = @("sizeall.cur", 12)        # Move/resize in all directions
        "UpArrow"     = @("uparrow.cur", 13)        # Alternative selection cursor
        "Hand"        = @("hand.cur", 14)           # Clickable/interactive items
        "Person"      = @("person.cur", 15)         # User/profile cursor
        "Pin"         = @("pin.cur", 16)            # Pinning/location cursor
    }

    # Cursor Themes and Variants
    Themes           = @("Dark", "Light")
    Sizes            = @("Default", "Big")
    Variants         = @("Default", "Amber", "Candy", "Classic", "Green", "Indigo", "Purple", "Red", "Squid", "Sunset", "Inverted")
}

# System Paths
$UserDir = [Environment]::GetFolderPath("UserProfile")
$global:cursorSchemesPath = "HKCU:\Control Panel\Cursors\Schemes"
$global:cursorRegistryPath = "HKCU:\Control Panel\Cursors"

# Function to display and select from a list of options
function Select-Option {
    param (
        [string]$Prompt,
        [string[]]$Options
    )

    # If no options, return $null
    if ($Options.Count -eq 0) {
        return $null
    }

    Write-Host "`n$Prompt" -ForegroundColor Gray
    for ($i = 0; $i -lt $Options.Count; $i++) {
        Write-Host "$($i + 1). $($Options[$i])"
    }

    do {
        $choice = Read-Host "`nEnter the number corresponding to your choice"
        $isValidChoice = [int]::TryParse($choice.Trim(), [ref]$null) -and `
        ($choice.Trim() -as [int]) -ge 1 -and `
        ($choice.Trim() -as [int]) -le $Options.Count
        if (-not $isValidChoice) {
            Write-Host "Invalid choice. Please enter a number between 1 and $($Options.Count)." -ForegroundColor Red
        }
    } while (-not $isValidChoice)

    return $Options[$choice.Trim() - 1]
}

# Function to map the files directories with every Registry Name & Copy the cursor files to the Destination Directory
function Get-CursorMappings {
    param (
        [Parameter(Mandatory)]
        [hashtable]$CursorFiles,

        [Parameter(Mandatory)]
        [string]$CursorSourceDir,

        [Parameter(Mandatory)]
        [string]$CursorInstallDir
    )

    # Prepare cursor mappings
    $CursorMappings = @{}

    # Copy and prepare cursor files
    $CursorFiles.GetEnumerator() | ForEach-Object {
        $registryName = $_.Key
        $fileName = $_.Value[0]
        $schemeIndex = $_.Value[1]

        $sourceFile = Join-Path $CursorSourceDir $fileName
        $destFile = Join-Path $CursorInstallDir $fileName

        if (Test-Path $sourceFile) {
            # Copy the file
            Copy-Item -Path $sourceFile -Destination $CursorInstallDir -Force
        
            # Verify the file was copied
            if (Test-Path $destFile) {
                # Store mappings for registry
                $CursorMappings[$registryName] = @($destFile, $schemeIndex)
                # Write-Host "Copied: $fileName -> $destFile" -ForegroundColor Green
            }
            else {
                Write-Warning "Failed to copy $fileName to $destFile"
            }
        }
        else {
            Write-Warning "Cursor file $fileName not found in source directory: $CursorSourceDir"
        }
    }

    return $CursorMappings
}

# Function to apply cursor scheme in the registry
function Set-CursorSchemeRegistry {
    param (
        [Parameter(Mandatory)]
        [hashtable]$CursorMappings,

        [Parameter(Mandatory)]
        [string]$SchemeName
    )
    try {
        $CursorRegistryPath = $global:cursorRegistryPath
        $CursorSchemesPath = $global:cursorSchemesPath

        # Ensure the registry paths exist or Create paths if they don't exist
        if (!(Test-Path $cursorRegistryPath)) {
            New-Item -Path $cursorRegistryPath -Force | Out-Null
        }
        if (!(Test-Path $cursorSchemesPath)) {
            New-Item -Path $cursorSchemesPath -Force | Out-Null
        }
    
        # Set individual cursor properties sorted by their order value
        $orderedSchemePaths = $CursorMappings.GetEnumerator() | Sort-Object { $_.Value[1] } | ForEach-Object {
            $registryName = $_.Key
            $cursorPath = $_.Value[0]
    
            try {
                Set-ItemProperty -Path $cursorRegistryPath -Name $registryName -Value $cursorPath -ErrorAction Stop
                # Extract the folder name and file name
                $folderName = Split-Path -Path $cursorPath -Parent | Split-Path -Leaf
                $fileName = Split-Path -Path $cursorPath -Leaf
        
                Write-Host "Updated: $registryName -> $folderName\$fileName" -ForegroundColor Green
            }
            catch {
                Write-Warning "Failed to update cursor: $registryName -> $cursorPath. $_"
            }

            $cursorPath
        }

        # Build scheme string and update scheme registry
        $schemeValueString = $orderedSchemePaths -join ","

        try {
            # Update the cursor scheme
            Set-ItemProperty -Path $cursorSchemesPath -Name $SchemeName -Value $schemeValueString -ErrorAction Stop
            # Set the cursor scheme as default
            Set-ItemProperty -Path $cursorRegistryPath -Name "(Default)" -Value $SchemeName -ErrorAction Stop
            # Indidcate that the Schema Source is an User-defined scheme
            Set-ItemProperty -Path $cursorRegistryPath -Name "Scheme Source" -Value 1 -ErrorAction Stop
        }
        catch {
            throw "Failed to register the cursor scheme: $SchemeName. $_"
        }
    
        # Force cursor update
        $signature = @'
[DllImport("user32.dll", SetLastError = true)]
public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, IntPtr pvParam, uint fWinIni);
'@
        $type = Add-Type -MemberDefinition $signature -Name CursorUpdate -Namespace Win32Functions -PassThru
        [void]$type::SystemParametersInfo(0x0057, 0, [IntPtr]::Zero, 0x02)
    
        # Open control panel to preview the cursor (Optional)
        Start-Process "control" -ArgumentList "main.cpl @0,1"
        
        Write-Host "`nCursor pack '$SchemeName' installed successfully! Enjoy your new cursors." -ForegroundColor Cyan

        # Uncomment this to require of user interaction to close the Shell
        # Read-Host "Press enter or close this window to exit the installation."
    }
    catch {
        Write-Error "Failed to apply the cursor scheme: $SchemeName"
        Read-Host "`nPress enter to exit the installation."
        exit 1
    }
}

# Function to build a path dynamically
function Get-CursorSourcePath {
    param (
        [string]$ScriptDir,
        [string]$BasePath,
        [string]$SelectedOption
    )

    $subPath = Join-Path -Path $BasePath -ChildPath $SelectedOption
    $fullPath = Join-Path -Path $ScriptDir -ChildPath $subPath

    # Check if the path exists
    if (Test-Path $fullPath) {
        $resolvedPath = Resolve-Path $fullPath
        # Write-Host "Validated path: $resolvedPath" -ForegroundColor Green
        return $resolvedPath
    }
    else {
        Write-Host "ERROR: The directory does not exist: $fullPath" -ForegroundColor Red
        return $null  # Return null instead of breaking or halting script execution
    }
}

Write-Host "You are about to install the cursor pack:"
Write-Host "$($Config.CursorPackName) by Jepri Creations`n" -ForegroundColor Cyan

# Select Theme (if available)
$selectedTheme = $null
if ($Config.Themes.Count -gt 0) {
    $selectedTheme = Select-Option -Prompt "Please select a theme:" -Options $Config.Themes
}

# Select Size (if available)
$selectedSize = $null
if ($Config.Sizes.Count -gt 0) {
    $selectedSize = Select-Option -Prompt "Please select a size:" -Options $Config.Sizes
}

# Select Variant (if available)
$selectedVariant = $null
if ($Config.Variants.Count -gt 0) {
    $selectedVariant = Select-Option -Prompt "Please select a variant:" -Options $Config.Variants
}

# Prepare selected options with order
$selectedOptions = @{}
$pathsFromSelectedOptions = @{}

# Only indicate order if the value is different to default
if ($selectedSize) {
    $order = if ($selectedSize -eq "Default") { $null } else { 1 }
    $selectedOptions["Size"] = @($selectedSize, $order)
    $pathsFromSelectedOptions["Size"] = $selectedSize.ToLower()
}

if ($selectedTheme) {
    $selectedOptions["Theme"] = @($selectedTheme, 2)
    $pathsFromSelectedOptions["Theme"] = $selectedTheme.ToLower()
}

if ($selectedVariant) {
    $order = if ($selectVariant -eq "Default") { $null } else { 3 }
    $selectedOptions["Variant"] = @($selectedVariant, $order)
    $pathsFromSelectedOptions["Variant"] = $selectedVariant.ToLower()
}

# Determine the script and cursor source directories
$ScriptDir = Split-Path -Path $MyInvocation.MyCommand.Definition -Parent

# Helper function to build source paths
function Set-CursorPath($base, $options) {
    return Join-Path -Path $base -ChildPath ($options -join '/')
}

# Build Cursor source directories. The order for the directories must follow [Theme > Size > Variants]
$ThemeCursorSourceDir = Get-CursorSourcePath `
    -ScriptDir $ScriptDir `
    -BasePath $Config.CursorSourcePath `
    -SelectedOption (Set-CursorPath "$($pathsFromSelectedOptions.Theme)")

$SizeCursorSourceDir = if ($selectedSize ) {
    Get-CursorSourcePath `
        -ScriptDir $ScriptDir `
        -BasePath $Config.CursorSourcePath `
        -SelectedOption (Set-CursorPath "$($pathsFromSelectedOptions.Theme)" @($pathsFromSelectedOptions.Size))
}
else {
    $null
}

$VariantCursorSourceDir = if ($selectedVariant) {
    Get-CursorSourcePath `
        -ScriptDir $ScriptDir `
        -BasePath $Config.CursorSourcePath `
        -SelectedOption (Set-CursorPath "$($pathsFromSelectedOptions.Theme)" @(
            if ($selectedSize) { "$($pathsFromSelectedOptions.Size)/variants" } else { "variants" },
            $pathsFromSelectedOptions.Variant
        ))
}
else {
    $null
}
    
# Copy all the necessary files in a temporary directory all together
$TempFolder = Join-Path -Path $ScriptDir -ChildPath "Temp"

# 1. Create the temporary folder if it doesn't exist
if (-not (Test-Path $TempFolder)) {
    New-Item -Path $TempFolder -ItemType Directory | Out-Null
}

# 2. Define the directories to search for .cur and .ani files
$DirectoriesToSearch = @(
    $ThemeCursorSourceDir,
    $SizeCursorSourceDir,
    $VariantCursorSourceDir
) | Where-Object { $_ -ne $null }

# 3. Copy all .cur and .ani files to the temporary folder
foreach ($Directory in $DirectoriesToSearch) {
    if (Test-Path $Directory) {
        Get-ChildItem -Path $Directory -Filter "*.cur" -Recurse | Copy-Item -Destination $TempFolder -Force
        Get-ChildItem -Path $Directory -Filter "*.ani" -Recurse | Copy-Item -Destination $TempFolder -Force
    }
    else {
        Write-Host "Directory not found: $Directory" -ForegroundColor Yellow
    }
}

# Determine the cursor installation directory
$SchemeName = "$($Config.CursorPackName)"
$selectedOptions.GetEnumerator() | Where-Object { $_.Value[1] -ne $null } | Sort-Object { $_.Value[1] } | ForEach-Object {
    $optionValue = $_.Value[0]
    $SchemeName += " $optionValue"
}

$CursorDir = Join-Path $UserDir -ChildPath "Cursors\$SchemeName"

# Create the cursor directory
New-Item -ItemType Directory -Force -Path $CursorDir | Out-Null

# Build cursor mappings and copy files
$CursorMappings = Get-CursorMappings -CursorFiles $Config.CursorFiles -CursorSourceDir $TempFolder -CursorInstallDir $CursorDir

# Remove the Temporal folder
if (Test-Path $TempFolder) {
    Remove-Item -Path $TempFolder -Recurse -Force
    # Write-Host "The temporary folder '$TempFolder' has been removed." -ForegroundColor Green
}

# Apply the cursor scheme using registry updates
Set-CursorSchemeRegistry -CursorMappings $CursorMappings -SchemeName $SchemeName