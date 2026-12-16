// Syntax check of every Lua file the TOC loads (Lua 5.1 grammar, the game's), then unit_test.lua if it exists.
const fs = require("fs");
const path = require("path");
const luaparse = require("luaparse");
const { lua, lauxlib, lualib, to_luastring } = require("fengari");
const luaFiles = require("./toc");

const dir = process.argv[2];
let failed = false;

// A global of the game must never be assigned, not even to itself (X = X or {}): whatever reads it runs tainted from then
// on, and the game blames this addon for what it then refuses. Adding a key of our own to its table is fine.
const own = new RegExp("^(SLASH_|BINDING_|ForeverSnapFrames$|" + path.basename(path.resolve(dir)) + ")");
function assigned(n, out) {
	if (!n || typeof n !== "object") return out;
	if (Array.isArray(n)) { n.forEach((x) => assigned(x, out)); return out; }
	const to = n.type === "AssignmentStatement" ? n.variables : n.type === "FunctionDeclaration" && n.identifier ? [n.identifier] : [];
	for (const v of to) {
		const name = v.type === "Identifier" && v.isLocal === false ? v.name
			: v.type === "MemberExpression" && v.base.name === "_G" ? v.identifier.name : null;
		if (name && !own.test(name)) out.push(name + " (line " + n.loc.start.line + ")");
	}
	for (const k in n) if (k !== "loc" && k !== "range") assigned(n[k], out);
	return out;
}

for (const f of luaFiles(dir)) {
	const src = fs.readFileSync(path.join(dir, f), "latin1"); // raw bytes, as the game's Lua 5.1 reads them
	try {
		const bad = assigned(luaparse.parse(src, { luaVersion: "5.1", encodingMode: "pseudo-latin1", scope: true, locations: true }), []);
		if (bad.length) failed = true;
		console.log(bad.length ? "FAIL " + f + ": assigns a global that is not ours: " + bad.join(", ") : "OK   " + f);
	} catch (e) {
		failed = true;
		console.log("FAIL " + f + ": " + e.message);
	}
}

const unit = path.join(__dirname, "unit_test.lua");
if (fs.existsSync(unit)) {
	const L = lauxlib.luaL_newstate();
	lualib.luaL_openlibs(L);
	const src = fs.readFileSync(unit, "utf8").split("%DIR%").join(dir.replace(/\\/g, "/"));
	if (lauxlib.luaL_dostring(L, to_luastring(src)) !== 0) {
		failed = true;
		console.log("LUA ERROR: " + lua.lua_tojsstring(L, -1));
	}
}
process.exit(failed ? 1 : 0);
