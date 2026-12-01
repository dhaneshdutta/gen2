# /etc/skel/.bash_profile

# This file is sourced by bash for login shells.  The following line
# runs your .bashrc and is recommended by the bash info pages.
if [[ -f ~/.bashrc ]] ; then
	. ~/.bashrc
fi

# Ensure stale Wayland / X11 display variables from prior sessions do not leak into TTY
if [[ "$(tty 2>/dev/null)" =~ ^/dev/tty[0-9]+$ ]]; then
    unset WAYLAND_DISPLAY DISPLAY
fi
