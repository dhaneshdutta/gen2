# Personal .bashrc — bash-specific config only.
# Shared env & aliases live in ~/.config/shell/{env,aliases}.sh
# Secrets live in ~/.config/secrets.env (chmod 600, never commit).
# (zsh is the primary shell; this keeps bash sessions in feature-parity.)

# Test for an interactive shell; do nothing otherwise.
case $- in
    *i*) ;;
    *) return;;
esac

alias ls='ls --color=auto'
alias grep='grep --color=auto'

# History
HISTSIZE=10000
HISTFILESIZE=50000
HISTCONTROL=ignoreboth:erasedups

# shared config (env + aliases + secrets)
for _rc in "$HOME/.config/shell/env.sh" "$HOME/.config/shell/aliases.sh"; do
    [ -r "$_rc" ] && . "$_rc"
done
unset _rc
