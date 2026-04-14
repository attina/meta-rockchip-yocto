SUMMARY = "Prebuilt Rockchip image packaging tools"
LICENSE = "CLOSED"

SRC_URI = " \
    file://afptool \
    file://rkImageMaker \
"

S = "${UNPACKDIR}"

inherit native

# Disable QA checks for prebuilt binaries
INSANE_SKIP:${PN} = "already-stripped ldflags"
INHIBIT_PACKAGE_STRIP = "1"
INHIBIT_SYSROOT_STRIP = "1"

do_install() {
    install -d "${D}${bindir}"
    install -m 0755 "${S}/afptool" "${D}${bindir}"
    install -m 0755 "${S}/rkImageMaker" "${D}${bindir}"
}