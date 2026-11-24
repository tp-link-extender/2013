package main

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
)

// writeManifest records the placeholders of each compiled loadscript, keyed by its name without extension,
// so the Site can check that its values match the templates. It reads the compiled output, as that's what the Site loads.
func writeManifest(loads []Script, path string) error {
	manifest := make(map[string][]string, len(loads))
	for _, s := range loads {
		src, err := os.ReadFile(s.output)
		if err != nil {
			return fmt.Errorf("reading %s for the manifest: %w", s.output, err)
		}

		names := placeholders(string(src))
		if names == nil {
			names = []string{}
		}
		manifest[trimExt(filepath.Base(s.entrypoint))] = names
	}

	data, err := json.MarshalIndent(manifest, "", "\t")
	if err != nil {
		return fmt.Errorf("encoding manifest: %w", err)
	}

	return os.WriteFile(path, append(data, '\n'), 0o644)
}
