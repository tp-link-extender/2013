package main

import (
	"crypto"
	"crypto/rsa"
	"crypto/sha1"
	"crypto/x509"
	"encoding/base64"
	"encoding/pem"
	"flag"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
)

type Script struct {
	entrypoint, output, config string // "lines" | "dense"
}

const (
	assetsPath = "../Assets"
	coresPath = "../Corescripts"
	keyPath = "./PrivateKey.pem"
	libsPath = "../Libraries"
	loadsPath = "../Loadscripts"
	outputPath = "../out"
	coresTemp = outputPath + "/corescripts"
	pluginsOutputPath = outputPath + "/plugins"
	pluginsPath = "../Plugins"
	renderPath = "../Render"
	serverOutputPath = outputPath + "/server"
	assetsOut = serverOutputPath + "/assets"
	loadsOut = serverOutputPath + "/loadscripts"
)

var libraries = []Script{
	{
		entrypoint: libsPath + "/Fusion/init.luau",
		output: coresTemp + "/10000001.lua",
		config: "dense",
	},
	{
		entrypoint: libsPath + "/Red/init.luau",
		output: coresTemp + "/10000002.lua",
		config: "dense",
	},
	{
		entrypoint: libsPath + "/Load.luau",
		output: coresTemp + "/10000003.lua",
		config: "dense",
	},
}

// fail reports a fatal compile error and exits non-zero, so a failed build never looks like a successful one
func fail(args ...any) {
	fmt.Fprintln(os.Stderr, args...)
	os.Exit(1)
}

func processScript(s Script) error {
	fmt.Println("Processing", s.entrypoint, "to", s.output, "with config", s.config)

	configPath := fmt.Sprintf("../%s.json5", s.config)
	cmd := exec.Command("darklua", "process", "-c", configPath, s.entrypoint, s.output)

	// include darklua's output, as its exit status alone doesn't say what went wrong
	if out, err := cmd.CombinedOutput(); err != nil {
		return fmt.Errorf("darklua failed on %s: %w\n%s", s.entrypoint, err, out)
	}

	return nil
}

func signScript(in, out string, sk *rsa.PrivateKey, id string, total *int) error {
	fmt.Println("Signing", in)

	data, err := os.ReadFile(in)
	if err != nil {
		return fmt.Errorf("error reading script for signing: %w", err)
	}

	// signature is a comment, so prepend a newline to prevent the first line from being commented out
	data = append([]byte("\n--rbxassetid%"+id+"%\n"), data...)
	hashed := sha1.Sum(data)
	// actually works, can you believe it‽
	sig, err := rsa.SignPKCS1v15(nil, sk, crypto.SHA1, hashed[:])
	if err != nil {
		return fmt.Errorf("error signing script: %w", err)
	}

	// encode sig as base64
	sigb64 := base64.StdEncoding.EncodeToString(sig)
	sigcomment := fmt.Sprintf("--rbxsig%%%s%%", sigb64)
	newdata := append([]byte(sigcomment), data...)
	*total += len(newdata)

	if err = os.WriteFile(out, newdata, 0o644); err != nil {
		return fmt.Errorf("error writing signed script: %w", err)
	}

	return nil
}

func trimExt(n string) string {
	return n[:len(n)-len(filepath.Ext(n))]
}

func readScripts(in, out string) ([]Script, error) {
	readDir, err := os.ReadDir(in)
	if err != nil {
		return nil, fmt.Errorf("failed to read %s: %w", in, err)
	}

	var scripts []Script

	for _, entry := range readDir {
		if entry.IsDir() {
			continue
		}

		n := entry.Name()
		nameNoExt := trimExt(n)
		scripts = append(scripts, Script{
			entrypoint: in + "/" + entry.Name(),
			output: out + "/" + nameNoExt + ".lua",
			config: "dense",
		})
	}

	return scripts, nil
}

func main() {
	fmt.Println("Mercury Corescript Compiler (MCC) Version 2")

	manifestPath := flag.String("manifest", "", "write the placeholders of each loadscript to this JSON file")

	flag.Parse()

	if err := os.RemoveAll(outputPath); err != nil {
		fail("Error removing output directory:", err)
	}

	cores, err := readScripts(coresPath, coresTemp)
	if err != nil {
		fail("Error reading corescripts:", err)
	}

	loads, err := readScripts(loadsPath, loadsOut)
	if err != nil {
		fail("Error reading loadscripts:", err)
	}

	plugins, err := readScripts(pluginsPath, pluginsOutputPath)
	if err != nil {
		fail("Error reading plugins:", err)
	}

	render, err := readScripts(renderPath, serverOutputPath+"/render")
	if err != nil {
		fail("Error reading render scripts:", err)
	}

	var scripts []Script

	scripts = append(scripts, libraries...)
	scripts = append(scripts, cores...)
	scripts = append(scripts, loads...)
	scripts = append(scripts, plugins...)
	scripts = append(scripts, render...)

	// we could goroutine this in future
	for _, script := range scripts {
		if err := processScript(script); err != nil {
			fail("Error processing script:", err)
		}
	}

	fmt.Println("Compilation complete")

	if *manifestPath != "" {
		if err := writeManifest(loads, *manifestPath); err != nil {
			fail("Error writing manifest:", err)
		}

		fmt.Println("Wrote manifest to", *manifestPath)
	}

	key, err := os.ReadFile(keyPath)
	if err != nil {
		fail("Error reading private key:", err)
	}

	block, _ := pem.Decode(key)
	if block == nil || block.Type != "RSA PRIVATE KEY" {
		fail("Failed to decode PEM block containing private key")
	}

	sk, err := x509.ParsePKCS1PrivateKey(block.Bytes)
	if err != nil {
		fail("Error parsing private key:", err)
	}

	// sign all scripts in corescripts output dir
	coresOutDir, err := os.ReadDir(coresTemp)
	if err != nil {
		fail("Error reading corescripts directory for signing:", err)
	}

	err = os.MkdirAll(assetsOut, 0o755)
	if err != nil {
		fail("Error creating assets output directory:", err)
	}

	var totalCores int

	for _, entry := range coresOutDir {
		if entry.IsDir() {
			continue
		}

		name := entry.Name()
		id := trimExt(name)
		in := coresTemp + "/" + name
		out := assetsOut + "/" + id

		if err = signScript(in, out, sk, id, &totalCores); err != nil {
			fail("Error signing corescript:", err)
		}
	}

	fmt.Println("Total corescripts size", totalCores, "bytes")

	if err = os.RemoveAll(coresTemp); err != nil {
		fail("Error removing temporary corescripts directory:", err)
	}

	// copy assets to server output dir
	assetsDir, err := os.ReadDir(assetsPath)
	if err != nil {
		fail("Error reading assets directory:", err)
	}

	for _, entry := range assetsDir {
		if entry.IsDir() {
			continue
		}

		name := entry.Name()
		in := assetsPath + "/" + name
		out := serverOutputPath + "/assets/" + trimExt(name)

		fmt.Println("Copying asset", in, "to", out)

		data, err := os.ReadFile(in)
		if err != nil {
			fail("Error reading asset:", err)
		}

		if err = os.WriteFile(out, data, 0o644); err != nil {
			fail("Error writing asset:", err)
		}
	}

	fmt.Println("Done!")
}
