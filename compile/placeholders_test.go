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
		{
			name: "code",
			src: "local a = _BASE_URL",
			want: {"BASE_URL"},
		},
		{
			name: "sorted and unique",
			src: "_B _A _B",
			want: {"A", "B"},
		},
		{
			name: "line comment ignored",
			src: "-- _NOPE\nprint(_YES)",
			want: {"YES"},
		},
		{
			name: "long comment ignored",
			src: "--[==[ _NOPE ]==] print(_YES)",
			want: {"YES"},
		},
		{
			name: "long comment with no equals",
			src: "--[[ _NOPE ]] _YES",
			want: {"YES"},
		},
		{
			name: "unterminated long comment runs to the end",
			src: "--[[ _NOPE",
			want: nil,
		},
		{
			name: "double quoted string counts",
			src: `print("_YES")`,
			want: {"YES"},
		},
		{
			name: "single quoted string counts",
			src: "print('_YES')",
			want: {"YES"},
		},
		{
			name: "escaped quote stays in the string",
			src: `print("a\"_YES")`,
			want: {"YES"},
		},
		{
			name: "dashes inside a string aren't a comment",
			src: `print("--") _YES`,
			want: {"YES"},
		},
		{
			name: "long string counts",
			src: "print([[_YES]])",
			want: {"YES"},
		},
		{
			name: "long string with equals counts",
			src: "print([==[_YES]==])",
			want: {"YES"},
		},
		{
			name: "lua globals excluded",
			src: "_G _VERSION _YES",
			want: {"YES"},
		},
		{
			name: "lowercase isn't a placeholder",
			src: "_yes _Yes",
			want: nil,
		},
		{
			name: "words that contain placeholders aren't",
			src: "FOO_BAR",
			want: nil,
		},
		{
			name: "digits after the first letter",
			src: "_PLACE_2",
			want: {"PLACE_2"},
		},
	}

	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			if got := placeholders(c.src); !slices.Equal(got, c.want) {
				t.Errorf("placeholders(%q) = %q, want %q", c.src, got, c.want)
			}
		})
	}
}
