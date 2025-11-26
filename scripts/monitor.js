#!/usr/bin/env node

/**
 * Development Monitoring Script for Claude Code Arena
 * Monitors development server status, file changes, and provides real-time feedback
 */

const fs = require('fs');
const path = require('path');
const { exec } = require('child_process');

class DevelopmentMonitor {
    constructor() {
        this.watching = false;
        this.lastState = {};
        this.logLevels = {
            info: '\x1b[36m[INFO]\x1b[0m',
            warn: '\x1b[33m[WARN]\x1b[0m',
            error: '\x1b[31m[ERROR]\x1b[0m',
            success: '\x1b[32m[SUCCESS]\x1b[0m'
        };
    }

    log(level, message) {
        const timestamp = new Date().toISOString();
        console.log(`${this.logLevels[level]} ${timestamp} - ${message}`);
    }

    checkServerStatus() {
        return new Promise((resolve) => {
            exec('curl -s http://localhost:8000/health || echo "offline"', (error, stdout) => {
                if (error || stdout.includes('offline')) {
                    resolve(false);
                } else {
                    resolve(true);
                }
            });
        });
    }

    checkFiles() {
        const criticalPaths = [
            'src/main.py',
            '.claude-plugin/plugin.json',
            'requirements.txt',
            'package.json'
        ];

        let allExist = true;
        const changedFiles = [];

        criticalPaths.forEach(filePath => {
            const exists = fs.existsSync(filePath);
            if (!exists) {
                allExist = false;
                this.log('error', `Missing critical file: ${filePath}`);
            } else {
                const stats = fs.statSync(filePath);
                const currentState = `${filePath}:${stats.mtime.getTime()}`;

                if (this.lastState[filePath] !== currentState) {
                    this.lastState[filePath] = currentState;
                    changedFiles.push(filePath);
                }
            }
        });

        return { allExist, changedFiles };
    }

    async start() {
        this.log('info', '🚀 Starting Claude Code Arena Development Monitor');

        // Initial file check
        const fileStatus = this.checkFiles();
        if (!fileStatus.allExist) {
            this.log('error', '❌ Some critical files are missing');
            return;
        }

        this.log('success', '✅ All critical files present');

        // Server status check
        const serverOnline = await this.checkServerStatus();
        if (serverOnline) {
            this.log('success', '✅ Development server is online');
        } else {
            this.log('warn', '⚠️ Development server is offline - starting...');
            this.startServer();
        }

        this.watching = true;
        this.log('info', '👀 Monitoring file changes and server status...');

        // Start monitoring loop
        this.monitor();
    }

    startServer() {
        this.log('info', 'Starting development server...');
        const server = exec('npm run dev:api', (error, stdout, stderr) => {
            if (error) {
                this.log('error', `Server startup failed: ${error.message}`);
                return;
            }
        });

        server.stdout.on('data', (data) => {
            process.stdout.write(data);
        });

        server.stderr.on('data', (data) => {
            process.stderr.write(data);
        });
    }

    monitor() {
        if (!this.watching) return;

        setInterval(async () => {
            // Check file changes
            const fileStatus = this.checkFiles();
            if (fileStatus.changedFiles.length > 0) {
                this.log('info', `📝 Files changed: ${fileStatus.changedFiles.join(', ')}`);
            }

            // Check server status periodically
            const serverOnline = await this.checkServerStatus();
            if (serverOnline !== this.lastServerStatus) {
                this.lastServerStatus = serverOnline;
                if (serverOnline) {
                    this.log('success', '✅ Server is now online');
                } else {
                    this.log('warn', '⚠️ Server went offline');
                }
            }

        }, 5000); // Check every 5 seconds
    }

    stop() {
        this.watching = false;
        this.log('info', '🛑 Development monitor stopped');
    }
}

// Handle graceful shutdown
process.on('SIGINT', () => {
    console.log('\n');
    if (monitor) {
        monitor.stop();
    }
    process.exit(0);
});

// Start monitoring if run directly
if (require.main === module) {
    const monitor = new DevelopmentMonitor();
    monitor.start().catch(console.error);
}

module.exports = DevelopmentMonitor;