# Create silent audio files for testing
$audioFiles = @(
    "mountain_pose.mp3",
    "downward_dog.mp3",
    "warrior1.mp3",
    "tree_pose.mp3",
    "cat_cow.mp3",
    "corpse_pose.mp3"
)

# Create a silent MP3 file (1 second of silence)
$silence = [byte[]]::new(1000)

# Create audio directory if it doesn't exist
$audioDir = "..\assets\audio"
if (-not (Test-Path $audioDir)) {
    New-Item -ItemType Directory -Path $audioDir | Out-Null
}

# Create placeholder audio files
foreach ($file in $audioFiles) {
    $outputPath = Join-Path $audioDir $file
    [System.IO.File]::WriteAllBytes($outputPath, $silence)
    Write-Host "Created: $outputPath"
}

Write-Host "\nPlaceholder audio files created successfully!"
