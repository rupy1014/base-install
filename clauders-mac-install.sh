#!/bin/bash

#
# 클로더즈 수강 준비 한 번에 설치 (macOS)
#   1. VS Code  2. Aside(AI 브라우저)  3. Claude Code (mac-install.sh 를 그대로 부른다)
# 이미 깔린 것은 건너뛴다. 하나가 실패해도 나머지는 계속 설치하고, 끝에 무엇이 안 됐는지 알려 준다.
#
#   curl -fsSL https://raw.githubusercontent.com/rupy1014/base-install/main/clauders-mac-install.sh | bash
#
# 골라서 건너뛰기: CLAUDERS_SKIP_VSCODE=1 · CLAUDERS_SKIP_ASIDE=1 · CLAUDERS_SKIP_CLAUDE=1
#

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; GRAY='\033[0;90m'; NC='\033[0m'
print_step()    { echo -e "\n${YELLOW}▶ $1${NC}"; }
print_success() { echo -e "${GREEN}✅ $1${NC}"; }
print_error()   { echo -e "${RED}❌ $1${NC}"; }
print_info()    { echo -e "${GRAY}   $1${NC}"; }

BASE_URL="${CLAUDERS_BASE_URL:-https://raw.githubusercontent.com/rupy1014/base-install/main}"
FAILED=()

find_brew() {
    if command -v brew &> /dev/null; then echo "brew"
    elif [ -x /opt/homebrew/bin/brew ]; then echo /opt/homebrew/bin/brew
    elif [ -x /usr/local/bin/brew ]; then echo /usr/local/bin/brew
    else return 1; fi
}

app_installed() { [ -d "/Applications/$1" ] || [ -d "$HOME/Applications/$1" ]; }

# 앱을 /Applications 에 놓는다. 쓸 수 없으면 ~/Applications 로.
place_app() {
    local src="$1" name; name=$(basename "$src")
    if cp -R "$src" /Applications/ 2>/dev/null; then echo "/Applications/$name"
    else mkdir -p "$HOME/Applications" && cp -R "$src" "$HOME/Applications/" && echo "$HOME/Applications/$name"; fi
}

BREW_CMD=$(find_brew || true)
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

# ------------------------------------------------------------
# 1. VS Code
# ------------------------------------------------------------
print_step "VS Code 확인 중..."
if [ -n "$CLAUDERS_SKIP_VSCODE" ]; then
    print_info "건너뜀 (CLAUDERS_SKIP_VSCODE)"
elif app_installed "Visual Studio Code.app"; then
    print_success "VS Code 이미 설치됨"
else
    if [ -n "$BREW_CMD" ]; then
        print_info "Homebrew 로 설치 중... (visual-studio-code)"
        $BREW_CMD install --cask visual-studio-code || print_info "brew 설치 실패 → 직접 내려받기로 진행"
    fi
    if ! app_installed "Visual Studio Code.app"; then
        print_info "공식 사이트에서 내려받는 중... (1-2분)"
        if curl -fL --progress-bar -o "$TMP/vscode.zip" "https://update.code.visualstudio.com/latest/darwin-universal/stable" \
            && ditto -x -k "$TMP/vscode.zip" "$TMP/vscode" && [ -d "$TMP/vscode/Visual Studio Code.app" ]; then
            place_app "$TMP/vscode/Visual Studio Code.app" > /dev/null
        fi
    fi
    if app_installed "Visual Studio Code.app"; then print_success "VS Code 설치 완료!"
    else print_error "VS Code 설치 실패 — https://code.visualstudio.com 에서 직접 내려받아 주세요."; FAILED+=("VS Code"); fi
fi

# ------------------------------------------------------------
# 2. Aside (AI 브라우저 — 2주차 「Aside로 메일 정리하기」에서 쓴다)
# ------------------------------------------------------------
print_step "Aside 확인 중..."
if [ -n "$CLAUDERS_SKIP_ASIDE" ]; then
    print_info "건너뜀 (CLAUDERS_SKIP_ASIDE)"
elif app_installed "Aside.app"; then
    print_success "Aside 이미 설치됨"
