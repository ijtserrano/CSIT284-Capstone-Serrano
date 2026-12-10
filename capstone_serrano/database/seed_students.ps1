# Adds sample students to the Firestore "students" collection.
# Usage (PowerShell):
#   .\seed_students.ps1 -ApiKey "your_firebase_web_api_key"
param(
    [Parameter(Mandatory = $true)]
    [string]$ApiKey
)

$project = 'attendance-checker-a9642'
$url = "https://firestore.googleapis.com/v1/projects/$project/databases/(default)/documents/students?key=$ApiKey"

$names = @(
    'Ana Reyes',
    'Ben Cruz',
    'Carla Mendoza',
    'Dan Lim',
    'Ella Torres'
)

foreach ($name in $names) {
    $body = @{
        fields = @{
            name      = @{ stringValue  = $name }
            isPresent = @{ booleanValue = $false }
        }
    } | ConvertTo-Json -Depth 5

    Invoke-RestMethod -Method Post -Uri $url -ContentType 'application/json' -Body $body | Out-Null
    Write-Host "Added $name"
}