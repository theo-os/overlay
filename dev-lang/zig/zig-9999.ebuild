# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit git-r3 multilib

DESCRIPTION="A robust, optimal, and maintainable programming language"
HOMEPAGE="https://ziglang.org"
EGIT_REPO_URI="https://github.com/theoparis/zig"

LICENSE="MIT"
SLOT="9999"
KEYWORDS=""
IUSE="+llvm"

BDEPEND="
	dev-lang/zig-bin:9999
"
DEPEND="
	llvm? (
		llvm-core/llvm:=
		llvm-core/clang:=
		llvm-core/lld:=
	)
"
RDEPEND="
	${DEPEND}
	!app-eselect/eselect-zig
"

src_compile() {
	export ZIG_GLOBAL_CACHE_DIR="${T}/zig-cache"
	export ZIG_LOCAL_CACHE_DIR="${T}/zig-local-cache"

	local myzigargs=(
		--prefix "${ED}/usr"
		-Doptimize=ReleaseFast
		-Dno-langref
	)

	if use llvm; then
		local llvm_prefix llvm_libdir llvm_libs
		llvm_prefix="$(llvm-config --prefix)" || die
		llvm_libdir="$(llvm-config --libdir)" || die
		llvm_libs="$(llvm-config --link-shared --libs)" || die

		local sys_libcxx="stdc++"
		if [[ "$(llvm-config --cxxflags) $(llvm-config --system-libs)" == *libc++* || "${llvm_libs}" == *libcxx* ]]; then
			sys_libcxx="c++"
		fi

		local lld_libs=()
		for lib in "${llvm_libdir}"/liblld*; do
			[[ -e "${lib}" ]] || continue
			local base="${lib##*/lib}"
			lld_libs+=("-l${base%%.*}")
		done
		local lld_joined
		lld_joined="$(IFS=';'; echo "${lld_libs[*]}")"

		mkdir -p "${T}/zigcpp" || die
		cat <<-EOF > "${T}/config.h" || die
		#define ZIG_CMAKE_BINARY_DIR "${T}"
		#define ZIG_CMAKE_PREFIX_PATH "${llvm_prefix}"
		#define ZIG_CMAKE_STATIC_LIBRARY_PREFIX "lib"
		#define ZIG_CMAKE_STATIC_LIBRARY_SUFFIX ".a"
		#define ZIG_CXX_COMPILER "${CXX:-c++}"
		#define ZIG_CXX_COMPILER_ARG1 ""
		#define ZIG_LLD_INCLUDE_PATH "${llvm_prefix}/include"
		#define ZIG_LLD_LIBRARIES "${lld_joined}"
		#define ZIG_CLANG_LIBRARIES "-lclang-cpp"
		#define ZIG_LLVM_LIBRARIES "${llvm_libs}"
		#define ZIG_DIA_GUIDS_LIB ""
		#define ZIG_LLVM_INCLUDE_PATH "${llvm_prefix}/include"
		#define ZIG_LLVM_LIB_PATH "${llvm_libdir}"
		#define ZIG_SYSTEM_LIBCXX "${sys_libcxx}"
		#define ZIG_LLVM_LINK_MODE "shared"
		EOF

		local cpp_objs=()
		local llvm_cxxflags
		llvm_cxxflags="$(llvm-config --cxxflags)" || die

		for src in "${S}"/src/zig_*.cpp; do
			local obj="${T}/zigcpp/$(basename "${src%.cpp}.o")"
			${CXX:-c++} -c "${src}" -o "${obj}" \
				${CXXFLAGS} \
				${llvm_cxxflags} \
				-I"${S}/src" \
				-I"${T}" \
				-I"${llvm_prefix}/include" \
				-fno-rtti -fno-exceptions \
				|| die
			cpp_objs+=("${obj}")
		done

		${AR:-ar} rcs "${T}/zigcpp/libzigcpp.a" "${cpp_objs[@]}" || die

		myzigargs+=(
			--search-prefix "${llvm_prefix}"
			-Dconfig_h="${T}/config.h"
			-Denable-llvm
			-Dstatic-llvm=false
			-Duse-zig-libcxx=false
		)
	else
		myzigargs+=(
			-Denable-llvm=false
		)
	fi

	/opt/zig-bin-9999/zig build "${myzigargs[@]}" || die
}


src_install() {
	export ZIG_GLOBAL_CACHE_DIR="${T}/zig-cache"
	export ZIG_LOCAL_CACHE_DIR="${T}/zig-local-cache"

	/opt/zig-bin-9999/zig build install --prefix "${ED}/usr" "${ZIG_BUILD_ARGS[@]}" || die

	if [[ -d "${ED}/usr/doc" ]]; then
		dodir "/usr/share/doc/${PF}"
		mv "${ED}/usr/doc/"* "${ED}/usr/share/doc/${PF}/" || die
		rmdir "${ED}/usr/doc" || die
	fi
}
