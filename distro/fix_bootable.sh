#!/bin/bash
# Rebuild BrightDash OS v2.0 using the v1.0 (isolinux/hybrid) approach
set -e
set -x

WORK="/tmp/brightdash-fix2"
sudo rm -rf "$WORK"
mkdir -p "$WORK/iso"

echo ">>> Extracting current v2.0 ISO <<<"
xorriso -osirrox on -indev /mnt/c/src/project/os/distro/BrightDashOS-v2.0.iso -extract / "$WORK/iso" 2>&1 || true
chmod -R u+w "$WORK/iso"

# Remove the faulty GRUB boot folders
rm -rf "$WORK/iso/boot/grub/i386-pc" || true
rm -rf "$WORK/iso/boot/grub/bios.img" || true
rm -rf "$WORK/iso/boot/grub/boot.cat" || true
rm -rf "$WORK/iso/EFI" || true

echo ">>> Setting up ISOLINUX (BIOS boot) <<<"
mkdir -p "$WORK/iso/isolinux"

if [ -f /usr/lib/ISOLINUX/isolinux.bin ]; then
    cp /usr/lib/ISOLINUX/isolinux.bin "$WORK/iso/isolinux/"
    cp /usr/lib/syslinux/modules/bios/ldlinux.c32 "$WORK/iso/isolinux/"  || true
    cp /usr/lib/syslinux/modules/bios/libcom32.c32 "$WORK/iso/isolinux/"  || true
    cp /usr/lib/syslinux/modules/bios/libutil.c32 "$WORK/iso/isolinux/"  || true
    cp /usr/lib/syslinux/modules/bios/vesamenu.c32 "$WORK/iso/isolinux/"  || true
else
    echo "ERROR: isolinux packages missing on host. Please run: sudo apt-get install isolinux syslinux-common"
    exit 1
fi

cat > "$WORK/iso/isolinux/isolinux.cfg" << 'ISOCFG'
UI vesamenu.c32
TIMEOUT 30
DEFAULT live
MENU TITLE BrightDash OS
LABEL live
  MENU LABEL BrightDash OS (BIOS)
  KERNEL /live/vmlinuz
  APPEND initrd=/live/initrd.img boot=live quiet splash
ISOCFG

echo ">>> Setting up EFI (UEFI boot) <<<"
mkdir -p "$WORK/iso/boot/grub"
cat > "$WORK/iso/boot/grub/grub.cfg" << 'GRUBEOF'
set default=0
set timeout=3
menuentry "BrightDash OS" {
    linux /live/vmlinuz boot=live quiet splash
    initrd /live/initrd.img
}
GRUBEOF

grub-mkstandalone \
    --format=x86_64-efi \
    --output="$WORK/bootx64.efi" \
    --locales="" \
    --fonts="" \
    "boot/grub/grub.cfg=$WORK/iso/boot/grub/grub.cfg" 2>&1

dd if=/dev/zero of="$WORK/iso/boot/grub/efi.img" bs=1M count=10 
mkfs.vfat "$WORK/iso/boot/grub/efi.img" 
mmd -i "$WORK/iso/boot/grub/efi.img" ::EFI ::EFI/BOOT 
mcopy -i "$WORK/iso/boot/grub/efi.img" "$WORK/bootx64.efi" ::EFI/BOOT/BOOTX64.EFI 

# Rufus ve USB kurulumlarında 'amd64 dosyaları eksik' hatasını engellemek için
# EFI klasörünü ISO köküne de ekleyelim (v1 ile aynı yapı)
mkdir -p "$WORK/iso/EFI/BOOT"
cp "$WORK/bootx64.efi" "$WORK/iso/EFI/BOOT/BOOTX64.EFI"

echo ">>> Building hybrid ISO (exactly like v1.0) <<<"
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
    -o "$WORK/BrightDashOS-v2.0-fixed.iso" \
    "$WORK/iso" 2>&1

if [ -f "$WORK/BrightDashOS-v2.0-fixed.iso" ]; then
    sudo cp "$WORK/BrightDashOS-v2.0-fixed.iso" /mnt/c/src/project/os/distro/BrightDashOS-v2.0.iso
    SIZE=$(sudo du -h /mnt/c/src/project/os/distro/BrightDashOS-v2.0.iso | cut -f1)
    echo "=== SUCCESS ==="
    echo "Size: $SIZE"
    echo "Boot: ISOLINUX (BIOS) + GRUB (UEFI) - MATCHING V1.0!"
    echo "=== READY ==="
else
    echo "=== FAILED ==="
fi

sudo rm -rf "$WORK"
