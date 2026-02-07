# Security Metric Dashboard Exporter

A Go-based command-line tool to collect, parse, and export security-related metrics into a standardized CSV format.

## Purpose

This tool automates the process of gathering security metrics from various flat-file sources, parsing them, and consolidating them into a single, easily consumable CSV output. This data can then be used to populate security dashboards, generate reports, or feed into other analysis platforms.

## Features

*   **Metric Collection:** Gathers metrics from specified input files using glob patterns.
*   **Key-Value Parsing:** Parses metric data in a simple `key:value` format.
*   **CSV Export:** Outputs consolidated metrics to standard output in CSV format.
*   **Verbose Logging:** Provides optional detailed logging for troubleshooting.

## Usage

```bash
go run src/security_metric_dashboard_exporter.go -input-glob "path/to/metric_files/*.txt" [-v | -verbose] > output.csv
```

### Arguments

*   `-input-glob <pattern>`: **(Required)** Glob pattern for identifying input metric files (e.g., `"metrics/*.txt"`).
*   `-v`, `-verbose`: **(Optional)** Enable verbose logging to stderr.

### Example

Let's assume you have the following metric files:

**`metrics/alerts.txt`:**
```
total_alerts: 1500
critical_alerts: 25
```

**`metrics/incidents.txt`:**
```
open_incidents: 10
avg_resolution_time: 3.5
```

To export these metrics:

```bash
# From the tool's root directory:
go run src/security_metric_dashboard_exporter.go -input-glob "sample_data/*.txt" > dashboard_metrics.csv
```

This will produce `dashboard_metrics.csv` with content similar to:

```csv
metric_source,metric_name,metric_value
alerts,total_alerts,1500
alerts,critical_alerts,25
incidents,open_incidents,10
incidents,avg_resolution_time,3.5
```

## Development

To build the executable:

```bash
go build -buildvcs=false -o security_metric_dashboard_exporter ./src
```

To run tests:

```bash
go test ./...
```
