package main

import (
	"slices"
	"testing"
)

func TestPlaceholders(t *testing.T) {
	cases := []struct {
		name, src string
		want []string
	}{
		{"code", "local a = _BASE_URL", {"BASE_URL"}},
		{"sorted and unique", "_B _A _B", {"A", "B"}},
		{"line comment ignored", "-- _NOPE\nprint(_YES)", {"YES"}},
		{"long comment ignored", "--[==[ _NOPE ]==] print(_YES)", {"YES"}},
		{"long comment with no equals", "--[[ _NOPE ]] _YES", {"YES"}},
		{"unterminated long comment runs to the end", "--[[ _NOPE", nil},
		{"double quoted string counts", `print("_YES")`, {"YES"}},
		{"single quoted string counts", `print('_YES')`, {"YES"}},
		{"escaped quote stays in the string", `print("a\"_YES")`, {"YES"}},
		{"dashes inside a string aren't a comment", `print("--") _YES`, {"YES"}},
		{"long string counts", "print([[_YES]])", {"YES"}},
		{"long string with equals counts", "print([==[_YES]==])", {"YES"}},
		{"lua globals excluded", "_G _VERSION _YES", {"YES"}},
		{"lowercase isn't a placeholder", "_yes _Yes", nil},
		{"words that contain placeholders aren't", "FOO_BAR", nil},
		{"digits after the first letter", "_PLACE_2", {"PLACE_2"}},
	}

	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			if got := placeholders(c.src); !slices.Equal(got, c.want) {
				t.Errorf("placeholders(%q) = %q, want %q", c.src, got, c.want)
			}
		})
	}
}
