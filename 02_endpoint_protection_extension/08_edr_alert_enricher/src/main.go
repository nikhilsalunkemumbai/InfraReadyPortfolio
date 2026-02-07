package main

import (
	"encoding/csv"
	"encoding/json"
	"flag"
	"fmt"
	"os"
	"strings"
)

var verbose bool

func logInfo(msg string) {
	if verbose {
		fmt.Fprintln(os.Stderr, "[INFO]", msg)
	}
}

func logWarning(msg string) {
	fmt.Fprintln(os.Stderr, "[WARNING]", msg)
}

func fatalError(err error, msg string) {
	fmt.Fprintln(os.Stderr, "[ERROR]", msg+":", err)
	os.Exit(1)
}

func readAlert(path string) (map[string]interface{}, error) {
	logInfo("Reading alert from " + path)
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()

	var alert map[string]interface{}
	dec := json.NewDecoder(f)
	if err := dec.Decode(&alert); err != nil {
		return nil, err
	}
	return alert, nil
}

func readThreatIntel(path string) (map[string]string, error) {
	logInfo("Loading threat intelligence from " + path)
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()

	r := csv.NewReader(f)
	records, err := r.ReadAll()
	if err != nil {
		return nil, err
	}

	ti := make(map[string]string)
	for i, row := range records {
		if i == 0 || len(row) < 2 {
			continue
		}
		indicator := strings.TrimSpace(row[0])
		itype := strings.TrimSpace(row[1])
		if indicator != "" {
			ti[indicator] = itype
		}
	}
	return ti, nil
}

type Asset struct {
	Hostname    string
	Owner       string
	Criticality string
}

func readAssetManagement(path string) (map[string]Asset, error) {
	logInfo("Loading asset management data from " + path)
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()

	r := csv.NewReader(f)
	records, err := r.ReadAll()
	if err != nil {
		return nil, err
	}

	assets := make(map[string]Asset)
	for i, row := range records {
		if i == 0 || len(row) < 4 {
			continue
		}
		ip := strings.TrimSpace(row[0])
		if ip == "" {
			continue
		}
		assets[ip] = Asset{
			Hostname:    strings.TrimSpace(row[1]),
			Owner:       strings.TrimSpace(row[2]),
			Criticality: strings.TrimSpace(row[3]),
		}
	}
	return assets, nil
}

func enrichWithTI(alert map[string]interface{}, ti map[string]string) {
	checks := []string{"source_ip", "target_ip", "file_hash"}
	for _, field := range checks {
		if v, ok := alert[field]; ok {
			if s, ok := v.(string); ok {
				if _, found := ti[s]; found {
					logInfo("Threat intel match found for " + field)
					alert["is_malicious"] = true
					alert["ti_context"] = "Known malicious from TI"
					return
				}
			}
		}
	}
}

func enrichWithAsset(alert map[string]interface{}, assets map[string]Asset) {
	v, ok := alert["target_ip"]
	if !ok {
		return
	}
	ip, ok := v.(string)
	if !ok {
		return
	}
	if asset, found := assets[ip]; found {
		logInfo("Asset context found for target_ip " + ip)
		alert["asset_owner"] = asset.Owner
		alert["asset_criticality"] = asset.Criticality
	}
}

func writeEnrichedAlert(alert map[string]interface{}, path string) error {
	data, err := json.MarshalIndent(alert, "", "  ")
	if err != nil {
		return err
	}

	if path == "" {
		fmt.Println(string(data))
		return nil
	}

	logInfo("Writing enriched alert to " + path)
	f, err := os.Create(path)
	if err != nil {
		return err
	}
	defer f.Close()

	_, err = f.Write(data)
	return err
}

func main() {
	var inputPath string
	var outputPath string

	flag.StringVar(&inputPath, "i", "", "Path to input JSON EDR alert")
	flag.StringVar(&inputPath, "input", "", "Path to input JSON EDR alert")
	flag.StringVar(&outputPath, "o", "", "Path to output enriched JSON")
	flag.StringVar(&outputPath, "output", "", "Path to output enriched JSON")
	flag.BoolVar(&verbose, "v", false, "Enable verbose logging")
	flag.BoolVar(&verbose, "verbose", false, "Enable verbose logging")

	flag.Parse()

	if inputPath == "" {
		fatalError(fmt.Errorf("missing input"), "Input file is required (-i or --input)")
	}

	alert, err := readAlert(inputPath)
	if err != nil {
		fatalError(err, "Failed to read input alert")
	}

	ti, err := readThreatIntel("sample_data/threat_intel.csv")
	if err != nil {
		logWarning("Threat intel not loaded: " + err.Error())
	}

	assets, err := readAssetManagement("sample_data/asset_management.csv")
	if err != nil {
		logWarning("Asset management data not loaded: " + err.Error())
	}

	if ti != nil {
		enrichWithTI(alert, ti)
	}
	if assets != nil {
		enrichWithAsset(alert, assets)
	}

	if err := writeEnrichedAlert(alert, outputPath); err != nil {
		fatalError(err, "Failed to write enriched alert")
	}

	logInfo("Enrichment completed successfully")
}