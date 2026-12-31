#!/bin/bash

function main() {
  # Get a random wallpaper from Slideshow directory
  wallpaper=$(fd -e png -e jpg -e jpeg -e webp . ~/Pictures/Wallpapers/ | shuf -n1)

  # Check if a wallpaper was found
  if [ -z "$wallpaper" ]; then
    echo "No wallpapers found in ~/Pictures/Wallpapers/"
    exit 1
  fi

  echo "Selected wallpaper: $wallpaper"

  # Update the wallpaper used by the lock screen (the layout is in hyprlock.conf)
  mkdir -p ~/.cache/hyprlock-cyberacme
  cat >~/.cache/hyprlock-cyberacme/wallpaper.conf.new <<EOF
background {
    monitor =
    path = $wallpaper
    
    blur_size = 5
    blur_passes = 0
    noise = 0.0117
    brightness = 0.8000
    vibrancy = 0.2100
    vibrancy_darkness = 0.0
}
EOF
  mv ~/.cache/hyprlock-cyberacme/wallpaper.conf.new ~/.cache/hyprlock-cyberacme/wallpaper.conf

  echo "Hyprlock background updated. Sleeping for 1 minutes..."
  sleep 1m

  # Recursively call main to update again
  main
}

# Start the slideshow
main
