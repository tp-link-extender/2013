package main

import (
	"regexp"
	"slices"
)

var (
	// placeholder matches the words the Site replaces with values: _NAME in upper case, as buildLoadscript does
	placeholder = regexp.MustCompile(`^_([A-Z][A-Z0-9_]*)$`)

	// luaGlobals look like placeholders but are Lua's own globals, which the Site leaves alone
	luaGlobals = []string{"G", "VERSION"}
)

func hasPrefixAt(src string, i int, prefix string) bool {
	return len(src)-i >= len(prefix) && src[i:i+len(prefix)] == prefix
}

// indexOfClosing returns the index after the closing bracket for the given level, searching from i, or -1 if there isn't one
func indexOfClosing(src string, i int, level string) int {
	closing := "]" + level + "]"

	for j := i; j+len(closing) <= len(src); j++ {
		if src[j:j+len(closing)] == closing {
			return j + len(closing)
		}
	}

	return -1
}

func isWordByte(b byte) bool {
	return b == '_' || b >= '0' && b <= '9' || b >= 'a' && b <= 'z' || b >= 'A' && b <= 'Z'
}

// longBracketAt reports whether a long bracket such as [[ or [==[ opens at i, and the equals signs it uses
func longBracketAt(src string, i int) (string, bool) {
	if i >= len(src) || src[i] != '[' {
		return "", false
	}

	j := i + 1

	for j < len(src) && src[j] == '=' {
		j++
	}

	if j < len(src) && src[j] == '[' {
		return src[i+1 : j], true
	}

	return "", false
}

func isLongOpen(src string, i int) bool {
	_, ok := longBracketAt(src, i)

	return ok
}

// scanLong reads a long string opening at i, recording the placeholders in it, and returns the index after it
func scanLong(src string, i int, record func(string)) int {
	level, _ := longBracketAt(src, i)
	closing := "]" + level + "]"
	i += len(level) + 2

	for i < len(src) {
		switch {
		case hasPrefixAt(src, i, closing):
			return i + len(closing)
		case isWordByte(src[i]):
			start := i

			for i < len(src) && isWordByte(src[i]) {
				i++
			}

			record(src[start:i])
		default:
			i++
		}
	}

	return len(src)
}

// scanQuoted reads a short string from its opening quote at i, recording the placeholders in it, and returns the index after it
func scanQuoted(src string, i int, record func(string)) int {
	quote := src[i]
	i++

	for i < len(src) {
		switch {
		case src[i] == '\\':
			i += 2
		case src[i] == quote || src[i] == '\n':
			return i + 1
		case isWordByte(src[i]):
			start := i

			for i < len(src) && isWordByte(src[i]) {
				i++
			}

			record(src[start:i])
		default:
			i++
		}
	}

	return len(src)
}

// skipComment returns the index just after the comment whose body starts at i. Long comments open with [[ or [==[.
func skipComment(src string, i int) int {
	if level, ok := longBracketAt(src, i); ok {
		end := indexOfClosing(src, i+len(level)+2, level)
		if end < 0 {
			return len(src)
		}

		return end
	}

	for i < len(src) && src[i] != '\n' {
		i++
	}

	return i
}

// placeholders returns the names, without their underscore, of the placeholders a loadscript needs a value for.
// Placeholders in comments are left alone by the Site, so they aren't counted. Those in strings are, as the Site replaces them, and so are Lua's own globals excluded.
func placeholders(src string) []string {
	var names []string

	record := func(word string) {
		if m := placeholder.FindStringSubmatch(word); m != nil && !slices.Contains(luaGlobals, m[1]) {
			names = append(names, m[1])
		}
	}

	for i := 0; i < len(src); {
		switch {
		case hasPrefixAt(src, i, "--"):
			i = skipComment(src, i+2)
		case src[i] == '"' || src[i] == '\'':
			i = scanQuoted(src, i, record)
		case isLongOpen(src, i):
			i = scanLong(src, i, record)
		case isWordByte(src[i]):
			start := i

			for i < len(src) && isWordByte(src[i]) {
				i++
			}

			record(src[start:i])
		default:
			i++
		}
	}

	slices.Sort(names)

	return slices.Compact(names)
}
