# BrightDash OS — Signal Desktop Firejail Profile

include /etc/firejail/disable-common.inc
include /etc/firejail/disable-devel.inc
include /etc/firejail/disable-programs.inc

whitelist ${HOME}/.config/Signal
mkdir ${HOME}/.config/Signal

no-root
caps.drop all
seccomp
private-tmp
noexec ${HOME}
shell none
nodvd
nogroups
nonewprivs
notv

dns 1.1.1.1
dns 8.8.8.8
