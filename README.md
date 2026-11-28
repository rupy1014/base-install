# Base Install

Claude Code 원클릭 설치 스크립트 - OS에 맞는 명령어를 복사해서 붙여넣으세요.

## Mac / Linux

터미널을 열고:

```bash
curl -fsSL https://raw.githubusercontent.com/rupy1014/base-install/main/mac-install.sh | bash
```

## Windows

PowerShell을 **관리자 권한**으로 열고:

```powershell
irm https://raw.githubusercontent.com/rupy1014/base-install/main/window-install.ps1 | iex
```

## 클로더즈 수강 준비 (VS Code + Aside + Claude Code 한 번에)

VS Code, Aside(AI 브라우저), Claude Code를 차례로 설치한다. 이미 깔린 것은 건너뛰고, Claude Code는 위 스크립트를 그대로 부른다.

Mac — 터미널을 열고:

```bash
curl -fsSL https://raw.githubusercontent.com/rupy1014/base-install/main/clauders-mac-install.sh | bash
```

Windows — PowerShell을 **관리자 권한**으로 열고:

```powershell
irm https://raw.githubusercontent.com/rupy1014/base-install/main/clauders-window-install.ps1 | iex
```

- Aside는 macOS 13 이상에서 돌아간다. 윈도우에서는 Aside 설치 창이 한 번 뜨니 안내대로 누른다.
- 하나만 빼고 싶으면 실행 전에 `CLAUDERS_SKIP_VSCODE=1` · `CLAUDERS_SKIP_ASIDE=1` · `CLAUDERS_SKIP_CLAUDE=1` 을 준다.
