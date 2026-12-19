local function get_script_dir()
  local source = debug.getinfo(2, "S").source:gsub("^@", "")
  return vim.fn.fnamemodify(source, ":p:h")
end

local runtime = get_script_dir() .. '/runtime';

if vim.fn.isdirectory(runtime) == 1 then
    vim.opt.runtimepath:append(runtime)

    vim.filetype.add({
        extension = {
            twee = "twee",
            tw = "twee",
        },
    })
end
