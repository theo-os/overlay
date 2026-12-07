# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.95.0"

inherit cargo git-r3

DESCRIPTION="Rust reimplementation of the Portage command-line tools (em)"
HOMEPAGE="https://github.com/lu-zero/portage-cli"
EGIT_REPO_URI="https://github.com/lu-zero/portage-cli.git"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"
IUSE="debug"

src_unpack() {
	git-r3_src_unpack
	cd "${S}" || die
	cargo_live_src_unpack
}

src_configure() {
	cargo_src_configure --package portage-cli --features sync-gix,redb,rich
}

src_install() {
	dobin "$(cargo_target_dir)/em"
}
