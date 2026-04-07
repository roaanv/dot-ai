#!/usr/bin/env bash
set -euo pipefail

# install-skills.sh — Detects skills in this repo (directories with SKILL.md),
# presents them for selection, and symlinks chosen skills into ~/.claude/skills/.

# Resolve the directory where this script lives, regardless of where it's called from
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

DEFAULT_INSTALL_DIR="$HOME/.claude/skills"

# --- Skill discovery ---

# Find all directories containing a SKILL.md, collect their paths relative to SCRIPT_DIR
discover_skills() {
    local skills=()
    while IFS= read -r skill_file; do
        skills+=("$(dirname "$skill_file")")
    done < <(find "$SCRIPT_DIR" -maxdepth 2 -name "SKILL.md" -type f | sort)
    echo "${skills[@]}"
}

# --- Frontmatter parsing ---

# Extract a YAML frontmatter field from a SKILL.md file.
# Handles both single-line values and multi-line folded scalars (using >).
extract_field() {
    local file="$1"
    local field="$2"
    local in_frontmatter=false
    local in_field=false
    local value=""

    while IFS= read -r line; do
        if [[ "$line" == "---" ]]; then
            if $in_frontmatter; then
                break  # end of frontmatter
            else
                in_frontmatter=true
                continue
            fi
        fi

        if ! $in_frontmatter; then
            continue
        fi

        if $in_field; then
            # Continuation line: must be indented
            if [[ "$line" =~ ^[[:space:]]+ ]]; then
                local trimmed
                trimmed="$(echo "$line" | sed 's/^[[:space:]]*//')"
                value="$value $trimmed"
            else
                in_field=false
                # Fall through to check if this line starts another field
            fi
        fi

        if ! $in_field; then
            if [[ "$line" =~ ^${field}:[[:space:]]*(.*) ]]; then
                local raw="${BASH_REMATCH[1]}"
                if [[ "$raw" == ">" || "$raw" == "|" ]]; then
                    # Multi-line scalar — value starts on next line
                    in_field=true
                    value=""
                else
                    value="$raw"
                    in_field=true  # allow continuation lines
                fi
            fi
        fi
    done < "$file"

    echo "$value"
}

# --- Display formatting ---
# Formats and displays the numbered skill list for user selection.
#
# Parameters:
#   $1 — array of skill directory paths (passed as "${skill_dirs[@]}")
#
# For each skill, display:
#   [number] name — first line of description (truncated to terminal width)
#
display_skill_list() {
    local dirs=("$@")
    local i=1
    for dir in "${dirs[@]}"; do
        local skill_file="$dir/SKILL.md"
        local name description
        name="$(extract_field "$skill_file" "name")"
        description="$(extract_field "$skill_file" "description")"
        # Trim leading/trailing whitespace and truncate to keep the list readable
        description="$(echo "$description" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
        if [[ ${#description} -gt 80 ]]; then
            description="${description:0:77}..."
        fi
        printf "  [%d] %s — %s\n" "$i" "$name" "$description"
        ((i++))
    done
}

# --- Main flow ---

main() {
    echo "=== Claude Code Skills Installer ==="
    echo ""

    # Step 1: Discover skills
    local skill_dirs=()
    while IFS= read -r skill_file; do
        skill_dirs+=("$(dirname "$skill_file")")
    done < <(find "$SCRIPT_DIR" -maxdepth 2 -name "SKILL.md" -type f | sort)

    if [[ ${#skill_dirs[@]} -eq 0 ]]; then
        echo "No skills found (no directories with SKILL.md)."
        exit 0
    fi

    # Step 2 & 3: Display skill list
    echo "Available skills:"
    echo ""
    display_skill_list "${skill_dirs[@]}"
    echo ""

    # Step 4: Multi-select input
    echo "Enter skill numbers to install (comma-separated), or 'a' for all:"
    read -r selection

    local selected_indices=()
    if [[ "$selection" == "a" || "$selection" == "A" ]]; then
        for ((i = 0; i < ${#skill_dirs[@]}; i++)); do
            selected_indices+=("$i")
        done
    else
        IFS=',' read -ra parts <<< "$selection"
        for part in "${parts[@]}"; do
            local num
            num="$(echo "$part" | tr -d '[:space:]')"
            if [[ "$num" =~ ^[0-9]+$ ]] && (( num >= 1 && num <= ${#skill_dirs[@]} )); then
                selected_indices+=("$((num - 1))")
            else
                echo "Warning: Ignoring invalid selection '$part'"
            fi
        done
    fi

    if [[ ${#selected_indices[@]} -eq 0 ]]; then
        echo "No valid skills selected. Exiting."
        exit 0
    fi

    # Step 5: Ask install directory
    echo ""
    echo "Install directory [${DEFAULT_INSTALL_DIR}]:"
    read -r install_dir
    install_dir="${install_dir:-$DEFAULT_INSTALL_DIR}"

    # Expand tilde if user typed it manually
    install_dir="${install_dir/#\~/$HOME}"

    if [[ ! -d "$install_dir" ]]; then
        echo "Creating $install_dir..."
        mkdir -p "$install_dir"
    fi

    # Step 6: Install loop
    local installed=0
    local skipped=0

    echo ""
    for idx in "${selected_indices[@]}"; do
        local source_dir="${skill_dirs[$idx]}"
        local dir_name
        dir_name="$(basename "$source_dir")"
        local target="$install_dir/$dir_name"

        if [[ -e "$target" || -L "$target" ]]; then
            echo "  SKIP: $dir_name (already exists at $target)"
            ((skipped++))
        else
            ln -s "$source_dir" "$target"
            echo "  OK:   $dir_name → $target"
            ((installed++))
        fi
    done

    # Step 7: Summary
    echo ""
    echo "Done: $installed installed, $skipped skipped."
}

main "$@"
