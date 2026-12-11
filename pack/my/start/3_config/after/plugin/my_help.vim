" :help must not split the window layout: the buffer that the built-in
" :help would display in its newly created split is displayed in the
" window that was current before instead, and the helper window is closed
" again -- all other windows stay untouched.  Leaving the help returns the
" previous buffer incl. its view, i.e. the layout behaves as if the help
" had been an overlay:
"   q        restore (mapped on temp help buffers)
"   :q, ZZ   restore + veto close (QuitPre)
" Help buffers marked buflisted in after/ftplugin/help.vim stay available
" via :b afterwards.
" Native behavior kept: :help inside a help window (in-place tag jump) and
" :tab help (no split happens).
"
" Lives in after/plugin/ (not in after/ftplugin/help.vim) because FileType
" does not fire when an already existing help buffer is displayed again.

if !exists('##WinNewPre')
  echom 'my_help: needs nvim-0.12 (##WinNewPre), :help opens natively'
  finish
endif

" the window :help is about to split (set on WinNewPre, consumed on
" BufWinEnter of the help buffer) -- only one in flight at a time
let s:my_help_split_source = -1

augroup my_help#augroup
  autocmd!
  " fires in the window that is about to be split
  autocmd WinNewPre * let s:my_help_split_source = win_getid()
  autocmd BufWinEnter * call <SID>MyHelpOnBufWinEnter()
  autocmd QuitPre * call <SID>MyHelpOnQuitPre()
augroup END

" the built-in :help first creates its buffer (empty, buftype already
" help) and only then loads the doc file into it -- hijack when the help
" buffer finally has content/name
function! s:MyHelpOnBufWinEnter() abort
  if &buftype !=# 'help'
    let s:my_help_split_source = -1   " a non-help split disarms
    return
  endif
  if empty(bufname('%'))
    " pre-load phase: :help creates the buffer (empty) before loading the file
    return
  endif
  let l:src = s:my_help_split_source
  let s:my_help_split_source = -1
  if l:src == -1 || win_id2win(l:src) == 0 || win_getid() == l:src
    return
  endif

  " remember what we are replacing ...
  let s:capture = []
  call win_execute(l:src, 'call add(s:capture, [bufnr(), winsaveview()])')
  let [l:prevbuf, l:prevview] = s:capture[0]

  " ... display the help in the source window ...
  call win_execute(l:src, 'keepjumps keepalt buffer! ' . bufnr())

  " ... and store the restore info on the help buffer so it moves with it
  call setbufvar(bufnr(), 'my_help_prevbuf',      l:prevbuf)
  call setbufvar(bufnr(), 'my_help_prevview',     l:prevview)
  call setbufvar(bufnr(), 'my_help_source_winid', l:src)
  call setbufvar(bufnr(), 'my_help_is_temp',      1)
  call setbufvar(bufnr(), '&bufhidden', 'hide')   " :b must find it later

  " own q (the runtime help ftplugin maps it to :quit)
  nnoremap <buffer><silent> q :call <SID>MyHelpRestore()<CR>

  silent! close                   " drop the helper window (current here)
  if win_id2win(l:src) != 0
    call win_gotoid(l:src)
  endif
endfunction

function! s:MyHelpRestore() abort
  if &buftype !=# 'help' || !get(b:, 'my_help_is_temp') | return | endif
  if win_getid() != get(b:, 'my_help_source_winid', -1) | return | endif
  let [l:buf, l:view] = [b:my_help_prevbuf, b:my_help_prevview]
  keepjumps keepalt execute 'buffer!' l:buf
  call winrestview(l:view)
endfunction

" :q / ZZ / :wq on the temp help must keep the (real) window: restore
" first, then veto the pending quit -- verified that a throw in QuitPre
" aborts :quit (E605 shown; the q key above is the quiet way out)
function! s:MyHelpOnQuitPre() abort
  if &buftype !=# 'help' || !get(b:, 'my_help_is_temp') | return | endif
  if win_getid() != get(b:, 'my_help_source_winid', -1) | return | endif
  call s:MyHelpRestore()
  throw 'my_help: previous buffer restored (use q to leave the help)'
endfunction
