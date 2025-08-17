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


vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.g.python3_host_prog = '/usr/bin/python3'

require("lazy").setup({

	{'nvim-treesitter/nvim-treesitter', run = ":TSUpdate", desc = 'Next-generation parsing library'},
	{'nvim-lua/plenary.nvim', desc = 'Lua utility functions for Neovim plugins'},
	{'jbyuki/venn.nvim', desc = 'Visualize code structure as Venn diagrams'},
	{
		'chomosuke/typst-preview.nvim',
		lazy = false, -- or ft = 'typst'
		version = '1.*',
		opts = {}, -- lazy.nvim will implicitly calls `setup {}`
	},
	-- Lazy
	{'monkoose/parsley'},
  -- {'ionide/Ionide-vim'},
  {'MunifTanjim/nui.nvim', desc = 'UI library for creating interactive elements'},
	{'rcarriga/nvim-notify', desc = 'Fancy notifications for Neovim'},
	{'nvim-telescope/telescope.nvim', desc = 'Fuzzy finder'},
	{ 'nvim-telescope/telescope-fzf-native.nvim', build = 'cmake -S. -Bbuild -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release' },
	{'kdheepak/lazygit.nvim', desc = 'Git client within Neovim'},
	{'ahmedkhalf/project.nvim', desc = 'Project management for Neovim'},
	{'nanotee/zoxide.vim', desc = 'Smart cd command'},
	{'tpope/vim-dispatch', desc = 'Asynchronous command execution'},
	{'radenling/vim-dispatch-neovim', desc = 'Neovim support for vim-dispatch'},
	{'simnalamburt/vim-mundo', desc = 'Visualize undo history'},

  {'RRethy/vim-hexokinase', desc = 'Color code highlighting'},
	{'roxma/vim-tmux-clipboard', desc = 'Tmux clipboard integration'},
	{'roxma/nvim-yarp', desc = 'Yet Another Remote Plugin library'},
	{
		"CopilotC-Nvim/CopilotChat.nvim",
		dependencies = {
			{ "github/copilot.vim" }, -- or zbirenbaum/copilot.lua
			{ "nvim-lua/plenary.nvim", branch = "master" }, -- for curl, log and async functions
		},
		build = "make tiktoken", -- Only on MacOS or Linux
		opts = {
			-- See Configuration section for options
		},
		-- See Commands section for default commands if you want to lazy load on them
	},
	{ "kiddos/gemini.nvim", desc = "Google Gemini in Neovim" },
	{
		"olimorris/codecompanion.nvim",
		opts = {},

		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvim-treesitter/nvim-treesitter",
		},
	},
	{'lambdalisue/suda.vim', desc = 'Run commands with sudo'},
	{
		'nvim-lualine/lualine.nvim',
		dependencies = { 'nvim-tree/nvim-web-devicons' }
	},
	{'thindil/vim-ada', desc = 'Ada language support'},
	{'neomake/neomake', lazy = true, desc = 'Asynchronous linting and make framework (consider using nvim-lint)'},
	{'mfussenegger/nvim-dap', desc = 'Debug Adapter Protocol client'},
	{'owickstrom/neovim-ghci', desc = 'GHCi integration for Neovim'},
	{
		"neovim/nvim-lspconfig", -- REQUIRED: for native Neovim LSP integration
		lazy = false, -- REQUIRED: tell lazy.nvim to start this plugin at startup
		dependencies = {
			-- main one
			{ "ms-jpq/coq_nvim", branch = "coq", desc = 'Completion Overlay & Quickpick' },

			-- 9000+ Snippets
			{ "ms-jpq/coq.artifacts", branch = "artifacts", desc = 'Snippets for COQ' },

			-- lua & third party sources -- See https://github.com/ms-jpq/coq.thirdparty
			-- Need to **configure separately**
			{ 'ms-jpq/coq.thirdparty', branch = "3p", desc = 'Third-party sources for COQ' }
			-- - shell repl
			-- - nvim lua api
			-- - scientific calculator
			-- - comment banner
			-- - etc
		},
		init = function()
			vim.g.coq_settings = {
				auto_start = true, -- if you want to start COQ at startup
				-- Your COQ settings here
			}
		end,
		config = function()
			-- Your LSP settings here
		end,
		desc = 'LSP Configuration for Neovim',
	} ,
	{'vim-syntastic/syntastic', lazy = true, desc = 'Syntax checking plugin (consider using nvim-lint)'},
	{'rhysd/vim-grammarous', desc = 'Grammar checking plugin'},
	{'eraserhd/parinfer-rust', build = "cargo build --release", desc = 'Parinfer for Lisp dialects'},
	{'tomtom/tcomment_vim', desc = 'Enhanced commenting plugin'},
	{'mattn/emmet-vim', desc = 'Emmet support for HTML/CSS'},
	{'vimlab/split-term.vim', desc = 'Split terminal windows'},
	{'Olical/nvim-local-fennel', desc = 'Local Fennel support'},
	{'Olical/aniseed', desc = 'Aniseed support'},
	{'kabouzeid/nvim-lspinstall', lazy = true, desc = 'Deprecated: Use Mason.nvim instead for LSP management'},
	{'jiangmiao/auto-pairs', desc = 'Automatic bracket and quote pairing'},
	{'Olical/conjure', desc = 'Interactive Clojure development'},
	{'guns/vim-clojure-static', desc = 'Clojure static analysis'},
	{'guns/vim-clojure-highlight', desc = 'Clojure syntax highlighting'},
	{'clojure-vim/vim-jack-in', desc = 'Clojure Jack-in support'},
	{'mfussenegger/nvim-lint', desc = 'Fast and asynchronous linting'},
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
	{'venantius/vim-cljfmt', desc = 'Clojure code formatting'},
	{'vlime/vlime', rtp = "vim/", desc = 'Common Lisp environment'},

	-- Appearance and UI
	{'bling/vim-airline', lazy = true, desc = 'Lean & mean status/tabline'},
	{'vim-airline/vim-airline-themes', lazy = true, desc = 'Themes for vim-airline'},
	{'bling/vim-bufferline', lazy = true, desc = 'Bufferline with tab-like behavior'},
	{'Yggdroot/indentLine', lazy = true, desc = 'Display indent guides'},
	{'powerman/vim-plugin-AnsiEsc', desc = 'ANSI escape code processing'},
	{'kyazdani42/nvim-web-devicons', desc = 'Nerd Font icons'},
	{'nvim-treesitter/nvim-treesitter-textobjects', desc = 'Text objects based on nvim-treesitter'},
	{
		"OXY2DEV/markview.nvim",
		lazy = false,

	},
	{'jnurmine/Zenburn', lazy = true, desc = 'Zenburn colorscheme'},
  {'nanotech/jellybeans.vim', lazy = true, desc = 'Jellybeans colorscheme'},
	{'joshdick/onedark.vim', lazy = true, desc = 'One Dark colorscheme'},
	-- { "savq/melange-nvim" }, -- Consider enabling or removing
	{'nvim-lua/popup.nvim', desc = 'Popup API for Neovim'},
	{'jacoborus/tender.vim', lazy = true, desc = 'Tender colorscheme'},
	{'hood/popui.nvim', lazy = true, desc = 'Popup UI framework'},
	{'hiphish/rainbow-delimiters.nvim', desc = 'Rainbow delimiters for code'},
	{'lewis6991/gitsigns.nvim', desc = 'Git integration in the sign column'},
	{'sindrets/diffview.nvim', desc = 'Side-by-side diff viewer'},
	{'folke/flash.nvim', event = "VeryLazy",
	---@type Flash.Config
	opts = {},
	-- stylua: ignore
	keys = {
		{ "s", mode = { "n", "x", "o" }, function() require("flash").jump() end, desc = "Flash" },
		{ "S", mode = { "n", "x", "o" }, function() require("flash").treesitter() end, desc = "Flash Treesitter" },
		{ "r", mode = "o", function() require("flash").remote() end, desc = "Remote Flash" },
		{ "R", mode = { "o", "x" }, function() require("flash").treesitter_search() end, desc = "Treesitter Search" },
		-- { "<c-s>", mode = { "c" }, function() require("flash").toggle() end, desc = "Toggle Flash Search" },
	},
	desc = 'Lightning-fast jump navigation',
},
{'brenton-leighton/multiple-cursors.nvim',
version = "*",  -- Use the latest tagged version
opts = {},  -- This causes the plugin setup function to be called
keys = {
	{"<C-j>", "<Cmd>MultipleCursorsAddDown<CR>", mode = {"n", "x"}, desc = "Add cursor and move down"},
	{"<C-k>", "<Cmd>MultipleCursorsAddUp<CR>", mode = {"n", "x"}, desc = "Add cursor and move up"},
	{"<C-l>", "<Cmd>MultipleCursorsLock<CR>", mode = {"n", "x"}, desc = "Toggle locking virtual cursors"},
	{"<C-Up>", "<Cmd>MultipleCursorsAddUp<CR>", mode = {"n", "i", "x"}, desc = "Add cursor and move up"},
	{"<C-Down>", "<Cmd>MultipleCursorsAddDown<CR>", mode = {"n", "i", "x"}, desc = "Add cursor and move down"},

	{"<C-Leftouse>", "<Cmd>MultipleCursorsouseAddDelete<CR>", mode = {"n", "i"}, desc = "Add or remove cursor"},

	{"<Leader>a", "<Cmd>MultipleCursorsAddmatches<CR>", mode = {"n", "x"}, desc = "Add cursors to cword"},
	{"<Leader>A", "<Cmd>MultipleCursorsAddmatchesV<CR>", mode = {"n", "x"}, desc = "Add cursors to cword in previous area"},

	{"<Leader>d", "<Cmd>MultipleCursorsAddJumpNextmatch<CR>", mode = {"n", "x"}, desc = "Add cursor and jump to next cword"},
	{"<Leader>D", "<Cmd>MultipleCursorsJumpNextmatch<CR>", mode = {"n", "x"}, desc = "Jump to next cword"},


	-- {"<C-l>l", "<Cmd>MultipleCursorsLock<CR>", mode = {"n", "x"}, desc = "Lock virtual cursors"},
},
desc = 'Multiple cursors for Neovim',
	},
	{'nvim-web-devicons', desc = 'Icon support for file explorers, etc.'},

	-- Markdown and LaTeX support
	{"euclio/vim-markdown-composer", build = 'BuildComposer', desc = 'Markdown live preview'},
	{"vim-pandoc/vim-pandoc", desc = 'Pandoc integration'},
	{"vim-pandoc/vim-pandoc-syntax", desc = 'Pandoc syntax highlighting'},
	{
		"toppair/peek.nvim",
		event = { "VeryLazy" },
		build = "deno task --quiet build:fast",
		config = function()
			require("peek").setup()
			vim.api.nvim_create_user_command("PeekOpen", require("peek").open, {})
			vim.api.nvim_create_user_command("PeekClose", require("peek").close, {})
		end,
		desc = 'Markdown preview plugin',
	},

	-- Note-taking
	-- {
		-- 	"zk-org/zk-nvim",
		-- 	config = function()
			-- 		require("zk").setup({
				-- 			picker="telescope"
				-- 		})
				-- 	end,
				-- 	desc = 'Zettelkasten note-taking',
				-- },

				{
					"Exafunction/codeium.vim",
					event = "InsertEnter",
					config = function()
						-- turn off the built-in Tab mapping, enable auto ghost-text
						vim.g.codeium_no_map_tab   = 1
						vim.g.codeium_auto_trigger = 1
						vim.g.codeium_render       = true

						-- mappings for accept / cycle / clear
						vim.api.nvim_set_keymap("i", "<C-g>",   "codeium#Accept()",             { expr = true, silent = true })
						vim.api.nvim_set_keymap("i", "<C-,>",   "codeium#CycleCompletions(1)",  { expr = true, silent = true })
						vim.api.nvim_set_keymap("i", "<C-.>",   "codeium#CycleCompletions(-1)", { expr = true, silent = true })
						vim.api.nvim_set_keymap("i", "<C-x>",   "codeium#Clear()",              { expr = true, silent = true })
					end,
					desc = "AI-powered code completion (ghost text)",
				},
				{'gitsigns.nvim', desc = 'Git integration in the sign column'},

				-- Uncategorized or potentially redundant
				{'vim-scripts/dbext.vim', lazy = true, desc = 'Database explorer (consider using vim-dadbod-ui)'},
				{'haya14busa/incsearch.vim', desc = 'Incremental search'},
				{'vim-plugin-AnsiEsc', desc = 'ANSI escape code handling'},
				{'nvim-yarp', lazy = true, desc = 'Yet Another Remote Plugin (likely a dependency)'},
				{
					"ethersync/ethersync",
					config = function(plugin)
						-- Load the plugin from a subfolder:
						vim.opt.rtp:append(plugin.dir .. "/vim-plugin")
						require("lazy.core.loader").packadd(plugin.dir .. "/vim-plugin")
					end,
					keys = { { "<leader>j", "<cmd>EthersyncJumpToCursor<cr>" } },
					lazy = false,
					desc = 'Ethersync plugin (functionality unclear, investigate)',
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

-- Use <C-L> to clear the highlighting of :set hlsearch
if vim.fn.maparg("<C-L>", "n") == "" then
	vim.api.nvim_set_keymap("n", "<C-L>", ":nohlsearch<CR><C-L>", { silent = true })
end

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

-- Disable space, Q, and s mappings
vim.api.nvim_set_keymap("n", "<SPACE>", "<Nop>", {})
vim.api.nvim_set_keymap("n", "Q", "<Nop>", {})
vim.api.nvim_set_keymap("n", "s", "<Nop>", {})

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

"Airline (consider osaka.nvim as a modern alternative)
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
set modeline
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



let g:LanguageClient_autoStart = 1

let  g:AutoPairs= {'(':')', '[':']', '{':'}','"':'"',  '```':'```', '"""':'"""', "'''":"'''" }



let g:LanguageClient_serverCommands = {
\ 'rust': ['rust-analyzer'],
\ }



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

local coq = require("coq")
require("lspconfig").texlab.setup({ coq.lsp_ensure_capabilities({}) })
require("lspconfig").pyright.setup({ coq.lsp_ensure_capabilities({}) })
require("lspconfig").ccls.setup({ coq.lsp_ensure_capabilities({}) })
require("lspconfig").rust_analyzer.setup({ coq.lsp_ensure_capabilities({}) })
require("lspconfig").sqlls.setup({ coq.lsp_ensure_capabilities({}) })

local lspconfig = require("lspconfig")
lspconfig.typos_lsp.setup{}
lspconfig.tinymist.setup{
  single_file_support = true,
  settings = {
    exportPdf = "onSave",
  },
}

require("coq_3p")({
	{ src = "codeium", short_name = "COD",  accept_key = "<c-g>" },
	{ src = "vim_dadbod_completion", sort_name = "DB" },
})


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

local servers = { "clojure_lsp" }
for _, lsp in ipairs(servers) do
	nvim_lsp[lsp].setup({
		coq.lsp_ensure_capabilities({}),
		on_attach = on_attach,
		flags = {
			debounce_text_changes = 15,
		},
	})
end

vim.cmd([[COQnow]])

require("nvim-treesitter.configs").setup({
	-- One of "all", "maintained" (parsers with maintainers), or a list of languages
	ensure_installed = { "clojure", "lua", "rust", "java", "kotlin", "zig" },

	-- Install languages synchronously (only applied to `ensure_installed`)
	sync_install = false,

	-- List of parsers to ignore installing
	ignore_install = {},

	highlight = {
		-- `false` will disable the whole extension
		enable = true,

		-- list of language that will be disabled
		disable = {},

		additional_vim_regex_highlighting = false,
	},
})
vim.cmd([[
let g:vimtex_view_method = 'zathura'
let g:syntastic_tex_checkers = ['lacheck']

]])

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

" 🐓 Coq completion settings
"
 " Set recommended to false
"  let g:coq_settings = { "keymap.recommended": v:false,"display.pum.fast_close": v:false  }


let g:coq_settings = { "keymap.recommended": v:false}


 " Keybindings
ino <silent><expr> <Esc>    pumvisible() ? "\<C-e><Esc>" : "\<Esc>"
ino <silent><expr> <C-c>    pumvisible() ? "\<C-e><C-c>" : "\<C-c>"
ino <silent><expr> <BS>     pumvisible() ? "\<C-e><BS>"  : "\<BS>"
ino <silent><expr> <CR>     pumvisible() ? (complete_info().selected == -1 ? "\<C-e><CR>" : "\<C-y>") : "\<CR>"
ino <silent><expr> <CR>     pumvisible() ? (complete_info().selected == -1 ? "\<C-e><CR>" : "\<C-y>") : "\<CR>"
ino <silent><expr> <Tab>    pumvisible() ? "\<C-n>" : "\<Tab>"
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

let g:cssColorVimDoNotessyUpdatetime = 1

set termguicolors

let g:rooter_manual_only = 1


let g:dbs = {
\	'dev': 'postgresql://andote:a1b2c3d4@localhost:5432/andote'
\ }
]])

