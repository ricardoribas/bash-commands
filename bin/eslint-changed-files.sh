#!/usr/bin/env bash

set -o nounset
set -o errexit
set -o pipefail

if ! command -v git &> /dev/null; then
    echo "Error: git is not installed or not in PATH" >&2
    exit 1
fi

if ! git rev-parse --git-dir &> /dev/null; then
    echo "Error: Not a git repository" >&2
    exit 1
fi

if ! command -v npx &> /dev/null; then
    echo "Error: npx is not installed or not in PATH" >&2
    exit 1
fi

CURRENT_BRANCH=$(git branch | grep '*' | awk '{print $2}')

FIRST_BRANCH_COMMIT=$(git log --reverse --oneline | grep 'into master' | tail -1 | awk '{ print $1 }')

FILES_CHANGED=$(git diff --name-only "$FIRST_BRANCH_COMMIT")

VALID_FILES=()
for FILE in $FILES_CHANGED; do
    if [ -f "$FILE" ] && [[ "$FILE" =~ .*\.js$ ]]; then
        VALID_FILES+=("$FILE")
    fi
done

if [ "${#VALID_FILES[@]}" -gt 0 ]; then
    npx eslint "${VALID_FILES[@]}"
else 
    echo "no files to validate"
fi
