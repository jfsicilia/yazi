--- Paste like `p`, but if the system clipboard holds a file list (copied/cut in
--- Dolphin, recent_files, ...) paste that into the current directory instead.
--- With no file list in the clipboard, falls back to yazi's own `paste`.
--- Arg `--force` = overwrite variant of the native paste fallback (like `P`).

local get_cwd = ya.sync(function()
	return tostring(cx.active.current.cwd)
end)

local function entry(a, b)
	local job = b or a
	local force = job and job.args and job.args[1] == "--force"
	local cwd = get_cwd()

	local out, err = Command(os.getenv("HOME") .. "/bin/paste_clip.sh")
		:arg(cwd)
		:stdin(Command.NULL)
		:stdout(Command.PIPED)
		:stderr(Command.NULL)
		:output()

	if out and out.status.code == 3 then
		-- Nothing usable in the clipboard: native yazi paste.
		return ya.emit("paste", { force = force or nil })
	end
	if not out or not out.status.success then
		return ya.notify { title = "paste-clip", content = "Paste failed: " .. tostring(err or "error"), level = "error", timeout = 4 }
	end

	local mode, n, errors = out.stdout:match("(%a+) (%d+) (%d+)")
	ya.emit("unyank", {}) -- drop yazi's own register so it isn't pasted twice
	ya.emit("refresh", {})
	local msg = (mode == "cut" and "Moved " or "Copied ") .. n .. " file(s) from the clipboard"
	if errors ~= "0" then
		msg = msg .. " (" .. errors .. " failed)"
	end
	ya.notify { title = "paste-clip", content = msg, level = errors == "0" and "info" or "warn", timeout = 3 }
end

return { entry = entry }
