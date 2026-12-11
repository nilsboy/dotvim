" Vim plugin for improved search highlighting
PackAdd nilsboy/vim-jumper

nmap <silent> H <Plug>(jumper-back)
nmap <silent> L <Plug>(jumper-forward)
" nmap <silent> x <Plug>(jumper-delete)

nmap <silent> <enter> <Plug>(jumper-history)

let g:vim_jumper_persist = 1
let g:vim_jumper_open_last = 1
let g:vim_jumper_help = 1
let g:vim_jumper_scratch = 1

" let g:vim_jumper_limit = 100 
