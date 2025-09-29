param(
  [string]$PublicUrl = '',
  [string]$JitsiAppId = 'skillhive'
)

function Read-IfEmpty([string]$val, [string]$prompt) {
  if ($val -and $val.Trim().Length -gt 0) { return $val }
  return Read-Host $prompt
}

$PSScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$PublicUrl = Read-IfEmpty $PublicUrl 'PUBLIC_URL (e.g. https://meet.example.com)'
$JitsiAppId = Read-IfEmpty $JitsiAppId 'JWT_APP_ID (default skillhive)'

function New-RandomHex([int]$bytes = 32) {
  $rng = New-Object System.Security.Cryptography.RNGCryptoServiceProvider
  $b = New-Object byte[] $bytes
  $rng.GetBytes($b)
  ($b | ForEach-Object { $_.ToString('x2') }) -join ''
}

$RepoDir = Join-Path $PSScriptRoot 'docker-jitsi-meet'
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
  Write-Error 'Git not found in PATH. Install Git before running this script.'
  exit 1
}

if (-not (Test-Path $RepoDir)) {
  git clone https://github.com/jitsi/docker-jitsi-meet.git $RepoDir
} else {
  Write-Host 'docker-jitsi-meet already exists — pulling latest'
  Push-Location $RepoDir
  git pull
  Pop-Location
}

$secret = New-RandomHex 32
Write-Host 'Generated Jitsi JWT secret.'

$envExample = Join-Path $RepoDir 'env.example'
$envDst = Join-Path $RepoDir '.env'
if (Test-Path $envExample) {
  Copy-Item $envExample $envDst -Force
  Add-Content $envDst "`n# Auto-inserted by setup-jitsi.ps1"
  Add-Content $envDst "PUBLIC_URL=$PublicUrl"
  Add-Content $envDst "ENABLE_AUTH=1"
  Add-Content $envDst "AUTH_TYPE=jwt"
  Add-Content $envDst "JWT_APP_ID=$JitsiAppId"
  Add-Content $envDst "JWT_APP_SECRET=$secret"
  Write-Host 'Updated docker-jitsi-meet/.env with PUBLIC_URL, JWT settings.'
} else {
  Write-Warning 'env.example not found in docker-jitsi-meet. Please create .env manually.'
}

# Update backend .env file with JITSI settings
$backendEnvPath = Join-Path $PSScriptRoot '.env'
if (-not (Test-Path $backendEnvPath)) { New-Item -Path $backendEnvPath -ItemType File -Force | Out-Null }

function Upsert-Env($path, $key, $value) {
  $lines = Get-Content $path -ErrorAction SilentlyContinue
  $found = $false
  $new = $lines | ForEach-Object {
    if ($_ -match "^\s*$([regex]::Escape($key))\s*=") { $found = $true; "$key=$value" } else { $_ }
  }
  if (-not $found) { $new += "$key=$value" }
  $new | Set-Content $path
}

try {
  $uri = [uri]$PublicUrl
  $jitsiHost = $uri.Host
} catch {
  $jitsiHost = $PublicUrl
}
Upsert-Env $backendEnvPath 'JITSI_DOMAIN' $jitsiHost
Upsert-Env $backendEnvPath 'JITSI_APP_ID' $JitsiAppId
Upsert-Env $backendEnvPath 'JITSI_JWT_SECRET' $secret

Write-Host "Updated backend .env at $backendEnvPath with Jitsi settings."

$go = Read-Host "Run docker-compose up -d in $RepoDir now? (y/N)"
if ($go -ieq 'y') {
  Push-Location $RepoDir
  # Try classic docker-compose, fallback to docker compose if not present
  try {
    docker-compose pull
    docker-compose up -d
  } catch {
    try {
      docker compose pull
      docker compose up -d
    } catch {
      Write-Warning "Neither 'docker-compose' nor 'docker compose' succeeded. Please start docker-jitsi-meet manually in $RepoDir using Docker Desktop or install docker-compose."
    }
  }
  Pop-Location
  Write-Host 'docker-jitsi-meet started (check docker-compose logs if issues).'
} else {
  Write-Host 'Skip docker-compose. Run docker-compose up -d in $RepoDir when ready.'
}

Write-Host 'Setup complete. Backend .env and docker-jitsi .env updated.'
