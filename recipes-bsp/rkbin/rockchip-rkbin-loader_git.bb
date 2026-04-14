DESCRIPTION = "Rockchip MiniLoaderAll Image"

require rockchip-rkbin.inc

SOC_FAMILY_UPPER = "${@d.getVar('SOC_FAMILY').upper()}"

do_deploy() {
    # create trust.img
    ${S}/tools/trust_merger RKTRUST/${SOC_FAMILY_UPPER}TRUST.ini
    install -m 644 ${S}/trust.img ${DEPLOYDIR}

    # create loader.img
    ${S}/tools/boot_merger RKBOOT/${SOC_FAMILY_UPPER}MINIALL.ini
    install -m 644 ${S}/${SOC_FAMILY}_spl_loader_*.bin ${DEPLOYDIR}/loader.bin
}