require("lint").linters_by_ft = {
	clojure = { "clj-kondo" },
}


require("project_nvim").setup({})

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
}





local zk_opts = { noremap=true, silent=false }

-- Create a new note after asking for its title.
vim.api.nvim_set_keymap("n", "<leader>zn", "<Cmd>ZkNew { title = vim.fn.input('Title: ') }<CR>", zk_opts)

-- vim.api.nvim_set_keymap("n", "<leader>zd", "<Cmd>ZkNew { title = 'Personal Notes ' .. vim.fn.strftime(\"%d %B %Y\")}<CR>", zk_opts)

-- vim.api.nvim_set_keymap("n", "<leader>zd", "<Cmd>ZkNew <CR>", zk_opts)


-- Open notes.
vim.api.nvim_set_keymap("n", "<leader>zo", "<Cmd>ZkNotes { sort = { 'modified' } }<CR>", zk_opts)
-- Open notes associated with the selected tags.
vim.api.nvim_set_keymap("n", "<leader>zt", "<Cmd>ZkTags<CR>", zk_opts)

-- Search for the notes matching a given query.
vim.api.nvim_set_keymap("n", "<leader>zf", "<Cmd>ZkNotes { sort = { 'modified' }, match = { vim.fn.input('Search: ') } }<CR>", zk_opts)
-- Search for the notes matching the current visual selection.
vim.api.nvim_set_keymap("v", "<leader>zf", ":'<,'>Zkatch<CR>", zk_opts)

