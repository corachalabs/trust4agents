RUST_VERSION := $(shell awk -F '"' '/^channel = / {print $$2}' rust-toolchain.toml)

.PHONY: setup toolchain format lint test smoke check

setup: toolchain
	cargo fetch --locked
	cargo fmt --version
	cargo clippy --version

# A standalone system compiler can shadow the version selected by rustup.
toolchain:
	@for tool in rustc cargo; do \
		$$tool --version | grep -F "$$tool $(RUST_VERSION) " || { \
			echo "Expected $$tool $(RUST_VERSION) on PATH" >&2; exit 1; \
		}; \
	done

format: toolchain
	cargo fmt --all

lint: toolchain
	cargo fmt --all -- --check
	cargo clippy --frozen --all-targets -- -D warnings

test: toolchain
	cargo test --frozen

smoke: toolchain
	sh tests/install.sh

check: lint test smoke
