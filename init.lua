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
                        ,
 {
    "ethersync/ethersync",
    config = function(plugin)
        -- Load the plugin from a subfolder:
        vim.opt.rtp:append(plugin.dir .. "/vim-plugin")
        require("lazy.core.loader").packadd(plugin.dir .. "/vim-plugin")
    end,
    keys = { { "<leader>j", "<cmd>EthersyncJumpToCursor<cr>" } },
    lazy = false,
}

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
 -- Set auto nohlsearch
vim.g['incsearch#auto_nohlsearch'] = 1

-- Check time on focus gained
vim.cmd('autocmd FocusGained * checktime')

-- Use <C-L> to clear the highlighting of :set hlsearch
if vim.fn.maparg('<C-L>', 'n') == '' then
    vim.api.nvim_set_keymap('n', '<C-L>', ':nohlsearch<CR><C-L>', {silent = true})
end

-- More natural splits
vim.o.splitbelow = true  -- Horizontal split below current
vim.o.splitright = true  -- Vertical split to right of current

-- Set hybrid toggle line numbers
vim.wo.number = true
vim.wo.relativenumber = false

-- Filetype plugin on
vim.cmd('filetype plugin on')

-- Syntax enable
vim.cmd('syntax enable')

-- Preview autocomplete
vim.o.completeopt = 'longest,menuone'

-- Disable space, Q, and s mappings
vim.api.nvim_set_keymap('n', '<SPACE>', '<Nop>', {})
vim.api.nvim_set_keymap('n', 'Q', '<Nop>', {})
vim.api.nvim_set_keymap('n', 's', '<Nop>', {})

-- Set leader keys
-- vim.g.mapleader = ""
-- vim.g.maplocalleader = ""
vim.api.nvim_set_keymap('', '<leader>,', '<C-y>', {});