vim.g.dbs = {
	{ name = 'biotz_webapp_dev', url = 'postgresql://app:sa@127.0.0.1:5432/biotz-platform' },

	{ name = 'smart_genie_local', url = 'postgresql://genie:genie1234@127.0.0.1:5432/genie' },

  { name = 'smart_genie_local2', url = 'postgresql://genie:genie1234@127.0.0.1:5433/genie' },

	{ name = 'smart_genie_remote', url = 'postgresql://postgres:2bf5ecc0-d6ae-422c-a1ed-8ce6fea32cf9@127.0.0.1:15432/smart-genie' },

	{ name = 'biotz_webapp_dev_admin', url = 'postgresql://postgres:sa@127.0.0.1:5432/biotz-platform' }
}


-- psql -h localhost -p 15432 -U <your_postgres_username> -d <your_database_name>

vim.api.nvim_set_keymap("n", "<leader>mp", "<Cmd>arkdownPreview<CR>",{noremap=true, silent=false})

 -- default config:
require('peek').setup({
	auto_load = true,          -- whether to automatically load preview when
	                            -- entering another markdown buffer
	close_on_bdelete = true,  -- close preview window on buffer delete

	syntax = true,            -- enable syntax highlighting, affects performance

	theme = 'dark',           -- 'dark' or 'light'

	update_on_change = true,

	app = 'browser',          -- 'webview', 'browser', string or a table of strings
	                            -- explained below

	filetype = { 'markdown' },-- list of filetypes to recognize as markdown

	-- relevant if update_on_change is true
	throttle_at = 200000,     -- start throttling when file exceeds this
	                            -- amount of bytes in size
	throttle_time = 'auto',   -- minimum amount of time in milliseconds
	                            -- that has to pass before starting new ren
})






