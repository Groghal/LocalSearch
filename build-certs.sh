#!/bin/bash

# Configuration
CERTS_DIR="certs"

# Try to load DATA_PATH from .env, fallback to ./data
if [ -f .env ]; then
    DATA_PATH=$(grep "^DATA_PATH=" .env | cut -d '=' -f2)
fi
DATA_PATH="${DATA_PATH:-./data}"
BUNDLE_FILE="$DATA_PATH/ca-bundle.crt"

echo "=== Firecrawl + SearXNG Certificate Bundler ==="

# Create or clear the bundle file
> "$BUNDLE_FILE"

# Find all .crt and .pem files in the certs directory
shopt -s nullglob
FILES=("$CERTS_DIR"/*.crt "$CERTS_DIR"/*.pem "$CERTS_DIR"/*.cer)

if [ ${#FILES[@]} -eq 0 ]; then
    echo "No certificates found in $CERTS_DIR. Creating an empty $BUNDLE_FILE."
    touch "$BUNDLE_FILE"
else
    echo "Processing ${#FILES[@]} certificates..."
    for f in "${FILES[@]}"; do
        echo "Adding $(basename "$f")..."
        cat "$f" >> "$BUNDLE_FILE"
        echo "" >> "$BUNDLE_FILE" # Ensure newline between certs
    done
    echo "SUCCESS: $BUNDLE_FILE created with ${#FILES[@]} certificates."
fi

echo "==============================================="
