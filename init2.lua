local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local lazyrepo = "https://github.com/folke/lazy.nvim.git"
	local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
	if vim.v.shell_error ~= 0 then
		vim.api.nvim_echo({
			{ "Failed to clone lazy.nvim:\n", "Errorsg" },
			{ out, "Warningsg" },
			{ "\nPress any key to exit..." },
		}, true, {})
		vim.fn.getchar()
		os.exit(1)
	end
end
vim.opt.rtp:prepend(lazypath)

-- Disable space, Q, and s mappings
vim.api.nvim_set_keymap("n", "<SPACE>", "<Nop>", {})
vim.api.nvim_set_keymap("n", "Q", "<Nop>", {})
vim.api.nvim_set_keymap("n", "s", "<Nop>", {})
vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.g.python3_host_prog = '/usr/bin/python3'


require("lazy").setup({

	{'nvim-treesitter/nvim-treesitter', run = ":TSUpdate", desc = 'Next-generation parsing library'},
	{'nvim-lua/plenary.nvim', desc = 'Lua utility functions for Neovim plugins'},
	{
		'chomosuke/typst-preview.nvim',
		lazy = false, -- or ft = 'typst'
		version = '1.*',
		opts = {}, -- lazy.nvim will implicitly calls `setup {}`
	},
	-- Lazy
  -- {'ionide/Ionide-vim'},
	{'nvim-telescope/telescope.nvim', desc = 'Fuzzy finder'},
	{ 'nvim-telescope/telescope-fzf-native.nvim', build = 'cmake -S. -Bbuild -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release' },
	{'ahmedkhalf/project.nvim', desc = 'Project management for Neovim'},
  {'RRethy/vim-hexokinase', desc = 'Color code highlighting'},
	{'roxma/vim-tmux-clipboard', desc = 'Tmux clipboard integration'},
	 

	{'lambdalisue/suda.vim', desc = 'Run commands with sudo'},
	{
		'nvim-lualine/lualine.nvim',
		dependencies = { 'nvim-tree/nvim-web-devicons' }
	},
	{'rhysd/vim-grammarous', desc = 'Grammar checking plugin'},
	{'eraserhd/parinfer-rust', build = "cargo build --release", desc = 'Parinfer for Lisp dialects'},
	{'tomtom/tcomment_vim', desc = 'Enhanced commenting plugin'},
	{'jiangmiao/auto-pairs', desc = 'Automatic bracket and quote pairing'},
	{'Olical/conjure', desc = 'Interactive Clojure development'},
	{'tpope/vim-dadbod', desc = 'Database interaction plugin'},
	{'kristijanhusak/vim-dadbod-completion', ft = { 'sql', 'mysql', 'plsql' }, lazy = true, desc = 'Completion for vim-dadbod'},
	{
		'kristijanhusak/vim-dadbod-ui',
		dependencies = {
			{ 'tpope/vim-dadbod', lazy = true },
			{ 'kristijanhusak/vim-dadbod-completion', ft = { 'sql', 'mysql', 'plsql' }, lazy = true }, -- Optional
		},
		cmd = {
			'DBUI',
			'DBUIToggle',
			'DBUIAddConnection',
			'DBUIFindBuffer',
		},
		init = function()
			-- Your DBUI configuration
			vim.g.db_ui_use_nerd_fonts = 1
		end,
		desc = 'UI for vim-dadbod',
	},
	{'vlime/vlime', rtp = "vim/", desc = 'Common Lisp environment'},

	-- Appearance and UI
	{'kyazdani42/nvim-web-devicons', desc = 'Nerd Font icons'},
  {'nanotech/jellybeans.vim', lazy = true, desc = 'Jellybeans colorscheme'},
	{'hiphish/rainbow-delimiters.nvim', desc = 'Rainbow delimiters for code'},
	{'lewis6991/gitsigns.nvim', desc = 'Git integration in the sign column'},
	{'sindrets/diffview.nvim', desc = 'Side-by-side diff viewer'},
	{'nvim-web-devicons', desc = 'Icon support for file explorers, etc.'}}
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
vim.o.clipboard = "unnamedplus" -- "default register is clipboard register
vim.o.wildignorecase = true -- "make cmdline completion ignore case
vim.o.textwidth = 0 -- " Hard-wrap long lines as you type them.
vim.o.signcolumn = "yes"
vim.o.scrolloff = 8
vim.o.sidescrolloff = 15
vim.o.sidescroll = 5
vim.o.compatible = false

-- Mouse
vim.o.mouse = "a"
vim.o.mousefocus = true
vim.o.mousemodel = "extend"

-- Appearance
vim.wo.number = true
vim.o.termguicolors = true
vim.cmd.colorscheme("jellybeans")
vim.o.list = true
vim.opt.listchars = { tab = "├─", trail = "·", nbsp = "⎵" }
vim.o.showmode = true
vim.o.laststatus = 3
vim.wo.signcolumn = "yes"

vim.o.showmatch = true

vim.o.errorbells = false
vim.o.visualbell = false
vim.o.tm = 500
vim.o.hlsearch = true
-- Set auto nohlsearch
vim.g["incsearch#auto_nohlsearch"] = 1
-- Check time on focus gained
vim.cmd("autocmd FocusGained * checktime")

-- More natural splits
vim.o.splitbelow = true -- Horizontal split below current
vim.o.splitright = true -- Vertical split to right of current

-- Set hybrid toggle line numbers
vim.wo.number = true
vim.wo.relativenumber = false

-- Filetype plugin on
vim.cmd("filetype plugin on")

-- Syntax enable
vim.cmd("syntax enable")

-- Preview autocomplete
vim.o.completeopt = "longest,menuone"


-- Set leader keys (already defined above, consider removing here)
-- vim.api.nvim_set_keymap("", "<leader>,", "<C-y>", {})

-- Use escape to switch to normal mode in terminal
vim.api.nvim_set_keymap("t", "<esc>", "<C-\\><C-N>", {})

-- Navigate buffers
vim.api.nvim_set_keymap("n", ",n", ":bnext<CR>", { noremap = true, silent = true })
vim.api.nvim_set_keymap("n", ",p", ":bprevious<CR>", { noremap = true, silent = true })

-- Colorizer settings
vim.g.colorizer_maxlines = 1000

-- Clojure check settings
vim.g.neomake_clojure_enabled_makers = { "check" }

-- Set virtualedit
vim.o.virtualedit = "all"

-- Undo file settings (already defined above)
-- vim.o.undofile = true
vim.o.undodir = "/home/heefoo/.vim-undo"

vim.cmd([[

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
"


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

function ParinferToggleode()
	if  g:parinfer_mode  == "smart"
		let g:parinfer_mode = "indent"
	elseif  g:parinfer_mode  == "indent"
		let g:parinfer_mode = "insert"
	elseif  g:parinfer_mode  == "insert"
		let g:parinfer_mode = "off"
	else
		let g:parinfer_mode = "smart"
	endif
	echo "ode is now : " g:parinfer_mode
endfunction

nnoremap ,P :call ParinferToggleode()<CR>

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



"Syntastic (consider using nvim-lint instead)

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

nnoremap    <silent>    <leader>cn    :ConjureShadowReplDotConnect<CR>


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



" hi Normal guibg=grey19

map + <C-w>>
map - <C-w><

let g:ctrlp_open_multiple_files = '1r'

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

let g:LanguageClient_autoStart = 1

let  g:AutoPairs= {'(':')', '[':']', '{':'}','"':'"',  '```':'```', '"""':'"""', "'''":"'''" }

highlight Conceal ctermfg=77

highlight SpellBad ctermfg=224    ctermbg='NONE' gui=underline guibg='NONE' guisp=Red
 
highlight Comment ctermfg=green guifg=#905724
 
highlight g1 guibg='#3EA055'

highlight g2 guibg=#FFF380

highlight g3 guibg=#737CA1

highlight Cursor guifg=white guibg= steelblue

highlight iCursor guifg=white guibg= #DECAB0
highlight CursorLine  ctermbg=black  guibg=#2B1B17

highlight Conceal ctermfg=77

highlight SpellBad ctermfg=224   ctermbg='NONE' gui=underline guibg='NONE' guisp=Red

set conceallevel=0


set conceallevel=0

]])


vim.g.floaterm_width = 0.9

vim.g.floaterm_height = 0.9

-- This module contains a number of default definitions
local rainbow_delimiters = require("rainbow-delimiters")

---@type rainbow_delimiters.config
vim.g.rainbow_delimiters = {
	strategy = {
		[""] = rainbow_delimiters.strategy["global"],
		vim = rainbow_delimiters.strategy["local"],
	},
	query = {
		[""] = "rainbow-delimiters",
		lua = "rainbow-blocks",
	},
	priority = {
		[""] = 110,
		lua = 210,
	},
	highlight = {
		"RainbowDelimiterRed",
		"RainbowDelimiterYellow",
		"RainbowDelimiterBlue",
		"RainbowDelimiterOrange",
		"RainbowDelimiterGreen",
		"RainbowDelimiterViolet",
		"RainbowDelimiterCyan",
	},
}

local nvim_lsp = require("lspconfig")
-- Use an on_attach function to only map the following keys
-- after the language server attaches to the current buffer


-- vim.lsp.enable('fsautocomplete')

-- lspconfig.fsautocomplete.setup({
--   cmd = { "fsautocomplete" },
--   filetypes = { "fsharp" },
--   root_dir = lspconfig.util.root_pattern("*.sln", "*.fsproj", ".git"),
-- })

local on_attach = function(client, bufnr)
	local function buf_set_keymap(...)
		vim.api.nvim_buf_set_keymap(bufnr, ...)
	end
	local function buf_set_option(...)
		vim.api.nvim_buf_set_option(bufnr, ...)
	end

	-- Enable completion triggered by <c-x><c-o>
	buf_set_option("omnifunc", "v:lua.vim.lsp.omnifunc")

	-- appings.
	local opts = { noremap = true, silent = true }

	-- See `:help vim.lsp.*` for documentation on any of the below functions
	buf_set_keymap("n", "gD", "<cmd>lua vim.lsp.buf.declaration()<CR>", opts)
	buf_set_keymap("n", "gd", "<cmd>lua vim.lsp.buf.definition()<CR>", opts)
	buf_set_keymap("n", "K", "<cmd>lua vim.lsp.buf.hover()<CR>", opts)
	buf_set_keymap("n", "gi", "<cmd>lua vim.lsp.buf.implementation()<CR>", opts)
	buf_set_keymap("n", "<C-k>", "<cmd>lua vim.lsp.buf.signature_help()<CR>", opts)
	buf_set_keymap("n", "<space>wa", "<cmd>lua vim.lsp.buf.add_workspace_folder()<CR>", opts)
	buf_set_keymap("n", "<space>wr", "<cmd>lua vim.lsp.buf.remove_workspace_folder()<CR>", opts)
	buf_set_keymap("n", "<space>wl", "<cmd>lua print(vim.inspect(vim.lsp.buf.list_workspace_folders()))<CR>", opts)
	buf_set_keymap("n", "<space>D", "<cmd>lua vim.lsp.buf.type_definition()<CR>", opts)
	buf_set_keymap("n", "<space>rn", "<cmd>lua vim.lsp.buf.rename()<CR>", opts)
	buf_set_keymap("n", "<space>ca", "<cmd>lua vim.lsp.buf.code_action()<CR>", opts)
	buf_set_keymap("n", "gr", "<cmd>lua vim.lsp.buf.references()<CR>", opts)

	buf_set_keymap("n", "<space>e", "<cmd>lua vim.diagnostic.open_float()<CR>", opts)
	buf_set_keymap("n", "[d", "<cmd>lua vim.diagnostic.goto_prev()<CR>", opts)
	buf_set_keymap("n", "]d", "<cmd>lua vim.diagnostic.goto_next()<CR>", opts)
	buf_set_keymap("n", "<space>q", "<cmd>lua vim.diagnostic.setloclist()<CR>", opts)
	buf_set_keymap("n", "<space>f", "<cmd>lua vim.lsp.buf.formatting()<CR>", opts)
end

-- Use a loop to conveniently call 'setup' on multiple servers and
-- map buffer local keybindings when the language server attaches

require("telescope").setup({
	extensions = {
		fzf = { -- Make sure this is 'fzf'
			fuzzy = true, -- false will only do exact matching
			override_generic_sorter = true, -- override the generic sorter
			override_file_sorter = true, -- override the file sorter
			case_mode = "smart_case", -- or "ignore_case" or "respect_case"
			-- the default case_mode is "smart_case"
		},
	},
})
-- To get fzf loaded and working with telescope, you need to call
-- load_extension, somewhere after setup function:
require("telescope").load_extension("fzf") -- Make sure this is 'fzf'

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
	execute 'inoremap    ,,' . tolower(c)  . ' ' .  '<c-k>'  . '*' .  tolower(c)    . ' '
endfor


let g:conjure#log#trim#to = 500
let g:conjure#log#trim#at = 100


let g:vimwiki_list = [{'path': '~/.local/share/vimwiki/'}]

highlight clear SpellBad
highlight SpellBad ctermfg=009 ctermbg=011 guifg=#ff0000 guibg=#ffff00



let g:zprint#options_map = '{:style :indent-only}'

let g:zprint#make_autocmd = v:true

let g:cssColorVimDoNotessyUpdatetime = 1

set termguicolors

let g:rooter_manual_only = 1


let g:dbs = {
\	'dev': 'postgresql://andote:a1b2c3d4@localhost:5432/andote'
\ }
]])

