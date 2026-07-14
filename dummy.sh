#!/usr/bin/env bash

# Exit immediately if any command fails
set -e

# Target directory matching our QML structure
TARGET_DIR="contents/ui/icons"

# Ensure the directory exists
mkdir -p "$TARGET_DIR"

# Check if ImageMagick is installed
if ! command -v convert &> /dev/null; then
    echo "❌ Error: 'convert' (ImageMagick) is required to generate real dummy GIFs."
    echo "Please install it using your package manager:"
    echo "  Ubuntu/Debian: sudo apt install imagemagick"
    echo "  Fedora:        sudo dnf install ImageMagick"
    echo "  Arch Linux:    sudo pacman -S imagemagick"
    exit 1
fi

echo "🎨 Generating dummy animated GIFs in $TARGET_DIR..."

# Helper function to generate a 2-frame blinking animated GIF with text
create_gif() {
    local filename="$1"
    local text="$2"
    local color1="$3"
    local color2="$4"

    # Frame 1: Primary Color
    convert -size 48x48 canvas:"$color1" -fill white -gravity Center -pointsize 10 -draw "text 0,0 '$text'" /tmp/frame1.gif
    # Frame 2: Secondary Color (for blinking effect)
    convert -size 48x48 canvas:"$color2" -fill white -gravity Center -pointsize 10 -draw "text 0,0 '$text'" /tmp/frame2.gif

    # Combine frames into an infinitely looping animated GIF (50ms delay per frame)
    convert -delay 50 /tmp/frame1.gif /tmp/frame2.gif -loop 0 "$TARGET_DIR/$filename"

    # Clean up temporary frames
    rm /tmp/frame1.gif /tmp/frame2.gif

    echo "  ✅ Generated $filename ($text)"
}

# Define filenames, labels, and color hex values (Frame 1 & Frame 2)
# Green tones for safe/distant deadlines, transitioning to yellow, orange, and blinking red for urgent ones
create_gif "90d-plus.gif"        "90d+"    "#2e7d32" "#1b5e20"
create_gif "60d-plus.gif"        "60d+"    "#43a047" "#2e7d32"
create_gif "30d-plus.gif"        "30d+"    "#c0ca33" "#9e9d24"
create_gif "21d-plus.gif"        "21d+"    "#fdd835" "#fbc02d"
create_gif "14d-plus.gif"        "14d+"    "#ffb300" "#f57c00"
create_gif "7d-plus.gif"         "7d+"     "#fb8c00" "#e65100"
create_gif "urgent-under7d.gif"  "URGENT"  "#e53935" "#b71c1c"

echo "🎉 All dummy animated GIFs generated successfully!"
