# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.99.0"

inherit cargo git-r3

# Live ebuild tracking https://github.com/tontinton/maki/pull/1923
# ("fix(providers): replay a provider's encrypted reasoning verbatim"),
# via its branch on lu-zero's fork. EGIT_BRANCH rather than EGIT_COMMIT
# so new pushes to the PR are picked up on update; pin EGIT_COMMIT here
# if a fixed revision is wanted instead.
DESCRIPTION="AI coding agent. Native Rust TUI. Immediate startup, 60 FPS, low memory"
HOMEPAGE="https://github.com/tontinton/maki"
EGIT_REPO_URI="https://github.com/lu-zero/maki.git"
EGIT_BRANCH="fix/subq-encrypted-reasoning"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"
IUSE="debug"

# dev-libs/wayland is dlopen'ed by wl-clipboard-rs (via arboard) for
# clipboard support on Wayland; dev-vcs/git is shelled out to for repo
# detection. Rust itself comes in via RUST_MIN_VER/cargo eclass.
RDEPEND="
	dev-libs/wayland
	dev-vcs/git
"

# aws-lc-sys (rustls) builds via cmake; wayland-sys locates libwayland
# via pkg-config; maki-providers' build script runs git rev-parse.
BDEPEND="
	dev-build/cmake
	dev-lang/perl
	virtual/pkgconfig
"

src_unpack() {
	git-r3_src_unpack
	cd "${S}" || die
	cargo_live_src_unpack
}

src_configure() {
	# --frozen: Cargo.lock pins two git dependencies (crossterm, syntect);
	# keep the build on the vendored lockfile instead of re-resolving.
	cargo_src_configure --package maki --frozen
}

src_compile() {
	# Disable maki's self-update/rollback/startup version check, per
	# maki-storage/src/version.rs ("in distro packages").
	export MAKI_DISABLE_UPDATE=1
	cargo_src_compile
}

src_install() {
	dobin "$(cargo_target_dir)/maki"
	einstalldocs
}
