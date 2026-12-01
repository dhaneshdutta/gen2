# ~/.zshrc — zsh-specific config only.
# Shared env & aliases live in ~/.config/shell/{env,aliases}.sh
# Secrets live in ~/.config/secrets.env (chmod 600, never commit).

export ZSH=$HOME/.oh-my-zsh
ZSH_THEME="fwalch"

# completions & plugins
fpath=($HOME/.zsh/completions $fpath)
source $ZSH/oh-my-zsh.sh

# zsh extras: autosuggestions BEFORE syntax-highlighting (highlighting must stay LAST)
source /usr/share/zsh/site-functions/zsh-autosuggestions.zsh
source /usr/share/zsh/site-functions/zsh-syntax-highlighting.zsh

# fzf — Ctrl-R history search / Ctrl-T fuzzy file insert (key-bindings only on Gentoo)
if command -v fzf >/dev/null 2>&1; then
    if [ -d /usr/share/fzf/shell ]; then
        source /usr/share/fzf/shell/key-bindings.zsh
        source /usr/share/fzf/shell/completion.zsh
    elif [ -f /usr/share/fzf/key-bindings.zsh ]; then
        source /usr/share/fzf/key-bindings.zsh
    fi
fi

# shared config (env + aliases + secrets)
for _rc in "$HOME/.config/shell/env.sh" "$HOME/.config/shell/aliases.sh"; do
    [ -r "$_rc" ] && . "$_rc"
done
unset _rc
