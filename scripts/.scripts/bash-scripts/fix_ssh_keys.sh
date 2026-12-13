#!/usr/bin/env bash

# Fix permissions for SSH private (600) and public (644) keys in a directory.

set -euo pipefail

DRY_RUN=false
RECURSIVE=false
TARGET_DIR="${HOME}/.ssh"

usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS] [DIRECTORY]

Loop through DIRECTORY (default: ~/.ssh) and fix permissions based on SSH key type:
  - Private keys -> 600
  - Public keys  -> 644

Options:
  -n, --dry-run     Show what would change without modifying permissions
  -r, --recursive   Recurse into subdirectories
  -h, --help        Show this help message and exit
EOF
}

parse_args() {
    local dir_set=false

    while [[ $# -gt 0 ]]; do
        case "$1" in
            -n|--dry-run)
                DRY_RUN=true
                shift
                ;;
            -r|--recursive)
                RECURSIVE=true
                shift
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            --)
                shift
                break
                ;;
            -*)
                echo "Error: Unknown option '$1'" >&2
                usage >&2
                exit 1
                ;;
            *)
                if [[ "$dir_set" == true ]]; then
                    echo "Error: Multiple directories specified ('$TARGET_DIR' and '$1')" >&2
                    usage >&2
                    exit 1
                fi
                TARGET_DIR="$1"
                dir_set=true
                shift
                ;;
        esac
    done

    if [[ $# -gt 0 ]]; then
        if [[ "$dir_set" == true || $# -gt 1 ]]; then
            echo "Error: Unexpected arguments: $*" >&2
            usage >&2
            exit 1
        fi
        TARGET_DIR="$1"
    fi
}

# Print "private" or "public" to stdout if the file is a recognized SSH key.
# Returns 1 for non-key SSH metadata files or unrecognized files.
detect_key_type() {
    local file="$1"
    local filename
    filename=$(basename -- "$file")

    # Never reclassify SSH configuration or host/authorization files as keys.
    case "$filename" in
        config|known_hosts|known_hosts.*|authorized_keys|authorized_keys2|environment|rc)
            return 1
            ;;
    esac

    local line
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%$'\r'}"

        # Skip leading blank lines or comments before checking the key header.
        if [[ -z "$line" || "$line" == \#* ]]; then
            continue
        fi

        if [[ "$line" =~ ^-----BEGIN\ ([A-Z0-9-]+\ )*PRIVATE\ KEY-----$ ]] ||
           [[ "$line" =~ ^PuTTY-User-Key-File-[0-9]+: ]]; then
            printf 'private\n'
            return 0
        fi

        if [[ "$line" =~ ^(ssh-(rsa|dss|ed25519)|ecdsa-sha2-nistp(256|384|521)|sk-(ssh-ed25519|ecdsa-sha2-nistp256)@openssh\.com)(-cert-v01@openssh\.com)?[[:space:]] ]] ||
           [[ "$line" == "---- BEGIN SSH2 PUBLIC KEY ----" ]]; then
            printf 'public\n'
            return 0
        fi

        # First non-empty, non-comment line didn't match a key header.
        break
    done < <(head -n 20 -- "$file" 2>/dev/null)

    return 1
}

main() {
    parse_args "$@"

    if [[ ! -d "$TARGET_DIR" ]]; then
        echo "Error: Directory not found: $TARGET_DIR" >&2
        exit 1
    fi

    local -a find_args=("$TARGET_DIR")
    if [[ "$RECURSIVE" == false ]]; then
        find_args+=(-maxdepth 1)
    fi
    find_args+=(-type f -print0)

    local fixed_count=0
    local ok_count=0
    local skipped_count=0

    local file key_type target_mode current_mode
    while IFS= read -r -d '' file; do
        if [[ ! -r "$file" ]]; then
            echo "[SKIP] Unreadable file: $file" >&2
            ((skipped_count += 1))
            continue
        fi

        if ! key_type=$(detect_key_type "$file"); then
            ((skipped_count += 1))
            continue
        fi

        if [[ "$key_type" == "private" ]]; then
            target_mode="600"
        else
            target_mode="644"
        fi

        current_mode=$(stat -c '%a' -- "$file")
        if [[ "$current_mode" == "$target_mode" ]]; then
            echo "[OK] $file ($key_type, $current_mode)"
            ((ok_count += 1))
            continue
        fi

        if [[ "$DRY_RUN" == true ]]; then
            echo "[DRY-RUN] $file ($key_type): $current_mode -> $target_mode"
        else
            chmod "$target_mode" -- "$file"
            echo "[FIXED] $file ($key_type): $current_mode -> $target_mode"
        fi
        ((fixed_count += 1))
    done < <(find "${find_args[@]}" | sort -z)

    echo "Summary: $fixed_count fixed, $ok_count already correct, $skipped_count skipped."
}

main "$@"
