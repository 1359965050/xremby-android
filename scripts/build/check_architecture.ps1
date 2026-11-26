# Architecture Dependency Check Script (Windows PowerShell)
# Checks if the project follows the modular architecture rules

Write-Host "Checking project architecture dependencies..." -ForegroundColor Cyan
Write-Host ""

$ErrorCount = 0
$WarningCount = 0

# Check 1: shared should not import modules
Write-Host "Check 1: shared should not import modules"
$result = Select-String -Path "lib\shared\*.dart" -Pattern "import.*modules" -Recurse -ErrorAction SilentlyContinue
if ($result) {
    Write-Host "ERROR: found modules import in shared" -ForegroundColor Red
    $ErrorCount++
} else {
    Write-Host "PASS" -ForegroundColor Green
}
Write-Host ""

# Check 2: shared should not import features
Write-Host "Check 2: shared should not import features"
$result = Select-String -Path "lib\shared\*.dart" -Pattern "import.*features" -Recurse -ErrorAction SilentlyContinue
if ($result) {
    Write-Host "ERROR: found features import in shared" -ForegroundColor Red
    $ErrorCount++
} else {
    Write-Host "PASS" -ForegroundColor Green
}
Write-Host ""

# Check 3: modules should not import features
Write-Host "Check 3: modules should not import features"
$result = Select-String -Path "lib\modules\*.dart" -Pattern "import.*features" -Recurse -ErrorAction SilentlyContinue
if ($result) {
    Write-Host "ERROR: found features import in modules" -ForegroundColor Red
    $ErrorCount++
} else {
    Write-Host "PASS" -ForegroundColor Green
}
Write-Host ""

# Check 4: shared should not import data
Write-Host "Check 4: shared should not import data (warning)"
$result = Select-String -Path "lib\shared\*.dart" -Pattern "import.*data" -Recurse -ErrorAction SilentlyContinue
if ($result) {
    Write-Host "WARNING: found data import in shared" -ForegroundColor Yellow
    $WarningCount++
} else {
    Write-Host "PASS" -ForegroundColor Green
}
Write-Host ""

# Check 5: file naming convention
Write-Host "Check 5: checking file naming convention (snake_case)"
$badNames = Get-ChildItem -Path "lib" -Filter "*.dart" -Recurse | Where-Object { $_.Name -notmatch "\.g\.dart$" -and $_.Name -cmatch "[A-Z]" }
if ($badNames) {
    Write-Host "WARNING: found files that may not follow snake_case" -ForegroundColor Yellow
    $WarningCount++
} else {
    Write-Host "PASS" -ForegroundColor Green
}
Write-Host ""

# Check 6: large files
Write-Host "Check 6: checking file size (recommended max 500 lines)"
$largeFiles = Get-ChildItem -Path "lib" -Filter "*.dart" -Recurse | Where-Object { 
    $lines = (Get-Content $_.FullName | Measure-Object -Line).Lines
    $lines -gt 500
}

if ($largeFiles) {
    Write-Host "WARNING: found files with more than 500 lines" -ForegroundColor Yellow
    $WarningCount++
} else {
    Write-Host "PASS" -ForegroundColor Green
}
Write-Host ""

# Summary
Write-Host "================================" -ForegroundColor Cyan
Write-Host "Check Complete" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host "Errors: $ErrorCount"
Write-Host "Warnings: $WarningCount"
Write-Host ""

if ($ErrorCount -eq 0 -and $WarningCount -eq 0) {
    Write-Host "All checks passed!" -ForegroundColor Green
    exit 0
} elseif ($ErrorCount -eq 0) {
    Write-Host "Some warnings found, please review" -ForegroundColor Yellow
    exit 0
} else {
    Write-Host "Architecture violations found, please fix before committing" -ForegroundColor Red
    exit 1
}
