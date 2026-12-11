# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools git-r3

DESCRIPTION="Restore/upgrade firmware of iOS devices"
HOMEPAGE="https://libimobiledevice.org/"
EGIT_REPO_URI="https://github.com/libimobiledevice/idevicerestore.git"

# Source headers grant LGPL-2.1 or later; top-level COPYING is the LGPLv3 text.
LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="~amd64"

# Minimum versions mirror the PKG_CHECK_MODULES requirements in configure.ac.
DEPEND="
	>=app-pda/libimobiledevice-1.4.0:=
	>=app-pda/libimobiledevice-glue-1.3.0:=
	>=app-pda/libirecovery-1.3.0:=
	>=app-pda/libplist-2.6.0:=
	>=app-pda/libtatsu-1.0.4:=
	>=app-pda/libusbmuxd-2.0.2:=
	>=dev-libs/libzip-1.0:=
	>=net-misc/curl-7.0
	sys-libs/zlib
"
RDEPEND="${DEPEND}
	app-pda/usbmuxd
"
# git-r3 (inherited last) overwrites the autotools BDEPEND, so add it back.
BDEPEND+=" ${AUTOTOOLS_DEPEND} virtual/pkgconfig"

src_prepare() {
	default
	# configure.ac derives PACKAGE_VERSION via git-version-gen, which
	# needs .tarball-version in a tag-less git-r3 checkout.
	echo "${PV}" > "${S}"/.tarball-version || die
	eautoreconf
}
