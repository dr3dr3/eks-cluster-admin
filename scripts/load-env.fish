#!/usr/bin/env fish
# Load environment variables from .env file
# Usage: source scripts/load-env.fish [--persist]
# Use --persist flag to save variables to Fish configuration for all future sessions

set -l env_file (path dirname (status filename))/../.env
set -l persist_mode false

# Check for --persist flag
if test (count $argv) -gt 0
    if string match -q -- "--persist" $argv[1]
        set persist_mode true
    end
end

if not test -f "$env_file"
    echo "Error: .env file not found at $env_file" >&2
    return 1
end

set -l fish_conf_dir ~/.config/fish/conf.d
set -l env_conf_file $fish_conf_dir/load-env.fish

# Create config directory if it doesn't exist and we're persisting
if test "$persist_mode" = true && not test -d "$fish_conf_dir"
    mkdir -p "$fish_conf_dir"
end

# Start writing to config file if persisting
if test "$persist_mode" = true
    echo "#!/usr/bin/env fish" > "$env_conf_file"
    echo "# Auto-generated environment variables from .env" >> "$env_conf_file"
    echo "" >> "$env_conf_file"
end

# Read and parse the .env file
while read -l line
    # Skip empty lines and comments
    if string match -q '#*' -- "$line" || string match -q '' -- "$line"
        continue
    end

    # Extract variable name and value
    if string match -q '*=*' -- "$line"
        set -l var_name (string split '=' -- "$line")[1]
        set -l var_value (string split '=' -- "$line" -m 1)[2]

        # Remove surrounding quotes if present
        set var_value (string trim "$var_value")
        if string match -q '"*"' -- "$var_value"
            set var_value (string sub -s 2 -e -1 -- "$var_value")
        else if string match -q "'*'" -- "$var_value"
            set var_value (string sub -s 2 -e -1 -- "$var_value")
        end

        # Export the variable to current session
        set -gx "$var_name" "$var_value"
        echo "Loaded: $var_name"

        # Persist to config file if requested
        if test "$persist_mode" = true
            echo "set -gx $var_name '$var_value'" >> "$env_conf_file"
        end
    end
end <"$env_file"

echo "Environment variables loaded from $env_file"

if test "$persist_mode" = true
    echo "✓ Variables persisted to $env_conf_file"
    echo "They will be automatically loaded in all future Fish shell sessions"
end
