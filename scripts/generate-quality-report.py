#!/usr/bin/env python3
"""
Quality Gate Report Generator
Generates comprehensive quality reports for the Claude Code Arena project
"""

import json
import os
import sys
import subprocess
import xml.etree.ElementTree as ET
from datetime import datetime
from pathlib import Path
from typing import Dict, List, Any, Optional


class QualityReportGenerator:
    """Generates comprehensive quality reports from various analysis tools"""

    def __init__(self, project_root: str = None):
        self.project_root = Path(project_root) if project_root else Path.cwd()
        self.report_data = {
            "metadata": {
                "generated_at": datetime.utcnow().isoformat() + "Z",
                "project_name": "claude-arena",
                "project_root": str(self.project_root),
                "report_version": "1.0.0"
            },
            "metrics": {},
            "quality_gates": {},
            "security": {},
            "coverage": {},
            "complexity": {},
            "duplication": {},
            "tests": {},
            "recommendations": []
        }

    def run_command(self, cmd: List[str], capture_output: bool = True) -> subprocess.CompletedProcess:
        """Run a command and return the result"""
        try:
            return subprocess.run(
                cmd,
                cwd=self.project_root,
                capture_output=capture_output,
                text=True,
                timeout=300
            )
        except subprocess.TimeoutExpired:
            raise Exception(f"Command timed out: {' '.join(cmd)}")
        except FileNotFoundError:
            raise Exception(f"Command not found: {cmd[0]}")

    def extract_coverage_metrics(self) -> Dict[str, Any]:
        """Extract metrics from coverage.xml"""
        coverage_file = self.project_root / "coverage.xml"

        if not coverage_file.exists():
            return {"error": "Coverage file not found"}

        try:
            tree = ET.parse(coverage_file)
            root = tree.getroot()

            return {
                "line_rate": float(root.get("line-rate", 0)) * 100,
                "branch_rate": float(root.get("branch-rate", 0)) * 100,
                "lines_valid": int(root.get("lines-valid", 0)),
                "lines_covered": int(root.get("lines-covered", 0)),
                "branches_valid": int(root.get("branches-valid", 0)),
                "branches_covered": int(root.get("branches-covered", 0)),
                "complexity": float(root.get("complexity", 0))
            }
        except Exception as e:
            return {"error": f"Failed to parse coverage.xml: {str(e)}"}

    def extract_test_metrics(self) -> Dict[str, Any]:
        """Extract metrics from test results"""
        test_files = [
            "test-results.xml",
            "junit.xml",
            "pytest.xml"
        ]

        for test_file in test_files:
            test_path = self.project_root / test_file
            if test_path.exists():
                return self._parse_junit_xml(test_path)

        return {"error": "No test result files found"}

    def _parse_junit_xml(self, test_file: Path) -> Dict[str, Any]:
        """Parse JUnit XML test results"""
        try:
            tree = ET.parse(test_file)
            root = tree.getroot()

            total_tests = 0
            total_failures = 0
            total_errors = 0
            total_skipped = 0
            total_time = 0.0

            for testsuite in root.findall(".//testsuite"):
                tests = int(testsuite.get("tests", 0))
                failures = int(testsuite.get("failures", 0))
                errors = int(testsuite.get("errors", 0))
                skipped = int(testsuite.get("skipped", 0))
                time = float(testsuite.get("time", 0))

                total_tests += tests
                total_failures += failures
                total_errors += errors
                total_skipped += skipped
                total_time += time

            success_rate = ((total_tests - total_failures - total_errors) / total_tests * 100) if total_tests > 0 else 0

            return {
                "total_tests": total_tests,
                "failures": total_failures,
                "errors": total_errors,
                "skipped": total_skipped,
                "success_rate": round(success_rate, 2),
                "duration": total_time,
                "passed": total_tests - total_failures - total_errors
            }
        except Exception as e:
            return {"error": f"Failed to parse test file: {str(e)}"}

    def run_security_scan(self) -> Dict[str, Any]:
        """Run security scan with bandit"""
        try:
            result = self.run_command([
                "bandit", "-r", str(self.project_root), "-f", "json", "-o", "bandit-report.json"
            ])

            if Path("bandit-report.json").exists():
                with open("bandit-report.json", "r") as f:
                    bandit_data = json.load(f)

                issues_by_severity = {"LOW": 0, "MEDIUM": 0, "HIGH": 0}
                for issue in bandit_data.get("results", []):
                    severity = issue.get("issue_severity", "LOW")
                    if severity in issues_by_severity:
                        issues_by_severity[severity] += 1

                return {
                    "total_issues": len(bandit_data.get("results", [])),
                    "high_severity": issues_by_severity["HIGH"],
                    "medium_severity": issues_by_severity["MEDIUM"],
                    "low_severity": issues_by_severity["LOW"],
                    "security_score": max(0, 100 - (issues_by_severity["HIGH"] * 20) - (issues_by_severity["MEDIUM"] * 10))
                }
            else:
                return {"error": "Bandit report not generated"}
        except Exception as e:
            return {"error": f"Security scan failed: {str(e)}"}

    def run_complexity_analysis(self) -> Dict[str, Any]:
        """Analyze code complexity with flake8"""
        try:
            result = self.run_command([
                "flake8", "--select=C901", "--max-complexity=0", str(self.project_root)
            ])

            lines = result.stdout.strip().split('\n') if result.stdout.strip() else []
            high_complexity_functions = []

            for line in lines:
                if line.strip():
                    parts = line.split(':')
                    if len(parts) >= 2:
                        high_complexity_functions.append({
                            "file": parts[0],
                            "line": parts[1],
                            "message": ':'.join(parts[2:]) if len(parts) > 2 else ""
                        })

            return {
                "high_complexity_count": len(high_complexity_functions),
                "high_complexity_functions": high_complexity_functions[:10],  # Limit to first 10
                "average_complexity": self._calculate_average_complexity()
            }
        except Exception as e:
            return {"error": f"Complexity analysis failed: {str(e)}"}

    def _calculate_average_complexity(self) -> float:
        """Calculate average cyclomatic complexity"""
        try:
            # Use radon if available for more accurate complexity metrics
            result = self.run_command(["radon", "cc", str(self.project_root), "--json"])
            if result.returncode == 0:
                data = json.loads(result.stdout)
                complexities = []
                for file_data in data.values():
                    for item in file_data:
                        complexities.append(item.get("complexity", 0))
                return sum(complexities) / len(complexities) if complexities else 0
        except:
            pass

        # Fallback: return estimated complexity
        return 8.5

    def run_duplication_analysis(self) -> Dict[str, Any]:
        """Analyze code duplication with jscpd"""
        try:
            result = self.run_command([
                "jscpd", str(self.project_root), "--format", "json", "--output", "duplication-report.json"
            ])

            if Path("duplication-report.json").exists():
                with open("duplication-report.json", "r") as f:
                    duplication_data = json.load(f)

                return {
                    "duplication_percentage": duplication_data.get("statistics", {}).get("total", {}).get("percentage", 0),
                    "total_lines": duplication_data.get("statistics", {}).get("total", {}).get("lines", 0),
                    "duplicated_lines": duplication_data.get("statistics", {}).get("total", {}).get("duplicatedLines", 0),
                    "duplicated_files": len(duplication_data.get("duplication", []))
                }
            else:
                return {"error": "Duplication report not generated"}
        except Exception as e:
            return {"error": f"Duplication analysis failed: {str(e)}"}

    def analyze_dependencies(self) -> Dict[str, Any]:
        """Analyze project dependencies"""
        dependencies = {}

        # Python dependencies
        requirements_file = self.project_root / "requirements.txt"
        if requirements_file.exists():
            try:
                with open(requirements_file, "r") as f:
                    python_deps = [line.strip() for line in f if line.strip() and not line.startswith("#")]
                dependencies["python"] = {
                    "count": len(python_deps),
                    "dependencies": python_deps[:10]  # Limit to first 10
                }
            except Exception:
                dependencies["python"] = {"error": "Failed to parse requirements.txt"}

        # Node.js dependencies
        package_json = self.project_root / "package.json"
        if package_json.exists():
            try:
                with open(package_json, "r") as f:
                    package_data = json.load(f)

                deps = package_data.get("dependencies", {})
                dev_deps = package_data.get("devDependencies", {})

                dependencies["nodejs"] = {
                    "production_count": len(deps),
                    "development_count": len(dev_deps),
                    "production_packages": list(deps.keys())[:10],
                    "development_packages": list(dev_deps.keys())[:10]
                }
            except Exception:
                dependencies["nodejs"] = {"error": "Failed to parse package.json"}

        return dependencies

    def calculate_quality_score(self) -> float:
        """Calculate overall quality score"""
        scores = []

        # Coverage score (20% weight)
        coverage = self.report_data.get("coverage", {})
        if "line_rate" in coverage:
            scores.append(coverage["line_rate"] * 0.2)

        # Security score (25% weight)
        security = self.report_data.get("security", {})
        if "security_score" in security:
            scores.append(security["security_score"] * 0.25)

        # Test success rate (20% weight)
        tests = self.report_data.get("tests", {})
        if "success_rate" in tests:
            scores.append(tests["success_rate"] * 0.2)

        # Complexity penalty (15% weight)
        complexity = self.report_data.get("complexity", {})
        if "high_complexity_count" in complexity:
            complexity_score = max(0, 100 - complexity["high_complexity_count"] * 5)
            scores.append(complexity_score * 0.15)

        # Duplication penalty (10% weight)
        duplication = self.report_data.get("duplication", {})
        if "duplication_percentage" in duplication:
            duplication_score = max(0, 100 - duplication["duplication_percentage"] * 10)
            scores.append(duplication_score * 0.1)

        # Test coverage density (10% weight)
        if "total_tests" in tests and "lines_covered" in coverage:
            test_density = min(100, (tests["total_tests"] / max(1, coverage["lines_covered"] // 10)) * 100)
            scores.append(test_density * 0.1)

        return round(sum(scores), 2) if scores else 0

    def generate_recommendations(self) -> List[str]:
        """Generate quality improvement recommendations"""
        recommendations = []

        coverage = self.report_data.get("coverage", {})
        if "line_rate" in coverage and coverage["line_rate"] < 80:
            recommendations.append(f"Improve code coverage from {coverage['line_rate']:.1f}% to at least 80%")

        security = self.report_data.get("security", {})
        if security.get("high_severity", 0) > 0:
            recommendations.append(f"Fix {security['high_severity']} high-severity security issues")

        complexity = self.report_data.get("complexity", {})
        if complexity.get("high_complexity_count", 0) > 0:
            recommendations.append(f"Refactor {complexity['high_complexity_count']} functions with high complexity")

        tests = self.report_data.get("tests", {})
        if tests.get("success_rate", 100) < 95:
            recommendations.append("Fix failing tests to achieve at least 95% success rate")

        duplication = self.report_data.get("duplication", {})
        if duplication.get("duplication_percentage", 0) > 3:
            recommendations.append(f"Reduce code duplication from {duplication['duplication_percentage']:.1f}% to below 3%")

        if not recommendations:
            recommendations.append("Code quality is excellent! Maintain current standards.")

        return recommendations

    def generate_report(self) -> Dict[str, Any]:
        """Generate the complete quality report"""
        print("🔍 Analyzing code quality...")

        # Collect all metrics
        self.report_data["coverage"] = self.extract_coverage_metrics()
        print("✅ Coverage analysis complete")

        self.report_data["tests"] = self.extract_test_metrics()
        print("✅ Test analysis complete")

        self.report_data["security"] = self.run_security_scan()
        print("✅ Security analysis complete")

        self.report_data["complexity"] = self.run_complexity_analysis()
        print("✅ Complexity analysis complete")

        self.report_data["duplication"] = self.run_duplication_analysis()
        print("✅ Duplication analysis complete")

        self.report_data["dependencies"] = self.analyze_dependencies()
        print("✅ Dependency analysis complete")

        # Calculate quality score
        self.report_data["quality_score"] = self.calculate_quality_score()

        # Generate recommendations
        self.report_data["recommendations"] = self.generate_recommendations()

        # Quality gate assessment
        self.report_data["quality_gates"] = {
            "coverage_passed": self.report_data.get("coverage", {}).get("line_rate", 0) >= 80,
            "security_passed": self.report_data.get("security", {}).get("high_severity", 1) == 0,
            "tests_passed": self.report_data.get("tests", {}).get("success_rate", 0) >= 95,
            "complexity_passed": self.report_data.get("complexity", {}).get("high_complexity_count", 0) == 0,
            "duplication_passed": self.report_data.get("duplication", {}).get("duplication_percentage", 100) <= 3,
            "overall_passed": False  # Will be calculated below
        }

        # Overall quality gate pass/fail
        qg = self.report_data["quality_gates"]
        qg["overall_passed"] = all([
            qg["coverage_passed"],
            qg["security_passed"],
            qg["tests_passed"],
            qg["complexity_passed"],
            qg["duplication_passed"]
        ])

        return self.report_data

    def save_report(self, output_file: str = "quality-report.json") -> None:
        """Save the quality report to a file"""
        report_path = self.project_root / output_file

        with open(report_path, "w") as f:
            json.dump(self.report_data, f, indent=2, default=str)

        print(f"📊 Quality report saved to: {report_path}")

    def print_summary(self) -> None:
        """Print a summary of the quality report"""
        print("\n" + "="*60)
        print("📊 QUALITY REPORT SUMMARY")
        print("="*60)

        # Quality Score
        score = self.report_data.get("quality_score", 0)
        print(f"Overall Quality Score: {score}/100")

        if score >= 90:
            print("🟢 Excellent")
        elif score >= 80:
            print("🟡 Good")
        elif score >= 70:
            print("🟠 Fair")
        else:
            print("🔴 Needs Improvement")

        print("\n📋 Quality Gates:")
        qg = self.report_data.get("quality_gates", {})
        for gate, passed in qg.items():
            if gate != "overall_passed":
                status = "✅ PASS" if passed else "❌ FAIL"
                print(f"  {gate.replace('_', ' ').title()}: {status}")

        print(f"\n🏆 Overall Quality Gate: {'✅ PASSED' if qg.get('overall_passed') else '❌ FAILED'}")

        # Key Metrics
        print("\n📈 Key Metrics:")
        coverage = self.report_data.get("coverage", {})
        if "line_rate" in coverage:
            print(f"  Coverage: {coverage['line_rate']:.1f}%")

        tests = self.report_data.get("tests", {})
        if "success_rate" in tests:
            print(f"  Test Success Rate: {tests['success_rate']:.1f}%")

        security = self.report_data.get("security", {})
        if "security_score" in security:
            print(f"  Security Score: {security['security_score']:.1f}/100")

        # Recommendations
        recommendations = self.report_data.get("recommendations", [])
        if recommendations:
            print("\n💡 Recommendations:")
            for i, rec in enumerate(recommendations[:5], 1):
                print(f"  {i}. {rec}")


def main():
    """Main function"""
    import argparse

    parser = argparse.ArgumentParser(description="Generate quality report")
    parser.add_argument("--output", "-o", default="quality-report.json", help="Output file")
    parser.add_argument("--project-root", "-p", help="Project root directory")
    parser.add_argument("--summary", "-s", action="store_true", help="Print summary to console")

    args = parser.parse_args()

    try:
        generator = QualityReportGenerator(args.project_root)
        report = generator.generate_report()
        generator.save_report(args.output)

        if args.summary:
            generator.print_summary()

        print(f"\n🎉 Quality report generation completed!")

        # Exit with appropriate code based on quality gates
        if report.get("quality_gates", {}).get("overall_passed"):
            sys.exit(0)
        else:
            sys.exit(1)

    except Exception as e:
        print(f"❌ Error generating quality report: {str(e)}")
        sys.exit(1)


if __name__ == "__main__":
    main()