# BrightDash OS — Thunderbird Firejail Profile

include /etc/firejail/disable-common.inc
include /etc/firejail/disable-devel.inc
include /etc/firejail/disable-programs.inc

whitelist ${HOME}/.thunderbird
mkdir ${HOME}/.thunderbird
whitelist ${HOME}/Downloads
mkdir ${HOME}/Downloads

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
