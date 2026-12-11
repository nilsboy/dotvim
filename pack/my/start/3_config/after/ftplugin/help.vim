setlocal buflisted

let &l:define = '\v^(\S.+\ *~$|\*[\d+\.]{2,}\*\s+\w+)'
" let b:outline = '^\d+\.'
let b:outline = '^\d+\..+\s+\*.+\*'

