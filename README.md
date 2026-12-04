# @tabnas/json5

<!-- tabnas-badges -->
[![npm](https://tabnas.github.io/status/badges/json5-npm.svg)](https://www.npmjs.com/package/@tabnas/json5)
[![CI](https://github.com/tabnas/json5/actions/workflows/ci.yml/badge.svg)](https://github.com/tabnas/json5/actions/workflows/ci.yml)
[![go](https://tabnas.github.io/status/badges/json5-go.svg)](https://pkg.go.dev/github.com/tabnas/json5/go)
[![crates.io](https://tabnas.github.io/status/badges/json5-crate.svg)](https://crates.io/crates/tabnas-json5)
[![tabnas standard](https://tabnas.github.io/status/badges/json5-standard.svg)](https://tabnas.github.io/status/)
<!-- /tabnas-badges -->

A [Tabnas](https://github.com/tabnas/parser) /
[Jsonic](https://github.com/tabnas/jsonic) grammar plugin that parses
[JSON5](https://json5.org): JSON plus comments, unquoted keys, trailing
commas, single quotes, hex / `Infinity` / `NaN` numbers, leading- and
trailing-decimal numbers, explicit `+` signs, and string line
continuations.

Docs, guides, the error reference and the playground: **[tabnas.dev](https://tabnas.dev)**.

All three ports share one grammar file and pass the full official
[`json5/json5-tests`](https://github.com/json5/json5-tests) corpus (all
114 fixtures) in TypeScript, in Go, and in Rust. Passing means both halves: the 83
valid fixtures parse **to the expected value**, checked against the ES5
engine that json5-tests' own README names as the oracle, and the 31
invalid ones are rejected. A supplementary derived probe (every
truncated prefix and every trailing-garbage variant of the corpus that
ES5 itself rejects) confirms no port auto-closes an unterminated
document nor silently ignores text after a complete value.

One documented deviation remains: a literal control character inside a
string literal (a raw tab) is rejected rather than accepted; see
[`ts/doc/concepts.md`](ts/doc/concepts.md#compliance).

## Install

```bash
# TypeScript / JavaScript
npm install @tabnas/parser @tabnas/jsonic @tabnas/json5

# Go
go get github.com/tabnas/json5/go@latest

# Rust
cargo add tabnas-json5
```

The Rust crate (`tabnas-json5`) is published to crates.io as well. It is
enough for `parse`, but it does not put the engine in your scope:
[`rs/README.md`](rs/README.md) says which crates to add when your code
names it.

## Example

**TypeScript**

```js
const { Tabnas } = require('@tabnas/parser')
const { jsonic } = require('@tabnas/jsonic')
const { Json5 } = require('@tabnas/json5')

const j = new Tabnas().use(jsonic).use(Json5)

j.parse('{ a: 1, b: [2, 3,], }')   // => { a: 1, b: [2, 3] }
```

**Go**

```go
import (
	tabnasjsonic "github.com/tabnas/jsonic/go"
	tabnasjson5 "github.com/tabnas/json5/go"
)

j := tabnasjsonic.Make()
j.UseDefaults(tabnasjson5.Json5, tabnasjson5.Defaults())
v, _ := j.Parse(`{ a: 1, b: [2, 3,], }`)
// v: map[string]any{"a": 1.0, "b": []any{2.0, 3.0}}
```

**Rust**

```rust
let value = tabnas_json5::parse("{ a: 1, b: [2, 3,], }")?;
// value.to_string(): {"a":1,"b":[2,3]}
```

## Documentation

Full documentation follows the [Diátaxis](https://diataxis.fr) framework
It is a tutorial to learn from, how-to recipes, a complete reference, and
the concepts behind it.

**TypeScript**: [`ts/doc/`](ts/doc/)

- [Tutorial](ts/doc/tutorial.md) · [How-to guide](ts/doc/guide.md) · [Reference](ts/doc/reference.md) · [Concepts](ts/doc/concepts.md)

**Go**: [`go/doc/`](go/doc/)

- [Tutorial](go/doc/tutorial.md) · [How-to guide](go/doc/guide.md) · [Reference](go/doc/reference.md) · [Concepts](go/doc/concepts.md)

**Rust**: [`rs/README.md`](rs/README.md)

## Grammar

The grammar is defined once in the top-level
[`json5-grammar.jsonic`](json5-grammar.jsonic) and embedded into the
TypeScript ([`ts/src/json5.ts`](ts/src/json5.ts)), Go
([`go/json5.go`](go/json5.go)) and Rust ([`rs/src/lib.rs`](rs/src/lib.rs))
implementations by [`ts/embed-grammar.js`](ts/embed-grammar.js), so the
three ports stay in sync.

As a railroad/syntax diagram, generated from the live grammar with
[`@tabnas/railroad`](https://github.com/tabnas/railroad):

![json5 grammar railroad diagram](ts/doc/grammar.svg)

An ASCII version is in [`ts/doc/grammar.txt`](ts/doc/grammar.txt).

## License

MIT. Copyright (c) 2021-2026 Richard Rodger and other contributors;
see [LICENSE](LICENSE).

The vendored JSON5 test corpus under `test/json5-tests` is redistributed
under the MIT License from the upstream
[json5/json5-tests](https://github.com/json5/json5-tests) project; see
`test/json5-tests/LICENSE.md`.
