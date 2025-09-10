#!/bin/bash

# macOS Developer Cleanup Script
# Safe cleanup for developers - removes caches, logs, and temporary files
# Based on community recommendations from GitHub and Reddit

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
DRY_RUN=false
VERBOSE=false
TOTAL_SAVED=0
LOG_FILE="$(dirname "$0")/macos_cleanup_$(date +%Y%m%d_%H%M%S).log"
ERRORS=0
WARNINGS=0

# Dependency check function
check_dependencies() {
    local missing_deps=()
    
    # Check for bc (required for calculations)
    if ! command -v bc &> /dev/null; then
        missing_deps+=("bc")
    fi
    
    # Check for essential commands (warn if missing but don't fail)
    local optional_commands=("docker" "brew" "gem" "purge" "atsutil" "dscacheutil")
    for cmd in "${optional_commands[@]}"; do
        if ! command -v "$cmd" &> /dev/null; then
            print_warning "$cmd not found - some cleanup features will be skipped"
            ((WARNINGS++))
        fi
    done
    
    # Fail if critical dependencies are missing
    if [ ${#missing_deps[@]} -gt 0 ]; then
        print_error "Missing critical dependencies: ${missing_deps[*]}"
        print_error "Please install missing dependencies:"
        for dep in "${missing_deps[@]}"; do
            case $dep in
                "bc")
                    print_error "  brew install bc"
                    ;;
            esac
        done
        exit 1
    fi
    
    print_success "All critical dependencies found"
}

# Logging function
log_action() {
    local action="$1"
    local details="$2"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] $action: $details" >> "$LOG_FILE"
}

# Confirmation function
confirm_action() {
    local message="$1"
    local default="${2:-n}"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        return 0
    fi
    
    while true; do
        if [[ "$default" == "y" ]]; then
            read -p "$message [Y/n]: " -r response
            response=${response:-y}
        else
            read -p "$message [y/N]: " -r response
            response=${response:-n}
        fi
        
        case $response in
            [Yy]|[Yy][Ee][Ss]) return 0 ;;
            [Nn]|[Nn][Oo]) return 1 ;;
            *) echo "Please answer yes or no." ;;
        esac
    done
}

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to get size of directory/file in KB
get_size() {
    if [[ -e "$1" ]]; then
        du -sk "$1" 2>/dev/null | cut -f1
    else
        echo "0"
    fi
}

# Function to safely delete with size reporting
safe_delete() {
    local path="$1"
    local description="$2"

    if [[ -e "$path" ]]; then
        local size_before=$(get_size "$path")

        if [[ "$DRY_RUN" == "true" ]]; then
            print_status "Would delete $description: $((size_before/1024)) MB"
            log_action "DRY_RUN" "Would delete $description: $((size_before/1024)) MB"
        else
            if [[ "$VERBOSE" == "true" ]]; then
                print_status "Deleting $description ($((size_before/1024)) MB)..."
            fi

            log_action "DELETE_START" "Deleting $description ($((size_before/1024)) MB)"
            
            if rm -rf "$path"; then
                TOTAL_SAVED=$((TOTAL_SAVED + size_before))
                print_success "Cleaned $description: $((size_before/1024)) MB freed"
                log_action "DELETE_SUCCESS" "Cleaned $description: $((size_before/1024)) MB freed"
            else
                print_error "Failed to clean $description"
                log_action "DELETE_ERROR" "Failed to clean $description"
                ((ERRORS++))
            fi
        fi
    elif [[ "$VERBOSE" == "true" ]]; then
        print_status "$description not found, skipping..."
        log_action "SKIP" "$description not found, skipping"
    fi
}

# Function to clean directory contents but keep the directory
clean_directory_contents() {
    local path="$1"
    local description="$2"

    if [[ -d "$path" ]]; then
        local size_before=$(get_size "$path")

        if [[ "$DRY_RUN" == "true" ]]; then
            print_status "Would clean $description contents: $((size_before/1024)) MB"
            log_action "DRY_RUN" "Would clean $description contents: $((size_before/1024)) MB"
        else
            if [[ "$VERBOSE" == "true" ]]; then
                print_status "Cleaning $description contents ($((size_before/1024)) MB)..."
            fi

            log_action "CLEAN_START" "Cleaning $description contents ($((size_before/1024)) MB)"
            
            if find "$path" -mindepth 1 -maxdepth 1 -exec rm -rf {} +; then
                local size_after=$(get_size "$path")
                local freed=$((size_before - size_after))

                if [[ $freed -gt 0 ]]; then
                    TOTAL_SAVED=$((TOTAL_SAVED + freed))
                    print_success "Cleaned $description: $((freed/1024)) MB freed"
                    log_action "CLEAN_SUCCESS" "Cleaned $description: $((freed/1024)) MB freed"
                else
                    log_action "CLEAN_NO_CHANGE" "No files found in $description"
                fi
            else
                print_error "Failed to clean $description contents"
                log_action "CLEAN_ERROR" "Failed to clean $description contents"
                ((ERRORS++))
            fi
        fi
    elif [[ "$VERBOSE" == "true" ]]; then
        print_status "$description not found, skipping..."
        log_action "SKIP" "$description not found, skipping"
    fi
}

