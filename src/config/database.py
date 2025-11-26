"""
Database configuration for Claude Code Arena.
"""

import os
from typing import Optional, Dict, Any
from urllib.parse import urlparse


class DatabaseConfig:
    """Database configuration management."""

    def __init__(self):
        self.database_url = os.getenv("DATABASE_URL")
        self.redis_url = os.getenv("REDIS_URL")
        self.pool_size = int(os.getenv("DATABASE_POOL_SIZE", "10"))
        self.max_overflow = int(os.getenv("DATABASE_MAX_OVERFLOW", "20"))
        self.pool_timeout = int(os.getenv("DATABASE_POOL_TIMEOUT", "30"))
        self.pool_recycle = int(os.getenv("DATABASE_POOL_RECYCLE", "3600"))

    def get_database_url(self) -> str:
        """Get the database URL, with fallback to construction from environment variables."""
        if self.database_url:
            return self.database_url

        # Construct from individual components
        db_user = os.getenv("DATABASE_USER", "postgres")
        db_password = os.getenv("DATABASE_PASSWORD", "")
        db_host = os.getenv("DATABASE_HOST", "localhost")
        db_port = os.getenv("DATABASE_PORT", "5432")
        db_name = os.getenv("DATABASE_NAME", "claude_code_arena")

        if db_password:
            return f"postgresql://{db_user}:{db_password}@{db_host}:{db_port}/{db_name}"
        else:
            return f"postgresql://{db_user}@{db_host}:{db_port}/{db_name}"

    def get_redis_url(self) -> str:
        """Get the Redis URL, with fallback to construction from environment variables."""
        if self.redis_url:
            return self.redis_url

        # Construct from individual components
        redis_host = os.getenv("REDIS_HOST", "localhost")
        redis_port = os.getenv("REDIS_PORT", "6379")
        redis_password = os.getenv("REDIS_PASSWORD", "")
        redis_db = int(os.getenv("REDIS_DB", "0"))

        if redis_password:
            return f"redis://:{redis_password}@{redis_host}:{redis_port}/{redis_db}"
        else:
            return f"redis://{redis_host}:{redis_port}/{redis_db}"

    def get_sqlalchemy_config(self) -> Dict[str, Any]:
        """Get SQLAlchemy configuration dictionary."""
        return {
            "url": self.get_database_url(),
            "pool_size": self.pool_size,
            "max_overflow": self.max_overflow,
            "pool_timeout": self.pool_timeout,
            "pool_recycle": self.pool_recycle,
            "pool_pre_ping": True,
            "echo": os.getenv("DATABASE_ECHO", "false").lower() == "true",
            "future": True,
            "connect_args": {
                "server_settings": {
                    "application_name": "claude_code_arena",
                    "jit": os.getenv("DATABASE_JIT", "off"),
                }
            }
        }

    def get_redis_config(self) -> Dict[str, Any]:
        """Get Redis configuration dictionary."""
        redis_url = self.get_redis_url()
        parsed = urlparse(redis_url)

        return {
            "url": redis_url,
            "host": parsed.hostname or "localhost",
            "port": parsed.port or 6379,
            "password": parsed.password,
            "db": int(parsed.path.lstrip("/")) if parsed.path else 0,
            "decode_responses": True,
            "encoding": "utf-8",
            "health_check_interval": 30,
            "socket_keepalive": True,
            "socket_keepalive_options": {
                "TCP_KEEPIDLE": 1,
                "TCP_KEEPINTVL": 5,
                "TCP_KEEPCNT": 5,
            }
        }

    def validate_connection(self) -> Dict[str, bool]:
        """Validate database connection configuration."""
        db_url = self.get_database_url()
        redis_url = self.get_redis_url()

        validation = {
            "database_url_valid": bool(db_url and len(db_url) > 0),
            "redis_url_valid": bool(redis_url and len(redis_url) > 0),
            "pool_size_valid": self.pool_size > 0,
            "max_overflow_valid": self.max_overflow >= 0,
            "pool_timeout_valid": self.pool_timeout > 0,
            "pool_recycle_valid": self.pool_recycle > 0,
        }

        # Validate database URL format
        if validation["database_url_valid"]:
            try:
                parsed = urlparse(db_url)
                validation["database_url_format"] = (
                    parsed.scheme in ["postgresql", "mysql", "sqlite"] and
                    parsed.hostname is not None
                )
            except Exception:
                validation["database_url_format"] = False
        else:
            validation["database_url_format"] = False

        # Validate Redis URL format
        if validation["redis_url_valid"]:
            try:
                parsed = urlparse(redis_url)
                validation["redis_url_format"] = parsed.scheme in ["redis", "rediss"]
            except Exception:
                validation["redis_url_format"] = False
        else:
            validation["redis_url_format"] = False

        return validation

    def get_connection_info(self) -> Dict[str, str]:
        """Get masked connection information for logging."""
        db_url = self.get_database_url()
        redis_url = self.get_redis_url()

        def mask_url(url: str) -> str:
            """Mask password in URL for logging."""
            if not url:
                return "Not configured"

            parsed = urlparse(url)
            if parsed.password:
                # Replace password with asterisks
                url = url.replace(f":{parsed.password}@", ":***@")
            return url

        return {
            "database_url": mask_url(db_url),
            "redis_url": mask_url(redis_url),
            "pool_size": str(self.pool_size),
            "max_overflow": str(self.max_overflow),
            "environment": os.getenv("ENVIRONMENT", "development")
        }


# Global configuration instance
db_config = DatabaseConfig()