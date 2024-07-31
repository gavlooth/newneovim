local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local lazyrepo = "https://github.com/folke/lazy.nvim.git"
	local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
	if vim.v.shell_error ~= 0 then
		vim.api.nvim_echo({
			{ "Failed to clone lazy.nvim:\n", "ErrorMsg" },
			{ out, "WarningMsg" },
			{ "\nPress any key to exit..." },
		}, true, {})
		vim.fn.getchar()
		os.exit(1)
	end
end
vim.opt.rtp:prepend(lazypath)

-- Make sure to setup `mapleader` and `maplocalleader` before
-- loading lazy.nvim so that mappings are correct.
-- This is also a good place to setup other settings (vim.opt)
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"


require('lazy').setup({
    {'venantius/vim-cljfmt'},
    {'rcarriga/nvim-notify'},
    {'MunifTanjim/nui.nvim'},
    {'nvim-lua/plenary.nvim'},
    {'folke/trouble.nvim'},
    {'nvim-telescope/telescope.nvim'},
    {'brenton-leighton/multiple-cursors.nvim'},
    {'jackMort/ChatGPT.nvim'},
    {'kdheepak/lazygit.nvim'},
    {'voldikss/vim-floaterm'},
    {'ahmedkhalf/project.nvim'},
    {'Exafunction/codeium.vim'},
    {'lewis6991/gitsigns.nvim'},
    {'sindrets/diffview.nvim'},
    {'folke/flash.nvim'},
    {'Olical/nvim-local-fennel'},
    {'Olical/aniseed'},
    {'axelf4/vim-strip-trailing-whitespace'},
    {'kyazdani42/nvim-web-devicons'},
    {'nvim-treesitter/nvim-treesitter', run = ':TSUpdate'},
    {'nvim-treesitter/nvim-treesitter-textobjects'},
    {'neovim/nvim-lspconfig'},
    {'kabouzeid/nvim-lspinstall'},
    {'ms-jpq/coq_nvim', branch = 'coq'},
    {'ms-jpq/coq.artifacts', branch = 'artifacts'},
    {'ms-jpq/coq.thirdparty', branch = '3p'},
    {'vim-syntastic/syntastic'},
    {'rhysd/vim-grammarous'},
    {'ntpeters/vim-better-whitespace'},
    {'bling/vim-airline'},
    {'vim-airline/vim-airline-themes'},
    {'vim-scripts/dbext.vim'},
    {'eraserhd/parinfer-rust', build = 'cargo build --release'},
    {'haya14busa/incsearch.vim'},
    {'tomtom/tcomment_vim'},
    {'bling/vim-bufferline'},
    {'mattn/emmet-vim'},
    {'Yggdroot/indentLine'},
    {'vimlab/split-term.vim'},
    {'powerman/vim-plugin-AnsiEsc'},
    {'RRethy/vim-hexokinase'},
    {'roxma/vim-tmux-clipboard'},
    {'roxma/nvim-yarp'},
    {'davidgranstrom/nvim-markdown-preview'},
    {'lambdalisue/suda.vim'},
    {'nvim-telescope/telescope-fzy-native.nvim'},
    {'junegunn/fzf.vim'},
    {'nanotee/zoxide.vim'},
    {'nvim-telescope/telescope-fzf-native.nvim', build = 'cmake -S. -Bbuild -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release'},
    {'jiangmiao/auto-pairs'},
    -- {'uorcalli/nvim-terminal.lua'},
    {'euclio/vim-markdown-composer', build = 'BuildComposer'},
    {'tpope/vim-dispatch'},
    {'Olical/conjure'},
    {'guns/vim-clojure-static'},
    {'guns/vim-clojure-highlight' },
    {'hiphish/rainbow-delimiters.nvim'},
     {'stevearc/conform.nvim'},
     { 'jnurmine/Zenburn' },
     {'joshdick/onedark.vim' },
     {'savq/melange-nvim'},
     {'nvim-lua/popup.nvim'} ,
     {'jacoborus/tender.vim'},
     {'hood/popui.nvim' },
     { 'vlime/vlime',  rtp  = 'vim/'},
    {'tpope/vim-dispatch'},
    {'radenling/vim-dispatch-neovim'},
    {'clojure-vim/vim-jack-in'},{'mfussenegger/nvim-lint'},{'simnalamburt/vim-mundo'},
    {'tpope/vim-dadbod'},{'kristijanhusak/vim-dadbod-ui'},{'kristijanhusak/vim-dadbod-completion'}

     })
-- Settings
vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.o.undofile = true
vim.opt.shortmess:append("c")
-- Behavior