vim.cmd([[
set t_vb=

""-- let g:incsearch#auto_nohlsearch = 1
""--
""-- autocmd FocusGained * checktime
""--
""--
""-- " Use <C-L> to clear the highlighting of :set hlsearch.
""-- if maparg('<C-L>', 'n') ==# ''
""--   nnoremap <silent> <C-L> :nohlsearch<CR><C-L>
""-- endif
""--
""--
""-- " More natural plits
""--     set splitbelow          " Horizontal split below current.
""--     set splitright          " Vertical split to right of current.
""--
""-- " Set hybrid togle line numbers
""-- set number norelativenumber
""--
""--
""-- filetype plugin on
""-- syntax enable
""--
""--
""-- "Preview autocomplete
""-- set completeopt-=preview
""--
""-- set completeopt=longest,menuone
""--
""-- nnoremap <SPACE> <Nop>
""-- nnoremap Q <Nop>
""-- nnoremap s <Nop>
""--
""-- "let mapleader=" "
""-- "let maplocalleader=" "
""--
""-- map <leader>, <C-y>,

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

set pumblend=10
hi PmenuSel blend=0

au Filetype clojure let g:AutoPairs = {}
au Filetype lisp let g:AutoPairs = {}

if bufwinnr(1)
  map + <C-W>+
  map - <C-W>-
endif

inoremap <expr> <Tab> pumvisible() ? "\<C-n>" : "\<Tab>"
inoremap <expr> <S-Tab> pumvisible() ? "\<C-p>" : "\<S-Tab>"

set completeopt=noinsert,menuone,noselect

highlight Comment ctermfg=green guifg=#905724


let g:colorizer_auto_color = 1
let g:colorizer_auto_filetype='clojure,css,html'
let g:colorizer_disable_bufleave = 1



hi Normal guibg=grey19

map + <C-w>>
map - <C-w><

let g:ctrlp_open_multiple_files = '1r'

"Airline
let g:airline#extensions#tabline#enabled = 1
let g:base16_airline=1
let g:airline_powerline_fonts = 1
let g:airline#extensions#tabline#fnamemod = ':t'
if !exists('g:airline_symbols')
 let g:airline_symbols = {}
endif
" unicode symbols
let g:airline_left_sep = '»'
let g:airline_left_sep = '▶'
let g:airline_right_sep = '«'
let g:airline_right_sep = '◀'
let g:airline_symbols.linenr = '␊'
let g:airline_symbols.linenr = '␤'
let g:airline_symbols.linenr = '¶'
let g:airline_symbols.branch = '⎇'
let g:airline_symbols.paste = 'ρ'
let g:airline_symbols.paste = 'Þ'
let g:airline_symbols.paste = '∥'
let g:airline_symbols.whitespace = 'Ξ'

" airline symbols
let g:airline_left_sep = ''
let g:airline_left_alt_sep = ''
let g:airline_right_sep = ''
let g:airline_right_alt_sep = ''
let g:airline_symbols.branch = ''
let g:airline_symbols.readonly = ''
let g:airline_symbols.linenr = ''

" AirLine Theme
let g:airline_theme = 'tender'
let g:airline_left_sep='>'
let g:airline_theme='badwolf'




highlight Cursor guifg=white guibg= steelblue
highlight iCursor guifg=white guibg= #DECAB0
highlight CursorLine  ctermbg=black  guibg=#2B1B17
set guicursor=n-v-c:block-Cursor
set guicursor+=i:ver100-iCursor
set guicursor+=n-v-c:blinkon0
set guicursor+=i:blinkwait10

let g:rainbow_active = 1
let g:clojure_fuzzy_indent=1
let g:clojure_align_multiline_strings = 1


map /  <Plug>(incsearch-forward)
map ?  <Plug>(incsearch-backward)
map g/ <Plug>(incsearch-stay)

let g:LanguageClient_autoStart = 1

let  g:AutoPairs= {'(':')', '[':']', '{':'}','"':'"',  '```':'```', '"""':'"""', "'''":"'''" }



let g:LanguageClient_serverCommands = {
\ 'rust': ['rust-analyzer'],
\ }




highlight Conceal ctermfg=77

highlight SpellBad ctermfg=224   ctermbg='NONE' gui=underline guibg='NONE' guisp=Red

set conceallevel=0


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




local nvim_lsp = require('lspconfig')
-- Use an on_attach function to only map the following keys
-- after the language server attaches to the current buffer
local on_attach = function(client, bufnr)
  local function buf_set_keymap(...) vim.api.nvim_buf_set_keymap(bufnr, ...) end
  local function buf_set_option(...) vim.api.nvim_buf_set_option(bufnr, ...) end

  -- Enable completion triggered by <c-x><c-o>
  buf_set_option('omnifunc', 'v:lua.vim.lsp.omnifunc')

  -- Mappings.
  local opts = { noremap=true, silent=true }

  -- See `:help vim.lsp.*` for documentation on any of the below functions
  buf_set_keymap('n', 'gD', '<cmd>lua vim.lsp.buf.declaration()<CR>', opts)
  buf_set_keymap('n', 'gd', '<cmd>lua vim.lsp.buf.definition()<CR>', opts)
  buf_set_keymap('n', 'K', '<cmd>lua vim.lsp.buf.hover()<CR>', opts)
  buf_set_keymap('n', 'gi', '<cmd>lua vim.lsp.buf.implementation()<CR>', opts)
  buf_set_keymap('n', '<C-k>', '<cmd>lua vim.lsp.buf.signature_help()<CR>', opts)
  buf_set_keymap('n', '<space>wa', '<cmd>lua vim.lsp.buf.add_workspace_folder()<CR>', opts)
  buf_set_keymap('n', '<space>wr', '<cmd>lua vim.lsp.buf.remove_workspace_folder()<CR>', opts)
  buf_set_keymap('n', '<space>wl', '<cmd>lua print(vim.inspect(vim.lsp.buf.list_workspace_folders()))<CR>', opts)
  buf_set_keymap('n', '<space>D', '<cmd>lua vim.lsp.buf.type_definition()<CR>', opts)
  buf_set_keymap('n', '<space>rn', '<cmd>lua vim.lsp.buf.rename()<CR>', opts)
  buf_set_keymap('n', '<space>ca', '<cmd>lua vim.lsp.buf.code_action()<CR>', opts)
  buf_set_keymap('n', 'gr', '<cmd>lua vim.lsp.buf.references()<CR>', opts)

  buf_set_keymap('n', '<space>e', '<cmd>lua vim.diagnostic.open_float()<CR>', opts)
  buf_set_keymap('n', '[d', '<cmd>lua vim.diagnostic.goto_prev()<CR>', opts)
  buf_set_keymap('n', ']d', '<cmd>lua vim.diagnostic.goto_next()<CR>', opts)
  buf_set_keymap('n', '<space>q', '<cmd>lua vim.diagnostic.setloclist()<CR>', opts)
  buf_set_keymap('n', '<space>f', '<cmd>lua vim.lsp.buf.formatting()<CR>', opts)

end

-- Use a loop to conveniently call 'setup' on multiple servers and
-- map buffer local keybindings when the language server attaches

local servers = { 'clojure_lsp'}
for _, lsp in ipairs(servers) do
  nvim_lsp[lsp].setup {
     coq.lsp_ensure_capabilities{} ,
    on_attach = on_attach,
    flags = {
      debounce_text_changes = 15,
    }
  }
end

vim.cmd([[COQnow]])



require'nvim-treesitter.configs'.setup {
  -- One of "all", "maintained" (parsers with maintainers), or a list of languages
  ensure_installed = {"clojure", "lua", "rust",  "java",  "kotlin", "zig"}  ,

  -- Install languages synchronously (only applied to `ensure_installed`)
  sync_install = false,

  -- List of parsers to ignore installing
  ignore_install = {  },

  highlight = {
    -- `false` will disable the whole extension
    enable = true,

    -- list of language that will be disabled
    disable = {  },

    additional_vim_regex_highlighting = false,
  },
}
vim.cmd([[

let g:vimtex_view_method = 'zathura'

let g:syntastic_tex_checkers = ['lacheck']


]])


require('telescope').setup {
  extensions = {
    fzf = {
      fuzzy = true,                    -- false will only do exact matching
      override_generic_sorter = true,  -- override the generic sorter
      override_file_sorter = true,     -- override the file sorter
      case_mode = "smart_case",        -- or "ignore_case" or "respect_case"
                                       -- the default case_mode is "smart_case"
    }
  }
}
-- To get fzf loaded and working with telescope, you need to call
-- load_extension, somewhere after setup function:
require('telescope').load_extension('fzf')

vim.cmd([[

nnoremap <leader>ff <cmd>Telescope find_files<cr>
nnoremap <leader>fg <cmd>Telescope live_grep<cr>
nnoremap <leader>fb <cmd>Telescope buffers<cr>
nnoremap <leader>fh <cmd>Telescope help_tags<cr>
nnoremap <leader>fo <cmd>Telescope oldfiles<cr>

let g:conjure#log#jump_to_latest#enabled = v:true

augroup ConjureLog
  au! BufRead,BufNewFile,BufEnter conjure-log-*.* exe "resize " . (winheight(0) * 3/7)
augroup END


for i in range(65,90)
        let c= nr2char(i)
        execute 'inoremap    ,,' . c . ' ' .  '<c-k>'  . '*' .  c  . ' '
        execute 'inoremap    ,,' . tolower(c)  . ' ' .  '<c-k>'  . '*' .  tolower(c)   . ' '
endfor


let g:conjure#log#trim#to = 500
let g:conjure#log#trim#at = 100


let g:vimwiki_list = [{'path': '~/.local/share/vimwiki/'}]

" 🐓 Coq completion settings
"
 " Set recommended to false
"  let g:coq_settings = { "keymap.recommended": v:false,"display.pum.fast_close": v:false  }


let g:coq_settings = { "keymap.recommended": v:false}


 " Keybindings
ino <silent><expr> <Esc>   pumvisible() ? "\<C-e><Esc>" : "\<Esc>"
ino <silent><expr> <C-c>   pumvisible() ? "\<C-e><C-c>" : "\<C-c>"
ino <silent><expr> <BS>    pumvisible() ? "\<C-e><BS>"  : "\<BS>"
ino <silent><expr> <CR>    pumvisible() ? (complete_info().selected == -1 ? "\<C-e><CR>" : "\<C-y>") : "\<CR>"
ino <silent><expr> <CR>    pumvisible() ? (complete_info().selected == -1 ? "\<C-e><CR>" : "\<C-y>") : "\<CR>"
ino <silent><expr> <Tab>   pumvisible() ? "\<C-n>" : "\<Tab>"
ino <silent><expr> <S-Tab> pumvisible() ? "\<C-p>" : "\<BS>"


let g:conjure#filetypes = ['clojure', 'fennel', 'janet', 'hy', 'racket', 'scheme', 'lua']

augroup LocalVlimeKeys
    autocmd!
     autocmd FileType lisp nnoremap <silent> <buffer> <Leader>ee
         \ :call vlime#plugin#SendToREPL(vlime#ui#CurExprOrAtom())<cr>

augroup end

        let g:vlime_window_settings = {
                \ "sldb": {
                    \ "pos": "botright",
                    \ "size": 15,
                    \ "vertical": v:true
                \ },
                \ "server": {  "size" : 10 },
                \ "repl" : { -> {"pos": "belowright", "size": winheight(".") / 5}} ,
                \ }


highlight clear SpellBad
highlight SpellBad ctermfg=009 ctermbg=011 guifg=#ff0000 guibg=#ffff00


" {:style :indent-only}

let g:zprint#options_map = '{:style :indent-only}'

let g:zprint#make_autocmd = v:true

let g:cssColorVimDoNotMessMyUpdatetime = 1

set termguicolors

let g:rooter_manual_only = 1

let g:dse = 'postgresql://andote:a1b2c3d4@10.0.2.2:5433/andote'

let g:dbs = {
\  'dev': 'postgresql://andote:a1b2c3d4@10.0.2.2:5433/andote'
\ }
]])


require('lint').linters_by_ft = {
  clojure = {'clj-kondo',}
}


if vim.g.started_by_firenvim == true then
 vim.g.firenvim_config.localSettings['.*'] = {selector = 'textarea:not([rows="4"]):not([rows="2"]):not([rows="1"]):not([rows="0"]), textarea:not([type=search])' }
end



require('gitsigns').setup {
        signs = {
                add          = { text = '│' },
                change       = { text = '│' },
                delete       = { text = '_' },
                topdelete    = { text = '‾' },
                changedelete = { text = '~' },
                untracked    = { text = '┆' },
        },
        signcolumn = true,  -- Toggle with `:Gitsigns toggle_signs`
        numhl      = false, -- Toggle with `:Gitsigns toggle_numhl`
        linehl     = false, -- Toggle with `:Gitsigns toggle_linehl`
        word_diff  = false, -- Toggle with `:Gitsigns toggle_word_diff`
        watch_gitdir = {
                follow_files = true
        },
        auto_attach = true,
        attach_to_untracked = false,
        current_line_blame = true, -- Toggle with `:Gitsigns toggle_current_line_blame`
        current_line_blame_opts = {
                virt_text = true,
                virt_text_pos = 'right_align', -- 'eol' | 'overlay' | 'right_align'
                delay = 100,
                ignore_whitespace = false,
                virt_text_priority = 100,
        },
        current_line_blame_formatter = '  <author>, <author_time:%d-%m-%Y> - <summary>            ',
        sign_priority = 6,
        update_debounce = 100,
        status_formatter = nil, -- Use default
        max_file_length = 40000, -- Disable if file is longer than this (in lines)
        preview_config = {
                -- Options passed to nvim_open_win
                border = 'single',
                style = 'minimal',
                relative = 'cursor',
                row = 0,
                col = 1
        },
        on_attach = function(bufnr)
        local gs = package.loaded.gitsigns

        local function map(mode, l, r, opts)
        opts = opts or {}
        opts.buffer = bufnr
        vim.keymap.set(mode, l, r, opts)
        end

        -- Navigation
        map('n', ']c', function()
        if vim.wo.diff then return ']c' end
                vim.schedule(function() gs.next_hunk() end)
                return '<Ignore>'
                end, {expr=true})

                map('n', '[c', function()
                if vim.wo.diff then return '[c' end
                        vim.schedule(function() gs.prev_hunk() end)
                        return '<Ignore>'
                        end, {expr=true})

                        -- Actions
                        map('n', '<leader>hs', gs.stage_hunk)
                        map('n', '<leader>hr', gs.reset_hunk)
                        map('v', '<leader>hs', function() gs.stage_hunk {vim.fn.line('.'), vim.fn.line('v')} end)
                        map('v', '<leader>hr', function() gs.reset_hunk {vim.fn.line('.'), vim.fn.line('v')} end)
                        map('n', '<leader>hS', gs.stage_buffer)
                        map('n', '<leader>hu', gs.undo_stage_hunk)
                        map('n', '<leader>hR', gs.reset_buffer)
                        map('n', '<leader>hp', gs.preview_hunk)
                        map('n', '<leader>hb', function() gs.blame_line{full=true} end)
                        -- map('n', '<leader>tb', gs.toggle_current_line_blame)
                        map('n', '<leader>hd', gs.diffthis)
                        map('n', '<leader>hD', function() gs.diffthis('~') end)
                        map('n', '<leader>td', gs.toggle_deleted)

                        -- Text object
                        map({'o', 'x'}, 'ih', ':<C-U>Gitsigns select_hunk<CR>')
                        end


}

require("project_nvim").setup { }





local chatgpt_config  = {

        api_key_cmd = 'cat /home/vainamietzsche/.config/nvim/openai_key" | echo',
        openai_params = {
                model = "gpt-3.5-turbo",
                frequency_penalty = 0,
                presence_penalty = 0,
                max_tokens = 1500,
                temperature = 0,
                top_p = 1,
                n = 1,
        }
        }


require("chatgpt").setup(chatgpt_config)



vim.cmd([[


let g:codeium_no_map_tab=1
imap <script><silent><nowait><expr> <C-g> codeium#Accept()
imap <C-;>   <Cmd>call codeium#CycleCompletions(1)<CR>
imap <C-,>   <Cmd>call codeium#CycleCompletions(-1)<CR>
imap <C-x>   <Cmd>call codeium#Clear()<CR>

 nnoremap <silent> <C-L> :nohlsearch<CR><C-L>




highlight clear GitSignsCurrentLineBlame
highlight GitSignsCurrentLineBlame  guifg=#695517" guibg=#ffff00

hi DiffAdd      gui=none    guifg=NONE          guibg=#3b3c36
hi DiffChange   gui=none    guifg=#B5A586       guibg=#2F4F4F
hi DiffDelete   gui=bold    guifg=#490808       guibg=#a52a2a
hi DiffText     gui=none    guifg=NONE          guibg=#264348


let g:clj_fmt_autosave = 0

 " Flash (s)
nnoremap s :<cmd>lua require("flash").jump()<CR>
xnoremap s :<cmd>lua require("flash").jump()<CR>
onoremap s :<cmd>lua require("flash").jump()<CR>
"
" " Flash Treesitter (S)
nnoremap S :<cmd>lua require("flash").treesitter()<CR>
xnoremap S :<cmd>lua require("flash").treesitter()<CR>
onoremap S :<cmd>lua require("flash").treesitter()<CR>
"
" " Remote Flash (r)
onoremap r :<cmd>lua require("flash").remote()<CR>

" " Treesitter Search (R)
nnoremap R :<cmd>lua require("flash").treesitter_search()<CR>
xnoremap R :<cmd>lua require("flash").treesitter_search()<CR>
"
" " Toggle Flash Search (<c-s>)
cnoremap <c-s> <Esc>:lua require("flash").toggle()<CR>

nnoremap + :res +5<CR>
nnoremap - :res -5<CR>
nnoremap <leader>+ <C-W>+
nnoremap <leader>- <C-W>-

]])
