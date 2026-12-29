#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
#  sddm.sh — installe le thème SDDM "quickshell-lock" et génère ses couleurs
#            avec matugen à partir d'un wallpaper.
#
#  Fichiers sources (dans le repo) :
#     modules/sddm/Main.qml
#     modules/sddm/metadata.desktop
#     modules/sddm/theme.conf          
#  Lus dans data/settings.json :
#     theme.wallpaper.path, user.avatar, display.font.text,
#     display.scale, theme.rounding, theme.sourceColorIndex
#
#  Usage :
#     ./scripts/sddm.sh [wallpaper] [options]
#
#  Options :
#     -a, --avatar FILE     avatar à utiliser (défaut : user.avatar de settings.json)
#         --no-avatar       pas d'avatar (initiale à la place)
#     -m, --mode MODE       dark | light            (défaut : dark)
#     -t, --type TYPE       tonal-spot | expressive | fidelity | content |
#                           fruit-salad | monochrome | neutral | rainbow
#                           (défaut : tonal-spot)
#     -i, --index N         index de la couleur source (défaut : settings.json ou 0)
#         --dry-run         affiche les couleurs et ce qui serait fait, n'installe rien
#         --own             chown le dossier du thème à ton user (plus de sudo ensuite)
#         --enable          active le thème dans /etc/sddm.conf.d/
#         --test            lance sddm-greeter-qt6 en mode test à la fin
#     -h, --help            affiche cette aide
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

THEME_NAME="quickshell-lock"
THEME_DIR="/usr/share/sddm/themes/$THEME_NAME"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SHELL_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SRC_DIR="$SHELL_DIR/modules/sddm"
SETTINGS="$SHELL_DIR/data/settings.json"

# ───────────── helpers ─────────────
c_info=$'\e[1;34m'; c_ok=$'\e[1;32m'; c_warn=$'\e[1;33m'; c_err=$'\e[1;31m'; c_off=$'\e[0m'
info() { printf '%s::%s %s\n' "$c_info" "$c_off" "$*"; }
ok()   { printf '%s✓%s  %s\n' "$c_ok" "$c_off" "$*"; }
warn() { printf '%s!%s  %s\n' "$c_warn" "$c_off" "$*" >&2; }
die()  { printf '%s✗%s  %s\n' "$c_err" "$c_off" "$*" >&2; exit 1; }

usage() { sed -n '2,32p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0; }

need() { command -v "$1" >/dev/null 2>&1 || die "commande introuvable : $1 ($2)"; }

setting() {
    [[ -f "$SETTINGS" ]] || return 0
    jq -r "$1 // empty" "$SETTINGS" 2>/dev/null || true
}

expand_path() {
    local p="$1"
    [[ "$p" == "~"* ]] && p="$HOME${p:1}"
    printf '%s' "$p"
}

set_conf() {
    local file="$1" key="$2" value="$3" tmp
    tmp="$(mktemp)"
    awk -v k="$key" -v v="$value" '
        BEGIN { done = 0 }
        $0 ~ "^[[:space:]]*" k "[[:space:]]*=" { print k "=\"" v "\""; done = 1; next }
        { print }
        END { if (!done) print k "=\"" v "\"" }
    ' "$file" > "$tmp"
    cat "$tmp" > "$file"
    rm -f "$tmp"
}

WALL=""
AVATAR=""
NO_AVATAR=0
MODE="dark"
SCHEME="tonal-spot"
INDEX=""
DRY=0
OWN=0
ENABLE=0
TEST=0

while [[ $# -gt 0 ]]; do
    case "$1" in
        -a|--avatar)  AVATAR="${2:-}"; shift 2 ;;
        --no-avatar)  NO_AVATAR=1; shift ;;
        -m|--mode)    MODE="${2:-}"; shift 2 ;;
        -t|--type)    SCHEME="${2:-}"; shift 2 ;;
        -i|--index)   INDEX="${2:-}"; shift 2 ;;
        --dry-run)    DRY=1; shift ;;
        --own)        OWN=1; shift ;;
        --enable)     ENABLE=1; shift ;;
        --test)       TEST=1; shift ;;
        -h|--help)    usage ;;
        -*)           die "option inconnue : $1 (voir --help)" ;;
        *)            [[ -z "$WALL" ]] && WALL="$1" || die "un seul wallpaper à la fois"; shift ;;
    esac
done

[[ "$MODE" == "dark" || "$MODE" == "light" ]] || die "mode invalide : $MODE (dark | light)"
[[ "$SCHEME" == scheme-* ]] || SCHEME="scheme-$SCHEME"