# Help function
show_help() {
    echo "macOS Developer Cleanup Script"
    echo ""
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -d, --dry-run    Show what would be cleaned without actually deleting"
    echo "  -v, --verbose    Show detailed output"
    echo "  -h, --help       Show this help message"
    echo ""
    echo "This script safely cleans:"
    echo "  • Development tool caches (JetBrains, VS Code, Xcode)"
    echo "  • Browser caches (Chrome, Safari, Edge, Firefox)"
    echo "  • Docker build cache and unused images"
    echo "  • Programming language caches (Go, Python, Node.js, etc.)"
    echo "  • System logs and temporary files"
    echo "  • Application container data (safe selections)"
    echo ""
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -d|--dry-run)
            DRY_RUN=true
            shift
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

# Main cleanup function
main_cleanup() {
    print_status "Starting macOS cleanup..."
    log_action "CLEANUP_START" "macOS cleanup script started"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        print_warning "DRY RUN MODE - No files will be deleted"
        log_action "DRY_RUN_MODE" "Script running in dry-run mode"
    fi

    # 1. Development Tool Caches (Highest Impact)
    echo -e "\n${BLUE}=== Development Tool Caches ===${NC}"

    # JetBrains IDEs (IntelliJ, PyCharm, etc.)
    clean_directory_contents "$HOME/Library/Caches/JetBrains" "JetBrains IDE caches"

    # Visual Studio Code
    clean_directory_contents "$HOME/Library/Caches/com.microsoft.VSCode" "VS Code caches"

    # Xcode
    safe_delete "$HOME/Library/Developer/Xcode/DerivedData" "Xcode DerivedData"
    clean_directory_contents "$HOME/Library/Developer/Xcode/Archives" "Xcode Archives"

    # 2. Programming Language Caches
    echo -e "\n${BLUE}=== Programming Language Caches ===${NC}"

    # Go
    clean_directory_contents "$HOME/Library/Caches/go-build" "Go build cache"
    clean_directory_contents "$HOME/Library/Caches/gopls" "Go language server cache"
    clean_directory_contents "$HOME/Library/Caches/goimports" "Go imports cache"
    clean_directory_contents "$HOME/Library/Caches/golangci-lint" "golangci-lint cache"
    clean_directory_contents "$HOME/Library/Caches/staticcheck" "staticcheck cache"

    # Python
    clean_directory_contents "$HOME/Library/Caches/pip" "Python pip cache"
    clean_directory_contents "$HOME/Library/Caches/Nuitka" "Nuitka Python compiler cache"

    # Node.js and package managers
    clean_directory_contents "$HOME/.npm/_cacache" "npm cache"
    clean_directory_contents "$HOME/Library/Caches/yarn" "Yarn cache"

    # Java/Scala
    clean_directory_contents "$HOME/Library/Caches/Coursier" "Coursier Scala cache"
    clean_directory_contents "$HOME/.gradle/caches" "Gradle caches"

    # Ruby
    if command -v gem &> /dev/null; then
        if [[ "$DRY_RUN" != "true" ]]; then
            log_action "GEM_CLEANUP_START" "Starting Ruby gem cleanup"
            if gem cleanup; then
                print_success "Cleaned Ruby gem cache"
                log_action "GEM_CLEANUP_SUCCESS" "Ruby gem cache cleaned successfully"
            else
                print_error "Failed to clean Ruby gem cache"
                log_action "GEM_CLEANUP_ERROR" "Failed to clean Ruby gem cache"
                ((ERRORS++))
            fi
        else
            print_status "Would clean Ruby gem cache"
            log_action "DRY_RUN" "Would clean Ruby gem cache"
        fi
    else
        log_action "SKIP" "Ruby gem not found, skipping gem cleanup"
    fi

    # 3. Package Manager Caches
    echo -e "\n${BLUE}=== Package Manager Caches ===${NC}"

    # Homebrew
    clean_directory_contents "$HOME/Library/Caches/Homebrew" "Homebrew cache"
    if command -v brew &> /dev/null && [[ "$DRY_RUN" != "true" ]]; then
        log_action "HOMEBREW_CLEANUP_START" "Starting Homebrew cleanup"
        if brew cleanup --prune=all; then
            print_success "Cleaned Homebrew packages"
            log_action "HOMEBREW_CLEANUP_SUCCESS" "Homebrew packages cleaned successfully"
        else
            print_error "Failed to clean Homebrew packages"
            log_action "HOMEBREW_CLEANUP_ERROR" "Failed to clean Homebrew packages"
            ((ERRORS++))
        fi
    elif command -v brew &> /dev/null && [[ "$DRY_RUN" == "true" ]]; then
        print_status "Would clean Homebrew packages"
        log_action "DRY_RUN" "Would clean Homebrew packages"
    else
        log_action "SKIP" "Homebrew not found, skipping brew cleanup"
    fi

    # 4. Docker Cleanup
    echo -e "\n${BLUE}=== Docker Cleanup ===${NC}"

    if command -v docker &> /dev/null; then
        if [[ "$DRY_RUN" != "true" ]]; then
            # Ask for confirmation before Docker cleanup
            if confirm_action "Docker cleanup will remove ALL unused containers, images, volumes, and networks. Continue?" "n"; then
                log_action "DOCKER_CLEANUP_START" "Starting Docker system cleanup"
                if docker system prune -af --volumes; then
                    print_success "Cleaned Docker system"
                    log_action "DOCKER_CLEANUP_SUCCESS" "Docker system cleaned successfully"
                else
                    print_error "Failed to clean Docker system"
                    log_action "DOCKER_CLEANUP_ERROR" "Failed to clean Docker system"
                    ((ERRORS++))
                fi
            else
                print_warning "Skipping Docker cleanup (user declined)"
                log_action "DOCKER_CLEANUP_SKIP" "Docker cleanup skipped by user"
            fi
        else
            print_status "Would clean Docker system (images, containers, volumes, cache)"
            log_action "DRY_RUN" "Would clean Docker system (images, containers, volumes, cache)"
        fi
    else
        log_action "SKIP" "Docker not found, skipping Docker cleanup"
    fi

    # Clean Docker Desktop data
    clean_directory_contents "$HOME/Library/Containers/com.docker.docker/Data/log" "Docker Desktop logs"

    # 5. Browser Caches
    echo -e "\n${BLUE}=== Browser Caches ===${NC}"

    # Google Chrome
    clean_directory_contents "$HOME/Library/Caches/Google" "Google Chrome cache"

    # Microsoft Edge
    clean_directory_contents "$HOME/Library/Caches/Microsoft Edge" "Microsoft Edge cache"

    # Safari
    clean_directory_contents "$HOME/Library/Caches/com.apple.Safari" "Safari cache"

    # Firefox
    clean_directory_contents "$HOME/Library/Caches/Firefox" "Firefox cache"

    # 6. Application Container Cleanup (Safe selections)
    echo -e "\n${BLUE}=== Application Container Cleanup ===${NC}"

    # UnzipAnyFile (often contains temp extractions)
    clean_directory_contents "$HOME/Library/Containers/com.Ababe.UnzipAnyFile/Data" "UnzipAnyFile temp data"

    # Communication app logs (safe to clean)
    clean_directory_contents "$HOME/Library/Containers/com.tinyspeck.slackmacgap/Data/Library/Application Support/Slack/logs" "Slack logs"
    clean_directory_contents "$HOME/Library/Containers/com.tinyspeck.slackmacgap/Data/Library/Application Support/Slack/Cache" "Slack cache"

    # Zoom cache
    clean_directory_contents "$HOME/Library/Caches/us.zoom.xos" "Zoom cache"

    # 7. System Cleanup
    echo -e "\n${BLUE}=== System Cleanup ===${NC}"

    # User logs
    clean_directory_contents "$HOME/Library/Logs" "User logs"

    # System logs (requires sudo)
    if [[ "$DRY_RUN" != "true" ]]; then
        if confirm_action "Clean system logs? This requires sudo and removes log files from /private/var/log/" "n"; then
            log_action "SYSTEM_LOGS_START" "Starting system logs cleanup"
            
            if sudo rm -rf /private/var/log/*.log*; then
                print_success "Cleaned system logs"
                log_action "SYSTEM_LOGS_SUCCESS" "System logs cleaned successfully"
            else
                print_error "Failed to clean system logs (may require admin privileges)"
                log_action "SYSTEM_LOGS_ERROR" "Failed to clean system logs"
                ((ERRORS++))
            fi
            
            if sudo rm -rf /private/var/log/asl/*.asl; then
                print_success "Cleaned ASL logs"
                log_action "ASL_LOGS_SUCCESS" "ASL logs cleaned successfully"
            else
                print_error "Failed to clean ASL logs"
                log_action "ASL_LOGS_ERROR" "Failed to clean ASL logs"
                ((ERRORS++))
            fi
        else
            print_warning "Skipping system logs cleanup (user declined)"
            log_action "SYSTEM_LOGS_SKIP" "System logs cleanup skipped by user"
        fi
    else
        print_status "Would clean system logs"
        log_action "DRY_RUN" "Would clean system logs"
    fi

    # Temporary files
    clean_directory_contents "/tmp" "Temporary files"
    
    # User Trash with confirmation
    if [[ "$DRY_RUN" != "true" ]]; then
        if confirm_action "Empty user Trash? This will permanently delete all files in ~/.Trash" "n"; then
            clean_directory_contents "$HOME/.Trash" "User Trash"
        else
            print_warning "Skipping Trash cleanup (user declined)"
            log_action "TRASH_SKIP" "Trash cleanup skipped by user"
        fi
    else
        clean_directory_contents "$HOME/.Trash" "User Trash"
    fi

    # iOS Device backups (be careful - only remove if explicitly wanted)
    # Uncomment the next line if you want to remove iOS backups
    # clean_directory_contents "$HOME/Library/Application Support/MobileSync/Backup" "iOS device backups"

    # 8. Final cleanup
    echo -e "\n${BLUE}=== Final Steps ===${NC}"

    if [[ "$DRY_RUN" != "true" ]]; then
        # Purge inactive memory
        if command -v purge &> /dev/null; then
            log_action "MEMORY_PURGE_START" "Starting memory purge"
            if sudo purge; then
                print_success "Purged inactive memory"
                log_action "MEMORY_PURGE_SUCCESS" "Memory purged successfully"
            else
                print_error "Failed to purge memory"
                log_action "MEMORY_PURGE_ERROR" "Failed to purge memory"
                ((ERRORS++))
            fi
        else
            log_action "SKIP" "purge command not found, skipping memory purge"
        fi

        # Clear font caches
        if command -v atsutil &> /dev/null; then
            log_action "FONT_CACHE_START" "Starting font cache cleanup"
            if sudo atsutil databases -remove; then
                print_success "Cleared font caches"
                log_action "FONT_CACHE_SUCCESS" "Font caches cleared successfully"
            else
                print_error "Failed to clear font caches"
                log_action "FONT_CACHE_ERROR" "Failed to clear font caches"
                ((ERRORS++))
            fi
        else
            log_action "SKIP" "atsutil command not found, skipping font cache cleanup"
        fi

        # Clear DNS cache
        if command -v dscacheutil &> /dev/null; then
            log_action "DNS_CACHE_START" "Starting DNS cache flush"
            if sudo dscacheutil -flushcache; then
                print_success "Cleared DNS cache"
                log_action "DNS_CACHE_SUCCESS" "DNS cache cleared successfully"
            else
                print_error "Failed to clear DNS cache"
                log_action "DNS_CACHE_ERROR" "Failed to clear DNS cache"
                ((ERRORS++))
            fi
        else
            log_action "SKIP" "dscacheutil command not found, skipping DNS cache cleanup"
        fi
    fi

    # Summary
    echo -e "\n${GREEN}=== Cleanup Summary ===${NC}"
    
    # Log summary
    log_action "CLEANUP_SUMMARY" "Cleanup completed with $ERRORS errors and $WARNINGS warnings"
    log_action "TOTAL_SAVED" "Total space saved: $TOTAL_SAVED KB"

    if [[ "$DRY_RUN" == "true" ]]; then
        print_status "DRY RUN completed - no files were actually deleted"
        log_action "DRY_RUN_COMPLETE" "Dry run completed successfully"
    else
        local total_gb=$(echo "scale=2; $TOTAL_SAVED/1024/1024" | bc 2>/dev/null || echo "0")
        print_success "Cleanup completed!"
        print_success "Total space freed: ${total_gb} GB"
        print_status "Restart your Mac to see updated storage calculations"
        
        if [[ $ERRORS -gt 0 ]]; then
            print_warning "Cleanup completed with $ERRORS errors. Check log: $LOG_FILE"
        fi
        
        if [[ $WARNINGS -gt 0 ]]; then
            print_warning "Cleanup completed with $WARNINGS warnings. Some features may have been skipped."
        fi
        
        print_status "Detailed log saved to: $LOG_FILE"
        log_action "CLEANUP_COMPLETE" "Cleanup completed successfully"
    fi
}

# Initialize logging
log_action "SCRIPT_START" "macOS cleanup script initialized"

# Check dependencies first
check_dependencies

# Run main function
main_cleanup

# Final log entry
log_action "SCRIPT_END" "macOS cleanup script finished"

# Exit with appropriate code
if [[ $ERRORS -gt 0 ]]; then
    exit 1
else
    exit 0
fi
