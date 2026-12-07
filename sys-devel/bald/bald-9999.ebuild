# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

LLVM_COMPAT=( 23 )
RUST_MIN_VER="1.97.0"
RUST_NEEDS_LLVM=1

inherit cargo git-r3 llvm-r2

DESCRIPTION="Fast linker for ELF, Mach-O, PE/COFF and WebAssembly"
HOMEPAGE="https://github.com/kevinheavey/bald"
EGIT_REPO_URI="https://github.com/kevinheavey/bald.git"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"
IUSE="debug"

pkg_setup() {
	llvm-r2_pkg_setup
	rust_pkg_setup
}

src_unpack() {
	git-r3_src_unpack
	cd "${S}" || die
	cargo_live_src_unpack
}

src_configure() {
	# The LTO adapter is built against the selected LLVM SDK's libLTO.
	export LLVM_CONFIG="$(get_llvm_prefix)/bin/llvm-config"
	cargo_src_configure --package bald
}

src_install() {
	dobin "$(cargo_target_dir)/bald"
}
