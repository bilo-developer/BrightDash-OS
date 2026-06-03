#!/bin/bash
# ═══════════════════════════════════════════════════════════════════════════════
# BrightDash OS — Build Script
# Creates a bootable ISO from Debian live-build + Flutter shell.
# ═══════════════════════════════════════════════════════════════════════════════
#
# Usage:
#   ./build.sh              — Full build (Flutter + ISO)
#   ./build.sh --iso-only   — Skip Flutter build, just create ISO
#   ./build.sh --clean      — Clean previous build artifacts
#
# Requirements:
#   - Debian/Ubuntu host (or WSL2)
#   - live-build, squashfs-tools, xorriso, isolinux installed
#   - Flutter SDK in PATH (for Flutter build step)
# ═══════════════════════════════════════════════════════════════════════════════

set -e

# Colors for output.
RED='\033[0;31m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
DISTRO_DIR="$SCRIPT_DIR"
FLUTTER_BUILD_DIR="$PROJECT_ROOT/build/linux/x64/release/bundle"
TARGET_DIR="$DISTRO_DIR/config/includes.chroot/opt/brightdash"

log() { echo -e "${CYAN}[BrightDash]${NC} $1"; }
success() { echo -e "${GREEN}[✓]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }
error() { echo -e "${RED}[✗]${NC} $1"; exit 1; }

# ─── Parse Arguments ────────────────────────────────────────────────────────
ISO_ONLY=false
CLEAN_ONLY=false

for arg in "$@"; do
    case $arg in
        --iso-only) ISO_ONLY=true ;;
        --clean) CLEAN_ONLY=true ;;
        --help|-h)
            echo "Usage: ./build.sh [--iso-only] [--clean] [--help]"
            exit 0 ;;
    esac
done

# ─── Clean ───────────────────────────────────────────────────────────────────
if [ "$CLEAN_ONLY" = true ]; then
    log "Cleaning build artifacts..."
    cd "$DISTRO_DIR"
    sudo lb clean --purge 2>/dev/null || true
    rm -rf "$TARGET_DIR"
    success "Clean complete."
    exit 0
fi

# ─── Check Dependencies ─────────────────────────────────────────────────────
log "Checking build dependencies..."

MISSING=()
for cmd in lb debootstrap xorriso mksquashfs; do
    if ! command -v $cmd &>/dev/null; then
        MISSING+=($cmd)
    fi
done

if [ ${#MISSING[@]} -gt 0 ]; then
    warn "Missing tools: ${MISSING[*]}"
    log "Installing build dependencies..."
    sudo apt-get update
    sudo apt-get install -y live-build squashfs-tools xorriso isolinux syslinux-common
    success "Build dependencies installed."
fi

# ─── Step 1: Flutter Linux Build ─────────────────────────────────────────────
if [ "$ISO_ONLY" = false ]; then
    log "Step 1/4: Building Flutter Linux release..."

    if ! command -v flutter &>/dev/null; then
        error "Flutter SDK not found in PATH. Please install Flutter first."
    fi

    cd "$PROJECT_ROOT"
    flutter build linux --release
    success "Flutter build complete: $FLUTTER_BUILD_DIR"
else
    log "Step 1/4: Skipping Flutter build (--iso-only)."
    if [ ! -f "$FLUTTER_BUILD_DIR/bright_dash" ]; then
        error "No Flutter build found at $FLUTTER_BUILD_DIR. Run without --iso-only first."
    fi
fi

# ─── Step 2: Copy Flutter Build to Distro ────────────────────────────────────
log "Step 2/4: Copying Flutter build to distro..."

rm -rf "$TARGET_DIR"
mkdir -p "$TARGET_DIR"
cp -r "$FLUTTER_BUILD_DIR"/* "$TARGET_DIR/"
chmod +x "$TARGET_DIR/bright_dash"

success "Flutter build copied to $TARGET_DIR"

# ─── Step 3: Configure live-build ────────────────────────────────────────────
log "Step 3/4: Configuring live-build..."

cd "$DISTRO_DIR"

# Clean previous build if exists.
sudo lb clean 2>/dev/null || true

# Make auto/config executable and run lb config.
chmod +x auto/config
lb config

success "live-build configured."

# ─── Step 4: Build ISO ──────────────────────────────────────────────────────
log "Step 4/4: Building ISO image (this may take 10-30 minutes)..."

sudo lb build 2>&1 | tee build.log

# Find the generated ISO.
ISO_FILE=$(find "$DISTRO_DIR" -maxdepth 1 -name "*.hybrid.iso" -o -name "*.iso" | head -1)

if [ -n "$ISO_FILE" ]; then
    ISO_SIZE=$(du -h "$ISO_FILE" | cut -f1)
    success "═══════════════════════════════════════════════"
    success "BrightDash OS ISO created successfully!"
    success "File: $ISO_FILE"
    success "Size: $ISO_SIZE"
    success "═══════════════════════════════════════════════"
    echo ""
    log "To test with QEMU:"
    echo "  qemu-system-x86_64 -m 2048 -cdrom $ISO_FILE -boot d"
    echo ""
    log "To write to USB (CAREFUL — replaces all data!):"
    echo "  sudo dd if=$ISO_FILE of=/dev/sdX bs=4M status=progress"
else
    error "ISO build failed. Check build.log for details."
fi
