#!/bin/bash
# ═══════════════════════════════════════════════════════════════════════════════
# BrightDash OS — WSL2-Compatible ISO Build Script v3
# 
# Strategy: Run debootstrap manually, fix /dev/null, then use lb to 
# install packages and create ISO.
#
# The key insight is that lb bootstrap = debootstrap + apt install packages.
# We split this into:
#   1. debootstrap (base system only)
#   2. Fix /dev/null (WSL2 workaround)
#   3. Install packages manually in chroot
#   4. Run hooks
#   5. Create squashfs + ISO
# ═══════════════════════════════════════════════════════════════════════════════
set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
NC='\033[0m'

log()     { echo -e "${CYAN}[BrightDash]${NC} $1"; }
success() { echo -e "${GREEN}[✓]${NC} $1"; }
warn()    { echo -e "${YELLOW}[!]${NC} $1"; }
error()   { echo -e "${RED}[✗]${NC} $1"; exit 1; }

BUILD_DIR="$HOME/brightdash-build"
SOURCE_DIR="/mnt/c/src/project/os/distro"
PROJECT_ROOT="/mnt/c/src/project/os"
FLUTTER_BUILD="$PROJECT_ROOT/build/linux/x64/release/bundle"
OUTPUT_ISO="/mnt/c/src/project/os/distro/BrightDashOS-v2.0.iso"
CHROOT="$BUILD_DIR/chroot"

# ─── Cleanup ───────────────────────────────────────────────────────────────
cleanup() {
    log "Cleaning up mounts..."
    sudo umount "$CHROOT/dev/pts" 2>/dev/null || true
    sudo umount "$CHROOT/proc" 2>/dev/null || true
    sudo umount "$CHROOT/sys" 2>/dev/null || true
    sudo umount "$CHROOT/dev" 2>/dev/null || true
}
trap cleanup EXIT

# ─── Step 0: Prepare ──────────────────────────────────────────────────────
log "Step 0/8: Preparing build directory..."
sudo rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

# Copy distro config
cp -r "$SOURCE_DIR/auto" "$BUILD_DIR/"
cp -r "$SOURCE_DIR/config" "$BUILD_DIR/"
chmod +x "$BUILD_DIR/auto/config"
chmod +x "$BUILD_DIR/config/hooks/live/"*.chroot 2>/dev/null || true

