# =============================================================================
# ~/.config/shell/aliases.sh
# Shared aliases for zsh & bash. Canonical versions — the rc files no longer
# redefine these. (Historically `ecleand`/`ecleandp` diverged between shells;
# the zsh, more careful variants are canonical now.)
# =============================================================================

alias vim='nvim'
alias dvim='doas nvim'
alias ncdu='doas ncdu /'
alias bluetooth='blueman-manager'
alias shutdown='shutdown now'
alias reboot='doas reboot'
alias poweroff='doas poweroff'
alias fetch='fastfetch'
alias startmysql='doas rc-service mysql start'
alias stopmysql='doas rc-service mysql stop'
alias tlp-stat='doas tlp-stat'
alias Hyprland='dbus-run-session start-hyprland'

# --- Gentoo / portage --------------------------------------------------------
alias makeconf='doas nvim /etc/portage/make.conf'
alias dispatch-conf='doas dispatch-conf'
alias emerge='doas emerge'
alias eselect='doas eselect'
alias eclean-pkg='doas eclean-pkg'
alias ecleand='doas emerge --ask --depclean && doas eclean-pkg -d && doas eclean-dist -d && doas eclean-kernel -n 1'
alias ecleandp='doas emerge --pretend --depclean && doas eclean-pkg -dp && doas eclean-dist -dp && doas eclean-kernel -p -n 1'
alias es='eix'
alias ei='doas emerge -av'
alias eib='doas emerge -avg'
alias ess='doas emerge --sync'
alias eu='doas emerge -avuDN @world'
alias eub='doas emerge -avuDNg @world'
alias emeta='genlop -ci'
alias emhist='genlop -l | tail -n 30'

# --- Gaming / emulators -------------------------------------------------------
alias pcsx2='ENABLE_VKBASALT=1 pcsx2-qt'
alias pcsx2-qt='ENABLE_VKBASALT=1 pcsx2-qt'
alias rpcs3='~/.local/bin/rpcs3'
