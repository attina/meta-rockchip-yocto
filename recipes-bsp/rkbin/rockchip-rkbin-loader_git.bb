DESCRIPTION = "Rockchip MiniLoaderAll Image"
LICENSE = "Proprietary"
LIC_FILES_CHKSUM = "file://LICENSE;md5=11e3673115959bf596feaaa6ea7ce9a5"

SRC_URI = "git://github.com/rockchip-linux/rkbin;protocol=https;branch=master"
SRCREV = "74213af1e952c4683d2e35952507133b61394862"

inherit deploy

S = "${WORKDIR}/git"

COMPATIBLE_MACHINE = "^$"
COMPATIBLE_MACHINE:rk3576 = "rk3576"

PACKAGE_ARCH = "${MACHINE_ARCH}"

do_compile[noexec] = "1"
do_install[noexec] = "1"

SOC_FAMILY_UPPER = "${@d.getVar('SOC_FAMILY').upper()}"

do_deploy() {
    # create trust.img
    ${S}/tools/trust_merger RKTRUST/${SOC_FAMILY_UPPER}TRUST.ini
    install -m 644 ${S}/trust.img ${DEPLOYDIR}

    # create loader.img
    ${S}/tools/boot_merger RKBOOT/${SOC_FAMILY_UPPER}MINIALL.ini
    install -m 644 ${S}/${SOC_FAMILY}_spl_loader_*.bin ${DEPLOYDIR}/loader.bin
}

addtask deploy after do_install
