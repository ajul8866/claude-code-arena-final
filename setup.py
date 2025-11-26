"""
Setup configuration for Claude Code Arena plugin.
"""

from setuptools import setup, find_packages
import os

# Read README file
def read_readme():
    with open("README.md", "r", encoding="utf-8") as fh:
        return fh.read()

# Read requirements
def read_requirements():
    with open("requirements.txt", "r", encoding="utf-8") as fh:
        return [line.strip() for line in fh if line.strip() and not line.startswith("#")]

setup(
    name="claude-code-arena",
    version="1.0.0",
    author="Claude Code Arena Team",
    author_email="team@claude-code-arena.com",
    description="Claude Code Arena - AI coding competition platform",
    long_description=read_readme(),
    long_description_content_type="text/markdown",
    url="https://github.com/claude-code-arena/claude-code-arena",
    packages=find_packages(where="src"),
    package_dir={"": "src"},
    classifiers=[
        "Development Status :: 4 - Beta",
        "Intended Audience :: Developers",
        "License :: OSI Approved :: MIT License",
        "Operating System :: OS Independent",
        "Programming Language :: Python :: 3",
        "Programming Language :: Python :: 3.8",
        "Programming Language :: Python :: 3.9",
        "Programming Language :: Python :: 3.10",
        "Programming Language :: Python :: 3.11",
        "Programming Language :: Python :: 3.12",
        "Topic :: Software Development :: Libraries :: Python Modules",
        "Topic :: Games/Entertainment :: Simulation",
        "Topic :: Education",
    ],
    python_requires=">=3.8",
    install_requires=read_requirements(),
    extras_require={
        "dev": [
            "pytest>=7.4.0",
            "pytest-asyncio>=0.21.0",
            "pytest-cov>=4.1.0",
            "black>=23.11.0",
            "flake8>=6.1.0",
            "mypy>=1.7.0",
            "bandit>=1.7.5",
        ],
    },
    entry_points={
        "console_scripts": [
            "claude-arena=src.main:main",
        ],
    },
    include_package_data=True,
    package_data={
        "": [
            ".claude-plugin/*.json",
            ".claude/commands/*.md",
        ],
    },
    keywords=[
        "arena", "competition", "coding", "ai", "claude", "code",
        "battle", "programming", "fastapi", "websocket"
    ],
    project_urls={
        "Bug Reports": "https://github.com/claude-code-arena/claude-code-arena/issues",
        "Source": "https://github.com/claude-code-arena/claude-code-arena",
        "Documentation": "https://claude-code-arena.readthedocs.io/",
    },
)