else
    os_major=$(sw_vers -productVersion 2>/dev/null | cut -d. -f1)
    if [ -n "$os_major" ] && [ "$os_major" -lt 15 ]; then
        print_error "Aside 는 macOS 15 이상에서 돌아갑니다 (지금 $(sw_vers -productVersion)). 건너뜁니다."
        FAILED+=("Aside (macOS 15 이상 필요)")
    else
        if [ -n "$BREW_CMD" ]; then
            print_info "Homebrew 로 설치 중... (aside)"
            $BREW_CMD install --cask aside || print_info "brew 설치 실패 → 직접 내려받기로 진행"
        fi
        if ! app_installed "Aside.app"; then
            # 내려받기 주소에 버전이 들어 있어 공식 내려받기 페이지에서 지금 주소를 읽는다
            arch=$([ "$(uname -m)" = "arm64" ] && echo arm64 || echo x64)
            dmg_url=$(curl -fsSL https://aside.com/download 2>/dev/null | grep -oE "https://releases\.aside\.com/[^\"\\\\ ]*-${arch}\.dmg" | head -n 1)
            if [ -n "$dmg_url" ]; then
                print_info "내려받는 중... $dmg_url"
                if curl -fL --progress-bar -o "$TMP/aside.dmg" "$dmg_url"; then
                    mnt="$TMP/aside-mnt"; mkdir -p "$mnt"
                    if hdiutil attach "$TMP/aside.dmg" -nobrowse -quiet -mountpoint "$mnt"; then
                        app=$(find "$mnt" -maxdepth 1 -name "*.app" | head -n 1)
                        [ -n "$app" ] && place_app "$app" > /dev/null
                        hdiutil detach "$mnt" -quiet || true
                    fi
                fi
            fi
        fi
        if app_installed "Aside.app"; then print_success "Aside 설치 완료!"
        else print_error "Aside 설치 실패 — https://aside.com/download 에서 직접 내려받아 주세요."; FAILED+=("Aside"); fi
    fi
fi

# ------------------------------------------------------------
# 2-1. aside 명령어 — Claude Code 가 Aside 를 부를 때 쓰는 터미널 명령어.
#      앱과 따로 설치된다. 이게 없으면 Claude Code 가 Aside 를 못 찾는다.
# ------------------------------------------------------------
ASIDE_BIN_DIR="${ASIDE_CLI_BIN_DIR:-$HOME/.local/bin}"
find_aside_cli() {
    if command -v aside > /dev/null 2>&1; then command -v aside
    elif [ -x "$ASIDE_BIN_DIR/aside" ]; then echo "$ASIDE_BIN_DIR/aside"; fi
}
ASIDE_CLI=""
if [ -z "$CLAUDERS_SKIP_ASIDE" ] && app_installed "Aside.app"; then
    print_step "aside 명령어 확인 중..."
    ASIDE_CLI=$(find_aside_cli)
    if [ -n "$ASIDE_CLI" ]; then
        print_success "aside 명령어 이미 설치됨"
    else
        print_info "설치 중... (releases.aside.com/install.sh)"
        if curl -fsSL -o "$TMP/aside-cli-install.sh" https://releases.aside.com/install.sh; then
            bash "$TMP/aside-cli-install.sh" > "$TMP/aside-cli.log" 2>&1 || true
        fi
        ASIDE_CLI=$(find_aside_cli)
        if [ -n "$ASIDE_CLI" ]; then print_success "aside 명령어 설치 완료!"
        else
            print_error "aside 명령어 설치 실패 — Aside 앱의 설정 > 개발자(Developers)에서 CLI 설치를 눌러 주세요."
            [ -f "$TMP/aside-cli.log" ] && tail -n 5 "$TMP/aside-cli.log"
            FAILED+=("aside 명령어")
        fi
    fi
    # 새 터미널에서도 aside 가 잡히게 PATH 를 등록한다
    if [ -n "$ASIDE_CLI" ]; then
        aside_dir=$(dirname "$ASIDE_CLI")
        for rc in "$HOME/.zshrc" "$HOME/.bashrc"; do
            if ! grep -qF "$aside_dir" "$rc" 2>/dev/null; then
                printf '\n# Aside CLI\nexport PATH="%s:$PATH"\n' "$aside_dir" >> "$rc"
            fi
        done
        export PATH="$aside_dir:$PATH"
    fi
fi

# ------------------------------------------------------------
# 3. Claude Code — 기존 설치 스크립트를 그대로 쓴다
# ------------------------------------------------------------
if [ -n "$CLAUDERS_SKIP_CLAUDE" ]; then
    print_step "Claude Code"
    print_info "건너뜀 (CLAUDERS_SKIP_CLAUDE)"
else
    print_step "Claude Code 설치 스크립트 실행..."
    if curl -fsSL -o "$TMP/mac-install.sh" "$BASE_URL/mac-install.sh"; then
        bash "$TMP/mac-install.sh" || FAILED+=("Claude Code")
    else
        print_error "Claude Code 설치 스크립트를 내려받지 못했습니다. 인터넷 연결을 확인하고 다시 실행해 주세요."
        FAILED+=("Claude Code")
    fi
fi

# ------------------------------------------------------------
# 마무리
# ------------------------------------------------------------
# ------------------------------------------------------------
# 3-1. Claude Code 에 Aside 쓰는 법을 알려 준다 (aside-browser 스킬)
# ------------------------------------------------------------
if [ -n "$ASIDE_CLI" ]; then
    print_step "Claude Code 에 Aside 연결 중..."
    # --target claude-code 는 Claude Code 를 한 번도 켜지 않은 컴퓨터에서 실패할 수 있다 — 그때는 스킬 폴더를 직접 짚는다
    if "$ASIDE_CLI" skills install ${CLAUDERS_ASIDE_SKILL_ARGS:---target claude-code} > "$TMP/aside-skill.log" 2>&1 \
        || { mkdir -p "$HOME/.claude/skills" && "$ASIDE_CLI" skills install --path "$HOME/.claude/skills" >> "$TMP/aside-skill.log" 2>&1; }; then
        print_success "연결 완료 — Claude Code 에서 「Aside로 ~해 줘」라고 하면 됩니다."
    else
        tail -n 5 "$TMP/aside-skill.log"
        print_info "연결을 건너뜁니다. 나중에 터미널에서: aside skills install --target claude-code"
    fi
fi

echo ""
if [ ${#FAILED[@]} -eq 0 ]; then
    print_success "준비 끝! VS Code 를 열고 아래 터미널에서 claude 를 쳐 보세요."
else
    print_error "아래 항목은 설치하지 못했습니다:"
    for item in "${FAILED[@]}"; do print_info "- $item"; done
    print_info "화면에 나온 글자를 그대로 복사해서 질문게시판에 올려 주세요."
    exit 1
fi
