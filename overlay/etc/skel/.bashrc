# ~/.bashrc for modOS
[[ $- != *i* ]] && return

export PS1='\[\e[1;37m\]\u@\h\[\e[0m\]:\[\e[38;2;122;162;247m\]\w\[\e[0m\]\$ '
alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias ll='ls -lah'