need jq      "pacman -S jq"
need matugen "https://github.com/InioX/matugen"
[[ -d "$SRC_DIR" ]] || die "dossier source introuvable : $SRC_DIR"
for f in Main.qml metadata.desktop theme.conf; do
    [[ -f "$SRC_DIR/$f" ]] || die "fichier manquant : $SRC_DIR/$f"
done

[[ -f "$SETTINGS" ]] || warn "settings.json introuvable ($SETTINGS), valeurs par défaut utilisées"

[[ -z "$WALL" ]] && WALL="$(setting '.theme.wallpaper.path')"
[[ -z "$WALL" ]] && die "aucun wallpaper : donne-le en argument ou mets theme.wallpaper.path dans settings.json"
WALL="$(expand_path "$WALL")"
[[ -f "$WALL" ]] || die "wallpaper introuvable : $WALL"

if [[ $NO_AVATAR -eq 0 ]]; then
    [[ -z "$AVATAR" ]] && AVATAR="$(setting '.user.avatar')"
    AVATAR="$(expand_path "$AVATAR")"
    if [[ -n "$AVATAR" && ! -f "$AVATAR" ]]; then
        warn "avatar introuvable : $AVATAR (ignoré)"
        AVATAR=""
    fi
fi

FONT="$(setting '.display.font.text')"
SCALE="$(setting '.display.scale')"
ROUNDING="$(setting '.theme.rounding')"
[[ -z "$INDEX" ]] && INDEX="$(setting '.theme.sourceColorIndex')"
[[ -z "$INDEX" ]] && INDEX=0

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

cat > "$WORK/colors.tpl" <<'EOF'
accentColor={{colors.primary.default.hex}}
textColor={{colors.on_surface.default.hex}}
altTextColor={{colors.on_surface_variant.default.hex}}
surfaceColor={{colors.surface_container.default.hex}}
errorColor={{colors.error.default.hex}}
scrimColor={{colors.scrim.default.hex}}
fallbackBackground={{colors.surface.default.hex}}
EOF

cat > "$WORK/config.toml" <<EOF
[config]

[templates.sddm]
input_path = "$WORK/colors.tpl"
output_path = "$WORK/colors.out"
EOF

info "matugen : $(basename "$WALL")  (mode=$MODE, type=$SCHEME, index=$INDEX)"
if ! matugen image "$WALL" -c "$WORK/config.toml" -m "$MODE" -t "$SCHEME" \
        --source-color-index "$INDEX" >"$WORK/matugen.log" 2>&1; then
    # anciennes versions sans --source-color-index
    if ! matugen image "$WALL" -c "$WORK/config.toml" -m "$MODE" -t "$SCHEME" \
            >"$WORK/matugen.log" 2>&1; then
        cat "$WORK/matugen.log" >&2
        die "matugen a échoué (envoie l'erreur ci-dessus pour adapter le script)"
    fi
    warn "ta version de matugen ne gère pas --source-color-index, index ignoré"
fi
[[ -s "$WORK/colors.out" ]] || { cat "$WORK/matugen.log" >&2; die "matugen n'a rien généré"; }

declare -A COLORS
while IFS='=' read -r key value; do
    [[ -z "$key" ]] && continue
    value="${value//[[:space:]]/}"
    [[ "$value" =~ ^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$ ]] || die "couleur invalide pour $key : '$value'"
    COLORS["$key"]="$value"
done < "$WORK/colors.out"

