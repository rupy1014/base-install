<#
.SYNOPSIS
    클로더즈 수강 준비 한 번에 설치 (Windows)
.DESCRIPTION
    1. VS Code  2. Aside(AI 브라우저)  3. Claude Code (window-install.ps1 을 그대로 부른다)
    이미 깔린 것은 건너뛴다. 하나가 실패해도 나머지는 계속 설치하고, 끝에 무엇이 안 됐는지 알려 준다.

    PowerShell 을 관리자 권한으로 열고:
      irm https://raw.githubusercontent.com/rupy1014/base-install/main/clauders-window-install.ps1 | iex

    골라서 건너뛰기: $env:CLAUDERS_SKIP_VSCODE=1 · $env:CLAUDERS_SKIP_ASIDE=1 · $env:CLAUDERS_SKIP_CLAUDE=1
#>

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
$ProgressPreference = 'SilentlyContinue'   # Invoke-WebRequest 진행 막대가 내려받기를 크게 늦춘다

function Write-Step    { param([string]$m) Write-Host "`n▶ $m" -ForegroundColor Yellow }
function Write-Success { param([string]$m) Write-Host "✅ $m" -ForegroundColor Green }
function Write-Err     { param([string]$m) Write-Host "❌ $m" -ForegroundColor Red }
function Write-Info    { param([string]$m) Write-Host "   $m" -ForegroundColor Gray }
function Test-Command  { param([string]$c) return $null -ne (Get-Command $c -ErrorAction SilentlyContinue) }

$BaseUrl = "https://raw.githubusercontent.com/rupy1014/base-install/main"
$Failed  = New-Object System.Collections.Generic.List[string]
$TmpDir  = Join-Path $env:TEMP "clauders-install"
New-Item -ItemType Directory -Force -Path $TmpDir | Out-Null
$Arch = if ($env:PROCESSOR_ARCHITECTURE -eq "ARM64") { "arm64" } else { "x64" }
$UseWinget = Test-Command "winget"

function Test-VSCode {
    if (Test-Command "code") { return $true }
    foreach ($p in @("$env:LOCALAPPDATA\Programs\Microsoft VS Code\Code.exe", "$env:ProgramFiles\Microsoft VS Code\Code.exe")) {
        if (Test-Path $p) { return $true }
    }
    return $false
}

