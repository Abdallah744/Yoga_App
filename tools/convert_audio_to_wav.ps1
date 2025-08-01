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
$tempDir = Join-Path $projectRoot "assets\audio\temp"

# Create temp directory if it doesn't exist
if (-not (Test-Path $tempDir)) {
    New-Item -ItemType Directory -Path $tempDir | Out-Null
}

# Get all MP3 files
$mp3Files = Get-ChildItem -Path $audioDir -Filter "*.mp3" -File

foreach ($mp3File in $mp3Files) {
    $wavFile = Join-Path $tempDir ($mp3File.BaseName + ".wav")
    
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

# Update poses.json with new WAV file paths
$posesJsonPath = Join-Path $projectRoot "assets\poses.json"
if (Test-Path $posesJsonPath) {
    $poses = Get-Content $posesJsonPath -Raw | ConvertFrom-Json
    $updated = $false
    
    foreach ($pose in $poses) {
        # Check and update audio paths
        $audioProps = $pose.PSObject.Properties | Where-Object { 
            $_.Name -like "*audio*" -and $_.Value -like "*.mp3" 
        }
        
        foreach ($prop in $audioProps) {
            $wavPath = $prop.Value -replace '\.mp3$', '.wav'
            $wavFile = Join-Path $projectRoot $wavPath
            
            # Only update if WAV file exists
            if (Test-Path $wavFile) {
                $prop.Value = $wavPath
                $updated = $true
                Write-Host "Updated $($prop.Name) to use WAV format" -ForegroundColor Green
            }
        }
    }
    
    if ($updated) {
        # Backup the original file
        $backupPath = "${posesJsonPath}.bak"
        if (-not (Test-Path $backupPath)) {
            Copy-Item $posesJsonPath $backupPath
        }
        
        # Save the updated JSON
        $poses | ConvertTo-Json -Depth 10 | Set-Content $posesJsonPath -Encoding UTF8
        Write-Host "Updated $posesJsonPath with WAV file paths" -ForegroundColor Green
    }
}

Write-Host "\nConversion complete!" -ForegroundColor Green
Write-Host "WAV files saved to: $tempDir" -ForegroundColor Cyan
Write-Host "Please update your code to use the new WAV file paths." -ForegroundColor Yellow
