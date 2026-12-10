// Copyright (c) 2026 Richard Rodger and other contributors, MIT License

package tabnasjson5

// text_ender_test.go — audit P1/P2, pinned in this port's own suite as well
// as in the shared fixture.
//
// A quote used to end a Go text run and did not end a TypeScript one, so
// `{a:b"c}` was unterminated_string here and unexpected there. tabnas
// parser#128 moved Go. test/divergent.tsv carried the disagreement until
// the repair landed and the rows went red; the inputs now live in
// test/spec/strings.tsv so every suite keeps executing them.
//
// They are there with their code, `unexpected`. While parser#128 was in no
// parser release they were a bare ERROR, and this file read the engine and
// said which one it saw, because the engine this module declared still had
// the defect. go.mod now requires a parser release with the repair, and the
// module resolves that release and no other, so `unexpected` is asserted
// outright here too.
//
// ts/test/text-ender.test.ts and rs/tests/text_ender_test.rs are the twins.
// They assert `unexpected` unconditionally as well: neither of those ports
// ever had this defect.

import (
	"strings"
	"testing"
)

// textEnderInputs are the three P1/P2 rows: a quote inside a text run, a
// quote after a value, and a quote inside a bare top-level text run.
var textEnderInputs = []string{`{a:b"c}`, `{a:1"}`, `a"b`}

// TestQuoteDoesNotEndATextRun pins the code all three inputs produce.
//
// `unexpected` is the repair: the quote is an ordinary character in a text
// run, the run is not a string, and the parse fails on the token it really
// is. `unterminated_string` would be the pre-repair engine treating the
// quote as an ender and then looking for a closing quote that is not
// there. Anything but `unexpected`, or the three inputs disagreeing with
// each other, is a regression this pin exists to catch.
func TestQuoteDoesNotEndATextRun(t *testing.T) {
	const (
		repaired = "unexpected"
		before   = "unterminated_string"
	)

	codes := map[string][]string{}
	for _, src := range textEnderInputs {
		code := errorCode(t, src)
		codes[code] = append(codes[code], src)
	}

	if 1 != len(codes) {
		t.Fatalf("the three P1/P2 inputs no longer agree with each other: %v", codes)
	}

	var code string
	for c := range codes {
		code = c
	}

	switch code {
	case repaired:
		// The repair holds: a quote does not end a text run.
	case before:
		t.Errorf("the three P1/P2 inputs all report %s where TypeScript and "+
			"Rust report %s: a quote ends a Go text run again, the defect "+
			"parser#128 removed", before, repaired)
	default:
		t.Errorf("the three P1/P2 inputs all report %q, which is neither the "+
			"repaired %q nor the pre-repair %q", code, repaired, before)
	}
}

// errorCode parses src and returns the error's code. A parse that SUCCEEDS
// is a failure: every one of these inputs is invalid JSON5 under both
// readings of the quote.
func errorCode(t *testing.T, src string) string {
	t.Helper()

	got := outcome(src)
	if !strings.HasPrefix(got, "ERROR:") {
		t.Fatalf("%q was accepted, producing %s; it is invalid JSON5 whether "+
			"or not a quote ends a text run", src, got)
	}

	code := strings.TrimPrefix(got, "ERROR:")
	if at := strings.LastIndex(code, "@"); 0 <= at {
		code = code[:at]
	}
	return code
}