# Aside 는 설치 위치가 판마다 달라질 수 있어 시작 메뉴 바로 가기와 흔한 설치 폴더를 같이 본다
function Test-Aside {
    $menus = @("$env:APPDATA\Microsoft\Windows\Start Menu\Programs", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs")
    foreach ($m in $menus) {
        if ((Test-Path $m) -and (Get-ChildItem -Path $m -Filter "Aside*.lnk" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1)) { return $true }
    }
    foreach ($p in @("$env:LOCALAPPDATA\Aside", "$env:LOCALAPPDATA\Programs\Aside", "$env:ProgramFiles\Aside")) {
        if (Test-Path $p) { return $true }
    }
    return $false
}

# ------------------------------------------------------------
# 1. VS Code
# ------------------------------------------------------------
Write-Step "VS Code 확인 중..."
if ($env:CLAUDERS_SKIP_VSCODE) {
    Write-Info "건너뜀 (CLAUDERS_SKIP_VSCODE)"
} elseif (Test-VSCode) {
    Write-Success "VS Code 이미 설치됨"
} else {
    if ($UseWinget) {
        Write-Info "winget 으로 설치 중... (1-2분)"
        winget install --id Microsoft.VisualStudioCode -e --source winget --accept-package-agreements --accept-source-agreements --silent 2>$null | Out-Null
    }
    if (-not (Test-VSCode)) {
        try {
            $installer = Join-Path $TmpDir "VSCodeUserSetup.exe"
            Write-Info "공식 사이트에서 내려받는 중... (1-2분)"
            Invoke-WebRequest -Uri "https://update.code.visualstudio.com/latest/win32-$Arch-user/stable" -OutFile $installer -UseBasicParsing
            Write-Info "설치 중..."
            Start-Process -FilePath $installer -ArgumentList "/VERYSILENT", "/NORESTART", "/MERGETASKS=!runcode,addtopath" -Wait
        } catch {
            Write-Info "내려받기 실패: $_"
        }
    }
    if (Test-VSCode) { Write-Success "VS Code 설치 완료!" }
    else { Write-Err "VS Code 설치 실패 — https://code.visualstudio.com 에서 직접 내려받아 주세요."; $Failed.Add("VS Code") }
}

# ------------------------------------------------------------
# 2. Aside (AI 브라우저 — 2주차 「Aside로 메일 정리하기」에서 쓴다)
# ------------------------------------------------------------
Write-Step "Aside 확인 중..."
if ($env:CLAUDERS_SKIP_ASIDE) {
    Write-Info "건너뜀 (CLAUDERS_SKIP_ASIDE)"
} elseif (Test-Aside) {
    Write-Success "Aside 이미 설치됨"
} else {
    try {
        # 내려받기 주소에 버전이 들어 있어 공식 내려받기 페이지에서 지금 주소를 읽는다
        $page = (Invoke-WebRequest -Uri "https://aside.com/download" -UseBasicParsing).Content
        $match = [regex]::Match($page, "https://releases\.aside\.com/[^`"\\ ]*win-$Arch\.exe")
        if (-not $match.Success) { throw "내려받기 주소를 찾지 못했습니다." }
        $installer = Join-Path $TmpDir "AsideInstaller.exe"
        Write-Info "내려받는 중... $($match.Value)"
        Invoke-WebRequest -Uri $match.Value -OutFile $installer -UseBasicParsing
        Write-Info "설치 창이 뜨면 안내대로 눌러 주세요. 끝나면 여기로 돌아옵니다."
        Start-Process -FilePath $installer -Wait
    } catch {
        Write-Info "설치 중 문제: $_"
    }
    if (Test-Aside) { Write-Success "Aside 설치 완료!" }
    else { Write-Err "Aside 설치를 확인하지 못했습니다 — https://aside.com/download 에서 직접 내려받아 주세요."; $Failed.Add("Aside") }
}

# ------------------------------------------------------------
# 3. Claude Code — 기존 설치 스크립트를 그대로 쓴다
# ------------------------------------------------------------
if ($env:CLAUDERS_SKIP_CLAUDE) {
    Write-Step "Claude Code"
    Write-Info "건너뜀 (CLAUDERS_SKIP_CLAUDE)"
} else {
    Write-Step "Claude Code 설치 스크립트 실행..."
    try {
        # 같은 창에서 iex 로 돌리면 window-install.ps1 의 exit 가 이 창까지 닫아 아래 요약이 안 나온다.
        # 파일로 받아 자식 프로세스로 돌리고 끝난 코드만 본다.
        # 임시 파일은 ASCII 경로에 둔다(한글 사용자 이름이 든 경로는 -File 인자에서 깨질 수 있다 — window-install.ps1 과 같은 자리).
        # 한글이 든 스크립트라 BOM 있는 UTF-8 로 저장해야 Windows PowerShell 5.1 이 글자를 깨뜨리지 않는다.
        $innerDir = "C:\claude-code"
        if (-not (Test-Path $innerDir)) { New-Item -ItemType Directory -Path $innerDir -Force | Out-Null }
        $inner = Join-Path $innerDir ("clauders-window-install-" + [guid]::NewGuid().ToString("N") + ".ps1")
        $script = Invoke-RestMethod -Uri "$BaseUrl/window-install.ps1"
        [System.IO.File]::WriteAllText($inner, $script, (New-Object System.Text.UTF8Encoding $true))
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $inner
        $innerExit = $LASTEXITCODE
        Remove-Item $inner -Force -ErrorAction SilentlyContinue
        if ($innerExit -ne 0) {
            Write-Err "Claude Code 설치가 끝까지 되지 않았습니다 (코드 $innerExit)."
            $Failed.Add("Claude Code")
        }
    } catch {
        Write-Err "Claude Code 설치 스크립트를 실행하지 못했습니다: $_"
        $Failed.Add("Claude Code")
    }
}

# ------------------------------------------------------------
# 마무리
# ------------------------------------------------------------
Write-Host ""
if ($Failed.Count -eq 0) {
    Write-Success "준비 끝! VS Code 를 열고 아래 터미널에서 claude 를 쳐 보세요."
} else {
    Write-Err "아래 항목은 설치하지 못했습니다:"
    foreach ($item in $Failed) { Write-Info "- $item" }
    Write-Info "화면에 나온 글자를 그대로 복사해서 질문게시판에 올려 주세요."
}
