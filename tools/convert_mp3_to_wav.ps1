# Convert MP3 files to WAV format for better Windows compatibility

# Check if ffmpeg is installed
$ffmpegInstalled = $false
try {
    $null = Get-Command ffmpeg -ErrorAction Stop
    $ffmpegInstalled = $true
    Write-Host "ffmpeg is installed. Converting MP3 files to WAV..." -ForegroundColor Green
} catch {
    Write-Host "ffmpeg is not installed. Please install ffmpeg to convert audio files." -ForegroundColor Yellow
    Write-Host "You can download it from: https://ffmpeg.org/download.html" -ForegroundColor Yellow
    exit 1
}

# Set paths
$projectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$audioDir = Join-Path $projectRoot "assets\audio"
$wavDir = Join-Path $audioDir "wav"

# Create WAV directory if it doesn't exist
if (-not (Test-Path $wavDir)) {
    New-Item -ItemType Directory -Path $wavDir | Out-Null
}

# Get all MP3 files
$mp3Files = Get-ChildItem -Path $audioDir -Filter "*.mp3" -File

foreach ($mp3File in $mp3Files) {
    $wavFile = Join-Path $wavDir ($mp3File.BaseName + ".wav")
    
    # Skip if WAV file already exists and is newer than MP3
    if ((Test-Path $wavFile) -and ((Get-Item $wavFile).LastWriteTime -gt $mp3File.LastWriteTime)) {
        Write-Host "Skipping $($mp3File.Name) - WAV file is up to date" -ForegroundColor Gray
        continue
    }
    
    Write-Host "Converting $($mp3File.Name) to WAV..." -ForegroundColor Cyan
    
    # Convert MP3 to WAV using ffmpeg
    & ffmpeg -i $mp3File.FullName -acodec pcm_s16le -ar 44100 -ac 2 -y $wavFile
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Successfully converted $($mp3File.Name) to WAV" -ForegroundColor Green
    } else {
        Write-Host "Failed to convert $($mp3File.Name)" -ForegroundColor Red
    }
}

Write-Host "\nConversion complete! WAV files saved to: $wavDir" -ForegroundColor Green
Write-Host "You may need to update the audio paths in your code to use the WAV files." -ForegroundColor Yellow
