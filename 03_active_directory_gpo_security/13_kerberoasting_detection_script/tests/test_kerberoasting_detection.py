import subprocess
import os
import sys
import unittest
import csv

class TestKerberoastingDetection(unittest.TestCase):
    script_path = os.path.join(os.path.dirname(__file__), '..', 'src', 'kerberoasting_detection.py')
    output_file = 'test_kerberoasting_report.csv'
    domain_controller = 'test_dc.local'

    def setUp(self):
        # Clean up any previous test artifacts
        if os.path.exists(self.output_file):
            os.remove(self.output_file)

    def tearDown(self):
        # Clean up after the test
        if os.path.exists(self.output_file):
            os.remove(self.output_file)

    def test_script_execution_and_output_creation(self):
        log_message = f"Running test: {self.script_path} -d {self.domain_controller} -o {self.output_file}"
        print(f"\n[TEST_INFO] {log_message}") # Print to stdout for visibility

        # Run the script as a subprocess
        result = subprocess.run(
            [sys.executable, self.script_path, '-d', self.domain_controller, '-o', self.output_file],
            capture_output=True,
            text=True
        )

        # Assert script exited successfully
        self.assertEqual(result.returncode, 0, f"Script exited with error code {result.returncode}. STDOUT: {result.stdout} STDERR: {result.stderr}")

        # Assert output file was created
        self.assertTrue(os.path.exists(self.output_file), "Output CSV file was not created.")

        # Assert content of the output file
        with open(self.output_file, 'r', encoding='utf-8') as f:
            reader = csv.reader(f)
            header = next(reader)
            self.assertEqual(header, ["sAMAccountName", "UserPrincipalName", "ServicePrincipalNames"])
            rows = list(reader)
            self.assertGreater(len(rows), 0, "CSV report should not be empty.")
            
            # Check for specific simulated users
            found_sqlservice = False
            found_webappsvc = False
            for row in rows:
                if row[0] == "sqlservice" and row[1] == "sqlservice@corp.local" and "MSSQLSvc" in row[2]:
                    found_sqlservice = True
                if row[0] == "webappsvc" and row[1] == "webappsvc@corp.local" and "HTTP/web01.corp.local" in row[2]:
                    found_webappsvc = True
            
            self.assertTrue(found_sqlservice, "Expected 'sqlservice' entry not found in report.")
            self.assertTrue(found_webappsvc, "Expected 'webappsvc' entry not found in report.")

        print(f"[TEST_INFO] Output CSV file '{self.output_file}' created and validated.")
        print(f"[TEST_INFO] Script STDOUT:\n{result.stdout}")
        if result.stderr:
            print(f"[TEST_INFO] Script STDERR:\n{result.stderr}")

if __name__ == '__main__':
    unittest.main()
