function logerror(msg)
  vim.api.nvim_echo({{"julia-repl: "..msg, "ErrorMsg"}}, true, {})
end

function loginfo(msg)
  vim.api.nvim_echo({{"julia-repl: "..msg, "InfoMsg"}}, true, {})
end

function connect(opts)
  if opts == nil then opts = {} end
  local host = opts.host or "localhost"
  local port = opts.port or 2345
  local buf = {}
  local id = 0
  local callbacks = {}

  local on_response = function(response)
    local data = vim.fn.json_decode(response)
    local callback = callbacks[data.id]
    if callback ~= nil then
      callbacks[data.id] = nil
      callback(data)
    else
      logerror("orphan response: "..response)
    end
  end

  local repl
  local connstr = host..":"..port
  local ok, ch = pcall(vim.fn.sockconnect, "tcp", connstr, {
    on_data = function(ch, data, name)
      if #data == 1 and data[1] == '' then -- EOF
        logerror("REPL connection closed")
        local rest = table.concat(buf, '')
        buf = {}
        if rest ~= '' then
          on_response(rest)
        end
        if opts.on_close then
          opts.on_close()
        end
      else
        -- data[1] continues the pending line; each later item starts a new
        -- line, so every boundary completes one newline-terminated response.
        table.insert(buf, data[1])
        for i = 2, #data do
          local line = table.concat(buf, '')
          if line ~= '' then
            on_response(line)
          end
          buf = { data[i] }
        end
      end
    end
  })

  if not ok then
    return logerror("unable to connect to Julia REPL at "..connstr)
  end
  loginfo("connected to Julia REPL at "..connstr)

  local function complete(prefix, callback)
    id = id + 1
    local data = {type="complete",id=id,full=prefix,partial=prefix}
    callbacks[id] = callback
    vim.fn.chansend(ch, vim.fn.json_encode(data))
    vim.fn.chansend(ch, "\n")
  end

  local function eval(code, callback)
    id = id + 1
    local data = {type="eval",id=id,code=code}
    callbacks[id] = callback
    vim.fn.chansend(ch, vim.fn.json_encode(data))
    vim.fn.chansend(ch, "\n")
  end

  local function input(code, callback)
    id = id + 1
    local data = {type="input",id=id,code=code}
    callbacks[id] = callback
    vim.fn.chansend(ch, vim.fn.json_encode(data))
    vim.fn.chansend(ch, "\n")
  end

  local function help(symbol, callback)
    symbol = vim.fn.json_encode(symbol)
    eval("eval(REPL.helpmode("..symbol.."))", callback)
  end

  local function close()
    vim.fn.chanclose(ch)
  end

  repl = {
    eval=eval,
    input=input,
    complete=complete,
    help=help,
    close=close,
  }
  return repl
end

function setup(po)
  local buf = vim.fn.bufnr()
  local ok, repl = pcall(vim.api.nvim_buf_get_var, buf, 'julia_repl')
  if ok and repl ~= nil then
    repl.close()
  end
  if po == nil then
    po = 2345
  end
  repl = connect {
    host="localhost",
    port=po,
    on_close=function()
      vim.api.nvim_buf_set_var(buf, 'julia_repl', nil)
    end
  }
  vim.api.nvim_buf_set_var(buf, 'julia_repl', repl)
  if vim.g.julia_repl_complete then
    vim.api.nvim_buf_set_option(0, 'omnifunc', 'v:lua.julia_repl_comp')
  end
end

function _G.julia_repl_send(code)
  local repl = vim.b.julia_repl
  if repl == nil or repl == vim.NIL then
    return logerror("not connected to Julia REPL (use :JuliaREPLConnect)")
  end
  repl.input(code, function() end)
end

function _G.julia_repl_comp(findstart, base)
  local repl = vim.b.julia_repl
  if repl == nil or repl == vim.NIL then return -2 end
  if findstart == 1 then
    local pos = vim.api.nvim_win_get_cursor(0)
    local line = vim.api.nvim_get_current_line()
    local line_to_cursor = line:sub(1, pos[2])
    local prefixpos = vim.fn.match(line_to_cursor,
                                   '\\(using|import \\)?\\(\\k\\|@\\)\\(\\k\\|@\\|\\.\\)*$')
    if prefixpos < 0 then prefixpos = 0 end
    return prefixpos
  else
    local prefix = vim.fn.match(base, "\\(\\k\\|@\\)*$")
    local pre = ""
    if prefix > 1 then pre = base:sub(1, prefix) end
    local tick = vim.b.changedtick
    local items = nil
    repl.complete(base, function(data)
      if not data.ok then items = false return end
      if tick ~= vim.b.changedtick then items = false return end
      items = {}
      for _, item in ipairs(data.ok[1]) do
        table.insert(items, pre..item)
      end
    end)
    vim.wait(1000, function() return items ~= nil end, 100, false)
    if items then
      return {words=items, refresh=false}
    else
      return {words={}, refresh=false}
    end
  end
end

return {setup=setup}
