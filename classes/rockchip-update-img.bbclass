# classes/rockchip-update-img.bbclass
#
# Optimized for RK3576 with standard U-Boot 2025.10.
# Features:
# 1. Inherits U-Boot initial environment.
# 2. Automatically extracts DTB name from KERNEL_DEVICETREE.
# 3. Ensures GPT/WIC compatibility with 16MB rootfs offset.

inherit image_types

IMAGE_TYPES += "rockchip-update-img"

# Ensure rootfs is ready and native tools are available
IMAGE_TYPEDEP:rockchip-update-img = "ext4"
do_image_rockchip_update_img[depends] += " \
    u-boot-tools-native:do_populate_sysroot \
    rockchip-rkbin-loader:do_deploy \
    rockchip-rkbin-native:do_populate_sysroot \
    rockchip-tools-native:do_populate_sysroot \
    virtual/bootloader:do_deploy \
"

IMAGE_CMD:rockchip-update-img () {
    cd ${IMGDEPLOYDIR}

    # --- 1. Settings & Paths ---
    LOADER_BIN="${DEPLOY_DIR_IMAGE}/loader.bin"
    UBOOT_ITB="${DEPLOY_DIR_IMAGE}/u-boot.itb"
    ROOTFS_IMG="${IMAGE_LINK_NAME}.ext4"
    INITIAL_ENV="${DEPLOY_DIR_IMAGE}/u-boot-initial-env"

    # --- 2. Extract DTB filename from KERNEL_DEVICETREE ---
    # KERNEL_DEVICETREE usually contains 'rockchip/name.dtb'. 
    # We take the first one and get the basename.
    DTB_CONF_PATH=$(echo ${KERNEL_DEVICETREE} | awk '{print $1}')
    DTB_NAME=$(basename $DTB_CONF_PATH)

    # --- 3. Generate Environment (env.img) ---
    if [ -f "${INITIAL_ENV}" ]; then
        cp "${INITIAL_ENV}" uboot_env.txt
    else
        touch uboot_env.txt
    fi

    # Clean existing bootcmd/bootargs to avoid duplicates
    sed -i '/^bootcmd=/d' uboot_env.txt
    sed -i '/^bootargs=/d' uboot_env.txt

    # Append production boot logic
    # Note: Using triple backslashes to ensure ${var} reaches the final binary
    cat >> uboot_env.txt <<EOF
bootargs=console=ttyS2,1500000 root=/dev/mmcblk0p3 rootwait rw rootfstype=ext4 earlycon
bootcmd=mmc dev 0; ext4load mmc 0:3 \\\${kernel_addr_r} /boot/Image.gz; ext4load mmc 0:3 \\\${fdt_addr_r} /boot/${DTB_NAME}; booti \\\${kernel_addr_r} - \\\${fdt_addr_r}
EOF

    # Generate 32KB env.img (match CONFIG_ENV_SIZE=0x8000)
    mkenvimage -s 0x8000 -p 0x00 -o env.img uboot_env.txt

    # --- 4. Create parameter.txt (GPT & WIC Compatible) ---
    # Layout (Sectors): 
    # uboot:  0xFC0 size @ 0x1000 (Ends at 0x1FC0)
    # venv:   0x40 size  @ 0x1FC0 (Matches 0x3f8000 offset)
    # rootfs: Starts at 0x8000 (16MB offset)
    SOC_UPPER=$(echo ${SOC_FAMILY} | tr '[:lower:]' '[:upper:]')
    cat > parameter.txt <<EOF
FIRMWARE_VER: 1.0
MACHINE_MODEL: ${MACHINE}
MACHINE_ID: 007
MANUFACTURER: ROCKCHIP
MAGIC: 0x5041524D
ATAG: 0x00200800
MACHINE: ${SOC_UPPER#RK}
CHECK_MASK: 0x80
PWR_HLD: 0,0,A,0,1
TYPE: GPT
CMDLINE: mtdparts=rk29xx-nand:0x00000FC0@0x00001000(uboot),0x00000040@0x00001FC0(venv),-@0x00008000(rootfs)
EOF

    # --- 5. Image Assembly ---
    mkdir -p rk_pack
    cp "${LOADER_BIN}" rk_pack/loader.bin
    cp "${UBOOT_ITB}" rk_pack/u-boot.itb
    cp env.img rk_pack/env.img
    cp parameter.txt rk_pack/
    cp "${ROOTFS_IMG}" rk_pack/rootfs.img

    cat > rk_pack/package-file <<EOF
package-file package-file
bootloader  loader.bin
parameter   parameter.txt
uboot       u-boot.itb
venv        env.img
rootfs      rootfs.img
backup      RESERVED
EOF

    cd rk_pack
    afptool -pack ./ ../update_temp.img
    rkImageMaker -RK3576 loader.bin ../update_temp.img ${IMGDEPLOYDIR}/${IMAGE_NAME}.update.img -os_type:linux
    cd ..

    # --- 6. Cleanup ---
    rm -rf rk_pack update_temp.img env.img uboot_env.txt parameter.txt package-file
    ln -sf ${IMAGE_NAME}.update.img ${IMGDEPLOYDIR}/update.img
}
