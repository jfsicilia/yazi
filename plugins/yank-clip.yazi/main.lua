--- Yanks like `y` (or cuts like `x` with arg `cut`) and also puts the files on the
--- system clipboard (Wayland) so they can be pasted into Dolphin, a browser
--- (Gmail, WhatsApp web, ...). The selection is read before yanking, because yank clears it.

local get_files = ya.sync(function()
	local files = {}
	for _, file in pairs(cx.active.selected) do
		files[#files + 1] = tostring(file.url)
	end
	if #files == 0 then
		local hovered = cx.active.current.hovered
		if hovered then
			files[1] = tostring(hovered.url)
		end
	end
	return files
end)

local function notify(content, level)
	ya.notify { title = "yank-clip", content = content, level = level or "info", timeout = 3 }
end

local function entry(a, b)
	local job = b or a -- entry(job) in new yazi, entry(self, job) in old
	local mode = (job and job.args and job.args[1]) == "cut" and "cut" or "copy"

	local files = get_files()
	ya.emit("yank", { cut = mode == "cut" or nil })
	if #files == 0 then
		return
	end

	-- clip_files.py offers text/uri-list + gnome-copied-files (+ kde-cutselection
	-- for cut) and keeps serving the clipboard in the background.
	local args = { mode }
	for _, f in ipairs(files) do
		args[#args + 1] = f
	end
	local status, err = Command(os.getenv("HOME") .. "/bin/clip_files.py")
		:arg(args)
		:stdin(Command.NULL)
		:stdout(Command.NULL)
		:stderr(Command.NULL)
		:status()
	if not status or not status.success then
		return notify("Could not set the clipboard: " .. tostring(err or "clip_files.py failed"), "warn")
	end
	notify((mode == "cut" and "Cut " or "Copied ") .. #files .. " file(s) to the clipboard")
end

return { entry = entry }