vim.cmd([[
"let g:codeium_no_map_tab=1
" imap <C-;> <Cmd>call codeium#CycleCompletions(1)<CR>
" imap <C-,> <Cmd>call codeium#CycleCompletions(-1)<CR>
" imap <C-x> <Cmd>call codeium#Clear()<CR>

nnoremap <silent> <C-L> :nohlsearch<CR><C-L>


highlight clear GitSignsCurrentLineBlame
highlight GitSignsCurrentLineBlame guifg=#695517 guibg=#2F4F4F

hi DiffAdd gui=none guifg=NONE guibg=#3b3c36
hi DiffChange gui=none guifg=#B5A586 guibg=#2F4F4F
hi DiffDelete gui=bold guifg=#490808 guibg=#a52a2a
hi DiffText gui=none guifg=NONE guibg=#264348


let g:clj_fmt_autosave = 0

nnoremap + :res +5<CR>
nnoremap - :res -5<CR>
nnoremap <leader>+ <C-W>+
nnoremap <leader>- <C-W>-

autocmd BufNewFile,BufRead *.fs,*.fsx,*.fsi set filetype=fsharp



let g:mkdp_page_title = '${name}'
let g:mkdp_auto_start = 1

let g:mkdp_auto_start = 0
let g:mkdp_open_to_the_world = 1
command -range=% -nargs=* Num2words r!sbcl --noinform --eval '(format nil "~R" <args>)' --eval '(quit)'<CR>
function OpenarkdownPreview (url)
  execute "silent ! wslview " . a:url
endfunction
let g:mkdp_browserfunc = 'OpenarkdownPreview'
let g:nvim_markdown_preview_format = 'markdown+fenced_divs'
autocmd BufNewFile,BufRead *.aui,*.aum source /home/heefoo/.local/share/nvim/lazy/austral.vim/syntax/austral.vim

au BufNewFile,BufRead *.jank :setl ft=clojure



" Customize how to run GHCi
let g:ghci_command = 'cabal new-repl'
let g:ghci_command_line_options = '-fobject-code'
nnoremap <F5> :let _s=@/<Bar>:%s/\s\+$//e<Bar>:let @/=_s<Bar><CR>

let g:markdown_composer_external_renderer='pandoc -f markdown+fenced_divs --embed-resources --lua-filter /home/heefoo/.local/share/pandoc/filters/diagram/diagram.lua -t html'
set virtualedit=all
let g:conjure#client#cl#port=7002
set nowrap
]])

