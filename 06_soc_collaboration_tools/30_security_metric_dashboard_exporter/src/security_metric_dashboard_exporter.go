// security_metric_dashboard_exporter.go
//
// Security Metric Dashboard Exporter
// Demonstration artifact for a cybersecurity tools portfolio.
// CLI-only, standard library only, not production-ready.

package main

import (
	"bufio"
	"encoding/csv"
	"flag"
	"fmt"
	"os"
	"path/filepath"
	"strings"
)

// Metric represents a single parsed metric entry.
type Metric struct {
	Source string
	Name   string
	Value  string
}

// Global verbosity flag
var verbose bool

func main() {
	// ---- CLI Flags ----
	inputGlob := flag.String("input-glob", "", `Glob pattern for input metric files (e.g., "metrics/*.txt")`)
	flag.BoolVar(&verbose, "verbose", false, "Enable verbose output")
	flag.BoolVar(&verbose, "v", false, "Enable verbose output (shorthand)")
	flag.Parse()

	if strings.TrimSpace(*inputGlob) == "" {
		fatalError("missing required -input-glob argument")
	}

	logInfo("starting Security Metric Dashboard Exporter")

	// ---- Discover Files ----
	files, err := discoverFiles(*inputGlob)
	if err != nil {
		fatalError(err.Error())
	}

	if len(files) == 0 {
		fatalError(fmt.Sprintf("no files matched glob pattern: %s", *inputGlob))
	}

	logInfo(fmt.Sprintf("found %d file(s)", len(files)))

	// ---- Read and Parse Metrics ----
	var allMetrics []Metric
	for _, filePath := range files {
		logInfo(fmt.Sprintf("processing file: %s", filePath))
		metrics, err := readMetricFile(filePath)
		if err != nil {
			logWarning(err.Error())
			continue
		}
		allMetrics = append(allMetrics, metrics...)
	}

	if len(allMetrics) == 0 {
		fatalError("no valid metrics parsed from input files")
	}

	logInfo(fmt.Sprintf("parsed %d metric(s) total", len(allMetrics)))

	// ---- Output CSV ----
	if err := writeCSV(os.Stdout, allMetrics); err != nil {
		fatalError(err.Error())
	}

	logInfo("export completed successfully")
}

// discoverFiles finds files using a glob pattern.
func discoverFiles(pattern string) ([]string, error) {
	files, err := filepath.Glob(pattern)
	if err != nil {
		return nil, fmt.Errorf("failed to evaluate glob pattern: %v", err)
	}
	return files, nil
}

// readMetricFile reads and parses a single metric file.
func readMetricFile(path string) ([]Metric, error) {
	file, err := os.Open(path)
	if err != nil {
		return nil, fmt.Errorf("failed to open file %s: %v", path, err)
	}
	defer file.Close()

	source := strings.TrimSuffix(filepath.Base(path), filepath.Ext(path))
	scanner := bufio.NewScanner(file)

	var metrics []Metric
	lineNumber := 0

	for scanner.Scan() {
		lineNumber++
		line := strings.TrimSpace(scanner.Text())

		if line == "" {
			continue
		}

		name, value, ok := parseMetricLine(line)
		if !ok {
			logWarning(fmt.Sprintf("malformed line %d in %s: %q", lineNumber, path, line))
			continue
		}

		metrics = append(metrics, Metric{
			Source: source,
			Name:   name,
			Value:  value,
		})
	}

	if err := scanner.Err(); err != nil {
		return metrics, fmt.Errorf("error reading file %s: %v", path, err)
	}

	return metrics, nil
}

// parseMetricLine parses "metric_name:metric_value" lines safely.
func parseMetricLine(line string) (string, string, bool) {
	parts := strings.SplitN(line, ":", 2)
	if len(parts) != 2 {
		return "", "", false
	}

	name := strings.TrimSpace(parts[0])
	value := strings.TrimSpace(parts[1])

	if name == "" || value == "" {
		return "", "", false
	}

	return name, value, true
}

// writeCSV writes all metrics as CSV to the given writer.
func writeCSV(out *os.File, metrics []Metric) error {
	writer := csv.NewWriter(out)

	header := []string{"metric_source", "metric_name", "metric_value"}
	if err := writer.Write(header); err != nil {
		return fmt.Errorf("failed to write CSV header: %v", err)
	}

	for _, m := range metrics {
		record := []string{m.Source, m.Name, m.Value}
		if err := writer.Write(record); err != nil {
			return fmt.Errorf("failed to write CSV record: %v", err)
		}
	}

	writer.Flush()
	if err := writer.Error(); err != nil {
		return fmt.Errorf("error flushing CSV output: %v", err)
	}

	return nil
}

// ---- Logging Helpers ----

func logInfo(message string) {
	if verbose {
		fmt.Fprintln(os.Stderr, "[INFO]", message)
	}
}

func logWarning(message string) {
	fmt.Fprintln(os.Stderr, "[WARNING]", message)
}

func fatalError(message string) {
	fmt.Fprintln(os.Stderr, "[ERROR]", message)
	os.Exit(1)
}
