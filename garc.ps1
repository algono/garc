# custom git-related command to archive repos
[CmdletBinding()]
param (
	# Optional: Name of the zip file. Defaults to the current folder name.
	[Parameter(Position = 0)]
	[string]$Name = (Get-Item .).Name,

	# Optional: -g or --IncludeGit switch
	[Alias("g")]
	[switch]$IncludeGit,

	# Optional: -d or --IncludeDate switch
	[Alias("d")]
	[switch]$IncludeDate,

	# Optional: -f or --Force switch to overwrite existing files
	[Alias("f")]
	[switch]$Force
)

function Write-Status {
	param(
		[string]$Message,
		[ConsoleColor]$Color = [ConsoleColor]::Gray,
		[switch]$AsWarning
	)

	if ([Console]::IsOutputRedirected) {
		$prefix = if ($AsWarning) { "WARNING: " } else { "" }
		[Console]::Error.WriteLine("$prefix$Message")
	} elseif ($AsWarning) {
		Write-Warning $Message
	} else {
		Write-Host $Message -ForegroundColor $Color
	}
}

# --- Git Root Guard Clause ---
if (-not (Test-Path ".git")) {
	Write-Status "Oops! You are not at the root of a Git repository." -AsWarning
	Write-Status "Please navigate to your project's root folder (where the .git folder is) and try again." Yellow
	exit 1
}

# Prepend today's date (format: yyyyMMdd) if the flag is present
if ($IncludeDate) {
	$dateStr = Get-Date -Format "yyyyMMdd"
	$Name = "$dateStr-$Name"
}

# Guarantee it has the .zip extension
if (-not $Name.EndsWith(".zip", [System.StringComparison]::OrdinalIgnoreCase)) {
	$Name += ".zip"
}

# If you didn't specify a path (no slashes), put it safely in the parent directory
if ($Name -notmatch "[\\/]") {
	$OutputPath = "..\$Name"
} else {
	$OutputPath = $Name
}

# --- Overwrite Safety Check ---
if (Test-Path $OutputPath) {
	if ($Force) {
		Write-Status "🗑️ Removing existing archive..." DarkGray
		Remove-Item $OutputPath -Force
	} else {
		Write-Status "An archive named '$OutputPath' already exists!" -AsWarning
		Write-Status "Use the -f or --Force flag if you want to overwrite it." Yellow
		exit 1
	}
}

if ($IncludeGit) {
	# Guard clause: Check if native tar.exe is installed (Built into Win10/11)
	if (-not (Get-Command tar.exe -ErrorAction SilentlyContinue)) {
		Write-Status "Oops! Native 'tar.exe' was not found." -AsWarning
		Write-Status "This script requires Windows 10/11." Yellow
		exit 1
	}

	Write-Status "📦 Creating time-capsule archive (with Git history) at $OutputPath..." Cyan

	# Save current encoding, then force PowerShell to read Git's output as UTF-8
	$oldEncoding = [Console]::OutputEncoding
	[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

	# Initialize temp list as null so the finally block doesn't crash if we abort early
	$tempList = $null

	try {
		# 1. Ask Git for files (Git outputs UTF-8, and PS now correctly reads UTF-8)
		$allFiles = @(git -c core.quotePath=false ls-files --cached --others --exclude-standard)

		# --- SUBMODULE FIX ---
		if (Test-Path ".gitmodules") {
			# Extract submodule paths (supporting spaces in the path just in case)
			$subPaths = @(git config --file .gitmodules --get-regexp path | ForEach-Object { $_.Substring($_.IndexOf(' ') + 1) })

			# Remove the submodule root folder from the list so tar doesn't compress it blindly
			$allFiles = $allFiles | Where-Object { $_ -notin $subPaths }

			# Ask each submodule for its own clean list of files (respecting its .gitignore)
			foreach ($sub in $subPaths) {
				if (Test-Path "$sub/.git") {
					# Get files by running Git "inside" the submodule
					$subFiles = @(git -C $sub -c core.quotePath=false ls-files --cached --others --exclude-standard)

					# Add them to the main list with their folder prefix
					$allFiles += $subFiles | ForEach-Object { "$sub/$_" }

					# Critical! Manually add the submodule's .git pointer file
					# If we don't include it, the reference will break upon extraction
					$allFiles += "$sub/.git"
				}
			}
		}
		# ---------------------

		# --- Pre-Flight Encoding Check ---
		# Regex [^\x00-\x7F] looks for any character outside the standard English ASCII range
		$badFiles = $allFiles | Where-Object { $_ -match '[^\x00-\x7F]' }

		if ($badFiles) {
			Write-Status "Archive aborted! Found files with non-ASCII/accented characters." -AsWarning
			Write-Status "Windows native tar.exe will crash if it attempts to process these files:" Yellow

			# Print the exact files so the user knows what to rename
			$badFiles | ForEach-Object { Write-Status " ❌ $_" Red }

			Write-Status "`nPlease rename them (e.g., using 'git mv') and run the command again." Cyan
			exit 1
		}
		# --- END OF PRE-FLIGHT CHECK ---

		# 2. Ask PowerShell for the .git folder and slice relative paths
		$basePathLength = (Get-Location).ProviderPath.Length + 1
		$allFiles += @(Get-ChildItem -Path .git -Recurse -File | ForEach-Object {
			$_.FullName.Substring($basePathLength).Replace("\", "/")
		})

		# 3. Create a temp file and explicitly write it as UTF-8 WITHOUT BOM
		$tempList = [System.IO.Path]::GetTempFileName()
		$Utf8NoBom = New-Object System.Text.UTF8Encoding $False
		[System.IO.File]::WriteAllLines($tempList, $allFiles, $Utf8NoBom)

		# 4. Use tar.exe to read from the completely safe UTF-8 file
		tar.exe -a -c -f $OutputPath -T $tempList

		if ($LASTEXITCODE -eq 0) {
			Write-Status "Success! Archive ready outside the repo at $OutputPath" Green
			Write-Output (Resolve-Path -LiteralPath $OutputPath).Path
		} else {
			Write-Status "Archive command failed. Check your file permissions." -AsWarning
			exit 1
		}
	} finally {
		# 5. Always clean up and restore normal encoding!
		[Console]::OutputEncoding = $oldEncoding

		if ($null -ne $tempList -and (Test-Path $tempList)) {
			Remove-Item $tempList -Force -ErrorAction SilentlyContinue
		}
	}
} else {
	Write-Status "⚡ Creating pure code snapshot (no history) at $OutputPath..." Cyan

	git archive --format=zip HEAD -o $OutputPath

	if ($LASTEXITCODE -eq 0) {
		Write-Status "Success! Archive ready outside the repo at $OutputPath" Green
		Write-Output (Resolve-Path -LiteralPath $OutputPath).Path
	} else {
		Write-Status "git archive failed. Are you sure this repository has at least one commit?" -AsWarning
		exit 1
	}
}