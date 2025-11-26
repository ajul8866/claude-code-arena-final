"""
Test cases for GitHub Actions CI/CD workflow configuration.
Tests follow TDD principles - initially failing (RED phase) since CI/CD infrastructure doesn't exist yet.
"""

import pytest
import yaml
import json
import os
from pathlib import Path


class TestGitHubActionsWorkflows:
    """Test suite for GitHub Actions workflow configuration and structure."""

    def test_main_workflow_file_exists(self):
        """Test that main CI/CD workflow file exists."""
        workflow_path = Path(".github/workflows/ci-cd.yml")

        # This should fail initially (RED phase)
        assert workflow_path.exists(), "GitHub Actions CI/CD workflow file should exist at .github/workflows/ci-cd.yml"
        assert workflow_path.is_file(), "ci-cd.yml should be a file"

    def test_workflow_yml_syntax_valid(self):
        """Test that workflow YAML file has valid syntax."""
        workflow_path = Path(".github/workflows/ci-cd.yml")

        # This should fail initially (RED phase)
        assert workflow_path.exists(), "Workflow file should exist"

        try:
            with open(workflow_path, 'r') as f:
                workflow_config = yaml.safe_load(f)
            assert workflow_config is not None, "Workflow YAML should be valid"
        except yaml.YAMLError as e:
            pytest.fail(f"Workflow YAML has invalid syntax: {e}")

    def test_workflow_has_required_jobs(self):
        """Test that workflow defines all required CI/CD jobs."""
        workflow_path = Path(".github/workflows/ci-cd.yml")

        # This should fail initially (RED phase)
        assert workflow_path.exists(), "Workflow file should exist"

        with open(workflow_path, 'r') as f:
            workflow_config = yaml.safe_load(f)

        # Check for required jobs
        required_jobs = [
            "lint",
            "test",
            "build",
            "security-scan",
            "deploy-staging"
        ]

        assert "jobs" in workflow_config, "Workflow should define jobs section"
        jobs = workflow_config["jobs"]

        for job in required_jobs:
            assert job in jobs, f"Workflow should have '{job}' job defined"

    def test_workflow_triggers_configuration(self):
        """Test that workflow has proper triggers configured."""
        workflow_path = Path(".github/workflows/ci-cd.yml")

        # This should fail initially (RED phase)
        assert workflow_path.exists(), "Workflow file should exist"

        with open(workflow_path, 'r') as f:
            workflow_config = yaml.safe_load(f)

        # Check for proper triggers
        assert "on" in workflow_config, "Workflow should have triggers defined"
        triggers = workflow_config["on"]

        # Should trigger on push to main and pull requests
        assert "push" in triggers or "workflow_dispatch" in triggers, "Should trigger on push or manual dispatch"
        if "push" in triggers:
            push_config = triggers["push"]
            assert "branches" in push_config, "Should specify trigger branches"
            assert "main" in push_config["branches"], "Should trigger on main branch pushes"

    def test_test_job_with_matrix_strategy(self):
        """Test that test job uses matrix strategy for multiple environments."""
        workflow_path = Path(".github/workflows/ci-cd.yml")

        # This should fail initially (RED phase)
        assert workflow_path.exists(), "Workflow file should exist"

        with open(workflow_path, 'r') as f:
            workflow_config = yaml.safe_load(f)

        assert "jobs" in workflow_config, "Workflow should have jobs"
        assert "test" in workflow_config["jobs"], "Should have test job"

        test_job = workflow_config["jobs"]["test"]
        assert "strategy" in test_job, "Test job should use matrix strategy"

        strategy = test_job["strategy"]
        assert "matrix" in strategy, "Should define matrix configuration"

        matrix = strategy["matrix"]
        assert "python-version" in matrix or "node-version" in matrix, "Should test multiple Python/Node versions"

    def test_workflow_caching_configuration(self):
        """Test that workflow implements proper caching for dependencies."""
        workflow_path = Path(".github/workflows/ci-cd.yml")

        # This should fail initially (RED phase)
        assert workflow_path.exists(), "Workflow file should exist"

        with open(workflow_path, 'r') as f:
            workflow_config = yaml.safe_load(f)

        # Check for caching in at least one job
        jobs = workflow_config.get("jobs", {})
        has_cache = False

        for job_name, job_config in jobs.items():
            steps = job_config.get("steps", [])
            for step in steps:
                if "uses" in step and "cache" in step["uses"]:
                    has_cache = True
                    break

        assert has_cache, "Workflow should implement dependency caching"

    def test_workflow_secrets_management(self):
        """Test that workflow properly handles secrets and sensitive data."""
        workflow_path = Path(".github/workflows/ci-cd.yml")

        # This should fail initially (RED phase)
        assert workflow_path.exists(), "Workflow file should exist"

        with open(workflow_path, 'r') as f:
            workflow_content = f.read()

        # Should use secrets for sensitive operations
        assert "secrets." in workflow_content, "Should use GitHub secrets for sensitive data"

        # Common secrets that should be referenced
        expected_secrets = [
            "DOCKER_REGISTRY_TOKEN",
            "DEPLOY_KEY",
            "SONAR_TOKEN",
            "SLACK_WEBHOOK"
        ]

        has_any_secret = any(f"secrets.{secret}" in workflow_content for secret in expected_secrets)
        assert has_any_secret, "Should reference at least one secret for deployment or notifications"

    def test_workflow_artifact_management(self):
        """Test that workflow properly manages build artifacts."""
        workflow_path = Path(".github/workflows/ci-cd.yml")

        # This should fail initially (RED phase)
        assert workflow_path.exists(), "Workflow file should exist"

        with open(workflow_path, 'r') as f:
            workflow_config = yaml.safe_load(f)

        # Check for artifact upload/download actions
        jobs = workflow_config.get("jobs", {})
        has_artifacts = False

        for job_name, job_config in jobs.items():
            steps = job_config.get("steps", [])
            for step in steps:
                if "uses" in step and "upload-artifact" in step["uses"]:
                    has_artifacts = True
                    break

        assert has_artifacts, "Workflow should upload build artifacts"

    def test_workflow_performance_optimization(self):
        """Test that workflow includes performance optimizations."""
        workflow_path = Path(".github/workflows/ci-cd.yml")

        # This should fail initially (RED phase)
        assert workflow_path.exists(), "Workflow file should exist"

        with open(workflow_path, 'r') as f:
            workflow_content = f.read()

        # Should include performance optimizations
        performance_features = [
            "cache:",
            "parallel:",
            "fail-fast:",
            "timeout-minutes"
        ]

        has_performance_feature = any(feature in workflow_content for feature in performance_features)
        assert has_performance_feature, "Workflow should include performance optimizations"

    def test_pull_request_workflow_exists(self):
        """Test that pull request specific workflow exists."""
        pr_workflow_path = Path(".github/workflows/pull-request.yml")

        # This should fail initially (RED phase)
        assert pr_workflow_path.exists(), "Pull request workflow should exist"

        with open(pr_workflow_path, 'r') as f:
            pr_workflow = yaml.safe_load(f)

        # Should trigger on pull requests
        assert "on" in pr_workflow, "Should have triggers"
        assert "pull_request" in pr_workflow["on"], "Should trigger on pull requests"

    def test_release_workflow_exists(self):
        """Test that release management workflow exists."""
        release_workflow_path = Path(".github/workflows/release.yml")

        # This should fail initially (RED phase)
        assert release_workflow_path.exists(), "Release workflow should exist"

        with open(release_workflow_path, 'r') as f:
            release_workflow = yaml.safe_load(f)

        # Should trigger on push to tags
        assert "on" in release_workflow, "Should have triggers"
        triggers = release_workflow["on"]
        assert "push" in triggers, "Should trigger on push"
        assert "tags" in triggers["push"], "Should trigger on tag pushes"

    def test_workflow_dependencies_job_order(self):
        """Test that workflow jobs have proper dependency ordering."""
        workflow_path = Path(".github/workflows/ci-cd.yml")

        # This should fail initially (RED phase)
        assert workflow_path.exists(), "Workflow file should exist"

        with open(workflow_path, 'r') as f:
            workflow_config = yaml.safe_load(f)

        jobs = workflow_config.get("jobs", {})

        # Test job should depend on lint job
        if "test" in jobs and "lint" in jobs:
            test_job = jobs["test"]
            assert "needs" in test_job, "Test job should have dependencies"
            assert "lint" in test_job["needs"], "Test should depend on lint"

        # Build job should depend on test job
        if "build" in jobs and "test" in jobs:
            build_job = jobs["build"]
            assert "needs" in build_job, "Build job should have dependencies"
            assert "test" in build_job["needs"], "Build should depend on test"

    def test_workflow_environment_variables(self):
        """Test that workflow defines necessary environment variables."""
        workflow_path = Path(".github/workflows/ci-cd.yml")

        # This should fail initially (RED phase)
        assert workflow_path.exists(), "Workflow file should exist"

        with open(workflow_path, 'r') as f:
            workflow_config = yaml.safe_load(f)

        jobs = workflow_config.get("jobs", {})
        has_env_vars = False

        # Check for environment variables in jobs
        for job_name, job_config in jobs.items():
            if "env" in job_config:
                has_env_vars = True
                env_vars = job_config["env"]
                # Should have at least some environment variables
                assert len(env_vars) > 0, f"Job {job_name} should define environment variables"

        assert has_env_vars, "At least one job should define environment variables"

    def test_workflow_quality_reporting(self):
        """Test that workflow includes quality reporting mechanisms."""
        workflow_path = Path(".github/workflows/ci-cd.yml")

        # This should fail initially (RED phase)
        assert workflow_path.exists(), "Workflow file should exist"

        with open(workflow_path, 'r') as f:
            workflow_content = f.read()

        # Should include quality reporting features
        quality_reporting_features = [
            "codecov",
            "sonar",
            "coverage-report",
            "test-results",
            "quality-gate"
        ]

        has_quality_reporting = any(feature in workflow_content.lower() for feature in quality_reporting_features)
        assert has_quality_reporting, "Workflow should include quality reporting mechanisms"

    def test_workflow_docker_build_integration(self):
        """Test that workflow includes Docker build and push steps."""
        workflow_path = Path(".github/workflows/ci-cd.yml")

        # This should fail initially (RED phase)
        assert workflow_path.exists(), "Workflow file should exist"

        with open(workflow_path, 'r') as f:
            workflow_content = f.read()

        # Should include Docker operations
        docker_features = [
            "docker/login-action",
            "docker/build-push-action",
            "docker/setup-buildx-action"
        ]

        has_docker = any(docker_feature in workflow_content for docker_feature in docker_features)
        assert has_docker, "Workflow should include Docker build and operations"