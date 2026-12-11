# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aead-0.5.2
	aho-corasick-1.1.4
	allocator-api2-0.2.21
	android_system_properties-0.1.5
	anstream-0.6.21
	anstyle-1.0.14
	anstyle-parse-0.2.7
	anstyle-query-1.1.5
	anstyle-wincon-3.0.11
	async-recursion-1.1.1
	autocfg-1.5.1
	base64-0.22.1
	bincode-1.3.3
	bindgen-0.72.1
	bitflags-2.13.0
	block-buffer-0.10.4
	bumpalo-3.20.3
	bytes-1.12.0
	cassowary-0.3.0
	castaway-0.2.4
	cc-1.2.64
	cexpr-0.6.0
	cfg-if-1.0.4
	chacha20-0.9.1
	chacha20-0.10.2
	chacha20poly1305-0.10.1
	chrono-0.4.45
	cipher-0.4.4
	clang-sys-1.8.1
	clap-4.5.39
	clap_builder-4.5.39
	clap_complete-4.5.55
	clap_derive-4.5.32
	clap_lex-0.7.7
	colorchoice-1.0.5
	compact_str-0.8.2
	compact_str-0.9.1
	core-foundation-sys-0.8.7
	core-models-0.0.7
	cpufeatures-0.2.17
	cpufeatures-0.3.0
	crabgrind-0.2.6
	crossterm-0.29.0
	crossterm_winapi-0.9.1
	crypto-common-0.1.7
	curve25519-dalek-4.1.3
	curve25519-dalek-derive-0.1.1
	darling-0.23.0
	darling_core-0.23.0
	darling_macro-0.23.0
	digest-0.10.7
	document-features-0.2.12
	either-1.16.0
	embed-manifest-1.4.0
	equivalent-1.0.2
	errno-0.3.14
	fiat-crypto-0.2.9
	find-msvc-tools-0.1.9
	foldhash-0.1.5
	foldhash-0.2.0
	futures-core-0.3.32
	futures-task-0.3.32
	futures-util-0.3.32
	generic-array-0.14.7
	getrandom-0.2.17
	getrandom-0.3.4
	getrandom-0.4.3
	glob-0.3.3
	hashbrown-0.15.5
	hashbrown-0.17.1
	hax-lib-0.3.7
	hax-lib-macros-0.3.7
	hax-lib-macros-types-0.3.7
	heck-0.5.0
	hex-literal-0.4.1
	hkdf-0.12.4
	hmac-0.12.1
	httparse-1.10.1
	iana-time-zone-0.1.65
	iana-time-zone-haiku-0.1.2
	ident_case-1.0.1
	indexmap-2.14.0
	indoc-2.0.7
	inout-0.1.4
	instability-0.3.12
	is_terminal_polyfill-1.70.2
	itertools-0.13.0
	itertools-0.14.0
	itoa-1.0.18
	js-sys-0.3.100
	kasuari-0.4.13
	libc-0.2.186
	libcrux-intrinsics-0.0.8
	libcrux-ml-kem-0.0.10
	libcrux-platform-0.0.3
	libcrux-secrets-0.0.6
	libcrux-sha3-0.0.10
	libcrux-traits-0.0.8
	libloading-0.8.9
	line-clipping-0.3.8
	linux-raw-sys-0.12.1
	litrs-1.0.0
	lock_api-0.4.14
	log-0.4.32
	lru-0.12.5
	lru-0.18.5
	memchr-2.8.2
	minimal-lexical-0.2.1
	mio-1.2.1
	nom-7.1.3
	num-bigint-0.4.6
	num-integer-0.1.46
	num-traits-0.2.19
	once_cell-1.21.4
	once_cell_polyfill-1.70.2
	opaque-debug-0.3.1
	parking_lot-0.12.5
	parking_lot_core-0.9.12
	paste-1.0.15
	pastey-0.2.3
	pin-project-lite-0.2.17
	pkg-config-0.3.33
	poly1305-0.8.0
	portable-atomic-1.15.0
	prettyplease-0.2.37
	proc-macro-error-attr2-2.0.0
	proc-macro-error2-2.0.1
	proc-macro2-1.0.106
	qrcode-0.14.1
	quote-1.0.45
	r-efi-5.3.0
	r-efi-6.0.0
	rand-0.10.1
	rand_core-0.6.4
	rand_core-0.10.1
	ratatui-0.29.0
	ratatui-0.30.2
	ratatui-core-0.1.2
	ratatui-widgets-0.3.2
	redox_syscall-0.5.18
	regex-1.12.4
	regex-automata-0.4.14
	regex-syntax-0.8.11
	rustc-hash-2.1.3
	rustc_version-0.4.1
	rustix-1.1.6
	rustversion-1.0.22
	ryu-1.0.23
	scopeguard-1.2.0
	semver-1.0.28
	serde-1.0.228
	serde_core-1.0.228
	serde_derive-1.0.228
	serde_json-1.0.150
	serde_spanned-0.6.9
	sha1-0.10.6
	sha2-0.10.9
	shlex-1.3.0
	shlex-2.0.1
	signal-hook-0.3.18
	signal-hook-mio-0.2.5
	signal-hook-registry-1.4.8
	slab-0.4.12
	smallvec-1.15.2
	socket2-0.6.4
	static_assertions-1.1.0
	strsim-0.11.1
	strum-0.26.3
	strum-0.28.0
	strum_macros-0.26.4
	strum_macros-0.28.0
	subtle-2.6.1
	syn-2.0.118
	thiserror-2.0.18
	thiserror-impl-2.0.18
	tokio-1.53.3
	tokio-macros-2.7.0
	toml-0.8.23
	toml_datetime-0.6.11
	toml_edit-0.22.27
	toml_write-0.1.2
	tracing-0.1.44
	tracing-attributes-0.1.31
	tracing-core-0.1.36
	typenum-1.20.1
	unicode-ident-1.0.24
	unicode-segmentation-1.13.3
	unicode-truncate-1.1.0
	unicode-truncate-2.0.1
	unicode-width-0.1.14
	unicode-width-0.2.0
	universal-hash-0.5.1
	utf8parse-0.2.2
	uuid-1.23.3
	version_check-0.9.5
	wasi-0.11.1+wasi-snapshot-preview1
	wasip2-1.0.4+wasi-0.2.12
	wasm-bindgen-0.2.123
	wasm-bindgen-macro-0.2.123
	wasm-bindgen-macro-support-0.2.123
	wasm-bindgen-shared-0.2.123
	winapi-0.3.9
	winapi-i686-pc-windows-gnu-0.4.0
	winapi-x86_64-pc-windows-gnu-0.4.0
	windows-core-0.62.2
	windows-implement-0.60.2
	windows-interface-0.59.3
	windows-link-0.2.1
	windows-result-0.4.1
	windows-strings-0.5.1
	windows-sys-0.61.2
	winnow-0.7.15
	wit-bindgen-0.57.1
	x25519-dalek-2.0.1
	zeroize-1.9.0
	zeroize_derive-1.5.0
	zmij-1.0.21
