#!/bin/bash

# Runs creality-autoupdate against a fake GitHub.

SCRIPT="$(cd "$(dirname "$0")/.." && pwd)/root/usr/local/bin/creality-autoupdate"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export WORK CREALITY_INSTALL_DIR="$WORK/app"
mkdir "$WORK/bin"

cat > "$WORK/bin/curl" <<'EOF'
#!/bin/bash
if [[ "$*" == *api.github.com* ]]; then
    echo "$*" > "$WORK/api_call"
    cat "$WORK/release.json"
    exit
fi
[ -e "$WORK/offline" ] && exit 6
echo "${@: -1}" >> "$WORK/downloads"
cp "$WORK/image" app.AppImage
EOF
chmod +x "$WORK/bin/curl"
PATH="$WORK/bin:$PATH"

check() {
    if [ "$2" != "$3" ]; then
        echo "FAILED: $1: expected '$3', got '$2'"
        exit 1
    fi
    echo "ok: $1"
}

asset() {
    echo "{\"name\":\"$1\",\"created_at\":\"$2\",\"browser_download_url\":\"https://example.com/$1\"}"
}

release() {
    local IFS=,
    echo "{\"assets\":[$*]}" > "$WORK/release.json"
}

printf '#!/bin/bash\nmkdir squashfs-root && echo new > squashfs-root/AppRun\n' > "$WORK/image"

# Same mix as v7.2.0 and v7.3.3
release "$(asset CP-V7.1-x86_64-Release.AppImage 2026-01-01)" \
    "$(asset CP-V7.2-x86_64-Release.AppImage 2026-01-02)" \
    "$(asset CP-ubuntu2204-V7.3-x86_64-Release.AppImage 2026-01-03)" \
    "$(asset CP-ubuntu2404-wayland-V7.3-x86_64-Beta.AppImage 2026-01-04)" \
    "$(asset CP-V7.3-x86_64.dmg 2026-01-05)"
bash "$SCRIPT" > /dev/null
check "first install" "$?" 0
check "picks the newest matching build" "$(cat "$WORK/app/VERSION")" CP-V7.2-x86_64-Release.AppImage

bash "$SCRIPT" > /dev/null
check "no token by default" "$(grep -c Authorization "$WORK/api_call")" 0
check "no second download for the same build" "$(wc -l < "$WORK/downloads")" 1

release "$(asset CP-V7.2-x86_64-Release.AppImage 2026-01-02)" \
    "$(asset CP-V7.2b-x86_64-Release.AppImage 2026-01-06)"
echo old > "$WORK/app/AppRun"

touch "$WORK/offline"
bash "$SCRIPT" > /dev/null 2>&1
check "failed download is reported" "$?" 1
check "failed download keeps the old version" "$(cat "$WORK/app/AppRun")" old
rm "$WORK/offline"

cp "$WORK/image" "$WORK/image.good"
printf '#!/bin/bash\nmkdir squashfs-root && exit 1\n' > "$WORK/image"
bash "$SCRIPT" > /dev/null 2>&1
check "failed extraction is reported" "$?" 1
check "failed extraction keeps the old version" "$(cat "$WORK/app/AppRun")" old
check "failed extraction leaves nothing behind" "$(ls -d "$WORK"/app.new 2> /dev/null)" ""
mv "$WORK/image.good" "$WORK/image"

bash "$SCRIPT" > /dev/null
check "new build in the same release is installed" "$(cat "$WORK/app/VERSION")" CP-V7.2b-x86_64-Release.AppImage
check "new build replaces the old files" "$(cat "$WORK/app/AppRun")" new

GITHUB_TOKEN=abc bash "$SCRIPT" > /dev/null
check "token is sent if set" "$(grep -c "Authorization: Bearer abc" "$WORK/api_call")" 1

release
bash "$SCRIPT" > /dev/null 2>&1
check "release without AppImage is reported" "$?" 1
check "release without AppImage keeps the version" "$(cat "$WORK/app/AppRun")" new
