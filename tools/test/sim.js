// Runs sim.lua (a fake game) with the addon's files and the scenarios of scenarios.lua: %DIR% is the addon folder,
// %FILES% its TOC's Lua files in order, %ADDON% the folder name. An error() in it fails the run (exit 1).
const fs = require("fs");
const path = require("path");
const { lua, lauxlib, lualib, to_luastring } = require("fengari");
const luaFiles = require("./toc");

const dir = process.argv[2].replace(/\\/g, "/");
const files = "{ " + luaFiles(dir).map((f) => JSON.stringify(f)).join(", ") + " }";
const read = (f) => fs.readFileSync(path.join(__dirname, f), "utf8");
const L = lauxlib.luaL_newstate();
lualib.luaL_openlibs(L);
const src = read("sim.lua")
	.split("%SCENARIOS%").join(read("scenarios.lua"))
	.split("%DIR%").join(dir)
	.split("%FILES%").join(files)
	.split("%ADDON%").join(path.basename(path.resolve(dir)));
if (lauxlib.luaL_dostring(L, to_luastring(src)) !== 0) {
	console.log("LUA ERROR: " + lua.lua_tojsstring(L, -1));
	process.exit(1);
}
