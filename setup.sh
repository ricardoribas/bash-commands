#!/bin/bash

set -euo pipefail

CWD=$(pwd)
BIN_DIR="$CWD/bin"

# Check if bin directory exists
if [ ! -d "$BIN_DIR" ]; then
    echo "Error: bin directory not found at $BIN_DIR" >&2
    exit 1
fi

# Detect shell and determine config file
if [ -n "${ZSH_VERSION:-}" ]; then
    CONFIG_FILE="$HOME/.zshrc"
elif [ -n "${BASH_VERSION:-}" ]; then
    # Check for .bash_profile (macOS) or .bashrc (Linux)
    if [ -f "$HOME/.bash_profile" ]; then
        CONFIG_FILE="$HOME/.bash_profile"
    else
        CONFIG_FILE="$HOME/.bashrc"
    fi
else
    CONFIG_FILE="$HOME/.bash_profile"
fi

# Create config file if it doesn't exist
if [ ! -f "$CONFIG_FILE" ]; then
    echo "Creating $CONFIG_FILE..."
    touch "$CONFIG_FILE"
fi

# Check if already configured
if grep -q "BASH_COMMANDS_HOME=$CWD" "$CONFIG_FILE" 2>/dev/null; then
    echo "bash-commands is already configured in $CONFIG_FILE"
    echo "BASH_COMMANDS_HOME is set to: $CWD"
    
    # Check if PATH is already set
    if grep -q "BASH_COMMANDS_HOME/bin" "$CONFIG_FILE" 2>/dev/null; then
        echo "PATH is already configured"
        exit 0
    else
        echo "Adding PATH configuration..."
        echo "export PATH=\$BASH_COMMANDS_HOME/bin:\$PATH" >> "$CONFIG_FILE"
    fi
else
    echo "Configuring bash-commands in $CONFIG_FILE..."
    echo "" >> "$CONFIG_FILE"
    echo "# bash-commands configuration" >> "$CONFIG_FILE"
    echo "export BASH_COMMANDS_HOME=$CWD" >> "$CONFIG_FILE"
    echo "export PATH=\$BASH_COMMANDS_HOME/bin:\$PATH" >> "$CONFIG_FILE"
fi

echo ""
echo "Setup completed successfully!"
echo "BASH_COMMANDS_HOME: $CWD"
echo "Config file: $CONFIG_FILE"
echo ""
echo "To use the commands in this session, run:"
echo "  source $CONFIG_FILE"
echo ""
echo "Or open a new terminal window."
