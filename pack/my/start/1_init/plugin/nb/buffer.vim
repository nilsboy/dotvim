function! nb#buffer#isNamed(bufnr) abort
  if empty(bufname(a:bufnr))
    return 0
  endif
  return 1
endfunction

function! nb#buffer#isEmpty(bufnr) abort
  if getbufline(a:bufnr, 1, "$") == ['']
    return 1
  else
    return 0
  endif
endfunction

" Close a buffer as gracefully as possible
function! nb#buffer#close() abort

  " only close preview-window if open and return
  silent! wincmd P
  if &previewwindow
    silent! pclose
    return
  endif

  " close windows if the buffer of the window is also shown in another window
  if len(win_findbuf(bufnr('%'))) > 1
    quit
    return
  endif

  if exists('*coc#float#has_float')
    if coc#float#has_float()
      call coc#float#close_all()
      return
    endif
  endif

  if nb#buffer#closeFugitiveDiffBuffer() == 1
    return
  endif

  if BufferIsCommandLine() == 1
    silent! quit
    return
  elseif BufferIsQuickfix()
    " NOTE: use bw! to prevent - "last window cannot be closed"
    bw!
    " cclose
    return
  elseif BufferIsLoclist()
    " NOTE: use bw! to prevent - "last window cannot be closed"
    bw!
    " lclose
    return
  elseif BufferIsNetrw() == 1
    " Netrw leaves its buffers in a weired state
    silent! bwipeout!
    return
  elseif &filetype == 'fern' 
    silent! bwipeout!
    return
  endif

  let wasQfOpen = MyHelpersQuickfixIsOpen()
  if wasQfOpen
    cclose
    return
  endif

  let wasLlOpen = MyHelpersLoclistIsOpen()
  if wasLlOpen
    lclose
    return
  endif

  lclose

  if &buftype !=? 'nowrite' && !&readonly
    if nb#buffer#isNamed('%')
      if &write
        update
      endif
    else
      if !nb#buffer#isEmpty('%')
        call nb#warn('Buffer has no name.')
        return
      endif
    endif
  endif

  if nb#buffer#isLast()
    if !nb#buffer#isNamed('%')
      call nb#info('Last buffer.')
      return
    else
      keepjumps new
      silent! only
      silent! keepjumps edit #
    endif
    " silent! quit!
  endif

  if &filetype == 'Fern'
    silent! bwipeout!
  else
    " use bdelete instead of bwipeout to not loose marks
    silent! bdelete!
  endif

  execute 'lcd ' . g:start_cwd

  if wasQfOpen
    copen
    wincmd p
  endif

  if wasLlOpen
    lopen
    wincmd p
  endif

  set nocursorline
endfunction

function! nb#buffer#closeFugitiveDiffBuffer() abort
  let lastBuffer = bufnr('$')
  let i = 0
  while i <= lastBuffer
    let i = i + 1
    let fugitive_type = getbufvar(i, "fugitive_type")
    if fugitive_type == ""
      continue
    endif
    if fugitive_type != "index"
      execute 'bdelete ' . i
      return 1
    endif
  endwhile
  return 0
endfunction

augroup buffer#augroupCmdWinEsc
  autocmd!
	autocmd CmdwinEnter : nnoremap <buffer> <esc> <c-c>
augroup END

tnoremap <esc> <C-\><C-N>

function! nb#buffer#isSpecial() abort
  if &previewwindow == 1
    return 1
  endif
  return bufname('%') =~ '\v.*\[.*' ? 1 : 0
endfunction

function! nb#buffer#isLast() abort
  let lastBuffer = bufnr('$')
  let listed = 0
  let i = 0
  while i <= lastBuffer
    let i = i + 1
    if buflisted(i) == 1
      let listed = listed + 1
    endif
    if listed > 1
      return 0
    endif
  endwhile
  return 1
endfunction

function! nb#buffer#findByName(name) abort
  let lastBuffer = bufnr('$')
  let i = 1
  while i <= lastBuffer
    if bufname(i) =~ fnameescape(a:name)
      return i
    endif
    let i = i + 1
  endwhile
  return 0
endfunction


function! nb#buffer#deleteByRegex(regex) abort
  let lastBuffer = bufnr('$')
  let i = 1
  while i <= lastBuffer
    if bufname(i) =~ fnameescape(a:regex)
      execute 'bdelete ' . i
    endif
    let i = i + 1
  endwhile
  return 0
endfunction
command! -nargs=1 BuffersDeleteByRegex :call nb#buffer#deleteByRegex("<args>")
