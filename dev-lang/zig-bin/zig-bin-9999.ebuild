# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="A robust, optimal, and maintainable programming language (nightly binary)"
HOMEPAGE="https://ziglang.org/"

LICENSE="MIT"
SLOT="9999"
KEYWORDS=""
PROPERTIES="live"
RESTRICT="mirror strip"

BDEPEND="
	app-arch/xz-utils
	dev-libs/openssl
	net-misc/curl
"
RDEPEND="
	app-eselect/eselect-zig
"

S="${WORKDIR}"

zig_get_arch() {
	case "${ARCH}" in
		amd64)   echo "x86_64" ;;
		arm64)   echo "aarch64" ;;
		arm)     echo "arm" ;;
		ppc64)   echo "powerpc64le" ;;
		riscv)   echo "riscv64" ;;
		x86)     echo "x86" ;;
		*)       die "Unsupported architecture: ${ARCH}" ;;
	esac
}

src_unpack() {
	local zarch="$(zig_get_arch)"
	local target="${zarch}-linux"
	local index_json="${T}/index.json"

	einfo "Fetching Zig master build metadata for ${target}..."
	curl -fsSL "https://ziglang.org/download/index.json" -o "${index_json}" \
		|| die "Failed to fetch ziglang.org/download/index.json"

	# Extract master.<target>.tarball URL without external JSON deps
	local url
	url=$(python3 -c "
import json, sys
data = json.load(open('${index_json}'))
print(data['master']['${target}']['tarball'])
") || die "Failed to parse master tarball URL for ${target}"

	local filename="${url##*/}"
	einfo "Downloading ${filename}..."
	curl -fL "${url}" -o "${T}/${filename}" || die "Failed to download ${url}"

	tar -xJf "${T}/${filename}" -C "${WORKDIR}" --strip-components=1 \
		|| die "Failed to unpack ${filename}"
}

src_install() {
	local dest="/opt/${P}"

	insinto "${dest}"
	doins -r lib doc

	exeinto "${dest}"
	doexe zig

	# Register with eselect-zig (symlinks /usr/bin/zig -> /opt/zig-bin-9999/zig)
	dosym -r "${dest}/zig" "/usr/bin/zig-bin-${SLOT}"
}

pkg_postinst() {
	eselect zig update ifunset
	elog "Run 'eselect zig set zig-bin-${SLOT}' to activate the nightly binary."
}

pkg_postrm() {
	eselect zig update ifunset
}