"

inherit cargo shell-completion

# rust-toolchain.toml pins 1.96.1; MSRV in Cargo.toml is 1.88.
RUST_MIN_VER="1.96.1"

DESCRIPTION="Async terminal multiplexer with a tmux-compatible CLI, daemon runtime and Rust SDK"
HOMEPAGE="https://github.com/Helvesec/rmux https://rmux.io"

SRC_URI="
	https://github.com/Helvesec/rmux/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	${CARGO_CRATE_URIS}
"
S="${WORKDIR}/${P}"

LICENSE="MIT Apache-2.0"
SLOT="0"
KEYWORDS="~amd64 ~arm64"

# kitty-keyboard is opt-in upstream: the default build does not negotiate
# Kitty keyboard enhancements. Web Share is in the default feature set.
IUSE="kitty-keyboard"

# Upstream's test suite needs dev-dependencies that are not part of the
# locked release build (and a full terminal matrix).
RESTRICT="test"

src_unpack() {
	cargo_src_unpack

	# The toolchain pin (and its wasm32 target) is for upstream's reproducible
	# builds; Gentoo supplies its own rustc.
	rm -f "${S}/rust-toolchain.toml"
}

src_configure() {
	# Upstream's release profile uses fat LTO with codegen-units=1, use the system options in make.conf
	export CARGO_PROFILE_RELEASE_LTO=off

	local myfeatures=(
		$(usev kitty-keyboard)
	)
	cargo_src_configure --bin rmux --bin rmux-daemon
}

src_compile() {
	cargo_src_compile

	# Completion scripts come from the repository's xtask generator, which
	# shares the CLI surface with the rmux binary itself.
	cargo_env "${CARGO}" run --offline --locked -p xtask -- \
		generate-completions --output-dir "${T}/completion" || die
}

src_install() {
	dobin "$(cargo_target_dir)/rmux"
	dobin "$(cargo_target_dir)/rmux-daemon"

	doman docs/man/rmux.1
	einstalldocs

	newbashcomp "${T}"/completion/rmux.bash rmux
	newzshcomp "${T}"/completion/_rmux _rmux
	newfishcomp "${T}"/completion/rmux.fish rmux.fish
}
