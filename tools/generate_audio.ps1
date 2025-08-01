# Yoga Session App - Audio Generation Script
# This script generates audio files using Windows TTS for each pose's instructions

# Function to create directory if it doesn't exist
function Ensure-DirectoryExists {
    param ([string]$path)
    if (-not (Test-Path -Path $path)) {
        New-Item -ItemType Directory -Path $path -Force | Out-Null
        Write-Host "Created directory: $path" -ForegroundColor Green
    }
}

# Function to generate TTS audio
function New-TTSAudio {
    param (
        [string]$text,
        [string]$outputPath,
        [string]$voiceName = "Microsoft Zira Desktop"  # Default female voice
    )
    
    try {
        # Create a new SpeechSynthesizer
        Add-Type -AssemblyName System.Speech
        $speech = New-Object System.Speech.Synthesis.SpeechSynthesizer
        
        # Try to set the specified voice, fallback to first available if not found
        try {
            $speech.SelectVoice($voiceName)
        } catch {
            Write-Host "Voice '$voiceName' not found. Using default voice." -ForegroundColor Yellow
        }
        
        # Set output to WAV file
        $speech.SetOutputToWaveFile($outputPath)
        
        # Speak the text
        $speech.Speak($text)
        
        # Clean up
        $speech.Dispose()
        
        Write-Host "Generated audio: $outputPath" -ForegroundColor Green
        return $true
    }
    catch {
        Write-Host "Failed to generate audio: $outputPath" -ForegroundColor Red
        Write-Host "Error: $_" -ForegroundColor Red
        return $false
    }
}

# Main script execution
Write-Host "=== Yoga Session App - Audio Generation ===" -ForegroundColor Cyan

# Set paths
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = Split-Path -Parent $scriptDir
$assetsDir = Join-Path $rootDir "assets"
$audioDir = Join-Path $assetsDir "audio"
$posesFile = Join-Path $assetsDir "poses.json"

# Create audio directory if it doesn't exist
Ensure-DirectoryExists -path $audioDir

# Read poses from JSON
$poses = Get-Content -Path $posesFile -Raw | ConvertFrom-Json

# Process each pose
foreach ($pose in $poses) {
    $poseName = $pose.name
    Write-Host "`nProcessing pose: $poseName" -ForegroundColor Yellow
    
    # Combine all description steps into a single text
    $descriptionText = $pose.description -join "`n"
    
    # Generate audio for the main pose
    $audioPath = Join-Path $rootDir $pose.audioPath
    $success = New-TTSAudio -text $descriptionText -outputPath $audioPath
    
    # Process additional audio files if they exist
    $audioFiles = @()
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
        $fullPath = Join-Path $rootDir $audioFile
        $success = $success -and (New-TTSAudio -text $descriptionText -outputPath $fullPath)
    }
}

Write-Host "`n=== Audio generation complete! ===" -ForegroundColor Green
Write-Host "Audio files have been saved to: $audioDir"
