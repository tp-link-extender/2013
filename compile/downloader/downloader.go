package main

import (
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strconv"
	"time"
)

type ApiResponse struct {
	Location string `json:"location"`
}

const out = "../../Assets"

var client = http.Client{
	Timeout: 5 * time.Minute,
}

func fail(args ...any) {
	fmt.Fprintln(os.Stderr, args...)
	os.Exit(1)
}

// get returns the body at url, treating any status but 200 as an error
func get(url string, header http.Header) ([]byte, error) {
	req, err := http.NewRequest(http.MethodGet, url, nil)
	if err != nil {
		return nil, fmt.Errorf("creating request: %w", err)
	}

	req.Header = header

	res, err := client.Do(req)
	if err != nil {
		return nil, err
	}

	defer res.Body.Close()

	if res.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("status %d", res.StatusCode)
	}

	return io.ReadAll(res.Body)
}

func main() {
	fmt.Println("downloader lel")

	if len(os.Args) < 2 {
		fail("usage: <assetid>")
	}

	key := os.Getenv("OPEN_CLOUD_KEY")
	if key == "" {
		fail("error: OPEN_CLOUD_KEY is not set")
	}

	id := os.Args[1]

	// the id is used in the request path and the output filename, so only accept a plain number
	if _, err := strconv.ParseUint(id, 10, 64); err != nil {
		fail("error: asset id must be a number")
	}

	body, err := get("https://apis.roblox.com/asset-delivery-api/v1/assetId/"+id, http.Header{
		"X-Api-Key": {key},
	})
	if err != nil {
		fail("error fetching asset:", err)
	}

	var response ApiResponse

	if err := json.Unmarshal(body, &response); err != nil {
		fail("error parsing response:", err)
	}

	fmt.Println("Got location")

	// read in full before the file is made, as the compiler would copy a partial one from the assets directory
	asset, err := get(response.Location, http.Header{})
	if err != nil {
		fail("error downloading asset:", err)
	}

	path := filepath.Join(out, id)

	if err := os.WriteFile(path, asset, 0o644); err != nil {
		os.Remove(path)
		fail("error saving asset to file:", err)
	}

	fmt.Println("Downloaded asset to", path)
}
