package main

import (
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"strconv"
)

type ApiResponse struct {
	Location string `json:"location"`
}

const out = "../../Assets"

func main() {
	fmt.Println("downloader lel")

	if len(os.Args) < 2 {
		fmt.Println("usage: <assetid>")
		return
	}

	key := os.Getenv("OPEN_CLOUD_KEY")
	if key == "" {
		fmt.Fprintln(os.Stderr, "error: OPEN_CLOUD_KEY is not set")
		os.Exit(1)
	}

	id := os.Args[1]

	// the id is used in the request path and the output filename, so only accept a plain number
	if _, err := strconv.ParseInt(id, 10, 64); err != nil {
		fmt.Println("error: asset id must be a number")
		return
	}

	req, err := http.NewRequest("GET", "https://apis.roblox.com/asset-delivery-api/v1/assetId/"+id, nil)
	if err != nil {
		fmt.Println("error creating request:", err)
		return
	}

	req.Header.Add("x-api-key", key)

	var client http.Client

	res, err := client.Do(req)
	if err != nil {
		fmt.Println("error fetching asset:", err)
		return
	}

	defer res.Body.Close()

	if res.StatusCode != 200 {
		fmt.Println("error fetching asset: status", res.StatusCode)
		return
	}

	body, err := io.ReadAll(res.Body)
	if err != nil {
		fmt.Println("error reading response body:", err)
		return
	}

	var response ApiResponse

	if err := json.Unmarshal(body, &response); err != nil {
		fmt.Println("error parsing response:", err)
		return
	}

	loc := response.Location

	fmt.Println("Got location")

	res2, err := http.Get(loc)
	if err != nil {
		fmt.Println("error downloading asset:", err)
		return
	}

	defer res2.Body.Close()

	if res2.StatusCode != 200 {
		fmt.Println("error downloading asset: status", res2.StatusCode)
		return
	}

	file, err := os.Create(out + "/" + id)
	if err != nil {
		fmt.Println("error creating file:", err)
		return
	}

	defer file.Close()

	if _, err = io.Copy(file, res2.Body); err != nil {
		fmt.Println("error saving asset to file:", err)
		return
	}

	fmt.Println("Downloaded asset to", out+"/"+id)
}
