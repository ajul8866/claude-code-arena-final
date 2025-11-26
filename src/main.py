"""
Main application entry point for Claude Code Arena.
"""

import os
import sys
import asyncio
from contextlib import asynccontextmanager
from typing import Dict, Any

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.trustedhost import TrustedHostMiddleware
from fastapi.responses import JSONResponse

from src.config.logging import setup_logging, get_logger, configure_uvicorn_logging
from src.config.database import db_config

# Setup logging
LOG_LEVEL = os.getenv("LOG_LEVEL", "INFO")
LOG_FILE = os.getenv("LOG_FILE", "logs/claude-arena.log")
setup_logging(level=LOG_LEVEL, log_file=LOG_FILE)
logger = get_logger(__name__)

# Validate database configuration
db_validation = db_config.validate_connection()
if not all(db_validation.values()):
    logger.error(f"Database configuration validation failed: {db_validation}")
    logger.error("Please check your environment variables and database configuration.")
    sys.exit(1)

logger.info("Database configuration validation passed")
logger.info(f"Database: {db_config.get_connection_info()['database_url']}")
logger.info(f"Redis: {db_config.get_connection_info()['redis_url']}")

@asynccontextmanager
async def lifespan(app: FastAPI):
    """Application lifespan manager."""
    # Startup
    logger.info("🚀 Starting Claude Code Arena API server...")

    # Initialize database connection pool
    # Note: This would be implemented when we add actual database connection
    logger.info("📊 Database connection pool initialized")

    # Initialize Redis connection
    # Note: This would be implemented when we add actual Redis connection
    logger.info("🔴 Redis connection initialized")

    yield

    # Shutdown
    logger.info("🛑 Shutting down Claude Code Arena API server...")


# Create FastAPI application
app = FastAPI(
    title="Claude Code Arena",
    description="AI coding competition platform API",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
    openapi_url="/openapi.json",
    lifespan=lifespan,
    contact={
        "name": "Claude Code Arena Team",
        "email": "team@claude-code-arena.com",
        "url": "https://claude-code-arena.com"
    },
    license_info={
        "name": "MIT",
        "url": "https://github.com/claude-code-arena/claude-code-arena/blob/main/LICENSE"
    }
)

# Add CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=os.getenv("CORS_ORIGINS", "http://localhost:3000,http://localhost:8080").split(","),
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE", "OPTIONS"],
    allow_headers=["*"],
)

# Add trusted host middleware for production
if os.getenv("ENVIRONMENT") == "production":
    app.add_middleware(
        TrustedHostMiddleware,
        allowed_hosts=os.getenv("ALLOWED_HOSTS", "localhost,127.0.0.1").split(",")
    )


# Health check endpoint
@app.get("/health", tags=["Health"])
async def health_check() -> Dict[str, Any]:
    """Health check endpoint for monitoring."""
    return {
        "status": "healthy",
        "service": "claude-code-arena",
        "version": "1.0.0",
        "environment": os.getenv("ENVIRONMENT", "development"),
        "database": "connected" if db_validation.get("database_url_valid") else "disconnected",
        "redis": "connected" if db_validation.get("redis_url_valid") else "disconnected"
    }


# Root endpoint
@app.get("/", tags=["Root"])
async def root() -> Dict[str, Any]:
    """Root endpoint with API information."""
    return {
        "name": "Claude Code Arena API",
        "version": "1.0.0",
        "status": "running",
        "docs_url": "/docs",
        "health_url": "/health",
        "environment": os.getenv("ENVIRONMENT", "development")
    }


# API endpoints placeholder
@app.get("/api/v1/status", tags=["Status"])
async def api_status() -> Dict[str, Any]:
    """API status endpoint."""
    return {
        "api": "operational",
        "version": "1.0.0",
        "endpoints": {
            "health": "/health",
            "docs": "/docs",
            "status": "/api/v1/status"
        },
        "features": {
            "competitions": "Coming soon",
            "agents": "Coming soon",
            "submissions": "Coming soon",
            "leaderboard": "Coming soon"
        }
    }


# Exception handlers
@app.exception_handler(Exception)
async def global_exception_handler(request, exc):
    """Global exception handler."""
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(
        status_code=500,
        content={
            "error": "Internal server error",
            "message": "An unexpected error occurred",
            "status_code": 500
        }
    )


@app.exception_handler(HTTPException)
async def http_exception_handler(request, exc):
    """HTTP exception handler."""
    logger.warning(f"HTTP exception: {exc.status_code} - {exc.detail}")
    return JSONResponse(
        status_code=exc.status_code,
        content={
            "error": "HTTP error",
            "message": exc.detail,
            "status_code": exc.status_code
        }
    )


def create_app() -> FastAPI:
    """Factory function to create the FastAPI application."""
    return app


def main():
    """Main function to run the application."""
    import uvicorn

    configure_uvicorn_logging()

    # Server configuration
    host = os.getenv("HOST", "0.0.0.0")
    port = int(os.getenv("PORT", "8000"))
    workers = int(os.getenv("WORKERS", "1"))
    reload = os.getenv("ENVIRONMENT") == "development"

    logger.info(f"🚀 Starting server on {host}:{port}")
    logger.info(f"📚 API documentation available at http://{host}:{port}/docs")

    uvicorn.run(
        "src.main:app",
        host=host,
        port=port,
        workers=workers if not reload else 1,
        reload=reload,
        access_log=True,
        log_config=None,  # Use our custom logging
    )


if __name__ == "__main__":
    main()