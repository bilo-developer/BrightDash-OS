# BrightDash OS — Telegram Desktop Firejail Profile
# Isolates Telegram with minimal permissions.

include /etc/firejail/disable-common.inc
include /etc/firejail/disable-devel.inc
include /etc/firejail/disable-programs.inc

# Only allow access to Telegram data directory.
whitelist ${HOME}/.local/share/TelegramDesktop
mkdir ${HOME}/.local/share/TelegramDesktop

# Security restrictions.
no-root
caps.drop all
seccomp
private-tmp
noexec ${HOME}
shell none

# Network: allow (Telegram needs internet).
# To restrict, use: net none

# Disable unnecessary features.
nodvd
nogroups
nonewprivs
nosound
notv
novideo

# DNS (use system DNS).
dns 1.1.1.1
dns 8.8.8.8
