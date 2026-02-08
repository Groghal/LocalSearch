#!/bin/bash

# Configuration
BACKUP_DIR="./backups"
DATA_DIR="./data"
ENV_FILE=".env"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")

# Ensure backup directory exists
mkdir -p "$BACKUP_DIR"

function backup() {
    echo "📦 Creating backup..."
    
    if command -v zip &> /dev/null; then
        local backup_file="$BACKUP_DIR/backup_$TIMESTAMP.zip"
        zip -r "$backup_file" "$DATA_DIR" "$ENV_FILE" -x "*.log" "*.tmp"
    elif command -v tar &> /dev/null; then
        local backup_file="$BACKUP_DIR/backup_$TIMESTAMP.tar.gz"
        tar -czf "$backup_file" --exclude="*.log" --exclude="*.tmp" "$DATA_DIR" "$ENV_FILE"
    else
        echo "❌ neither 'zip' nor 'tar' command found. Cannot create backup."
        exit 1
    fi
    
    if [ $? -eq 0 ]; then
        echo "✅ Backup created: $backup_file"
    else
        echo "❌ Backup failed!"
        exit 1
    fi
}

function update() {
    echo "🔄 Starting update process..."
    
    # Always backup first
    backup
    
    echo "⬇️  Pulling latest images..."
    docker-compose pull
    
    echo "🚀 Recreating containers..."
    docker-compose up -d --remove-orphans
    
    echo "Dv Pruning old images..."
    docker image prune -f
    
    echo "✅ Update complete!"
}

function export_project() {
    echo "🚚 Preparing migration export..."
    
    if command -v zip &> /dev/null; then
        local export_file="$BACKUP_DIR/export_$TIMESTAMP.zip"
        # Zip everything needed for migration including data
        zip -r "$export_file" \
            docker-compose.yml \
            manage.sh \
            .env \
            .env.example \
            .gitignore \
            data \
            -x "*.log" "*.tmp"
            
    elif command -v tar &> /dev/null; then
        local export_file="$BACKUP_DIR/export_$TIMESTAMP.tar.gz"
        tar -czf "$export_file" \
            --exclude="*.log" --exclude="*.tmp" \
            docker-compose.yml \
            manage.sh \
            .env \
            .env.example \
            .gitignore \
            data
    else
        echo "❌ neither 'zip' nor 'tar' command found. Cannot create export."
        exit 1
    fi

    if [ $? -eq 0 ]; then
        echo "✅ Export archive created: $export_file"
        echo "   You can copy this file to your new server."
    else
        echo "❌ Export failed!"
        exit 1
    fi
}

# Main menu
case "$1" in
    backup)
        backup
        ;;
    update)
        update
        ;;
    export)
        export_project
        ;;
    *)
        echo "Usage: $0 {backup|update|export}"
        exit 1
        ;;
esac
