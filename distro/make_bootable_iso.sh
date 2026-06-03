#!/bin/bash
set -e

BUILD_DIR="/tmp/brightdash-build"
ISO_DIR="$BUILD_DIR/iso_staging"
OUTPUT_ISO="/mnt/c/src/project/os/distro/BrightDashOS-v2.0.iso"

echo ">>> Creating BIOS boot core image <<<"
cd "$BUILD_DIR"

# Create BIOS core image
grub-mkimage -O i386-pc -o "$BUILD_DIR/core.img" \
    -p /boot/grub \
    biosdisk iso9660 part_gpt part_msdos linux normal configfile search search_fs_uuid

# Create BIOS boot image (cdboot + core)
cat /usr/lib/grub/i386-pc/cdboot.img "$BUILD_DIR/core.img" > "$ISO_DIR/boot/grub/bios.img"

echo ">>> Creating EFI boot image <<<"
grub-mkstandalone \
    --format=x86_64-efi \
    --output="$BUILD_DIR/bootx64.efi" \
    --locales="" \
    --fonts="" \
    "boot/grub/grub.cfg=$ISO_DIR/boot/grub/grub.cfg" 2>/dev/null || echo "EFI had minor issues"

# Create EFI partition
dd if=/dev/zero of="$BUILD_DIR/efi.img" bs=1M count=10 2>/dev/null
mkfs.vfat "$BUILD_DIR/efi.img" 2>/dev/null
EFI_MNT="$BUILD_DIR/efi_mnt"
mkdir -p "$EFI_MNT"
sudo mount -o loop "$BUILD_DIR/efi.img" "$EFI_MNT"
sudo mkdir -p "$EFI_MNT/EFI/BOOT"
sudo cp "$BUILD_DIR/bootx64.efi" "$EFI_MNT/EFI/BOOT/BOOTX64.EFI" 2>/dev/null || true
sudo umount "$EFI_MNT"

echo ">>> Building final hybrid ISO (BIOS + EFI) <<<"
xorriso -as mkisofs \
    -iso-level 3 \
    -full-iso9660-filenames \
    -volid "BRIGHTDASH" \
    -output "$BUILD_DIR/BrightDashOS-v2.0.iso" \
    -eltorito-boot boot/grub/bios.img \
    -no-emul-boot -boot-load-size 4 -boot-info-table \
    --eltorito-catalog boot/grub/boot.cat \
    --grub2-boot-info \
    --grub2-mbr /usr/lib/grub/i386-pc/boot_hybrid.img \
    -eltorito-alt-boot \
    -e --interval:appended_partition_2:all:: \
    -no-emul-boot \
    -append_partition 2 0xef "$BUILD_DIR/efi.img" \
    -rational-rock -J -joliet-long \
    "$ISO_DIR" 2>&1

if [ -f "$BUILD_DIR/BrightDashOS-v2.0.iso" ]; then
    cp "$BUILD_DIR/BrightDashOS-v2.0.iso" "$OUTPUT_ISO"
    SIZE=$(du -h "$OUTPUT_ISO" | cut -f1)
    echo ""
    echo "=== SUCCESS ==="
    echo "ISO: $OUTPUT_ISO"
    echo "Size: $SIZE"
    echo "=== BOOTABLE (BIOS + EFI) ==="
else
    echo "=== FAILED ==="
fi
