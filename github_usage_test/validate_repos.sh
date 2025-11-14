#!/bin/bash

# Requirements: jq, git, linguist (with URScript support)


JSON_FILE="repos.json"
CONFIRMED_FILE="confirmed_urscript_repos.json"
REJECTED_FILE="rejected_urscript_repos.json"


already_processed=$(cat "$CONFIRMED_FILE")
already_rejected=$(cat "$REJECTED_FILE")

TEMP_DIR="./temp_repos"

mkdir -p "$TEMP_DIR"
if [ -z "$already_processed" ]; then
  echo "[" > "$CONFIRMED_FILE"
  echo "[" > "$REJECTED_FILE"
fi

total=$(jq length "$JSON_FILE")
count=0

# Read each repo URL from the JSON
jq -r '.[].html_url' "$JSON_FILE" | while read -r repo_url; do
    echo "Processing $repo_url..."


    repo_name=$(basename "$repo_url")
    repo_dir="$TEMP_DIR/$repo_name"

    url_found=$(echo $already_processed | grep -i "$repo_url")
    if [ ! -z "$url_found" ]; then
        echo "[$count/$total] Skipping already processed repo: $repo_url"
        count=$((count + 1))
        continue
    fi

    url_found=$(echo $already_rejected | grep -i "$repo_url")
    if [ ! -z "$url_found" ]; then
        echo "[$count/$total] Skipping already processed repo: $repo_url"
        count=$((count + 1))
        continue
    fi



    git clone --depth 1 "$repo_url" "$repo_dir" &>/dev/null
    if [ $? -ne 0 ]; then
        echo "Failed to clone $repo_url"
        continue
    fi

    #detected_languages=$(cd "$repo_dir" && bundle exec ../bin/github-linguist --breakdown | grep -i 'URScript')
    detected_languages=$(cd "$repo_dir" && bundle exec ../bin/github-linguist --breakdown 2>/dev/null | grep -i 'URScript')

    entry="{\"full_name\": \"$(jq -r --arg url "$repo_url" '.[] | select(.html_url == $url) | .full_name' "$JSON_FILE")\", \"owner\": \"$(jq -r --arg url "$repo_url" '.[] | select(.html_url == $url) | .owner' "$JSON_FILE")\", \"html_url\": \"$repo_url\"}"

    if [ ! -z "$detected_languages" ]; then
        echo "  $entry," >> "$CONFIRMED_FILE"
        echo "✅ URScript detected in $repo_url"
    else
        echo "  $entry," >> "$REJECTED_FILE"
        echo "❌ URScript not found in $repo_url"
    fi

    rm -rf "$repo_dir"

    count=$((count + 1))
    echo "[$count/$total] Processing $repo_url..."

done


# Remove trailing commas and close JSON arrays
sed -i '$ s/,$//' "$CONFIRMED_FILE"
echo "]" >> "$CONFIRMED_FILE"

sed -i '$ s/,$//' "$REJECTED_FILE"
echo "]" >> "$REJECTED_FILE"

echo "Done. Confirmed repos saved in $CONFIRMED_FILE, rejected in $REJECTED_FILE."


echo "Done. Confirmed URScript repos saved in $CONFIRMED_FILE."
