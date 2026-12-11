EAPI=8

inherit meson

GHIDRA_NATIVE_PV="0.7.2"

DESCRIPTION="Native Ghidra Decompiler for radare2"
HOMEPAGE="https://github.com/radareorg/r2ghidra"
SRC_URI="
	https://github.com/radareorg/${PN}/archive/refs/tags/${PV}.tar.gz -> ${P}.tar.gz
	https://github.com/radareorg//ghidra-native/archive/refs/tags/${GHIDRA_NATIVE_PV}.tar.gz -> ghidra-native-${GHIDRA_NATIVE_PV}.tar.gz
"

LICENSE="LGPL-3 Apache-2.0"
SLOT="0"
KEYWORDS="~amd64 ~arm64"

DEPEND="
	>=dev-util/radare2-6.2.0:=
	dev-libs/pugixml:=
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-lang/python
	virtual/pkgconfig
"

src_unpack() {
	default
	rmdir "${S}/subprojects/ghidra-native" 2>/dev/null || true
	mv "${WORKDIR}/ghidra-native-${GHIDRA_NATIVE_PV}" "${S}/subprojects/ghidra-native" || die
}

src_configure() {
	meson_src_configure
}
