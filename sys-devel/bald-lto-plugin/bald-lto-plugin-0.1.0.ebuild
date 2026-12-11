# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

LLVM_COMPAT=( {23..24} )
inherit llvm-r2 toolchain-funcs flag-o-matic

DESCRIPTION="Custom ELF ld-plugin LTO adapter for the Bald linker"
HOMEPAGE="https://github.com"
S="${WORKDIR}"

LICENSE="Apache-2.0-with-LLVM-exceptions"
SLOT="0"
KEYWORDS="~amd64 ~arm64 ~riscv"

DEPEND="
	$(llvm_gen_dep '
		llvm-core/llvm:${LLVM_SLOT}=
	')
"
RDEPEND="${DEPEND}"

src_unpack() {
	cp "${FILESDIR}/bald_lto_plugin.cpp" "${S}/" || die
}

src_compile() {
	filter-lto

	local llvm_prefix=$(get_llvm_prefix)
	local llvm_config="${llvm_prefix}/bin/llvm-config"

	local cxxflags=(
		${CXXFLAGS}
		-fPIC
		-fvisibility=hidden
		$("${llvm_config}" --cxxflags)
	)
	local ldflags=(
		${LDFLAGS}
		-shared
		$("${llvm_config}" --ldflags)
	)
	local libs=(
		$("${llvm_config}" --libs lto all-targets)
		$("${llvm_config}" --system-libs)
	)

	tc-export CXX
	einfo "Compiling bald_lto_plugin.cpp against LLVM ${LLVM_SLOT}..."
	"${CXX}" "${cxxflags[@]}" "${S}/bald_lto_plugin.cpp" \
		"${ldflags[@]}" "${libs[@]}" \
		-o "${S}/libbald_lto_plugin.so" || die
}

src_install() {
	dolib.so "${S}/libbald_lto_plugin.so"
}

