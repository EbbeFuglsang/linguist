#!/bin/bash

# Requirements: jq, git, linguist (with URScript support)

JSON_FILE="repos.json"
CONFIRMED_FILE="confirmed_urscript_repos.txt"
TEMP_DIR="./temp_repos"

mkdir -p "$TEMP_DIR"
> "$CONFIRMED_FILE"

# Read each repo URL from the JSON
jq -r '.[].html_url' "$JSON_FILE" | while read -r repo_url; do
    echo "Processing $repo_url..."

    repo_name=$(basename "$repo_url")
    repo_dir="$TEMP_DIR/$repo_name"

    # Clone the repo
    git clone --depth 1 "$repo_url" "$repo_dir" &>/dev/null
    if [ $? -ne 0 ]; then
        echo "Failed to clone $repo_url"
        continue
    fi

    # Run linguist to detect languages
    detected_languages=$(cd "$repo_dir" && bundle exec ../bin/github-linguist --breakdown | grep -i 'URScript')

    if [ ! -z "$detected_languages" ]; then
        echo "$repo_url" >> "$CONFIRMED_FILE"
        echo "✅ URScript detected in $repo_url"
    else
        echo "❌ URScript not found in $repo_url"
    fi

    # Clean up
    rm -rf "$repo_dir"
done

echo "Done. Confirmed URScript repos saved in $CONFIRMED_FILE."
