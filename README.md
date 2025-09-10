# macOS Developer Cleanup Script

A safe and comprehensive cleanup script for macOS developers that removes caches, logs, and temporary files to free up disk space.

## 🚀 Quick Start

```bash
# Make executable
chmod +x macos_dev_cleanup.sh

# Test what will be cleaned (recommended first)
./macos_dev_cleanup.sh --dry-run --verbose

# Run the actual cleanup
./macos_dev_cleanup.sh --verbose
```

## 🔧 Quick Aliases

Add these aliases to your shell for easy access:

```bash
# Add to ~/.zshrc (or ~/.bashrc for bash)
# Replace /path/to/ with the actual path to your script
echo 'alias cleanup-dry="/path/to/macos_dev_cleanup.sh --dry-run --verbose"' >> ~/.zshrc
echo 'alias cleanup-safe="/path/to/macos_dev_cleanup.sh --verbose"' >> ~/.zshrc
echo 'alias cleanup-quick="/path/to/macos_dev_cleanup.sh"' >> ~/.zshrc
echo 'alias cleanup-help="/path/to/macos_dev_cleanup.sh --help"' >> ~/.zshrc
source ~/.zshrc

# Now you can use:
cleanup-dry    # Test what will be cleaned
cleanup-safe   # Run with verbose output  
cleanup-quick  # Quick cleanup
cleanup-help   # Show help
```

## ✨ Features

- **Safe & Smart**: Only cleans caches and temporary files, never touches your code or documents
- **Comprehensive**: Covers development tools, browsers, package managers, and system files
- **Interactive**: Asks for confirmation before destructive operations
- **Detailed Logging**: Creates logs in the script directory for audit trail
- **Dependency Checks**: Validates required tools before running

## 🎯 What It Cleans

### Development Tools
- JetBrains IDEs (IntelliJ, PyCharm, etc.)
- Visual Studio Code
- Xcode DerivedData and Archives

### Programming Languages
- Go build cache, language server, imports
- Python pip cache, Nuitka compiler cache
- Node.js npm cache, Yarn cache
- Ruby gem cache
- Java/Scala (Gradle, Coursier)

### Package Managers
- Homebrew cache and cleanup
- System package caches

### Browsers
- Chrome, Edge, Safari, Firefox caches

### System & Apps
- Docker system cleanup
- User logs and system logs
- Temporary files and Trash
- Application container data (Slack, Zoom, etc.)

## 📋 Usage Options

```bash
# Dry run (see what would be cleaned)
./macos_dev_cleanup.sh --dry-run

# Verbose output
./macos_dev_cleanup.sh --verbose

# Quick cleanup (minimal output)
./macos_dev_cleanup.sh

# Get help
./macos_dev_cleanup.sh --help
```

## 🛡️ Safety Features

- **Dry-run mode**: Test before running
- **Confirmation prompts**: For destructive operations (Docker, system logs, Trash)
- **Dependency validation**: Checks for required tools
- **Error handling**: Graceful failure with detailed logging
- **Comprehensive logging**: Every action is logged with timestamps

## 📊 Expected Results

Typical space savings:
- **Docker cleanup**: 20-35 GB (if you use Docker heavily)
- **Development caches**: 5-15 GB
- **Browser caches**: 2-8 GB
- **Package manager caches**: 1-5 GB
- **System logs**: 1-3 GB

**Total**: Usually 10-50 GB depending on your usage

## 🔧 Requirements

- macOS (tested on macOS 12+)
- `bc` command (install with `brew install bc`)
- Optional: Docker, Homebrew, Ruby, Node.js (for their respective cleanups)

## 📝 Logs

Logs are saved in the script directory as `macos_cleanup_YYYYMMDD_HHMMSS.log` and include:
- Timestamp of every action
- Success/failure status
- Space freed for each operation
- Error details if any occur

## ⚠️ Important Notes

1. **Always run dry-run first**: `./macos_dev_cleanup.sh --dry-run --verbose`
2. **Restart after cleanup**: Restart your Mac to see updated storage calculations
3. **Check logs**: Review the log file if you encounter any issues
4. **Backup important data**: While the script is safe, always have backups

## 🤝 Contributing

Feel free to submit issues or pull requests to improve the script!

## 📄 License

This script is provided as-is for educational and personal use. Use at your own risk.
