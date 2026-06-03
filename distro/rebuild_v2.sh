#!/bin/bash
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

# Host bağımlılıklarını kontrol et
for cmd in mksquashfs grub-mkstandalone mcopy mmd xorriso; do
    if ! command -v $cmd &> /dev/null; then
        warn "$cmd host üzerinde bulunamadı, yükleniyor..."
        sudo apt-get update && sudo apt-get install -y squashfs-tools grub-efi-amd64-bin mtools xorriso isolinux syslinux-common
        break
    fi
done

BUILD_DIR="$HOME/brightdash-build2"
SOURCE_DIR="/mnt/c/src/project/os/distro"
OUTPUT_ISO="/mnt/c/src/project/os/distro/BrightDashOS-v2.0.iso"
CHROOT="$BUILD_DIR/chroot"
ISO_DIR="$BUILD_DIR/iso_staging"

cleanup() {
    log "Cleaning up mounts..."
    sudo umount "$BUILD_DIR/efi_mnt" 2>/dev/null || true
    sudo umount "$CHROOT/dev/pts" 2>/dev/null || true
    sudo umount "$CHROOT/proc" 2>/dev/null || true
    sudo umount "$CHROOT/sys" 2>/dev/null || true
    sudo umount "$CHROOT/dev" 2>/dev/null || true
}
trap cleanup EXIT

log "Preparing build directory..."
sudo rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR" "$ISO_DIR/live" "$ISO_DIR/isolinux" "$ISO_DIR/boot/grub"

log "Running debootstrap (standard system base)..."
sudo debootstrap --arch=amd64 trixie "$CHROOT" http://deb.debian.org/debian

log "Mounting /dev (WSL2 workaround)..."
sudo mount --bind /dev "$CHROOT/dev"
sudo mount --bind /dev/pts "$CHROOT/dev/pts" 2>/dev/null || true
sudo mount -t proc proc "$CHROOT/proc"
sudo mount -t sysfs sysfs "$CHROOT/sys"

log "Installing packages in chroot..."
sudo chroot "$CHROOT" /bin/bash -c "
cat > /etc/apt/sources.list << 'APT'
deb http://deb.debian.org/debian trixie main contrib non-free non-free-firmware
deb http://security.debian.org/debian-security trixie-security main contrib non-free non-free-firmware
APT
apt-get update
"

PACKAGES=$(grep -v '^#' "$SOURCE_DIR/config/package-lists/brightdash.list.chroot" | grep -v '^$' | tr '\n' ' ')
# Add standard packages and bootloader packages to match v1.0 behaviour!
sudo chroot "$CHROOT" env DEBIAN_FRONTEND=noninteractive /bin/bash -c "apt-get install -y --no-install-recommends $PACKAGES live-boot live-config live-boot-initramfs-tools live-config-systemd isolinux syslinux-common mtools grub-efi-amd64-bin grub-pc-bin squashfs-tools task-english dbus-user-session firmware-linux" 2>&1

log "Copying system configuration files..."
if [ -d "$SOURCE_DIR/config/includes.chroot" ]; then
    sudo cp -a "$SOURCE_DIR/config/includes.chroot/"* "$CHROOT/" 2>/dev/null || true
    sudo chmod +x "$CHROOT/opt/brightdash/bright_dash" 2>/dev/null || true
fi

for hook in "$SOURCE_DIR/config/hooks/live/"*.chroot; do
    if [ -f "$hook" ]; then
        hookname=$(basename "$hook")
        log "Running hook: $hookname"
        sudo cp "$hook" "$CHROOT/tmp/$hookname"
        sudo chmod +x "$CHROOT/tmp/$hookname"
        sudo chroot "$CHROOT" /bin/bash "/tmp/$hookname" 2>&1 || warn "Hook $hookname had warnings"
        sudo rm -f "$CHROOT/tmp/$hookname"
    fi
done

log "Cleaning up chroot..."
sudo chroot "$CHROOT" /bin/bash -c "apt-get clean && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*"