echo
for key in accentColor textColor altTextColor surfaceColor errorColor scrimColor fallbackBackground; do
    hex="${COLORS[$key]:-}"
    [[ -z "$hex" ]] && die "couleur manquante : $key"
    r=$((16#${hex:1:2})); g=$((16#${hex:3:2})); b=$((16#${hex:5:2}))
    printf '   \e[48;2;%d;%d;%dm      \e[0m  %-20s %s\n' "$r" "$g" "$b" "$key" "$hex"
done
echo

# ───────────── préparation du theme.conf ─────────────
WALL_EXT="${WALL##*.}"; WALL_EXT="${WALL_EXT,,}"
WALL_DEST="assets/wallpaper.$WALL_EXT"
AVATAR_DEST=""
if [[ -n "$AVATAR" ]]; then
    AV_EXT="${AVATAR##*.}"; AV_EXT="${AV_EXT,,}"
    AVATAR_DEST="assets/avatar.$AV_EXT"
fi

cp "$SRC_DIR/theme.conf" "$WORK/theme.conf"
for key in "${!COLORS[@]}"; do
    set_conf "$WORK/theme.conf" "$key" "${COLORS[$key]}"
done
set_conf "$WORK/theme.conf" background "$WALL_DEST"
set_conf "$WORK/theme.conf" avatar "$AVATAR_DEST"
[[ -n "$FONT" ]]     && set_conf "$WORK/theme.conf" font "$FONT"
[[ -n "$SCALE" ]]    && set_conf "$WORK/theme.conf" scale "$SCALE"
[[ -n "$ROUNDING" ]] && set_conf "$WORK/theme.conf" rounding "$ROUNDING"

if [[ $DRY -eq 1 ]]; then
    info "dry-run : theme.conf qui serait installé"
    sed 's/^/   /' "$WORK/theme.conf"
    echo
    info "wallpaper : $WALL → $THEME_DIR/$WALL_DEST"
    [[ -n "$AVATAR" ]] && info "avatar    : $AVATAR → $THEME_DIR/$AVATAR_DEST" || info "avatar    : aucun"
    exit 0
fi

SUDO=""
if [[ -d "$THEME_DIR" && -w "$THEME_DIR" && ( ! -d "$THEME_DIR/assets" || -w "$THEME_DIR/assets" ) ]]; then
    SUDO=""
elif [[ ! -d "$THEME_DIR" && -w "$(dirname "$THEME_DIR")" ]]; then
    SUDO=""
else
    need sudo "nécessaire pour écrire dans $THEME_DIR"
    SUDO="sudo"
    info "sudo nécessaire pour écrire dans $THEME_DIR"
fi

$SUDO install -d -m 755 "$THEME_DIR" "$THEME_DIR/assets"

$SUDO find "$THEME_DIR/assets" -maxdepth 1 -type f \( -name 'wallpaper.*' -o -name 'avatar.*' \) -delete

$SUDO install -m 644 "$SRC_DIR/Main.qml"         "$THEME_DIR/Main.qml"
$SUDO install -m 644 "$SRC_DIR/metadata.desktop" "$THEME_DIR/metadata.desktop"
$SUDO install -m 644 "$WORK/theme.conf"          "$THEME_DIR/theme.conf"
$SUDO install -m 644 "$WALL"                     "$THEME_DIR/$WALL_DEST"
[[ -n "$AVATAR" ]] && $SUDO install -m 644 "$AVATAR" "$THEME_DIR/$AVATAR_DEST"
ok "thème installé dans $THEME_DIR"

if [[ $OWN -eq 1 ]]; then
    sudo chown -R "$USER:" "$THEME_DIR"
    ok "$THEME_DIR appartient maintenant à $USER (plus besoin de sudo pour les mises à jour)"
fi

if [[ $ENABLE -eq 1 ]]; then
    sudo install -d -m 755 /etc/sddm.conf.d
    printf '[Theme]\nCurrent=%s\n' "$THEME_NAME" | sudo tee /etc/sddm.conf.d/10-quickshell-lock.conf >/dev/null
    ok "thème activé (/etc/sddm.conf.d/10-quickshell-lock.conf)"
fi

if [[ -n "$FONT" ]] && command -v fc-list >/dev/null 2>&1; then
    font_files="$(fc-list ":family=$FONT" file 2>/dev/null || true)"
    if [[ -z "$font_files" ]]; then
        warn "police '$FONT' introuvable : SDDM utilisera une police par défaut"
    elif ! grep -qv "^$HOME/" <<<"$font_files"; then
        warn "police '$FONT' installée seulement dans ton home : SDDM ne pourra pas la lire"
        warn "  → sudo cp <fichiers .ttf/.otf> /usr/local/share/fonts/ && sudo fc-cache -f"
    fi
fi

if ! grep -qs "^QtVersion=6" "$THEME_DIR/metadata.desktop"; then
    warn "metadata.desktop n'a pas QtVersion=6 : le thème risque de ne pas charger"
fi

if [[ $TEST -eq 1 ]]; then
    greeter="$(command -v sddm-greeter-qt6 || command -v sddm-greeter || true)"
    [[ -n "$greeter" ]] || die "sddm-greeter-qt6 introuvable"
    info "test : $greeter --test-mode --theme $THEME_DIR"
    "$greeter" --test-mode --theme "$THEME_DIR"
else
    info "tester : sddm-greeter-qt6 --test-mode --theme $THEME_DIR"
fi