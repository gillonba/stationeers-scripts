#!/usr/bin/env bash
# Turns this folder of Stationeers IC10 scripts into a git repo and publishes it
# as a public GitHub repository on your account.
#
# Usage:  ./create_github_repo.sh [repo-name]      (default: stationeers-scripts)
#
# Needs the GitHub CLI (gh).  If it is missing the script offers to install it with
# apt, and if you are not signed in it runs `gh auth login` for you.
set -euo pipefail

REPO_NAME="${1:-stationeers-scripts}"
DESCRIPTION="IC10 programmable-chip scripts for the game Stationeers"
cd "$(dirname "$(readlink -f "$0")")"

# 1. GitHub CLI
if ! command -v gh >/dev/null 2>&1; then
    echo "The GitHub CLI (gh) is not installed."
    read -rp "Install it now with 'sudo apt install gh'? [y/N] " ans
    if [[ "$ans" =~ ^[Yy]$ ]]; then
        sudo apt update && sudo apt install -y gh
    else
        echo "Install gh (https://cli.github.com) and run this script again."
        exit 1
    fi
fi

# 2. Sign in to GitHub if needed
if ! gh auth status >/dev/null 2>&1; then
    echo "Signing in to GitHub..."
    # (no --git-protocol: Ubuntu's gh 2.4 lacks it and asks instead; choose HTTPS)
    gh auth login --hostname github.com --web
fi
gh auth setup-git >/dev/null 2>&1 || true

# 3. Refuse to clobber an existing repo of the same name
OWNER="$(gh api user --jq .login)"
if gh repo view "$OWNER/$REPO_NAME" >/dev/null 2>&1; then
    echo "github.com/$OWNER/$REPO_NAME already exists; pick another name:"
    echo "  $0 some-other-name"
    exit 1
fi

# 4. Local repo with a README and .gitattributes
if [ ! -d .git ]; then
    git init -q
    git symbolic-ref HEAD refs/heads/main
fi

if [ ! -f README.md ]; then
    cat > README.md <<'EOF'
# Stationeers scripts

IC10 scripts for the programmable chips in [Stationeers](https://store.steampowered.com/app/544550/Stationeers/).

Open a `.ic10` file, copy its contents, and paste it into the in-game IC editor.
Each script's comments say which device goes on which pin (d0-d5 / db) and which
setpoints (`define` lines) to adjust.

Scripts credited in their comments to other authors (e.g. CowsAreEvil) are theirs;
they are kept here for reference.
EOF
fi

if [ ! -f .gitattributes ]; then
    # Stationeers expects plain LF text; keep it that way on any machine
    echo '*.ic10 text eol=lf' > .gitattributes
fi

git add -A
if ! git diff --cached --quiet; then
    git commit -q -m "Add Stationeers IC10 scripts"
fi

# 5. Create the public GitHub repo and push
gh repo create "$REPO_NAME" --public --description "$DESCRIPTION" \
    --source . --remote origin --push

echo
echo "Done: https://github.com/$OWNER/$REPO_NAME"