# Copy Flutter build
TARGET_DIR="$BUILD_DIR/config/includes.chroot/opt/brightdash"
if [ -f "$FLUTTER_BUILD/bright_dash" ]; then
    mkdir -p "$TARGET_DIR"
    cp -r "$FLUTTER_BUILD"/* "$TARGET_DIR/"
    chmod +x "$TARGET_DIR/bright_dash"
    success "Flutter build copied."
else
    error "No Flutter build found at $FLUTTER_BUILD"
fi
success "Build directory ready."

# ─── Step 1: lb config ───────────────────────────────────────────────────
log "Step 1/8: Configuring live-build..."
cd "$BUILD_DIR"
lb config
success "Configured."

# ─── Step 2: Debootstrap only (minimal base) ─────────────────────────────
log "Step 2/8: Running debootstrap (base system only)..."
sudo debootstrap \
    --arch=amd64 \
    trixie \
    "$CHROOT" \
    http://deb.debian.org/debian

success "Debootstrap complete."

# ─── Step 3: Mount /dev and fix WSL2 issues ──────────────────────────────
log "Step 3/8: Mounting /dev (WSL2 workaround)..."

# Bind mount host /dev
sudo mount --bind /dev "$CHROOT/dev"
sudo mount --bind /dev/pts "$CHROOT/dev/pts" 2>/dev/null || true
sudo mount -t proc proc "$CHROOT/proc"
sudo mount -t sysfs sysfs "$CHROOT/sys"

# Test /dev/null
sudo chroot "$CHROOT" /bin/bash -c "echo test > /dev/null && echo '/dev/null OK'" || error "/dev/null broken!"
success "/dev/null working."

# ─── Step 4: Setup apt sources and install packages ──────────────────────
log "Step 4/8: Installing packages in chroot..."

# Configure apt sources
sudo chroot "$CHROOT" /bin/bash -c "
cat > /etc/apt/sources.list << 'APT'
deb http://deb.debian.org/debian trixie main contrib non-free non-free-firmware
deb http://security.debian.org/debian-security trixie-security main contrib non-free non-free-firmware
APT
"

# Update and install all packages from our list
# Read package list
PACKAGES=$(grep -v '^#' "$BUILD_DIR/config/package-lists/brightdash.list.chroot" | grep -v '^$' | tr '\n' ' ')

log "Updating apt..."
sudo chroot "$CHROOT" /bin/bash -c "apt-get update"

log "Installing packages: $PACKAGES"
sudo chroot "$CHROOT" env DEBIAN_FRONTEND=noninteractive /bin/bash -c "apt-get install -y --no-install-recommends $PACKAGES" 2>&1

# Install live-boot and live-config (essential for live ISO)
# Install live-boot and live-config (essential for live ISO)
sudo chroot "$CHROOT" env DEBIAN_FRONTEND=noninteractive /bin/bash -c "apt-get install -y live-boot live-config live-boot-initramfs-tools live-config-systemd task-english dbus-user-session firmware-linux grub-efi-amd64-bin grub-pc-bin squashfs-tools" 2>&1

success "Packages installed."

# ─── Step 5: Copy includes.chroot files ──────────────────────────────────
log "Step 5/8: Copying system configuration files..."

# Copy all includes.chroot files to chroot
if [ -d "$BUILD_DIR/config/includes.chroot" ]; then
    sudo cp -a "$BUILD_DIR/config/includes.chroot/"* "$CHROOT/" 2>/dev/null || true
    sudo chmod +x "$CHROOT/opt/brightdash/bright_dash" 2>/dev/null || true
fi
success "Configuration files copied."

# ─── Step 6: Run hooks ──────────────────────────────────────────────────
log "Step 6/8: Running post-install hooks..."

for hook in "$BUILD_DIR/config/hooks/live/"*.chroot; do
    if [ -f "$hook" ]; then
        hookname=$(basename "$hook")
        log "Running hook: $hookname"
        sudo cp "$hook" "$CHROOT/tmp/$hookname"
        sudo chmod +x "$CHROOT/tmp/$hookname"
        sudo chroot "$CHROOT" /bin/bash "/tmp/$hookname" 2>&1 || warn "Hook $hookname had warnings"
        sudo rm -f "$CHROOT/tmp/$hookname"
    fi
done
success "Hooks complete."

# ─── Step 7: Clean up chroot ─────────────────────────────────────────────
log "Step 7/8: Cleaning up chroot..."

sudo chroot "$CHROOT" /bin/bash -c "
apt-get clean
rm -rf /var/lib/apt/lists/*
rm -rf /tmp/*
rm -rf /var/tmp/*
"

# Unmount everything before creating squashfs
cleanup

success "Chroot cleaned."

# ─── Step 8: Create ISO ──────────────────────────────────────────────────
log "Step 8/8: Creating ISO image..."

ISO_DIR="$BUILD_DIR/iso_staging"
mkdir -p "$ISO_DIR/live"
mkdir -p "$ISO_DIR/boot/grub"

# Create squashfs
log "Creating squashfs filesystem..."
sudo mksquashfs "$CHROOT" "$ISO_DIR/live/filesystem.squashfs" \
    -comp xz -Xdict-size 100% -b 1048576 -no-recovery 2>&1

# Copy kernel and initrd
log "Copying kernel and initrd..."
VMLINUZ=$(find "$CHROOT/boot" -name "vmlinuz-*" | sort -V | tail -1)
INITRD=$(find "$CHROOT/boot" -name "initrd.img-*" | sort -V | tail -1)

if [ -z "$VMLINUZ" ] || [ -z "$INITRD" ]; then
    # Try to generate initrd
    KVER=$(ls "$CHROOT/lib/modules/" | sort -V | tail -1)
    if [ -n "$KVER" ]; then
        sudo mount --bind /dev "$CHROOT/dev"
        sudo mount -t proc proc "$CHROOT/proc"
        sudo mount -t sysfs sysfs "$CHROOT/sys"
        sudo chroot "$CHROOT" update-initramfs -c -k "$KVER" 2>&1 || true
        sudo umount "$CHROOT/dev" "$CHROOT/proc" "$CHROOT/sys" 2>/dev/null || true
    fi
    VMLINUZ=$(find "$CHROOT/boot" -name "vmlinuz-*" | sort -V | tail -1)
    INITRD=$(find "$CHROOT/boot" -name "initrd.img-*" | sort -V | tail -1)
fi

if [ -z "$VMLINUZ" ] || [ -z "$INITRD" ]; then
    error "Cannot find kernel/initrd!"
fi

cp "$VMLINUZ" "$ISO_DIR/live/vmlinuz"
cp "$INITRD" "$ISO_DIR/live/initrd.img"
success "Kernel and initrd copied."

# Set up ISOLINUX (BIOS boot)
log "Setting up ISOLINUX (BIOS boot)..."
mkdir -p "$ISO_DIR/isolinux"
if [ -f /usr/lib/ISOLINUX/isolinux.bin ]; then
    cp /usr/lib/ISOLINUX/isolinux.bin "$ISO_DIR/isolinux/"
    cp /usr/lib/syslinux/modules/bios/ldlinux.c32 "$ISO_DIR/isolinux/" 2>/dev/null || true
    cp /usr/lib/syslinux/modules/bios/libcom32.c32 "$ISO_DIR/isolinux/" 2>/dev/null || true
    cp /usr/lib/syslinux/modules/bios/libutil.c32 "$ISO_DIR/isolinux/" 2>/dev/null || true
    cp /usr/lib/syslinux/modules/bios/vesamenu.c32 "$ISO_DIR/isolinux/" 2>/dev/null || true
else
    error "isolinux packages missing on host. Please run: sudo apt-get install isolinux syslinux-common mtools"
fi

cat > "$ISO_DIR/isolinux/isolinux.cfg" << 'ISOCFG'
UI vesamenu.c32
TIMEOUT 30
DEFAULT live
MENU TITLE BrightDash OS
LABEL live
  MENU LABEL BrightDash OS (BIOS)
  KERNEL /live/vmlinuz
  APPEND initrd=/live/initrd.img boot=live quiet splash
ISOCFG

# Setting up GRUB and EFI
log "Setting up GRUB (UEFI boot)..."
mkdir -p "$ISO_DIR/boot/grub"
mkdir -p "$ISO_DIR/boot/grub/x86_64-efi"

# GRUB modüllerini chroot'tan ana dizine kopyala
sudo cp -r "$CHROOT/usr/lib/grub/x86_64-efi/"* "$ISO_DIR/boot/grub/x86_64-efi/" 2>/dev/null || warn "GRUB modules missing"

if [ -f "$BUILD_DIR/config/includes.binary/boot/grub/grub.cfg" ]; then
    cp "$BUILD_DIR/config/includes.binary/boot/grub/grub.cfg" "$ISO_DIR/boot/grub/grub.cfg"
else
    cat > "$ISO_DIR/boot/grub/grub.cfg" << 'GRUBCFG'
set default=0
set timeout=0

menuentry "BrightDash OS" --hotkey=b {
    linux /live/vmlinuz boot=live quiet splash loglevel=0 vt.global_cursor_default=0
    initrd /live/initrd.img
}
menuentry "BrightDash OS (fail-safe)" {
    linux /live/vmlinuz boot=live components memtest noapic noapm nodma nomce nosmp nosplash vga=788
    initrd /live/initrd.img
}
GRUBCFG
fi

grub-mkstandalone \
    --format=x86_64-efi \
    --output="$BUILD_DIR/bootx64.efi" \
    --locales="" \
    --fonts="" \
    "boot/grub/grub.cfg=$ISO_DIR/boot/grub/grub.cfg" 2>/dev/null || warn "EFI image creation had issues"

mkdir -p "$ISO_DIR/EFI/boot"
sudo cp "$BUILD_DIR/bootx64.efi" "$ISO_DIR/EFI/boot/bootx64.efi"
sudo cp "$BUILD_DIR/bootx64.efi" "$ISO_DIR/EFI/boot/grubx64.efi"

mkdir -p "$ISO_DIR/.disk"
echo "BrightDash OS v2.0" > "$ISO_DIR/.disk/info"
echo "BrightDash OS v2.0" > "$ISO_DIR/.disk/mkisofs"

# Create EFI image partition
dd if=/dev/zero of="$ISO_DIR/boot/grub/efi.img" bs=1M count=10 2>/dev/null
mkfs.vfat "$ISO_DIR/boot/grub/efi.img" 2>/dev/null
mmd -i "$ISO_DIR/boot/grub/efi.img" ::EFI ::EFI/boot 2>/dev/null || true
mcopy -i "$ISO_DIR/boot/grub/efi.img" "$BUILD_DIR/bootx64.efi" ::EFI/boot/bootx64.efi 2>/dev/null || true
mcopy -i "$ISO_DIR/boot/grub/efi.img" "$BUILD_DIR/bootx64.efi" ::EFI/boot/grubx64.efi 2>/dev/null || true

# Build the final hybrid ISO
log "Building hybrid ISO (ISOLINUX + EFI)..."
xorriso -as mkisofs -R -r -J -joliet-long -l -cache-inodes -iso-level 3 \
    -isohybrid-mbr /usr/lib/ISOLINUX/isohdpfx.bin \
    -partition_offset 16 \
    -A "BrightDash OS" -p "BrightDash" -publisher "BrightDash" -V "BRIGHTDASH" \
    -b isolinux/isolinux.bin \
    -c isolinux/boot.cat \
    -no-emul-boot -boot-load-size 4 -boot-info-table \
    -eltorito-alt-boot \
    -e boot/grub/efi.img \
    -no-emul-boot -isohybrid-gpt-basdat -isohybrid-apm-hfsplus \
    -o "$BUILD_DIR/BrightDashOS-v2.0.iso" \
    "$ISO_DIR" 2>&1 || warn "ISO building failed"

# Copy ISO to Windows
if [ -f "$BUILD_DIR/BrightDashOS-v2.0.iso" ]; then
    cp "$BUILD_DIR/BrightDashOS-v2.0.iso" "$OUTPUT_ISO"
    ISO_SIZE=$(du -h "$OUTPUT_ISO" | cut -f1)
    
    echo ""
    success "═══════════════════════════════════════════════════════"
    success "BrightDash OS ISO created successfully!"
    success "File: $OUTPUT_ISO"  
    success "Size: $ISO_SIZE"
    success "═══════════════════════════════════════════════════════"
    echo ""
    log "To test: qemu-system-x86_64 -m 2048 -cdrom BrightDashOS-v2.0.iso -boot d"
    log "To USB:  Use distro/rufus.exe to flash the ISO"
else
    error "ISO creation failed!"
fi
