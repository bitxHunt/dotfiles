" Local mirror of the SOC CS2030S Vim setup. Launch with: svim <file>
" Loads the unchanged course vimrc (cs2030s.vim) with only school-style
" runtime paths, so none of the personal ~/.config/vim settings apply
" (no format-on-save, no wallbash colours).

set runtimepath=~/.vim/cs2030s-rt,~/.config/vim/plugged/syntastic,$VIMRUNTIME,~/.config/vim/plugged/syntastic/after
set packpath=$VIMRUNTIME

source ~/.vim/profiles/cs2030s.vim

" /opt/course/cs2030s only exists on the PE hosts; point at the local copies
let g:syntastic_java_checkstyle_classpath = expand('~/.config/vim/checkstyle/checkstyle.jar')
let g:syntastic_java_checkstyle_conf_file = expand('~/.config/vim/checkstyle/checkstyle.xml')
