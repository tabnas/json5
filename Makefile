# Build, test and publish the TypeScript (ts/), Go (go/) and Rust (rs/)
# implementations. ts/ is canonical; go/ and rs/ track it.
#
# Every port builds against the published @tabnas releases (npm, the Go
# proxy, crates.io), at the versions the manifests and lockfiles name.
# admin/scripts/link.sh can point TypeScript and Go at local checkouts for
# local work (node_modules symlinks + a go.work one level up); never
# commit that wiring.

.PHONY: all build test clean build-ts build-go build-rs test-ts test-go test-rs \
        clean-ts clean-go clean-rs publish-ts publish-go version-rs tags-go reset \
        gen-suite-expected check-suite-expected \
        prose prose-counts

all: build test

build: build-ts build-go build-rs

test: test-ts test-go test-rs

clean: clean-ts clean-go clean-rs

# --- TypeScript (package in ts/) ---
build-ts:
	cd ts && npm run build

test-ts:
	cd ts && npm test

clean-ts:
	rm -rf ts/dist ts/dist-test

# Publish the TypeScript package at its current package.json version.
publish-ts: test-ts
	cd ts && npm publish --access public

# --- Go (module in go/) ---
build-go:
	cd go && go build ./...

# `go test` has no pretest hook (the TS side uses npm's), so verify the
# generated conformance oracle against the vendored corpus here too. Both
# suites FAIL LOUDLY if the corpus or the oracle is missing — never skip.
test-go: check-suite-expected
	# -count=1: the shared test/spec fixtures live outside the Go module, so
	# `go test` will happily serve a CACHED pass after they change.
	cd go && go test -count=1 -v ./...

# Regenerate / verify test/json5-tests-expected.json from test/json5-tests.
gen-suite-expected:
	node scripts/gen-json5-expected.js

check-suite-expected:
	node scripts/gen-json5-expected.js --check

clean-go:
	cd go && go clean

# Publish the Go module: make publish-go V=x.y.z
# Injects V into the Go `VERSION` const, commits, tags go/vX.Y.Z, and
# (when gh is available) creates a GitHub release.
publish-go: test-go
	@test -n "$(V)" || (echo "Usage: make publish-go V=x.y.z" && exit 1)
	sed -i.bak 's/^const VERSION = ".*"/const VERSION = "$(V)"/' go/json5.go
	rm -f go/json5.go.bak
	git add go/json5.go
	git commit -m "go: v$(V)"
	git tag go/v$(V)
	git push origin main go/v$(V)
	@command -v gh >/dev/null 2>&1 && gh release create go/v$(V) --title "go/v$(V)" --notes "Go module release v$(V)" || true

# --- Rust (crate in rs/) ---
build-rs:
	cd rs && cargo build --all-targets

# The doctests are run separately: `--all-targets` excludes them, and the
# README's examples are doctests of the crate.
test-rs:
	cd rs && cargo test --all-targets && cargo test --doc
	cd rs && cargo clippy --all-targets --all-features -- -D warnings

clean-rs:
	cd rs && cargo clean

# Set the Rust crate version: make version-rs V=x.y.z
#
# Bumps BOTH Rust version sites, plus the crate's own entry in
# rs/Cargo.lock, which rs/tests/version_test.rs holds to
# ts/package.json. A release that bumps the TS and Go sites and forgets
# these fails that test.
#
# Unlike publish-go it neither commits nor tags, and it publishes nothing:
# release.yml's crates job publishes tabnas-json5 to crates.io from the
# release tag, after crates-release.yml rewrites the manifest's path
# dependencies as crates.io requirements. Here only the constants need to
# stay in step.
version-rs:
	@test -n "$(V)" || (echo "Usage: make version-rs V=x.y.z" && exit 1)
	sed -i.bak 's/^version = ".*"/version = "$(V)"/' rs/Cargo.toml
	sed -i.bak 's/^pub const VERSION: &str = ".*";/pub const VERSION: \&str = "$(V)";/' rs/src/lib.rs
	rm -f rs/Cargo.toml.bak rs/src/lib.rs.bak
	cd rs && cargo metadata --format-version 1 --offline >/dev/null

# List published Go module tags, newest first.
tags-go:
	git tag -l 'go/v*' --sort=-version:refname

reset:
	cd ts && npm run reset
	cd go && go clean -cache && go build ./... && go test -v ./...

# The prose gate (see docs/STYLE-GUIDE.md). Vale over the reader-facing
# pages, at the levels set in .vale.ini, on the same file list
# ts/test/docs.test.js reads. Requires `vale` on PATH and one
# `vale sync`. Warnings are advisory, errors fail.
prose:
	vale --minAlertLevel=error $$(node ts/scripts/gated-docs.cjs)
	node ts/scripts/vale-counts.cjs

# Re-measure what .vale.ini and the style guide record, after
# a change to the pages or to the rules moves the numbers.
prose-counts:
	node ts/scripts/vale-counts.cjs --write
