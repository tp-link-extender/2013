package main

import (
	"slices"
	"testing"
)

func TestPlaceholders(t *testing.T) {
	cases := []struct {
		name string
		src string
		want []string
	}{
		{"code", "local a = _BASE_URL", []string{"BASE_URL"}},
		{"sorted and unique", "_B _A _B", []string{"A", "B"}},
		{"line comment ignored", "-- _NOPE\nprint(_YES)", []string{"YES"}},
		{"long comment ignored", "--[==[ _NOPE ]==] print(_YES)", []string{"YES"}},
		{"long comment with no equals", "--[[ _NOPE ]] _YES", []string{"YES"}},
		{"unterminated long comment runs to the end", "--[[ _NOPE", nil},
		{"double quoted string counts", `print("_YES")`, []string{"YES"}},
		{"single quoted string counts", `print('_YES')`, []string{"YES"}},
		{"escaped quote stays in the string", `print("a\"_YES")`, []string{"YES"}},
		{"dashes inside a string aren't a comment", `print("--") _YES`, []string{"YES"}},
		{"long string counts", "print([[_YES]])", []string{"YES"}},
		{"long string with equals counts", "print([==[_YES]==])", []string{"YES"}},
		{"lua globals excluded", "_G _VERSION _YES", []string{"YES"}},
		{"lowercase isn't a placeholder", "_yes _Yes", nil},
		{"words that contain placeholders aren't", "FOO_BAR", nil},
		{"digits after the first letter", "_PLACE_2", []string{"PLACE_2"}},
	}

	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			got := placeholders(c.src)
			if !slices.Equal(got, c.want) {
				t.Errorf("placeholders(%q) = %q, want %q", c.src, got, c.want)
			}
		})
	}
}
