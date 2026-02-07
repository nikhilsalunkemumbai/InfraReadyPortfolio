# InfraReadyPortfolio: A Comprehensive Collection of Specialized CLI Tools

Welcome to the **InfraReadyPortfolio**, a curated collection of 30 specialized Command-Line Interface (CLI) tools meticulously crafted to address critical cybersecurity and infrastructure management challenges across diverse operational domains. This portfolio serves as a robust demonstration of practical engineering expertise, delivering efficient, portable, and easily deployable solutions.

## Project Vision

Each tool within this portfolio adheres to stringent development principles to ensure high utility and maintainability:
-   **Simplicity**: Focused on single, clearly defined objectives to maximize efficacy and ease of understanding.
-   **Efficiency**: Engineered for optimal performance and minimal resource footprint, suitable for integration into automated workflows.
-   **Portability**: Developed utilizing standard libraries and cross-platform compatible languages, ensuring broad applicability across varied operating environments.
-   **Clarity**: Characterized by clean, well-documented code accompanied by comprehensive usage instructions, facilitating seamless adoption and integration.

**GitHub Repository:** [https://github.com/nikhilsalunkemumbai/InfraReadyPortfolio.git](https://github.com/nikhilsalunkemumbai/InfraReadyPortfolio.git)

---

## Portfolio Artifacts: Organized by Domain

The 30 essential tools are strategically categorized into six critical domains, reflecting a structured approach to comprehensive cybersecurity and infrastructure management. Each category is designed to address a specific facet of an organization's defensive and operational posture.

### 1. Vulnerability Management

Tools within this domain are engineered for the proactive identification, rigorous assessment, and strategic prioritization of system weaknesses, thereby strengthening the digital infrastructure.

| Tool ID | Tool Name                       | Description                                                                                                                                                                                                                                                                                                                       | Language   |
| :------ | :------------------------------ | :-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :--------- |
| `01`    | Patch Compliance Checker        | Audits systems for adherence to required security patch levels, identifying deviations from established baselines to mitigate known vulnerabilities.                                                                                                                                                   | Python     |
| `02`    | Vulnerability Report Aggregator | Consolidates and normalizes vulnerability data from disparate scanning platforms and intelligence feeds into a unified format for streamlined analysis and reporting.                                                                                                                              | Go         |
| `03`    | Windows Server Hardening Validator | Validates Windows Server configurations against industry best practices and organizational security benchmarks, ensuring a reduced attack surface.                                                                                                                                                 | PowerShell |
| `04`    | CVSS Score Calculator & Prioritizer | Automates the calculation of Common Vulnerability Scoring System (CVSS) v3.1 scores based on provided metrics, facilitating objective risk assessment and prioritization of remediation efforts.                                                                                                       | Python     |
| `05`    | Missing Patch Detector          | Scans target systems to detect the absence of critical security patches by comparing installed updates against a curated database of known vulnerabilities or patch lists.                                                                                                                            | Go         |

### 2. Endpoint Protection & Extension

This category comprises utilities crafted to elevate the security posture of individual endpoints, enabling robust defense mechanisms and efficient incident response capabilities.

| Tool ID | Tool Name                       | Description                                                                                                                                                                                                                                                                                               | Language   |
| :------ | :------------------------------ | :-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :--------- |
| `06`    | Endpoint Security Health Check  | Conducts essential health checks on endpoint security configurations, verifying the operational status of antivirus, firewall, and critical patch levels.                                                                                                                                                     | C#         |
| `07`    | Malware Quarantine Analyzer     | Analyzes quarantined malware samples or their associated metadata to extract crucial threat intelligence, including file hashes, types, and indicators of compromise.                                                                                                                                          | Python     |
| `08`    | EDR Alert Enricher              | Augments Endpoint Detection and Response (EDR) alerts with supplementary contextual information drawn from threat intelligence platforms and internal asset management systems, enhancing incident clarity.                                                                                                 | Go         |
| `09`    | Endpoint Isolation Script       | Automates the network isolation of compromised Windows endpoints through dynamic configuration of the local Windows Defender Firewall, critical for rapid containment during security incidents.                                                                                                            | PowerShell |
| `10`    | AV Exclusion Auditor            | Audits Antivirus (AV) exclusion policies on Windows systems to identify and flag potentially risky configurations, such as broad path exclusions or omissions in critical directories.                                                                                                                         | Python     |

### 3. Active Directory & GPO Security

This domain features specialized scripts and applications meticulously designed for the fortification of Active Directory environments and the precise management of Group Policy Objects (GPOs).

| Tool ID | Tool Name                       | Description                                                                                                                                                                                                                                                                                                                                                                                               | Language   |
| :------ | :------------------------------ | :-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :--------- |
| `11`    | AD Security Group Analyzer      | Analyzes Active Directory security groups, providing insights into direct memberships, identifying nested group structures, and optionally detailing group memberships for specified users to enforce least privilege principles.                                                                                                                                                                           | PowerShell |
| `12`    | GPO Backup & Compare Tool       | Facilitates automated backup operations for Group Policy Objects (GPOs) and offers robust comparison mechanisms between different GPO versions or backups, crucial for auditing and change management.                                                                                                                                                                                                           | C#         |
| `13`    | Kerberoasting Detection Script  | Identifies potential Kerberoasting attack vectors within Active Directory by analyzing Service Principal Names (SPNs), aiding in the proactive defense against credential theft.                                                                                                                                                                                                                          | Python     |
| `14`    | Password Policy Auditor         | Audits Active Directory password policies against established security best practices and compliance requirements, mitigating the risk of unauthorized access and credential compromise.                                                                                                                                                                                                                      | Go         |
| `15`    | AD Object Owner Auditor         | Conducts comprehensive audits of ownership assignments for specified Active Directory objects, pinpointing potential security misconfigurations that could lead to unauthorized control or privilege escalation.                                                                                                                                                                                              | PowerShell |

### 4. Virtualization Security

Tools within this domain are specifically developed to secure virtualized infrastructures, offering specialized defenses against unique threats inherent in cloud and virtualized computing environments.

| Tool ID | Tool Name                       | Description                                                                                                                                                                                                                                                                         | Language   |
| :------ | :------------------------------ | :---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :--------- |
| `16`    | VM Snapshot Security Check      | Identifies and assesses the security implications of virtual machine (VM) snapshots, focusing on age, storage location, and potential exposure to vulnerabilities.                                                                                                                  | PowerShell |
| `17`    | ESXi Host Hardening Checker     | Verifies VMware ESXi host configurations against established security hardening benchmarks and organizational compliance standards to ensure a fortified hypervisor layer.                                                                                                        | Python     |
| `18`    | vCenter Permission Auditor      | Audits permissions within VMware vCenter environments to identify instances of excessive privileges or misconfigurations, ensuring adherence to the principle of least privilege.                                                                                                  | Go         |
| `19`    | VM Network Security Check       | Evaluates virtual machine network configurations for security vulnerabilities, including improper segmentation, firewall rules, and network interface settings.                                                                                                               | PowerShell |
| `20`    | Virtual Disk Encryption Checker | Assesses the encryption status of virtual disks across target systems, confirming the implementation of data-at-rest encryption to protect sensitive information within virtualized infrastructure.                                                                               | Python     |

### 5. Backup & Disaster Recovery Security

This category offers robust solutions vital for ensuring the integrity, confidentiality, and rapid recoverability of critical data and systems, especially in the aftermath of security incidents or catastrophic events.

| Tool ID | Tool Name                       | Description                                                                                                                                                                                                                                                                                              | Language   |
| :------ | :------------------------------ | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :--------- |
| `21`    | Backup Integrity Verifier       | Conducts tests of backup integrity through simulated restoration processes in isolated environments, validating data recoverability and consistency.                                                                                                                                                     | Python     |
| `22`    | Backup File Permission Checker  | Examines permissions on backup files and storage locations for security weaknesses, preventing unauthorized access or tampering with critical recovery assets.                                                                                                                                             | PowerShell |
| `23`    | Ransomware Protection Check     | Verifies the efficacy of backup protection mechanisms against ransomware threats, assessing features such as immutability, air-gapping, and versioning to ensure data resilience.                                                                                                                          | Go         |
| `24`    | DR Runbook Validator            | Validates the completeness and accuracy of Disaster Recovery (DR) runbooks by reviewing procedural steps, interdependencies, and optionally executing simulated recovery scenarios.                                                                                                                        | Python     |
| `25`    | Backup Encryption Status Reporter | Generates comprehensive reports on the encryption status of backup files and storage solutions across the enterprise, ensuring compliance with data protection policies and regulatory requirements.                                                                                              | PowerShell |

### 6. SOC Collaboration Tools

Utilities in this domain are developed to streamline operations, automate routine tasks, and enhance the critical flow of information within Security Operations Centers (SOCs), fostering more effective incident response and threat intelligence utilization.

| Tool ID | Tool Name                       | Description                                                                                                                                                                                                                                                                                                                                                                                         | Language   |
| :------ | :------------------------------ | :-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :--------- |
| `26`    | Incident Timeline Generator     | Constructs chronological timelines of events from disparate incident logs, aiding analysts in reconstructing attack sequences and understanding attacker methodologies for forensic analysis and remediation planning.                                                                                                                                                                               | Python     |
| `27`    | Threat Intelligence Feeder      | Automates the ingestion of threat intelligence data from various external feeds, normalizing and formatting indicators of compromise for seamless integration into SIEM systems and other security platforms.                                                                                                                                                                                           | Go         |
| `28`    | SOC Handover Report Generator   | Automates the generation of structured Security Operations Center (SOC) handover reports, extracting pertinent incident and operational data from ticketing systems or incident management platforms to ensure smooth shift transitions and continuous awareness.                                                                                                                                        | PowerShell |
| `29`    | False Positive Tracker          | Analyzes security alerts, typically from CSV-formatted data, to calculate and report false positive rates by signature or rule, enabling continuous refinement of detection mechanisms and reduction of alert fatigue.                                                                                                                                                                               | Python     |
| `30`    | Security Metric Dashboard Exporter | A CLI tool designed to collect, parse, and export security-related metrics from various sources into a standardized CSV format, facilitating the creation of dashboards and performance reporting for security operations.                                                                                                                                                                    | Go         |

---

## Project Structure & Navigation

Each tool is housed within its own dedicated directory, adhering to a consistent, intuitive structure:

`InfraReadyPortfolio/<Category_ID>_<Category_Name>/<Tool_ID>_<Tool_Name>/`

**Example:**
*   `InfraReadyPortfolio/01_vulnerability_management/01_patch_compliance_checker/`

Within each tool's specific directory, you will typically find:

*   `README.md`: In-depth details on the tool's purpose, usage instructions, and practical examples.
*   `src/`: The core source code for the tool.
*   `tests/`: Comprehensive unit and integration tests to ensure reliability.
*   `sample_data/`: Illustrative example input data for testing and demonstration.
*   `sample_output/`: Expected output generated from the sample data.
*   `tool_manifest.yaml`: Essential metadata for the tool, including its unique `tool_id` and descriptive `name`.

---

## Getting Started

To explore the tools, simply navigate to the relevant category and tool directories. Each tool's individual `README.md` serves as your guide, providing detailed instructions on setup, execution, and effective utilization.

---

## Engagement & Support

We value community engagement and feedback.

### Contributions

We welcome and encourage contributions from the cybersecurity community! Please refer to our [CONTRIBUTING.md](CONTRIBUTING.md) for detailed guidelines on how to submit issues, propose features, or contribute code.

### Security

Should you discover any security-related vulnerabilities, we urge you to follow our responsible disclosure guidelines outlined in [SECURITY.md](SECURITY.md). Your proactive efforts help keep our collective digital infrastructure secure.

### License

This project is open-sourced under the generous [MIT License](LICENSE).

---
