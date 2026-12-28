# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Fast all-in-one JavaScript runtime, bundler, transpiler, and package manager"
HOMEPAGE="https://bun.com/ https://github.com/oven-sh/bun"

BASE_URI="https://github.com/oven-sh/bun/releases/download/bun-v1.5.0"
SRC_URI="
	amd64? (
		cpu_flags_x86_avx2? ( ${BASE_URI}/bun-linux-x64.zip -> ${P}-amd64.zip )
		!cpu_flags_x86_avx2? ( ${BASE_URI}/bun-linux-x64-baseline.zip -> ${P}-amd64-baseline.zip )
	)
	arm64? ( ${BASE_URI}/bun-linux-aarch64.zip -> ${P}-arm64.zip )
"

S="${WORKDIR}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="-* ~amd64 ~arm64"
IUSE="cpu_flags_x86_avx2"

BDEPEND="app-arch/unzip"

QA_PREBUILT="usr/bin/bun"
RESTRICT="strip"

src_install() {
	local dir
	if use amd64; then
		if use cpu_flags_x86_avx2; then
			dir="bun-linux-x64"
		else
			dir="bun-linux-x64-baseline"
		fi
	elif use arm64; then
		dir="bun-linux-aarch64"
	fi

	dobin "${dir}/bun"
	dosym bun /usr/bin/bunx
}