vim.o.mat = 2
vim.o.tabstop = 2
vim.o.shiftwidth = 2
vim.o.expandtab = true
vim.o.breakindent = true
vim.o.confirm = true
vim.o.startofline = true
vim.o.smartcase = true
vim.o.ignorecase = true
vim.o.timeout = true
vim.o.timeoutlen = 300
vim.o.updatetime = 250
vim.o.completeopt = "menuone,noselect"
vim.o.clipboard = "unnamedplus,unnamed"

vim.o.autochdir=true
vim.o.expandtab  = true
vim.o.hidden = true
vim.o.wrap = false
vim.o.showmode  = false
vim.o.timeout = false
vim.o.swapfile = true
vim.o.foldenable = false
vim.o.modeline = true
vim.o.ruler= true
vim.o.cursorline = true
vim.o.laststatus=2
vim.o.clipboard=unnamedplus -- "default register is clipboard register
vim.o.wildignorecase =true -- "make cmdline completion ignore case
vim.o.textwidth=0   -- " Hard-wrap long lines as you type them.
vim.o.signcolumn = yes
vim.o.scrolloff=8
vim.o.sidescrolloff=15
vim.o.sidescroll=5
vim.o.compatible  = false



-- Mouse
vim.o.mouse = "a"
vim.o.mousefocus = true
vim.o.mousemodel = "extend"

-- Appearance
vim.wo.number = true
vim.o.wrap = true
vim.o.termguicolors = true
vim.cmd.colorscheme("melange")
vim.o.list = true
vim.opt.listchars = { tab = "├─", trail = "·", nbsp = "⎵" }
vim.o.showmode = true
vim.o.laststatus = 3
vim.wo.signcolumn = "yes"

vim.o.showmatch = true


