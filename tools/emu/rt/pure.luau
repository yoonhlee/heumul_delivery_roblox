-- 로블록스 기능이 없는 순수 Luau를 돌리는 작은 실행기: require("./x")만 풀어 준다
local cache = {}
local function norm(p)
	local out = {}
	for s in string.gmatch(p, "[^/]+") do
		if s == ".." then table.remove(out) elseif s ~= "." then table.insert(out, s) end
	end
	return (if string.sub(p, 1, 1) == "/" then "/" else "") .. table.concat(out, "/")
end
local run
local function req(from, p)
	local dir = string.match(from, "^(.*)/[^/]*$") or "."
	local f = (if string.sub(p, 1, 1) == "/" then p else norm(dir .. "/" .. p)) .. ".luau"
	if cache[f] == nil then cache[f] = run(f, host.read(f)) end
	return cache[f]
end
function run(f, s)
	local env = setmetatable({ require = function(p) return req(f, p) end }, { __index = _G })
	return host.load(s, "@" .. f, env)()
end
return function(path, src) run(path, src) end