# Extract ISOLINUX files before unmounting
sudo cp "$CHROOT/usr/lib/ISOLINUX/isohdpfx.bin" "$BUILD_DIR/"
sudo cp "$CHROOT/usr/lib/ISOLINUX/isolinux.bin" "$ISO_DIR/isolinux/"
sudo cp "$CHROOT/usr/lib/syslinux/modules/bios/ldlinux.c32" "$ISO_DIR/isolinux/" 2>/dev/null || true
sudo cp "$CHROOT/usr/lib/syslinux/modules/bios/libcom32.c32" "$ISO_DIR/isolinux/" 2>/dev/null || true
sudo cp "$CHROOT/usr/lib/syslinux/modules/bios/libutil.c32" "$ISO_DIR/isolinux/" 2>/dev/null || true
sudo cp "$CHROOT/usr/lib/syslinux/modules/bios/vesamenu.c32" "$ISO_DIR/isolinux/" 2>/dev/null || true

cleanup
trap - EXIT

log "Creating squashfs filesystem..."
sudo mksquashfs "$CHROOT" "$ISO_DIR/live/filesystem.squashfs" -comp xz -Xdict-size 100% -b 1048576 -no-recovery 2>&1

VMLINUZ=$(find "$CHROOT/boot" -name "vmlinuz-*" | sort -V | tail -1)
INITRD=$(find "$CHROOT/boot" -name "initrd.img-*" | sort -V | tail -1)
sudo cp "$VMLINUZ" "$ISO_DIR/live/vmlinuz"
sudo cp "$INITRD" "$ISO_DIR/live/initrd.img"

log "Writing GRUB and ISOLINUX configuration..."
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

log "Creating EFI boot image..."
mkdir -p "$ISO_DIR/EFI/boot"
mkdir -p "$ISO_DIR/boot/grub/x86_64-efi"

# GRUB modüllerini chroot'tan ana dizine kopyala (v1 'amd64' dosyaları eksikliği hatası için)
sudo cp -r "$CHROOT/usr/lib/grub/x86_64-efi/"* "$ISO_DIR/boot/grub/x86_64-efi/" 2>/dev/null || warn "GRUB modules missing"

grub-mkstandalone \
    --format=x86_64-efi \
    --output="$BUILD_DIR/bootx64.efi" \
    --locales="" \
    --fonts="" \
    "boot/grub/grub.cfg=$ISO_DIR/boot/grub/grub.cfg"

# bootx64.efi'yi doğrudan ISO içerisine ekle (Rufus için)
sudo cp "$BUILD_DIR/bootx64.efi" "$ISO_DIR/EFI/boot/bootx64.efi"
sudo cp "$BUILD_DIR/bootx64.efi" "$ISO_DIR/EFI/boot/grubx64.efi"

# Create .disk info matching v1.0
mkdir -p "$ISO_DIR/.disk"
echo "BrightDash OS v2.0" > "$ISO_DIR/.disk/info"
echo "BrightDash OS v2.0" > "$ISO_DIR/.disk/mkisofs"

dd if=/dev/zero of="$ISO_DIR/boot/grub/efi.img" bs=1M count=10 
mkfs.vfat "$ISO_DIR/boot/grub/efi.img" 
mmd -i "$ISO_DIR/boot/grub/efi.img" ::EFI ::EFI/boot 
mcopy -i "$ISO_DIR/boot/grub/efi.img" "$BUILD_DIR/bootx64.efi" ::EFI/boot/bootx64.efi 
mcopy -i "$ISO_DIR/boot/grub/efi.img" "$BUILD_DIR/bootx64.efi" ::EFI/boot/grubx64.efi 

log "Building ISO exactly like v1.0..."
cd "$BUILD_DIR"
xorriso -as mkisofs -R -r -J -joliet-long -l -cache-inodes -iso-level 3 \
    -isohybrid-mbr "$BUILD_DIR/isohdpfx.bin" \
    -partition_offset 16 \
    -A "BrightDash OS" -p "BrightDash" -publisher "BrightDash" -V "BRIGHTDASH" \
    -b isolinux/isolinux.bin \
    -c isolinux/boot.cat \
    -no-emul-boot -boot-load-size 4 -boot-info-table \
    -eltorito-alt-boot \
    -e boot/grub/efi.img \
    -no-emul-boot -isohybrid-gpt-basdat -isohybrid-apm-hfsplus \
    -o "$BUILD_DIR/BrightDashOS-v2.0.iso" \
    "$ISO_DIR" 2>&1

if [ -f "$BUILD_DIR/BrightDashOS-v2.0.iso" ]; then
    sudo cp "$BUILD_DIR/BrightDashOS-v2.0.iso" "$OUTPUT_ISO"
    SIZE=$(du -h "$OUTPUT_ISO" | cut -f1)
    success "SUCCESS! ISO created: $OUTPUT_ISO (Size: $SIZE)"
else
    error "ISO creation failed."
fi
