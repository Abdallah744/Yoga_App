# Yoga Session App - Media Setup Script
# This script sets up the required media files for the Yoga Session App

# Set error action preference
$ErrorActionPreference = "Stop"

# Function to create directory if it doesn't exist
function Ensure-DirectoryExists {
    param ([string]$path)
    if (-not (Test-Path -Path $path)) {
        New-Item -ItemType Directory -Path $path -Force | Out-Null
        Write-Host "Created directory: $path" -ForegroundColor Green
    }
}

# Function to download a file
function Download-File {
    param (
        [string]$url,
        [string]$outputPath
    )
    try {
        Invoke-WebRequest -Uri $url -OutFile $outputPath -ErrorAction Stop
        Write-Host "Downloaded: $outputPath" -ForegroundColor Green
        return $true
    }
    catch {
        Write-Host "Failed to download $url to $outputPath" -ForegroundColor Red
        Write-Host "Error: $_" -ForegroundColor Red
        return $false
    }
}

# Function to generate a silent audio file
function New-SilentAudio {
    param (
        [string]$outputPath,
        [int]$durationSeconds = 5
    )
    try {
        # Create a silent audio file using FFmpeg if available
        if (Get-Command ffmpeg -ErrorAction SilentlyContinue) {
            ffmpeg -f lavfi -i anullsrc=r=44100:cl=stereo -t $durationSeconds -q:a 9 -acodec libmp3lame $outputPath
            Write-Host "Generated silent audio: $outputPath" -ForegroundColor Green
            return $true
        }
        else {
            # Fallback: Create an empty file with .mp3 extension
            [System.IO.File]::WriteAllBytes($outputPath, @())
            Write-Host "Created empty audio file (FFmpeg not found): $outputPath" -ForegroundColor Yellow
            return $true
        }
    }
    catch {
        Write-Host "Failed to generate audio file: $outputPath" -ForegroundColor Red
        Write-Host "Error: $_" -ForegroundColor Red
        return $false
    }
}

# Main script execution
Write-Host "=== Yoga Session App - Media Setup ===" -ForegroundColor Cyan

# Set paths - using the script's location as reference
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = Split-Path -Parent $scriptDir
$assetsDir = Join-Path $rootDir "assets"
$imagesDir = Join-Path $assetsDir "images"
$audioDir = Join-Path $assetsDir "audio"
$posesFile = Join-Path $assetsDir "poses.json"

Write-Host "Root directory: $rootDir"
Write-Host "Assets directory: $assetsDir"
Write-Host "Poses file: $posesFile"

# Create directories
Ensure-DirectoryExists -path $imagesDir
Ensure-DirectoryExists -path $audioDir

# Read poses from JSON
$poses = Get-Content -Path $posesFile -Raw | ConvertFrom-Json

# Base URL for placeholder images (using placeholder.com)
$imageBaseUrl = "https://via.placeholder.com/800x600/4CAF50/FFFFFF/?text="

foreach ($pose in $poses) {
    $poseName = $pose.name.Replace(" ", "")
    Write-Host "`nProcessing pose: $($pose.name)" -ForegroundColor Yellow
    
    # Download or generate main image
    $imagePath = $pose.imagePath
    if (-not (Test-Path -Path (Join-Path $rootDir $imagePath))) {
        $imageUrl = $imageBaseUrl + [System.Web.HttpUtility]::UrlEncode($pose.name)
        $success = Download-File -url $imageUrl -outputPath (Join-Path $rootDir $imagePath)
        if (-not $success) {
            # Create an empty file if download fails
            New-Item -ItemType File -Path (Join-Path $rootDir $imagePath) -Force | Out-Null
        }
    }
    
    # Handle audio files
    $audioFiles = @($pose.audioPath)
    if ($pose.PSObject.Properties.Name -contains "audioPathLoop") {
        $audioFiles += $pose.audioPathLoop
    }
    if ($pose.PSObject.Properties.Name -contains "audioPathIntro") {
        $audioFiles += $pose.audioPathIntro
    }
    if ($pose.PSObject.Properties.Name -contains "audioPathOutro") {
        $audioFiles += $pose.audioPathOutro
    }
    
    foreach ($audioFile in $audioFiles) {
        if (-not (Test-Path -Path (Join-Path $rootDir $audioFile))) {
            $success = New-SilentAudio -outputPath (Join-Path $rootDir $audioFile) -durationSeconds $pose.duration
            if (-not $success) {
                # Create an empty file if audio generation fails
                New-Item -ItemType File -Path (Join-Path $rootDir $audioFile) -Force | Out-Null
            }
        }
    }
    
    # Handle additional images (intro, loop, outro)
    $additionalImages = @()
    if ($pose.PSObject.Properties.Name -contains "imagePathIntro") {
        $additionalImages += $pose.imagePathIntro
    }
    if ($pose.PSObject.Properties.Name -contains "imagePathLoop") {
        $additionalImages += $pose.imagePathLoop
    }
    if ($pose.PSObject.Properties.Name -contains "imagePathOutro") {
        $additionalImages += $pose.imagePathOutro
    }
    
    foreach ($img in $additionalImages) {
        if (-not (Test-Path -Path (Join-Path $rootDir $img))) {
            $imageUrl = $imageBaseUrl + [System.Web.HttpUtility]::UrlEncode("$($pose.name) - $([System.IO.Path]::GetFileNameWithoutExtension($img))")
            $success = Download-File -url $imageUrl -outputPath (Join-Path $rootDir $img)
            if (-not $success) {
                # Create an empty file if download fails
                New-Item -ItemType File -Path (Join-Path $rootDir $img) -Force | Out-Null
            }
        }
    }
}

Write-Host "`n=== Media setup complete! ===" -ForegroundColor Green
Write-Host "Please check the following directories for the downloaded/generated files:"
Write-Host "- Images: $imagesDir"
Write-Host "- Audio: $audioDir"
Write-Host "`nNote: The script has created placeholder files. Replace them with your actual media files." -ForegroundColor Yellow
