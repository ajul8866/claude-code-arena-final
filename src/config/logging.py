"""
Logging configuration for Claude Code Arena.
"""

import logging
import logging.config
import json
import os
from pathlib import Path
from typing import Dict, Any


class ColoredFormatter(logging.Formatter):
    """Custom formatter with colored output for console."""

    COLORS = {
        'DEBUG': '\033[36m',    # Cyan
        'INFO': '\033[32m',     # Green
        'WARNING': '\033[33m',  # Yellow
        'ERROR': '\033[31m',    # Red
        'CRITICAL': '\033[35m', # Magenta
        'RESET': '\033[0m'      # Reset
    }

    def format(self, record):
        # Add color to levelname
        if record.levelname in self.COLORS:
            record.levelname = (
                f"{self.COLORS[record.levelname]}{record.levelname}{self.COLORS['RESET']}"
            )
        return super().format(record)


def setup_logging(
    level: str = "INFO",
    log_file: str = "logs/claude-arena.log",
    log_format: str = None,
    enable_console: bool = True,
    enable_file: bool = True
) -> None:
    """Setup logging configuration for the application."""

    # Create logs directory if it doesn't exist
    log_path = Path(log_file)
    log_path.parent.mkdir(parents=True, exist_ok=True)

    # Default format
    if log_format is None:
        log_format = "%(asctime)s - %(name)s - %(levelname)s - %(message)s"

    config: Dict[str, Any] = {
        "version": 1,
        "disable_existing_loggers": False,
        "formatters": {
            "default": {
                "format": log_format
            },
            "colored": {
                "()": "src.config.logging.ColoredFormatter",
                "format": log_format
            },
            "detailed": {
                "format": "%(asctime)s - %(name)s - %(levelname)s - %(filename)s:%(lineno)d - %(funcName)s() - %(message)s"
            }
        },
        "handlers": {},
        "loggers": {
            "": {  # Root logger
                "level": level,
                "handlers": []
            },
            "uvicorn": {
                "level": "INFO",
                "handlers": [],
                "propagate": False
            },
            "fastapi": {
                "level": "INFO",
                "handlers": [],
                "propagate": False
            },
            "sqlalchemy.engine": {
                "level": "WARNING",
                "handlers": [],
                "propagate": False
            }
        }
    }

    # Add console handler
    if enable_console:
        config["handlers"]["console"] = {
            "class": "logging.StreamHandler",
            "level": level,
            "formatter": "colored" if os.environ.get("TERM") else "default",
            "stream": "ext://sys.stdout"
        }
        config["loggers"][""]["handlers"].append("console")
        config["loggers"]["uvicorn"]["handlers"].append("console")
        config["loggers"]["fastapi"]["handlers"].append("console")

    # Add file handler
    if enable_file:
        config["handlers"]["file"] = {
            "class": "logging.handlers.RotatingFileHandler",
            "level": level,
            "formatter": "detailed",
            "filename": log_file,
            "maxBytes": 10485760,  # 10MB
            "backupCount": 5,
            "encoding": "utf8"
        }
        config["loggers"][""]["handlers"].append("file")
        config["loggers"]["uvicorn"]["handlers"].append("file")
        config["loggers"]["fastapi"]["handlers"].append("file")

    # Apply configuration
    logging.config.dictConfig(config)


def get_logger(name: str) -> logging.Logger:
    """Get a logger instance with the specified name."""
    return logging.getLogger(name)


def configure_uvicorn_logging() -> None:
    """Configure uvicorn logging to use our logging setup."""
    # Configure uvicorn access logs
    uvicorn_logger = logging.getLogger("uvicorn.access")
    uvicorn_logger.setLevel(logging.INFO)

    # Add console handler for uvicorn access logs
    console_handler = logging.StreamHandler()
    console_handler.setFormatter(ColoredFormatter(
        "%(asctime)s - %(levelname)s - %(message)s"
    ))
    uvicorn_logger.addHandler(console_handler)


class ContextLogger:
    """Context-aware logger for request tracking."""

    def __init__(self, logger_name: str):
        self.logger = get_logger(logger_name)

    def info(self, message: str, extra: Dict[str, Any] = None):
        """Log info message with optional context."""
        self.logger.info(message, extra=extra or {})

    def error(self, message: str, extra: Dict[str, Any] = None):
        """Log error message with optional context."""
        self.logger.error(message, extra=extra or {})

    def warning(self, message: str, extra: Dict[str, Any] = None):
        """Log warning message with optional context."""
        self.logger.warning(message, extra=extra or {})

    def debug(self, message: str, extra: Dict[str, Any] = None):
        """Log debug message with optional context."""
        self.logger.debug(message, extra=extra or {})

    def exception(self, message: str, extra: Dict[str, Any] = None):
        """Log exception with traceback and optional context."""
        self.logger.exception(message, extra=extra or {})


# Log level mapping
LOG_LEVELS = {
    "DEBUG": logging.DEBUG,
    "INFO": logging.INFO,
    "WARNING": logging.WARNING,
    "ERROR": logging.ERROR,
    "CRITICAL": logging.CRITICAL
}