require('gitsigns').setup{
	signs = {
		add       = { text = '┃' },
		change    = { text = '┃' },
		delete    = { text = '_' },
		topdelete = { text = '‾' },
		changedelete = { text = '~' },
		untracked = { text = '┆' },
	},
	signs_staged = {
		add       = { text = '┃' },
		change    = { text = '┃' },
		delete    = { text = '_' },
		topdelete = { text = '‾' },
		changedelete = { text = '~' },
		untracked = { text = '┆' },
	},
	signs_staged_enable = true,
	signcolumn = true,  -- Toggle with `:Gitsigns toggle_signs`
	numhl     = false, -- Toggle with `:Gitsigns toggle_numhl`
	linehl    = false, -- Toggle with `:Gitsigns toggle_linehl`
	word_diff = false, -- Toggle with `:Gitsigns toggle_word_diff`
	watch_gitdir = {
		follow_files = true
	},
	auto_attach = true,
	attach_to_untracked = false,
	current_line_blame = true,
	current_line_blame_opts = {
		virt_text = true,
		virt_text_pos = 'eol', -- 'eol' | 'overlay' | 'right_align'
		delay = 1000,
		ignore_whitespace = false,
		virt_text_priority = 100,
		use_focus = true,
	},
	on_attach = function(bufnr)
		local gitsigns = require('gitsigns')

		local function map(mode, l, r, opts)
			opts = opts or {}
			opts.buffer = bufnr
			vim.keymap.set(mode, l, r, opts)
		end

		-- Navigation
		map('n', ']c', function()
			if vim.wo.diff then
				vim.cmd.normal({']c', bang = true})
			else
				gitsigns.nav_hunk('next')
			end
		end)

		map('n', '[c', function()
			if vim.wo.diff then
				vim.cmd.normal({'[c', bang = true})
			else
				gitsigns.nav_hunk('prev')
			end
		end)

		-- Actions
		map('n', '<leader>hs', gitsigns.stage_hunk)
		map('n', '<leader>hr', gitsigns.reset_hunk)

		map('v', '<leader>hs', function()
			gitsigns.stage_hunk({ vim.fn.line('.'), vim.fn.line('v') })
		end)

		map('v', '<leader>hr', function()
			gitsigns.reset_hunk({ vim.fn.line('.'), vim.fn.line('v') })
		end)

		map('n', '<leader>hS', gitsigns.stage_buffer)
		map('n', '<leader>hR', gitsigns.reset_buffer)
		map('n', '<leader>hp', gitsigns.preview_hunk)
		map('n', '<leader>hi', gitsigns.preview_hunk_inline)

		map('n', '<leader>hb', function()
			gitsigns.blame_line({ full = true })
		end)

		map('n', '<leader>hd', gitsigns.diffthis)

		map('n', '<leader>hD', function()
			gitsigns.diffthis('~')
		end)

		map('n', '<leader>hQ', function() gitsigns.setqflist('all') end)
		map('n', '<leader>hq', gitsigns.setqflist)

		-- Toggles
		map('n', '<leader>tb', gitsigns.toggle_current_line_blame)
		map('n', '<leader>td', gitsigns.toggle_deleted)
		map('n', '<leader>tw', gitsigns.toggle_word_diff)

		-- Text object
		map({'o', 'x'}, 'ih', gitsigns.select_hunk)
	end
vim.g.dbs = {
	{ name = 'biotz_webapp_dev', url = 'postgresql://app:sa@127.0.0.1:5432/biotz-platform' },

	{ name = 'smart_genie_local', url = 'postgresql://genie:genie1234@127.0.0.1:5432/genie' },

  { name = 'smart_genie_local2', url = 'postgresql://genie:genie1234@127.0.0.1:5433/genie' },

	{ name = 'smart_genie_remote', url = 'postgresql://postgres:2bf5ecc0-d6ae-422c-a1ed-8ce6fea32cf9@127.0.0.1:15432/smart-genie' },

	{ name = 'biotz_webapp_dev_admin', url = 'postgresql://postgres:sa@127.0.0.1:5432/biotz-platform' }
}

vim.cmd([[

nnoremap + :res +5<CR>
nnoremap - :res -5<CR>
nnoremap <leader>+ <C-W>+
nnoremap <leader>- <C-W>-

autocmd BufNewFile,BufRead *.fs,*.fsx,*.fsi set filetype=fsharp




vim.diagnostic.config({
  virtual_text = true,
})
