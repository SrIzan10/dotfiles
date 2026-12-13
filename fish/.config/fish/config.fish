if status is-interactive
    # Starship custom prompt
    if command -v starship &> /dev/null
        starship init fish | source
        # Transient prompt: once a command runs, its prompt collapses to just
        # the character, and the right prompt goes away. Scrollback stays dense.
        function starship_transient_prompt_func
            starship module character
        end
        enable_transience
    end

    # Direnv + Zoxide
    command -v direnv &> /dev/null && direnv hook fish | source
    command -v zoxide &> /dev/null && zoxide init fish --cmd cd | source

    # Better ls
    command -v eza &> /dev/null && alias ls='eza --icons --group-directories-first -1'

    command -v eza &> /dev/null && alias tree='eza --icons --tree --level=2'

    # Look: everything below uses the 16 ANSI slots, which noctalia rewrites
    # from the wallpaper (foot theme + live OSC recolour), so it all follows
    # the palette without a template per tool.

    # fzf: inline, no border, thin markers, palette colours
    set -gx FZF_DEFAULT_OPTS "\
--height=45% --layout=reverse --border=none --margin=0 --padding=0 \
--info=inline-right --prompt='› ' --pointer='▌' --marker='▪' \
--separator='─' --scrollbar='▐' --no-bold \
--color=fg:-1,bg:-1,hl:2,fg+:15,bg+:0,hl+:10,gutter:-1 \
--color=info:8,prompt:2,pointer:2,marker:4,spinner:4,header:8,border:8,separator:0,scrollbar:0"

    # bat (config in ~/.config/bat/config) doubles as a coloured man pager
    if command -v bat &> /dev/null
        set -gx MANPAGER "sh -c 'col -bx | bat -l man -p'"
        set -gx MANROFFOPT -c
    end

    # lazygit: noctalia's colours + our layout (lazygit/.config/lazygit/style.yml)
    set -gx LG_CONFIG_FILE "$HOME/.config/lazygit/config.yml,$HOME/.config/lazygit/style.yml"

    # Abbrs
    abbr lg 'lazygit'
    abbr gd 'git diff'
    abbr ga 'git add .'
    abbr gc 'git commit -am'
    abbr gl 'git log'
    abbr gs 'git status'
    abbr gst 'git stash'
    abbr gsp 'git stash pop'
    abbr gp 'git push'
    abbr gpl 'git pull'
    abbr gsw 'git switch'
    abbr gsm 'git switch main'
    abbr gb 'git branch'
    abbr gbd 'git branch -d'
    abbr gco 'git checkout'
    abbr gsh 'git show'

    abbr l 'ls'
    abbr ll 'ls -l'
    abbr la 'ls -a'
    abbr lla 'ls -la'

    # For jumping between prompts in foot terminal
    function mark_prompt_start --on-event fish_prompt
        echo -en "\e]133;A\e\\"
    end

    # Remember the last cwd so new terminals can open there (see niri/foot-last-cwd.sh)
    function save_last_cwd --on-variable PWD
        set -l state_dir (set -q XDG_STATE_HOME; and echo $XDG_STATE_HOME; or echo $HOME/.local/state)
        mkdir -p $state_dir
        echo $PWD >$state_dir/last-cwd
    end
end

# terminal-wakatime setup
set -gx PATH "$HOME/.wakatime" $PATH
terminal-wakatime init fish | source
mise activate fish | source
