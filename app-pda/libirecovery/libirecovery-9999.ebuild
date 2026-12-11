# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools git-r3 udev

DESCRIPTION="Library and utility to talk to iBoot/iBSS via USB"
HOMEPAGE="https://libimobiledevice.org/ https://github.com/libimobiledevice/libirecovery"
EGIT_REPO_URI="https://github.com/libimobiledevice/libirecovery.git"

LICENSE="LGPL-2.1+"
SLOT="0/5"
KEYWORDS="~amd64"
IUSE="readline udev"

# Minimum versions mirror the PKG_CHECK_MODULES requirements in configure.ac.
DEPEND="
	>=app-pda/libimobiledevice-glue-1.2.0:=
	virtual/libusb:1=
	readline? ( sys-libs/readline:= )
"
RDEPEND="${DEPEND}
	udev? ( virtual/udev )
"
# autotools/git-r3/udev each overwrite BDEPEND, so append to what survives.
BDEPEND+=" ${AUTOTOOLS_DEPEND} virtual/pkgconfig"

src_prepare() {
	default
	# configure.ac derives PACKAGE_VERSION via git-version-gen, which
	# needs .tarball-version in a tag-less git-r3 checkout.
	echo "${PV}" > "${S}"/.tarball-version || die
	eautoreconf
}

src_configure() {
	# Readline support is auto-detected from its header.
	use readline || export ac_cv_header_readline_readline_h=no
	local myeconfargs=(
		--disable-static
		$(use_with udev)
	)
	use udev && myeconfargs+=( --with-udevrulesdir="$(get_udevdir)"/rules.d )
	econf "${myeconfargs[@]}"
}

src_install() {
	default
	find "${ED}" -name '*.la' -type f -delete || die
}

pkg_postinst() {
	if use udev; then
		udev_reload
	fi
}

pkg_postrm() {
	if use udev; then
		udev_reload
	fi
}