vim.g.conjure_log_disable_io = true
vim.g.conjure_log_blacklist = {"up", "ret", "load-file", "eval", "doc"}

-- vim.g.codeium_no_map_tab         = 1    “ don’t map Tab to accept
-- vim.g.codeium_auto_trigger       = 1    “ show suggestions automatically
-- vim.g.codeium_render             = true “ ensure rendering is turned on
--
--
vim.api.nvim_create_autocmd("InsertEnter", {
  callback = function()
    require("gitsigns").toggle_current_line_blame(false)
  end,
})
vim.api.nvim_create_autocmd("InsertLeave", {
  callback = function()
    require("gitsigns").toggle_current_line_blame(true)
  end,
})






vim.keymap.set("n", ",cc", "<cmd>CodeCompanionChat<CR>", { desc = "Code Companion Chat" })

require("codecompanion").setup({
  -- Other general options can go here, e.g.:
  -- log_level = "INFO",

  adapters = {
    gemini = function()
      return require("codecompanion.adapters").extend("gemini", {

        env = {
          api_key = "GEMINI_API_KEY",
        },
        schema = {
          model = {
            default = "gemini-1.5-flash", -- Example: Use Gemini 1.5 Flash by default
            -- You can list other models you might want to switch between if the adapter supports it
            -- options = { "gemini-1.5-flash", "gemini-1.5-pro-latest" }
          },
        },
        -- Add any other Gemini-specific options here if available and needed
      })
    end,
    -- You can define other adapters here as well (e.g., ollama, openai)
  },

  strategies = {
    chat = {
      adapter = "gemini", -- Use Gemini for the chat strategy
      -- You can set default prompt templates or other strategy-specific options here
    },
    inline = {
      adapter = "gemini", -- Use Gemini for the inline strategy
    },
    agent = {
      adapter = "gemini", -- Use Gemini for the agent strategy
    },
    -- Configure other strategies if needed
  },

  -- Optional: If you use nvim-cmp for autocompletion, you might want to add codecompanion as a source
  -- Ensure you have nvim-cmp configured separately.
  -- For example (this part goes into your nvim-cmp setup, not codecompanion.setup):
  -- sources = cmp.config.sources({
    --   { name = "nvim_lsp" },
    --   { name = "luasnip" },
    --   { name = "codecompanion" }, -- Add this
    --   -- Other sources
    -- }),
  })


