#!/usr/bin/env node

/**
 * Asset Building Script for Claude Code Arena
 * Builds and optimizes static assets for production deployment
 */

const fs = require('fs');
const path = require('path');
const { exec } = require('child_process');

class AssetBuilder {
    constructor() {
        this.buildDir = 'dist';
        this.assetsDir = 'assets';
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

    async clean() {
        this.log('info', '🧹 Cleaning previous build artifacts...');

        // Clean dist directory
        if (fs.existsSync(this.buildDir)) {
            fs.rmSync(this.buildDir, { recursive: true, force: true });
            this.log('info', `Removed ${this.buildDir} directory`);
        }

        // Create build directory
        fs.mkdirSync(this.buildDir, { recursive: true });
        this.log('success', `Created ${this.buildDir} directory`);
    }

    async buildPluginFiles() {
        this.log('info', '🔨 Building plugin files...');

        // Copy plugin files
        const pluginFiles = [
            '.claude-plugin/plugin.json',
            '.claude-plugin/capabilities.json',
            '.claude/commands/'
        ];

        for (const file of pluginFiles) {
            const sourcePath = path.join(process.cwd(), file);
            const destPath = path.join(this.buildDir, file);

            if (fs.existsSync(sourcePath)) {
                if (fs.statSync(sourcePath).isDirectory()) {
                    this.copyDirectory(sourcePath, destPath);
                } else {
                    fs.mkdirSync(path.dirname(destPath), { recursive: true });
                    fs.copyFileSync(sourcePath, destPath);
                }
                this.log('info', `Copied ${file}`);
            } else {
                this.log('warn', `Warning: ${file} not found`);
            }
        }
    }

    copyDirectory(source, dest) {
        fs.mkdirSync(dest, { recursive: true });

        const files = fs.readdirSync(source);
        files.forEach(file => {
            const sourcePath = path.join(source, file);
            const destPath = path.join(dest, file);

            if (fs.statSync(sourcePath).isDirectory()) {
                this.copyDirectory(sourcePath, destPath);
            } else {
                fs.copyFileSync(sourcePath, destPath);
            }
        });
    }

    async buildPythonPackage() {
        this.log('info', '🐍 Building Python package...');

        return new Promise((resolve, reject) => {
            exec('python -m build', (error, stdout, stderr) => {
                if (error) {
                    this.log('error', `Python build failed: ${error.message}`);
                    this.log('error', stderr);
                    reject(error);
                    return;
                }

                this.log('success', '✅ Python package built successfully');
                this.log('info', stdout);
                resolve();
            });
        });
    }

    async optimizeAssets() {
        this.log('info', '⚡ Optimizing assets...');

        // Create asset manifest
        const manifest = {
            version: require('../package.json').version,
            buildTime: new Date().toISOString(),
            files: this.getAssetList(),
            size: this.calculateBuildSize()
        };

        fs.writeFileSync(
            path.join(this.buildDir, 'manifest.json'),
            JSON.stringify(manifest, null, 2)
        );

        this.log('success', '✅ Asset optimization completed');
    }

    getAssetList() {
        const assets = [];

        function scanDirectory(dir, relativePath = '') {
            const files = fs.readdirSync(dir);

            files.forEach(file => {
                const filePath = path.join(dir, file);
                const relativeFilePath = path.join(relativePath, file);

                if (fs.statSync(filePath).isDirectory()) {
                    scanDirectory(filePath, relativeFilePath);
                } else {
                    assets.push({
                        path: relativeFilePath,
                        size: fs.statSync(filePath).size,
                        lastModified: fs.statSync(filePath).mtime.toISOString()
                    });
                }
            });
        }

        if (fs.existsSync(this.buildDir)) {
            scanDirectory(this.buildDir);
        }

        return assets;
    }

    calculateBuildSize() {
        let totalSize = 0;

        function calculateDirectorySize(dir) {
            const files = fs.readdirSync(dir);

            files.forEach(file => {
                const filePath = path.join(dir, file);

                if (fs.statSync(filePath).isDirectory()) {
                    calculateDirectorySize(filePath);
                } else {
                    totalSize += fs.statSync(filePath).size;
                }
            });
        }

        if (fs.existsSync(this.buildDir)) {
            calculateDirectorySize(this.buildDir);
        }

        return totalSize;
    }

    async validateBuild() {
        this.log('info', '✅ Validating build...');

        // Check critical files exist
        const criticalFiles = [
            'manifest.json',
            '.claude-plugin/plugin.json'
        ];

        for (const file of criticalFiles) {
            const filePath = path.join(this.buildDir, file);
            if (!fs.existsSync(filePath)) {
                throw new Error(`Critical build file missing: ${file}`);
            }
        }

        // Validate JSON files
        const manifestPath = path.join(this.buildDir, 'manifest.json');
        try {
            JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
        } catch (error) {
            throw new Error(`Invalid manifest.json: ${error.message}`);
        }

        this.log('success', '✅ Build validation passed');
    }

    async build() {
        try {
            this.log('info', '🏗️ Starting Claude Code Arena asset build process');

            await this.clean();
            await this.buildPluginFiles();
            await this.buildPythonPackage();
            await this.optimizeAssets();
            await this.validateBuild();

            const buildSize = this.calculateBuildSize();
            this.log('success', `🎉 Build completed successfully! Size: ${(buildSize / 1024 / 1024).toFixed(2)} MB`);

        } catch (error) {
            this.log('error', `❌ Build failed: ${error.message}`);
            process.exit(1);
        }
    }
}

// Handle command line arguments
const args = process.argv.slice(2);
const command = args[0] || 'build';

async function main() {
    const builder = new AssetBuilder();

    switch (command) {
        case 'clean':
            await builder.clean();
            break;
        case 'build':
            await builder.build();
            break;
        case 'validate':
            try {
                await builder.validateBuild();
                builder.log('success', '✅ Build validation passed');
            } catch (error) {
                builder.log('error', `❌ Validation failed: ${error.message}`);
                process.exit(1);
            }
            break;
        default:
            console.log('Usage: node build-assets.js [clean|build|validate]');
            process.exit(1);
    }
}

// Run if called directly
if (require.main === module) {
    main().catch(console.error);
}

module.exports = AssetBuilder;