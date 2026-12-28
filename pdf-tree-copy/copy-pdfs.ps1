<#
.SYNOPSIS
Copies PDF files from a folder tree into an output folder, keeping the folder structure.

.DESCRIPTION
Scans the source folder (level0) and up to MaxDepth subfolder levels below it.
Only .pdf files are copied. The source is only read, never modified.
Folders are created in the output only along paths that contain PDFs.
The source folder itself (level0) is recreated inside the output folder.

By default, the script scans the folder it lives in (level0) and writes to an
"output" folder next to level0 (its parent folder).

.PARAMETER Source
Folder to scan. Defaults to the folder containing this script (level0).

.PARAMETER Destination
Folder to write the copied PDFs into. Defaults to an "output" folder next to
the source folder. Must not be the source folder, inside it, or a parent of it.

.PARAMETER MaxDepth
How many subfolder levels below Source to scan. Source itself is level 0.
Default: 3. With the default, level0/level1/level2/level3 are scanned.

.PARAMETER WhatIf
Preview only: list what would be copied without creating or changing anything.

.EXAMPLE
.\copy-pdfs.cmd
Copies PDFs from level0 to ..\output.

.EXAMPLE
.\copy-pdfs.cmd -WhatIf
Lists what would be copied, changes nothing.

.EXAMPLE
.\copy-pdfs.cmd -Source "D:\docs\level0" -Destination "D:\pdfs\output" -MaxDepth 3
#>

param(
    [string]$Source,
    [string]$Destination,
    [ValidateRange(0, 1024)]
    [int]$MaxDepth = 3,
    [switch]$WhatIf
)

$ErrorActionPreference = 'Stop'
$sep = [System.IO.Path]::DirectorySeparatorChar

function Remove-TrailingSeparator([string]$Path) {
    if ($Path.Length -gt 3) {
        return $Path.TrimEnd('\', '/')
    }
    return $Path
}

function Test-PathIsInsideOrEqual([string]$Child, [string]$Parent) {
    if ($Child.Equals($Parent, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $true
    }
    $prefix = $Parent
    if (-not $prefix.EndsWith([string]$sep)) {
        $prefix = $prefix + $sep
    }
    return $Child.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)
}

# ---------- Resolve defaults ----------
$scriptDir = $PSScriptRoot
if (-not $scriptDir) {
    $scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
}

if (-not $Source) {
    $Source = $scriptDir
}
if (-not $Destination) {
    $Destination = Join-Path (Split-Path -Parent $scriptDir) 'output'
}

if (-not (Test-Path -LiteralPath $Source -PathType Container)) {
    Write-Host "ERROR: Source folder not found: $Source" -ForegroundColor Red
    exit 1
}

$sourceRoot = Remove-TrailingSeparator (Get-Item -LiteralPath $Source).FullName
$destRoot = Remove-TrailingSeparator ($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination))

# ---------- Safety checks ----------
if (Test-PathIsInsideOrEqual -Child $destRoot -Parent $sourceRoot) {
    Write-Host "ERROR: Destination must not be the source folder or inside it." -ForegroundColor Red
    Write-Host "       Source      : $sourceRoot"
    Write-Host "       Destination : $destRoot"
    exit 1
}
if (Test-PathIsInsideOrEqual -Child $sourceRoot -Parent $destRoot) {
    Write-Host "ERROR: Source must not be inside the destination folder." -ForegroundColor Red
    Write-Host "       Source      : $sourceRoot"
    Write-Host "       Destination : $destRoot"
    exit 1
}

$sourceParent = Split-Path -Parent $sourceRoot
if (-not $sourceParent) {
    Write-Host "ERROR: Source must be a folder inside a parent folder, not a drive root." -ForegroundColor Red
    exit 1
}

Write-Host "Source      : $sourceRoot"
Write-Host "Destination : $destRoot"
Write-Host "Max depth   : $MaxDepth (source folder = level 0)"
if ($WhatIf) {
    Write-Host "Mode        : PREVIEW (nothing will be written)"
} else {
    Write-Host "Mode        : COPY"
}
Write-Host ""

# ---------- Find PDFs ----------
try {
    $allFiles = @(Get-ChildItem -LiteralPath $sourceRoot -Recurse -Depth $MaxDepth -File -ErrorAction Stop)
} catch {
    Write-Host "ERROR: Could not scan source folder: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

$pdfFiles = @($allFiles | Where-Object { $_.Extension -ieq '.pdf' } | Sort-Object FullName)

if ($pdfFiles.Count -eq 0) {
    Write-Host "No PDF files found within $MaxDepth level(s) below the source folder. Nothing to do."
    exit 0
}

# ---------- Copy ----------
$copied = 0
$failed = 0

foreach ($file in $pdfFiles) {
    # Relative path keeps the source folder name (level0) as the top folder,
    # e.g. "level0\level1-01\file1.pdf".
    $relative = $file.FullName.Substring($sourceParent.Length).TrimStart('\', '/')
    $target = Join-Path $destRoot $relative

    if ($WhatIf) {
        Write-Host ("WOULD COPY  {0}" -f $relative)
        continue
    }

    try {
        $targetDir = Split-Path -Parent $target
        [System.IO.Directory]::CreateDirectory($targetDir) | Out-Null
        Copy-Item -LiteralPath $file.FullName -Destination $target -Force
        $copied++
        Write-Host ("COPIED      {0}" -f $relative)
    } catch {
        $failed++
        Write-Host ("FAILED      {0}  [{1}]" -f $relative, $_.Exception.Message) -ForegroundColor Red
    }
}

Write-Host ""
if ($WhatIf) {
    Write-Host ("PREVIEW: {0} PDF file(s) would be copied. No files were changed." -f $pdfFiles.Count)
    exit 0
}

Write-Host ("Done. PDFs found: {0}  Copied: {1}  Failed: {2}" -f $pdfFiles.Count, $copied, $failed)
Write-Host "Output folder: $destRoot"

if ($failed -gt 0) {
    exit 1
}
exit 0