require('lualine').setup()

vim.api.nvim_set_hl(0, "Visual", { bg = "#52476b" }) 
 
-- vim.g["conjure#filetype_suffixes[lisp]"] = {"false"}

vim.g["conjure#filetype_suffixes#lisp"] = {"false"}
 
vim.g.experimental = vim.g.experimental or {}
vim.g.experimental.check_rtp_message = false


-- Normal mode mapping to insert lowercase lambda (λ)
vim.keymap.set('n', ',l', 'i<C-K>l*', { noremap = true, silent = true, desc = "Insert lambda (λ)" })

-- Optional: Normal mode mapping to insert uppercase lambda (Λ)
vim.keymap.set('n', ',L', 'i<C-K>L*', { noremap = true, silent = true, desc = "Insert Capital lambda (Λ)" })

 -- ~/.config/nvim/init.lua

-- vim.api.nvim_set_keymap('n', '<leader>ss', ':FsiShow<CR>', { noremap = true, silent = true, desc = 'FsiShow: Show F# Interactive' })
-- vim.api.nvim_set_keymap('n', '<leader>se', ':FsiEval<CR>', { noremap = true, silent = true, desc = 'FsiEval: Evaluate line in FSI' })
-- vim.api.nvim_set_keymap('v', '<leader>se', ':FsiEvalBuffer<CR>', { noremap = true, silent = true, desc = 'FsiEval: Evaluate selection in FSI' })
-- vim.api.nvim_set_keymap('n', '<leader>sf', ':FsiEvalBuffer<CR>', { noremap = true, silent = true, desc = 'FsiEvalBuffer: Evaluate file in FSI' })
-- vim.api.nvim_set_keymap('n', '<leader>sr', ':FsiReset<CR>', { noremap = true, silent = true, desc = 'FsiReset: Reset FSI session' })
--




vim.diagnostic.config({
  virtual_text = true,
})
