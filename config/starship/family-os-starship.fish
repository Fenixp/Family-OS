# Set interactive defaults without touching users' home directories.
if not status is-interactive
    return
end

set -g fish_key_bindings fish_vi_key_bindings

if not type -q starship
    return
end

if not set -q STARSHIP_CONFIG
    set -l config_home "$HOME/.config"
    if set -q XDG_CONFIG_HOME[1]; and test -n "$XDG_CONFIG_HOME"
        set config_home "$XDG_CONFIG_HOME"
    end
    if not test -f "$config_home/starship.toml"
        set -gx STARSHIP_CONFIG /usr/share/family-os/starship.toml
    end
end

starship init fish | source