vim.o.errorbells = false
vim.o.visualbell = false
vim.o.tm=500
vim.o.hlsearch=true
vim.cmd([[
set t_vb=

let g:incsearch#auto_nohlsearch = 1

autocmd FocusGained * checktime


" Use <C-L> to clear the highlighting of :set hlsearch.
if maparg('<C-L>', 'n') ==# ''
  nnoremap <silent> <C-L> :nohlsearch<CR><C-L>
endif


" More natural plits
    set splitbelow          " Horizontal split below current.
    set splitright          " Vertical split to right of current.

" Set hybrid togle line numbers
set number norelativenumber


filetype plugin on
syntax enable


"Preview autocomplete
set completeopt-=preview

set completeopt=longest,menuone

nnoremap <SPACE> <Nop>
nnoremap Q <Nop>
nnoremap s <Nop>

"let mapleader=" "
"let maplocalleader=" "

map <leader>, <C-y>,

"Open html files in chrome
nnoremap <F5> :update<Bar>silent !xdg-open %:p &<CR>

"Paste while in terminal with <C-R>
tnoremap <expr> <C-R> '<C-\><C-N>"'.nr2char(getchar()).'pi'

"use escape to switch to normal mode in terminal
tnoremap <esc> <C-\><C-N>

nnoremap ,n :bnext<CR>
nnoremap ,p :bprevious<CR>

"Colorizer
let g:colorizer_maxlines=1000

"Clojure check
let g:neomake_clojure_enabled_makers = ['check']


set virtualedit=all

" Undo file
set undofile
set undodir=~/.vim/undo

if (exists('g:parinfer_airline_integration') ? g:parinfer_airline_integration : 1)
  function! ParinferAirline(...)
    if &filetype =~ '.*\(clojure\|scheme\|lisp\|hy\).*'
      let w:airline_section_a = g:airline_section_a . ' %{g:parinfer_mode}'
    endif
  endfunction
  try
    call airline#add_statusline_func('ParinferAirline')
  catch
  endtry
endif



" Use local perl to handle substitution
" Invoke via :S/pattern/replace/flags
function s:Substitute(line1, line2, sstring)
  let l:lines=getline(a:line1, a:line2)
  " Call perl using utf8.  #line etc makes error messages prettier
  let l:sysresult=system("perl -e 'use utf8;' -e '#line 1 \"perl substitution\"' -pe ".
        \shellescape("s".escape(a:sstring,"%!").";"), l:lines)
  if v:shell_error
    echo l:sysresult
    return
  endif
  let l:result=split(l:sysresult, "\n", 1)  " 1: don't drop blank lines
  " delete lines but don't put in register:
  execute a:line1.",".a:line2." normal \"_dd"
  call append(a:line1-1, l:result)  " add lines
  call cursor(a:line1, 1)  " back to starting place
  if a:line1 == a:line2
    echom "Substitution on line" a:line1
  else
    echom "Substitution on lines" a:line1 "to" a:line2
  endif
endfunction


command -range=% -nargs=* S <line1>,<line2>!perl -p -e  <args>

command -range=% -nargs=* Ss <line1>,<line2>!sregx  <args>

command -range=% -nargs=* Sp execute "normal mp" | <line1>,<line2>!perl -p -e  <args> | execute 'normal `p'

command -range -nargs=1 S1 call s:Substitute(<line1>, <line2>, <q-args>)

command Fclj  %!zprint '{:style :indent-only}'

function ParinferToggleMode()
  if  g:parinfer_mode  == "smart"
    let g:parinfer_mode = "indent"
  elseif  g:parinfer_mode  == "indent"
    let g:parinfer_mode = "insert"
  elseif  g:parinfer_mode  == "insert"
    let g:parinfer_mode = "off"
  else
    let g:parinfer_mode = "smart"
  endif
  echo "Mode is now : " g:parinfer_mode
endfunction

nnoremap ,P :call ParinferToggleMode()<CR>

nnoremap ,r :call RooterToggle()<CR>

highlight g1 guibg='#3EA055'

highlight g2 guibg=#FFF380

highlight g3 guibg=#737CA1


set completeopt=noinsert,menuone,noselect



" Or map each action separately
"better white space

let g:better_whitespace_ctermcolor='green'
let g:better_whitespace_guicolor='green'
let g:better_whitespace_enabled=1
let g:strip_whitespace_on_save=1
let g:strip_whitespace_confirm=0





"Syntastic


 set statusline+=%#warningmsg#
 set statusline+=%{SyntasticStatuslineFlag()}
 set statusline+=%*
 set statusline+=%F

 let g:syntastic_always_populate_loc_list = 0
 let g:syntastic_auto_loc_list = 0
 let g:syntastic_check_on_open = 1
 let g:syntastic_check_on_wq = 0


"  let g:syntastic_loc_list_height = 0

"  let g:syntastic_clojure_checkers =['joker']

autocmd BufNewFile,BufRead *.joke set syntax=clojure


filetype plugin on

set completeopt=noinsert,menuone,noselect


inoremap <c-c> <ESC>

let g:conjure_log_direction = "horizontal"
let g:conjure_log_blacklist = ["up", "ret", "ret-multiline", "load-file",]


command!  ConjureNreplDotConnect execute "ConjureConnect " . system("cat " . FindRootDirectory() .  "/.nrepl-port")
command!  ConjureShadowReplDotConnect execute "ConjureConnect " . system("cat " . FindRootDirectory() .  "/.shadow-cljs/nrepl.port")

nnoremap   <silent>   <leader>cn   :ConjureShadowReplDotConnect<CR>


function! s:check_back_space() abort
  let col = col('.') - 1
  return !col || getline('.')[col - 1]  =~ '\s'
endfunction

function! Expand(exp) abort
    let l:result = expand(a:exp)
    return l:result ==# '' ? '' : "file://" . l:result
endfunction


]])


local coq = require "coq" -- add this
require'lspconfig'.postgres_lsp.setup{ coq.lsp_ensure_capabilities{} }
require'lspconfig'.texlab.setup{ coq.lsp_ensure_capabilities{} }
require'lspconfig'.pyright.setup{ coq.lsp_ensure_capabilities{} }
require'lspconfig'.ccls.setup{ coq.lsp_ensure_capabilities{} }
require'lspconfig'.rust_analyzer.setup{coq.lsp_ensure_capabilities{}}
require'lspconfig'.sqlls.setup{ coq.lsp_ensure_capabilities{} }



require("coq_3p")
{
        { src = "codeium", short_name = "COD" },

        {src ="vim_dadbod_completion",sort_name ="DB" }

}

vim.g.codeium_render = true

vim.g.floaterm_width  = 0.9

vim.g.floaterm_height = 0.9






-- This module contains a number of default definitions
local rainbow_delimiters = require 'rainbow-delimiters'

---@type rainbow_delimiters.config
vim.g.rainbow_delimiters = {
    strategy = {
        [''] = rainbow_delimiters.strategy['global'],
        vim = rainbow_delimiters.strategy['local'],
    },
    query = {
        [''] = 'rainbow-delimiters',
        lua = 'rainbow-blocks',
    },
    priority = {
        [''] = 110,
        lua = 210,
    },
    highlight = {
        'RainbowDelimiterRed',
        'RainbowDelimiterYellow',
        'RainbowDelimiterBlue',
        'RainbowDelimiterOrange',
        'RainbowDelimiterGreen',
        'RainbowDelimiterViolet',
        'RainbowDelimiterCyan',
    },
}



