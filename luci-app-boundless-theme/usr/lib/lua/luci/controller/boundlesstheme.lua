module("luci.controller.boundlesstheme", package.seeall)

-- luci-app-boundless-theme: panel kelola tema luci-theme-boundless.
-- Dashboard ini kulit tipis di atas script tema yang sudah ada.
-- Sumber tunggalnya adalah repo gabungan "boundless-luci" (tema ada di
-- subfolder luci-theme-boundless):
--   Install/Update -> unduh tarball rilis repo itu, jalankan install.sh
--                     tema dari subfoldernya
--   Rollback/Hapus -> uninstall.sh tema (dengan fallback inline bila
--   unduhan gagal, supaya tetap bisa jalan offline).
-- Pola (detached + log/rc/pid di /tmp + polling) mengikuti hg680pcls.

function index()
	if not nixio.fs.access("/etc/config/boundlesstheme") then
		return
	end
	entry({"admin", "system", "boundlesstheme"},
		template("boundlesstheme/dashboard"), "Boundless Theme", 90)
	entry({"admin", "system", "boundlesstheme", "status"},
		call("action_status")).leaf = true
	entry({"admin", "system", "boundlesstheme", "check"},
		call("action_check")).leaf = true
	entry({"admin", "system", "boundlesstheme", "update"},
		post("action_update")).leaf = true
	entry({"admin", "system", "boundlesstheme", "updatelog"},
		call("action_updatelog")).leaf = true
	entry({"admin", "system", "boundlesstheme", "manage"},
		post("action_manage")).leaf = true
	entry({"admin", "system", "boundlesstheme", "managelog"},
		call("action_managelog")).leaf = true
	entry({"admin", "system", "boundlesstheme", "activate"},
		post("action_activate")).leaf = true
	entry({"admin", "system", "boundlesstheme", "scheme"},
		post("action_scheme")).leaf = true
	entry({"admin", "system", "boundlesstheme", "material"},
		post("action_material")).leaf = true
	entry({"admin", "system", "boundlesstheme", "background"},
		post("action_background")).leaf = true
	entry({"admin", "system", "boundlesstheme", "background_upload"},
		post("action_background_upload")).leaf = true
	-- PERHATIAN (fix 2.2.1): endpoint dock dibuat SEJAJAR (dock,
	-- dock_save, ...) seperti endpoint lain di file ini, BUKAN
	-- bersarang di bawah "dock". Di 2.2.0 bentuknya
	-- dock/save|reset|pages di bawah entry "dock" yang .leaf -
	-- dispatcher menyerahkan segment ekstra ke action_dock sebagai
	-- argumen, jadi POST simpan dijawab action_dock (ok=true tapi
	-- tanpa count dan TANPA menyimpan apa pun). Pelajaran: jangan
	-- beri .leaf pada entry yang punya anak.
	entry({"admin", "system", "boundlesstheme", "dock"},
		call("action_dock")).leaf = true
	entry({"admin", "system", "boundlesstheme", "dock_save"},
		post("action_dock_save")).leaf = true
	entry({"admin", "system", "boundlesstheme", "dock_reset"},
		post("action_dock_reset")).leaf = true
	entry({"admin", "system", "boundlesstheme", "dock_pages"},
		call("action_dock_pages")).leaf = true
	entry({"admin", "system", "boundlesstheme", "dock_pos"},
		post("action_dock_pos")).leaf = true
end

local BUNDLE_SLUG = "syamsulsariphidayat7/boundless-luci"
local REPO_RAW   = "https://raw.githubusercontent.com/" .. BUNDLE_SLUG
local REPO_API   = "https://api.github.com/repos/" .. BUNDLE_SLUG
local THEME_SUB  = "luci-theme-boundless"

local CASCADE    = "/www/luci-static/boundless/cascade.css"
local SCHEME_CSS = "/www/luci-static/boundless/scheme.css"
local MATERIAL_CSS = "/www/luci-static/boundless/material.css"
local DOCK_JS    = "/www/luci-static/boundless/dock-data.js"

-- Pustaka ikon dock (nama simbol -> path SVG). Bila modulnya
-- hilang (pasang tidak lengkap), dock tetap jalan dengan tabel
-- kosong dan ikon jatuh ke "link".
local _ok_icons, _icons = pcall(require, "luci.boundlesstheme.icons")
local ICONS = (_ok_icons and type(_icons) == "table") and _icons or {}
local PREV_FILE  = "/etc/boundless-previous-theme"
local INSTALLER_DIR = "/root/luci-theme-boundless"
local APP_VERSION_FILE = "/usr/lib/lua/luci/view/boundlesstheme/VERSION"

-- Wajib POST + token CSRF yang sah (sama seperti hg680pcls).
local function require_post()
	local disp = luci.dispatcher
	if disp and disp.test_post_security then
		return disp.test_post_security()
	end
	if luci.http.getenv("REQUEST_METHOD") ~= "POST" then
		luci.http.status(405, "Method Not Allowed")
		return false
	end
	local tok  = luci.http.formvalue("token")
	local want = disp and disp.context and disp.context.authtoken
	if tok and want and tok == want then
		return true
	end
	luci.http.status(403, "Forbidden")
	return false
end

local function read_file(path)
	local f = io.open(path, "r")
	if not f then return nil end
	local data = f:read("*a")
	f:close()
	return data
end

local function read_head(path, max)
	local f = io.open(path, "r")
	if not f then return nil end
	local data = f:read(max)
	f:close()
	return data
end

local function read_tail(path, max)
	local f = io.open(path, "rb")
	if not f then return "" end
	local size = f:seek("end") or 0
	local off = size - max
	if off < 0 then off = 0 end
	f:seek("set", off)
	local data = f:read("*a") or ""
	f:close()
	return data
end

local function read_trim(path)
	local s = read_file(path)
	if not s then return nil end
	s = s:gsub("%s+", "")
	if s == "" then return nil end
	return s
end

-- Ambil teks dari URL: curl bila ada, kalau tidak wget.
local function fetch_text(url)
	local out = luci.sys.exec(string.format(
		"if command -v curl >/dev/null 2>&1; then curl -fsSL --connect-timeout 6 --max-time 15 %s; "
		.. "elif command -v wget >/dev/null 2>&1; then wget -qO- --timeout=15 %s; fi 2>/dev/null",
		luci.util.shellquote(url), luci.util.shellquote(url)))
	return out or ""
end

local function fetch_file(url, dest)
	return luci.sys.call(string.format(
		"if command -v curl >/dev/null 2>&1; then curl -fsSL --connect-timeout 8 --max-time 60 %s -o %s; "
		.. "elif command -v wget >/dev/null 2>&1; then wget -q --timeout=60 %s -O %s; "
		.. "else exit 127; fi 2>/dev/null",
		luci.util.shellquote(url), luci.util.shellquote(dest),
		luci.util.shellquote(url), luci.util.shellquote(dest))) == 0
end

local function app_version()
	local v = read_file(APP_VERSION_FILE)
	if not v then return "?" end
	v = v:gsub("%s+", "")
	if v == "" then return "?" end
	return v
end

-- Daftar tema terdaftar di luci.themes (nama -> path mediaurlbase).
local function theme_list()
	local uci = luci.model.uci.cursor()
	local sec = uci:get_all("luci", "themes") or {}
	local out = {}
	for k, v in pairs(sec) do
		if type(k) == "string" and k:sub(1, 1) ~= "." and type(v) == "string" then
			out[#out + 1] = { name = k, path = v }
		end
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	return out
end

-- Keadaan tema di perangkat ini.
local function theme_state()
	local installed = nixio.fs.access(CASCADE) ~= nil
	local version = nil
	if installed then
		local head = read_head(CASCADE, 3000) or ""
		version = head:match("Version:%s*([0-9][0-9%.%-]*)")
	end
	local uci = luci.model.uci.cursor()
	local base = uci:get("luci", "main", "mediaurlbase") or ""
	return {
		installed = installed,
		version = version,
		active = base == "/luci-static/boundless",
		mediaurlbase = base,
		has_installer = nixio.fs.access(INSTALLER_DIR .. "/uninstall.sh") ~= nil,
	}
end

-- ================= Skema warna =================
-- Skema yang LULUS saring Syamsul (2026-10-29, dari sample 6 skema
-- historis tema): varian gelap Love Couple + Pun Yeta. Atas
-- permintaan Syamsul nama tampilnya TANPA kata "Gelap" ("Love Couple
-- (bawaan)" + "Pun Yeta"); yang dicoret waktu itu adalah versi
-- terangnya (Biru M3, Pun Yeta asli, Aqua Marine, Love Couple asli) -
-- hex-nya tersimpan di sample-skema.png (workspace/your_files/schemes).
-- Ditambah 3 skema uiGradients pilihan Syamsul (2026-10-29):
-- Sand to Blue, Purplepine, Deep Space. Untuk ketiganya, stop ketiga
-- (progress) = warna kedua diterangkan 35% ke putih, primer = warna
-- pertama digelapkan 20% (pola turunan yang sama seperti skema lama).
-- Pilihan disimpan di UCI (boundlesstheme.settings.scheme) dan diterapkan dengan menulis ulang scheme.css di folder
-- statis tema - file itu di-@import cascade.css SETELAH custom.css,
-- jadi override-nya menang di spesifisitas yang sama. "bawaan" =
-- tanpa override (nilai token asli di custom.css). Skema disimpan
-- di perangkat, jadi berlaku untuk semua browser, dan install.sh
-- tema menjaga file scheme.css tetap ada saat install ulang.
local SCHEMES = {
	{ id = "bawaan",         name = "Love Couple (bawaan)",
	  c1 = "#29445e", c2 = "#89253e", third = "#b67887", primary = "#0b486b" },
	{ id = "pun-yeta",       name = "Pun Yeta",
	  c1 = "#0b486b", c2 = "#ef8e38", third = "#f5b877", primary = "#0b486b" },
	{ id = "sand-to-blue",   name = "Sand to Blue",
	  c1 = "#3e5151", c2 = "#decba4", third = "#eaddc4", primary = "#324141" },
	{ id = "purplepine",     name = "Purplepine",
	  c1 = "#20002c", c2 = "#cbb4d4", third = "#ddcee3", primary = "#1a0023" },
	{ id = "deep-space",     name = "Deep Space",
	  c1 = "#000000", c2 = "#434343", third = "#858585", primary = "#000000" },
}

local function valid_hex(v)
	return type(v) == "string" and v:match("^#%x%x%x%x%x%x$") ~= nil
end

-- Stop ketiga gradien (progress) diturunkan dari c2: diterangkan
-- 35% ke arah putih - pola turunan yang sama seperti skema
-- uiGradients (terverifikasi: #decba4 -> #eaddc4).
local function derive_third(hex)
	local r = tonumber(hex:sub(2, 3), 16) or 0
	local g = tonumber(hex:sub(4, 5), 16) or 0
	local b = tonumber(hex:sub(6, 7), 16) or 0
	local function mix(v) return math.floor(v + (255 - v) * 0.35 + 0.5) end
	return string.format("#%02x%02x%02x", mix(r), mix(g), mix(b))
end

-- Skema "custom": warnanya bukan hardcoded - tersimpan di UCI
-- (settings.custom_c1 / custom_c2 / custom_primary), diedit lewat
-- modal editor di dashboard (klik strip pratinjau skema). Belum
-- pernah diatur = warna skema bawaan.
local function custom_scheme()
	local uci = luci.model.uci.cursor()
	local function get(k, fb)
		local v = uci:get("boundlesstheme", "settings", k)
		if v and valid_hex(v) then return v:lower() end
		return fb
	end
	local c2 = get("custom_c2", "#89253e")
	return {
		id = "custom", name = "Custom",
		c1 = get("custom_c1", "#29445e"), c2 = c2,
		third = derive_third(c2),
		primary = get("custom_primary", "#0b486b"),
	}
end

local function scheme_by_id(id)
	for _, s in ipairs(SCHEMES) do
		if s.id == id then return s end
	end
	if id == "custom" then return custom_scheme() end
	return nil
end

local function current_scheme()
	local uci = luci.model.uci.cursor()
	local id = uci:get("boundlesstheme", "settings", "scheme")
	if id and scheme_by_id(id) then return id end
	return "bawaan"
end

local function write_scheme_css(s)
	local f = io.open(SCHEME_CSS, "w")
	if not f then return false end
	if s.id == "bawaan" then
		f:write("/* Skema bawaan (Love Couple): tanpa override - nilai token asli custom.css yang berlaku. */\n")
	else
		f:write(string.format(
			"/* Skema aktif: %s - ditulis dashboard Boundless Theme; jangan diedit manual. */\n"
			.. ":root {\n"
			.. "\t--m3-primary: %s;\n"
			.. "\t--m3-c1: %s;\n"
			.. "\t--m3-c2: %s;\n"
			.. "\t--m3-grad-header: linear-gradient(90deg, %s 0%%, %s 100%%);\n"
			.. "\t--m3-grad-accent: linear-gradient(135deg, %s 0%%, %s 100%%);\n"
			.. "\t--m3-grad-primary: linear-gradient(135deg, %s 0%%, %s 100%%);\n"
			.. "\t--m3-grad-progress: linear-gradient(90deg, %s 0%%, %s 55%%, %s 100%%);\n"
			.. "}\n"
			.. "#menu { background-color: %s !important; }\n",
			s.name, s.primary,
			s.c1, s.c2,
			s.c1, s.c2, s.c1, s.c2, s.c1, s.c2,
			s.c1, s.c2, s.third, s.c1))
	end
	f:close()
	return true
end

-- Efek Glass (2.0.0): pilihan user disimpan di UCI
-- (settings.material = standar|glass|blackrgb) dan ditulis
-- dashboard ke material.css, yang di-link template header
-- SESUDAH cascade.css. "glass" = file berisi @import ke
-- glass.css milik tema; "blackrgb" (2.5.0) = glass.css +
-- rgb.css (kaca hitam + border RGB bergerak); selain itu file
-- komentar saja (tampilan standar).
local function current_material()
	local uci = luci.model.uci.cursor()
	local m = uci:get("boundlesstheme", "settings", "material")
	if m == "glass" or m == "blackrgb" then
		return m
	end
	return "standar"
end

-- Opacity Efek Glass per permukaan (2.1.0): slider dashboard.
-- Nilai disimpan di UCI sebagai persen utuh; rentang min/max
-- dijaga di sini (server) DAN di slider (client). Header dan
-- dock terpisah walau sumber gradiennya sama. Nilai UCI yang
-- hilang / rusak / di luar rentang jatuh ke default-nya.
local GLASS_RANGES = {
	header = { min = 40, max = 95, def = 68, key = "glass_header" },
	dock   = { min = 40, max = 95, def = 68, key = "glass_dock" },
	side   = { min = 20, max = 85, def = 42, key = "glass_side" },
	card   = { min = 30, max = 90, def = 50, key = "glass_card" },
}

local function glass_value(uci, name)
	local r = GLASS_RANGES[name]
	local v = tonumber(uci:get("boundlesstheme", "settings", r.key) or "")
	if not v or v < r.min or v > r.max then return r.def end
	return math.floor(v)
end

local function current_glass()
	local uci = luci.model.uci.cursor()
	return {
		header = glass_value(uci, "header"),
		dock = glass_value(uci, "dock"),
		side = glass_value(uci, "side"),
		card = glass_value(uci, "card"),
	}
end

local function write_material_css(id)
	local f = io.open(MATERIAL_CSS, "w")
	if not f then return false end
	if id == "glass" or id == "blackrgb" then
		local g = current_glass()
		f:write("/* Efek Glass aktif - ditulis dashboard Boundless Theme; jangan diedit manual. */\n@import url(\"glass.css\");\n")
		if id == "blackrgb" then
			f:write("@import url(\"rgb.css\");\n")
		end
		-- Variabel opacity untuk glass.css; ditulis SESUDAH
		-- @import supaya menimpa fallback di file tema.
		f:write(string.format(":root{--glass-header:%d%%;--glass-dock:%d%%;--glass-side:%s;--glass-card:%s}\n",
			g.header, g.dock,
			string.format("%g", g.side / 100),
			string.format("%g", g.card / 100)))
	else
		f:write("/* Material standar: tanpa lapisan efek - ditulis dashboard Boundless Theme. */\n")
	end
	f:close()
	return true
end

-- =====================================================================
-- BACKGROUND (2.6.0) - latar halaman dipilih dari dashboard:
-- "default" (gradien skema), salah satu preset gambar bawaan
-- tema (folder bg/ di statis tema), atau "custom" (gambar
-- upload user, bg-custom.<ext> di folder statis tema). Pilihan
-- disimpan di UCI settings.background dan ditulis ke
-- background.css, yang di-link template header SESUDAH
-- material.css - jadi gambarnya menimpa gradien backdrop
-- rgb.css di mode Glass Hitam RGB, dan di mode Glass biasa
-- .main dibuat transparan supaya gambarnya terlihat.
-- =====================================================================

local BACKGROUND_CSS = "/www/luci-static/boundless/background.css"
local BG_CUSTOM_BASE = "/www/luci-static/boundless/bg-custom"

local BG_PRESETS = {
	{ id = "circuit", file = "bg-circuit.webp", name = "Circuit" },
	{ id = "aurora",  file = "bg-aurora.webp",  name = "Aurora" },
	{ id = "geo",     file = "bg-geo.webp",     name = "Geometris" },
	{ id = "space",   file = "bg-space.webp",   name = "Antariksa" },
	{ id = "nebula",  file = "bg-nebula.webp",  name = "Nebula" },
	{ id = "wave",    file = "bg-wave.webp",    name = "Gelombang" },
	{ id = "hex",     file = "bg-hex.webp",     name = "Heksagon" },
	{ id = "topo",    file = "bg-topo.webp",    name = "Topografi" },
	{ id = "mist",    file = "bg-mist.webp",    name = "Kabut" },
	{ id = "grid",    file = "bg-grid.webp",    name = "Kisi" },
	{ id = "dune",    file = "bg-dune.webp",    name = "Gurun" },
	{ id = "ocean",   file = "bg-ocean.webp",   name = "Samudra" },
	{ id = "forest",  file = "bg-forest.webp",  name = "Hutan" },
	{ id = "crystal", file = "bg-crystal.webp", name = "Kristal" },
	{ id = "bokeh",   file = "bg-bokeh.webp",   name = "Bokeh" },
	{ id = "carbon",  file = "bg-carbon.webp",  name = "Karbon" },
	{ id = "rain",    file = "bg-rain.webp",    name = "Hujan" },
	{ id = "galaxy",  file = "bg-galaxy.webp",  name = "Galaksi" },
	{ id = "lava",    file = "bg-lava.webp",    name = "Lava" },
}

local function bg_preset(id)
	for _, p in ipairs(BG_PRESETS) do
		if p.id == id then return p end
	end
	return nil
end

local function bg_custom_ext()
	for _, ext in ipairs({ "jpg", "png", "webp" }) do
		if nixio.fs.access(BG_CUSTOM_BASE .. "." .. ext) then
			return ext
		end
	end
	return nil
end

local function current_background()
	local uci = luci.model.uci.cursor()
	local b = uci:get("boundlesstheme", "settings", "background")
	if b == "custom" and bg_custom_ext() then return "custom" end
	if b and bg_preset(b) then return b end
	return "default"
end

local function write_background_css(id)
	local url = nil
	if id == "custom" then
		local ext = bg_custom_ext()
		if ext then
			url = "bg-custom." .. ext
			-- Query versi dari ukuran berkas: upload ulang
			-- menimpa nama yang sama, tanpa ini browser bisa
			-- menyajikan gambar lama dari cache.
			local st = nixio.fs.stat(BG_CUSTOM_BASE .. "." .. ext)
			if st and st.size then url = url .. "?v=" .. st.size end
		end
	else
		local p = bg_preset(id or "")
		if p then url = "bg/" .. p.file end
	end
	local f = io.open(BACKGROUND_CSS, "w")
	if not f then return false end
	if url then
		f:write("/* Background pilihan user - ditulis dashboard Boundless Theme; jangan diedit manual. */\n")
		f:write(string.format("body{background-image:url(\"%s\");background-size:cover;background-position:center;background-attachment:fixed}\n.main{background:transparent}\n.main-right{background-color:transparent}\n", url))
	else
		f:write("/* Background bawaan (gradien skema) - ditulis dashboard Boundless Theme. */\n")
	end
	f:close()
	return true
end

-- POST /background - pilih background (default | preset | custom).
function action_background()
	if not require_post() then return end
	local http = luci.http
	http.prepare_content("application/json")
	local id = http.formvalue("background") or ""
	if id ~= "default" and id ~= "custom" and not bg_preset(id) then
		http.status(400, "Bad Request")
		return http.write(luci.jsonc.stringify({ ok = false, error = "background tidak dikenal" }))
	end
	if id == "custom" and not bg_custom_ext() then
		http.status(400, "Bad Request")
		return http.write(luci.jsonc.stringify({ ok = false, error = "belum ada gambar custom - upload dulu" }))
	end
	local uci = luci.model.uci.cursor()
	if not uci:get_first("boundlesstheme", "settings") then
		uci:section("boundlesstheme", "settings", "settings")
	end
	uci:set("boundlesstheme", "settings", "background", id)
	uci:commit("boundlesstheme")
	if not write_background_css(id) then
		http.status(500, "Internal Server Error")
		return http.write(luci.jsonc.stringify({ ok = false, error = "gagal menulis background.css - tema belum terpasang?" }))
	end
	http.write(luci.jsonc.stringify({ ok = true, background = current_background() }))
end

-- POST /background_upload - upload gambar background sendiri
-- (multipart, field "file"). Format dideteksi dari magic
-- bytes, bukan dari nama file / Content-Type kiriman. Batas
-- 2 MB. Berkas lama bg-custom.* dibuang, pilihan langsung
-- beralih ke "custom".
function action_background_upload()
	if not require_post() then return end
	local http = luci.http
	http.prepare_content("application/json")
	local data = http.formvalue("file")
	if type(data) ~= "string" or #data == 0 then
		http.status(400, "Bad Request")
		return http.write(luci.jsonc.stringify({ ok = false, error = "file kosong / tidak terbaca" }))
	end
	if #data > 2 * 1024 * 1024 then
		http.status(400, "Bad Request")
		return http.write(luci.jsonc.stringify({ ok = false, error = "ukuran melebihi 2 MB" }))
	end
	local ext = nil
	if data:sub(1, 2) == "\255\216" then
		ext = "jpg"
	elseif data:sub(1, 4) == "\137PNG" then
		ext = "png"
	elseif data:sub(1, 4) == "RIFF" and data:sub(9, 12) == "WEBP" then
		ext = "webp"
	end
	if not ext then
		http.status(400, "Bad Request")
		return http.write(luci.jsonc.stringify({ ok = false, error = "format harus JPG, PNG, atau WebP" }))
	end
	for _, e in ipairs({ "jpg", "png", "webp" }) do
		os.remove(BG_CUSTOM_BASE .. "." .. e)
	end
	local f = io.open(BG_CUSTOM_BASE .. "." .. ext, "wb")
	if not f then
		http.status(500, "Internal Server Error")
		return http.write(luci.jsonc.stringify({ ok = false, error = "gagal menyimpan gambar - tema belum terpasang?" }))
	end
	f:write(data)
	f:close()
	local uci = luci.model.uci.cursor()
	if not uci:get_first("boundlesstheme", "settings") then
		uci:section("boundlesstheme", "settings", "settings")
	end
	uci:set("boundlesstheme", "settings", "background", "custom")
	uci:commit("boundlesstheme")
	if not write_background_css("custom") then
		http.status(500, "Internal Server Error")
		return http.write(luci.jsonc.stringify({ ok = false, error = "gagal menulis background.css - tema belum terpasang?" }))
	end
	http.write(luci.jsonc.stringify({ ok = true, background = "custom", ext = ext }))
end

-- =====================================================================
-- DOCK (2.2.0) - item dock bawah dikelola dari dashboard, tidak lagi
-- hardcoded di header tema. Item tersimpan sebagai section UCI
-- bertipe "dock" di config boundlesstheme (urutan section = urutan
-- tampil) dan ditulis ke dock-data.js di folder statis tema; header
-- memuat file itu lalu dock-render.js (milik tema) menggambarnya.
-- Tanpa section UCI, yang dipakai daftar bawaan di bawah ini -
-- sama persis dengan dock hardcoded sampai 2.1.6 (termasuk warna
-- per itemnya). {host} di href diganti hostname oleh renderer.
-- =====================================================================

local function dock_defaults()
	return {
		{ label = "Modem",    href = "http://192.168.8.1/",                        icon = "router",             color = "#38bdf8", external = true,  enabled = true },
		{ label = "Terminal", href = "/cgi-bin/luci/admin/services/ttyd",          icon = "terminal",           color = "#4ade80", external = false, enabled = true },
		{ label = "Zsb",      href = "http://{host}:9090/ui/zsb",                  icon = "dashboard",          color = "#a78bfa", external = true,  enabled = true },
		{ label = "Clear",    href = "/cgi-bin/luci/admin/status/release_ram",     icon = "memory",             color = "#22d3ee", external = false, enabled = true },
		{ label = "Sunset",   href = "/cgi-bin/luci/admin/services/sunset",        icon = "wb_twilight",        color = "#fb923c", external = false, enabled = true },
		{ label = "Sinyal",   href = "/cgi-bin/luci/admin/modem/3ginfo-lite",      icon = "signal_cellular_alt", color = "#a3e635", external = false, enabled = true },
		{ label = "SMS",      href = "/cgi-bin/luci/admin/modem/5gmodem/readsms",  icon = "sms",                color = "#f472b6", external = false, enabled = true },
		{ label = "Tools",    href = "/cgi-bin/luci/admin/services/boundlesstools", icon = "build",             color = "#facc15", external = false, enabled = true },
		{ label = "Tema",     href = "/cgi-bin/luci/admin/system/boundlesstheme",  icon = "palette",            color = "#e879f9", external = false, enabled = true },
		{ label = "Led",      href = "/cgi-bin/luci/admin/services/hg680pcls",     icon = "lightbulb",          color = "#fbbf24", external = false, enabled = true },
		{ label = "Kuota",    href = "/cgi-bin/luci/admin/services/boundlesskuota", icon = "monitoring",        color = "#2dd4bf", external = false, enabled = true },
	}
end

local function dock_items()
	local uci = luci.model.uci.cursor()
	local items, custom = {}, false
	uci:foreach("boundlesstheme", "dock", function(s)
		custom = true
		items[#items + 1] = {
			label = s.label or "",
			href = s.href or "",
			icon = (s.icon and ICONS[s.icon]) and s.icon or "link",
			color = valid_hex(s.color or "") and s.color:lower() or "#ffffff",
			external = s.external == "1",
			enabled = s.enabled ~= "0",
		}
	end)
	if not custom then
		return dock_defaults(), false
	end
	return items, true
end

-- Posisi dock (2.3.0): "bottom" (bawaan) atau "right", disimpan di
-- UCI settings.dock_position dan ikut ditulis ke dock-data.js;
-- dock-render.js memasang kelas dock-right dari nilai itu.
local function current_dock_pos()
	local uci = luci.model.uci.cursor()
	if uci:get("boundlesstheme", "settings", "dock_position") == "right" then
		return "right"
	end
	return "bottom"
end

-- Tulis dock-data.js: ikon diterjemahkan dari nama ke path SVG di
-- sini, jadi tema tidak perlu tahu pustaka ikonnya.
local function write_dock_js(items)
	local out = {}
	for _, it in ipairs(items) do
		out[#out + 1] = {
			label = it.label,
			href = it.href,
			icon = ICONS[it.icon] or ICONS.link or "",
			color = it.color,
			external = it.external and true or false,
			enabled = it.enabled and true or false,
		}
	end
	local f = io.open(DOCK_JS, "w")
	if not f then return false end
	f:write("/* Dock Boundless - ditulis dashboard Boundless Theme; jangan diedit manual. */\n")
	f:write("window.BOUNDLESS_DOCK_POS = " .. luci.jsonc.stringify(current_dock_pos()) .. ";\n")
	f:write("window.BOUNDLESS_DOCK_ITEMS = ")
	f:write(luci.jsonc.stringify(out))
	f:write(";\n")
	f:close()
	return true
end

local function dock_section_names(uci)
	local names = {}
	uci:foreach("boundlesstheme", "dock", function(s)
		if s[".name"] then names[#names + 1] = s[".name"] end
	end)
	return names
end

-- GET /dock - daftar item untuk editor + pustaka ikon untuk
-- pemilih. Sekaligus menulis ulang dock-data.js dari keadaan UCI
-- saat ini, jadi file itu sembuh sendiri setelah update tema
-- (folder statis tema terganti) begitu dashboard dibuka.
function action_dock()
	local items, custom = dock_items()
	write_dock_js(items)
	luci.http.prepare_content("application/json")
	luci.http.write(luci.jsonc.stringify({
		ok = true, custom = custom, items = items, icons = ICONS,
		pos = current_dock_pos(),
	}))
end

-- POST /dock_pos - atur posisi dock (bottom/right): simpan UCI +
-- segarkan dock-data.js. Sinkron seperti /scheme.
function action_dock_pos()
	if not require_post() then return end
	local http = luci.http
	http.prepare_content("application/json")
	local pos = http.formvalue("pos") or ""
	if pos ~= "bottom" and pos ~= "right" then
		http.status(400, "Bad Request")
		return http.write(luci.jsonc.stringify({ ok = false, error = "posisi tidak dikenal (bottom/right)" }))
	end
	local uci = luci.model.uci.cursor()
	if not uci:get_first("boundlesstheme", "settings") then
		uci:section("boundlesstheme", "settings", "settings")
	end
	uci:set("boundlesstheme", "settings", "dock_position", pos)
	uci:commit("boundlesstheme")
	local items = dock_items()
	if not write_dock_js(items) then
		http.status(500, "Internal Server Error")
		return http.write(luci.jsonc.stringify({ ok = false, error = "gagal menulis dock-data.js - tema belum terpasang?" }))
	end
	http.write(luci.jsonc.stringify({ ok = true, pos = pos }))
end

-- GET /dock/pages - daftar halaman LuCI yang terpasang (pohon menu
-- dispatcher) untuk dropdown pemilih href di editor. Gagal total
-- pun tidak fatal: editor tetap bisa isi href manual.
function action_dock_pages()
	local pages = {}
	pcall(function()
		local disp = luci.dispatcher
		local tree = disp.context and (disp.context.treetable or disp.context.tree)
		if not tree or type(tree.nodes) ~= "table" then return end
		local function walk(node, parts, depth)
			if depth > 4 or type(node) ~= "table" or type(node.nodes) ~= "table" then return end
			local names = {}
			for name in pairs(node.nodes) do names[#names + 1] = name end
			table.sort(names, function(a, b)
				local na, nb = node.nodes[a], node.nodes[b]
				return (na.order or 100) < (nb.order or 100)
			end)
			for _, name in ipairs(names) do
				local child = node.nodes[name]
				local p2 = {}
				for _, p in ipairs(parts) do p2[#p2 + 1] = p end
				p2[#p2 + 1] = name
				local tgt = child.target
				if tgt and child.title and child.title ~= "" and not child.hidden
					and (tgt.type == "template" or tgt.type == "call" or tgt.type == "cbi"
						or tgt.type == "form" or tgt.type == "view") then
					pages[#pages + 1] = {
						path = "/cgi-bin/luci/" .. table.concat(p2, "/"),
						title = tostring(child.title),
					}
				end
				walk(child, p2, depth + 1)
			end
		end
		if tree.nodes.admin then walk(tree.nodes.admin, { "admin" }, 1) end
	end)
	luci.http.prepare_content("application/json")
	luci.http.write(luci.jsonc.stringify({ ok = true, pages = pages }))
end

local function clean_label(s)
	s = tostring(s or "")
	s = s:gsub("[%z\1-\31\127]", ""):gsub("[<>\"']", "")
	s = s:gsub("^%s+", ""):gsub("%s+$", "")
	if #s > 24 then s = s:sub(1, 24) end
	return s
end

local function valid_href(h)
	if type(h) ~= "string" or #h == 0 or #h > 200 then return false end
	if h:find("[%s<>\"']") then return false end
	if h:lower():find("javascript:", 1, true) then return false end
	if h:sub(1, 1) == "/" and h:sub(2, 2) ~= "/" then return true end
	if h:sub(1, 7) == "http://" or h:sub(1, 8) == "https://" then return true end
	return false
end

-- POST /dock/save - terima daftar item (JSON di field "items"),
-- validasi, simpan sebagai section UCI "dock", tulis dock-data.js.
function action_dock_save()
	if not require_post() then return end
	local http = luci.http
	http.prepare_content("application/json")
	local data = luci.jsonc.parse(http.formvalue("items") or "")
	if type(data) ~= "table" or #data == 0 or #data > 14 then
		http.status(400, "Bad Request")
		return http.write(luci.jsonc.stringify({ ok = false, error = "daftar item tidak valid (1-14 item)" }))
	end
	local items = {}
	for _, d in ipairs(data) do
		if type(d) ~= "table" then
			http.status(400, "Bad Request")
			return http.write(luci.jsonc.stringify({ ok = false, error = "format item tidak valid" }))
		end
		local label = clean_label(d.label)
		local href = tostring(d.href or "")
		if label == "" or not valid_href(href) then
			http.status(400, "Bad Request")
			return http.write(luci.jsonc.stringify({ ok = false, error = "label kosong atau href tidak valid: " .. href }))
		end
		items[#items + 1] = {
			label = label,
			href = href,
			icon = (type(d.icon) == "string" and ICONS[d.icon]) and d.icon or "link",
			color = valid_hex(tostring(d.color or "")) and tostring(d.color):lower() or "#ffffff",
			external = d.external == true or d.external == "1" or d.external == 1,
			enabled = not (d.enabled == false or d.enabled == "0" or d.enabled == 0),
		}
	end
	local uci = luci.model.uci.cursor()
	for _, name in ipairs(dock_section_names(uci)) do
		uci:delete("boundlesstheme", name)
	end
	for _, it in ipairs(items) do
		local id = uci:add("boundlesstheme", "dock")
		uci:set("boundlesstheme", id, "label", it.label)
		uci:set("boundlesstheme", id, "href", it.href)
		uci:set("boundlesstheme", id, "icon", it.icon)
		uci:set("boundlesstheme", id, "color", it.color)
		uci:set("boundlesstheme", id, "external", it.external and "1" or "0")
		uci:set("boundlesstheme", id, "enabled", it.enabled and "1" or "0")
	end
	uci:commit("boundlesstheme")
	if not write_dock_js(items) then
		http.status(500, "Internal Server Error")
		return http.write(luci.jsonc.stringify({ ok = false, error = "gagal menulis dock-data.js - tema belum terpasang?" }))
	end
	http.write(luci.jsonc.stringify({ ok = true, count = #items }))
end

-- POST /dock/reset - hapus semua section dock (kembali ke daftar
-- bawaan) + segarkan dock-data.js.
function action_dock_reset()
	if not require_post() then return end
	local http = luci.http
	http.prepare_content("application/json")
	local uci = luci.model.uci.cursor()
	for _, name in ipairs(dock_section_names(uci)) do
		uci:delete("boundlesstheme", name)
	end
	uci:commit("boundlesstheme")
	local items = dock_defaults()
	write_dock_js(items)
	http.write(luci.jsonc.stringify({ ok = true, items = items }))
end

-- Ref rilis terbaru repo gabungan = tag v<versi> tertinggi; fallback
-- ke branch main bila belum ada tag / API tidak terjangkau.
local function latest_ref()
	local out = fetch_text(REPO_API .. "/tags?per_page=100")
	local best, bestnum
	for v in out:gmatch('"name"%s*:%s*"v([0-9][0-9%.%-]*)"') do
		local a, b, c = v:match("^(%d+)%.(%d+)%.(%d+)")
		if a then
			local num = tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c)
			if not bestnum or num > bestnum then
				bestnum, best = num, v
			end
		end
	end
	if best then
		return "v" .. best
	end
	return "main"
end

-- Versi tema terbaru: baca file VERSION tema pada ref rilis terbaru.
-- Sejak proyek digabung, versi komponen SAMA dengan versi bundle
-- (satu nomor untuk tema + dashboard), dan tag rilis memuat angka
-- yang sama; membaca dari file tetap cara paling pasti.
local function remote_version()
	local ref = latest_ref()
	local v = fetch_text(REPO_RAW .. "/" .. ref .. "/" .. THEME_SUB .. "/VERSION")
	return (v or ""):gsub("%s+", ""), ref
end

-- Catatan rilis dari CHANGELOG.md tema untuk versi tsb.
local function changelog_notes(ver, ref)
	if not ver or ver == "" or not ref then return "" end
	local txt = fetch_text(REPO_RAW .. "/" .. ref .. "/" .. THEME_SUB .. "/CHANGELOG.md")
	if not txt or txt == "" then return "" end
	local out, on = {}, false
	for line in (txt .. "\n"):gmatch("([^\n]*)\n") do
		if line:match("^##%s") then
			if on then break end
			local v = line:gsub("^##%s*", ""):gsub("[%[%]]", ""):match("^([%w%.%-]+)")
			if v == ver then on = true end
		elseif on and line:match("%S") then
			out[#out + 1] = line
		end
	end
	local s = table.concat(out, "\n")
	if #s > 900 then s = s:sub(1, 900) .. "\n..." end
	return s
end

-- ================= Mesin proses latar (detached) =================

local function chan_paths(name)
	return {
		log = "/tmp/boundlesstheme-" .. name .. ".log",
		rc  = "/tmp/boundlesstheme-" .. name .. ".rc",
		pid = "/tmp/boundlesstheme-" .. name .. ".pid",
	}
end

local function chan_running(p)
	if read_trim(p.rc) then return false end
	local pid = read_trim(p.pid)
	if pid and pid:match("^%d+$") and nixio.fs.access("/proc/" .. pid) then
		return true
	end
	return false
end

local function detach_prefix()
	if luci.sys.call("command -v setsid >/dev/null 2>&1") == 0 then
		return "setsid "
	end
	return ""
end

-- Jalankan body shell secara detached; wrapper menulis pid + rc sendiri.
local function chan_start(p, body)
	luci.sys.call(string.format("rm -f %s %s %s", p.log, p.rc, p.pid))
	local wrapper = string.format("echo $$ > %s\n%s\necho $? > %s\nrm -f %s",
		p.pid, body, p.rc, p.pid)
	luci.sys.call(string.format("%ssh -c %s </dev/null >%s 2>&1 &",
		detach_prefix(), luci.util.shellquote(wrapper), p.log))
end

local function chan_report(p)
	local rc = read_trim(p.rc)
	local code
	if rc and rc:match("^%d+$") then code = tonumber(rc) end
	return {
		ok = true,
		running = chan_running(p),
		done = rc ~= nil,
		code = code,
		log = read_tail(p.log, 4000),
	}
end

local UPDATE = chan_paths("update")
local MANAGE = chan_paths("manage")
local DL_SCRIPT = "/tmp/boundlesstheme-online.sh"

-- ================= Endpoint =================

function action_status()
	local st = theme_state()
	local schemes = {}
	for _, s in ipairs(SCHEMES) do
		schemes[#schemes + 1] = { id = s.id, name = s.name, c1 = s.c1, c2 = s.c2, primary = s.primary }
	end
	local cs = custom_scheme()
	schemes[#schemes + 1] = { id = cs.id, name = cs.name, c1 = cs.c1, c2 = cs.c2, primary = cs.primary }
	luci.http.prepare_content("application/json")
	luci.http.write(luci.jsonc.stringify({
		ok = true,
		installed = st.installed,
		version = st.version,
		active = st.active,
		mediaurlbase = st.mediaurlbase,
		has_installer = st.has_installer,
		app_version = app_version(),
		themes = theme_list(),
		scheme = current_scheme(),
		schemes = schemes,
		material = current_material(),
		glass = current_glass(),
		background = current_background(),
		bg_presets = BG_PRESETS,
		bg_custom_ext = bg_custom_ext(),
	}))
end

-- POST /activate — ganti tema aktif (tulis luci.main.mediaurlbase, sama
-- seperti dropdown Design di System -> Language and Style). Nilai yang
-- diterima HANYA path yang memang terdaftar di luci.themes.
function action_activate()
	if not require_post() then return end
	local http = luci.http
	http.prepare_content("application/json")
	local want = http.formvalue("theme") or ""
	local valid = false
	for _, t in ipairs(theme_list()) do
		if t.path == want then valid = true break end
	end
	if not valid then
		http.status(400, "Bad Request")
		return http.write(luci.jsonc.stringify({ ok = false, error = "tema tidak terdaftar" }))
	end
	local uci = luci.model.uci.cursor()
	uci:set("luci", "main", "mediaurlbase", want)
	uci:commit("luci")
	-- Restart uhttpd belakangan (respons terkirim dulu) supaya tidak ada
	-- keadaan cache tema yang basi.
	luci.sys.call("( sleep 1; /etc/init.d/uhttpd restart ) </dev/null >/dev/null 2>&1 &")
	http.write(luci.jsonc.stringify({ ok = true, active = want }))
end

-- POST /scheme — simpan skema warna pilihan ke UCI + tulis scheme.css.
-- Aksi sinkron dan cepat (tanpa proses latar): file CSS statis, jadi
-- halaman LuCI berikutnya langsung memakai skema baru; halaman yang
-- sudah terbuka perlu hard refresh karena cache CSS browser.
function action_scheme()
	if not require_post() then return end
	local http = luci.http
	http.prepare_content("application/json")
	local id = http.formvalue("scheme") or ""
	-- Skema custom boleh datang membawa warna baru (dari modal
	-- editor): ketiganya wajib hex valid, disimpan ke UCI dulu,
	-- baru skema diterapkan seperti biasa. Tanpa warna (klik
	-- Terapkan / terapkan ulang otomatis) = pakai yang tersimpan.
	if id == "custom" then
		local c1, c2, pr = http.formvalue("c1"), http.formvalue("c2"), http.formvalue("primary")
		if c1 or c2 or pr then
			if not (valid_hex(c1) and valid_hex(c2) and valid_hex(pr)) then
				http.status(400, "Bad Request")
				return http.write(luci.jsonc.stringify({ ok = false, error = "format warna tidak valid (harus #rrggbb)" }))
			end
			local uci0 = luci.model.uci.cursor()
			if not uci0:get_first("boundlesstheme", "settings") then
				uci0:section("boundlesstheme", "settings", "settings")
			end
			uci0:set("boundlesstheme", "settings", "custom_c1", c1:lower())
			uci0:set("boundlesstheme", "settings", "custom_c2", c2:lower())
			uci0:set("boundlesstheme", "settings", "custom_primary", pr:lower())
			uci0:commit("boundlesstheme")
		end
	end
	local s = scheme_by_id(id)
	if not s then
		http.status(400, "Bad Request")
		return http.write(luci.jsonc.stringify({ ok = false, error = "skema tidak dikenal" }))
	end
	local uci = luci.model.uci.cursor()
	if not uci:get_first("boundlesstheme", "settings") then
		uci:section("boundlesstheme", "settings", "settings")
	end
	uci:set("boundlesstheme", "settings", "scheme", s.id)
	uci:commit("boundlesstheme")
	if not write_scheme_css(s) then
		http.status(500, "Internal Server Error")
		return http.write(luci.jsonc.stringify({ ok = false, error = "gagal menulis scheme.css - tema belum terpasang?" }))
	end
	http.write(luci.jsonc.stringify({ ok = true, scheme = s.id }))
end

-- POST /material — nyala/matikan Efek Glass (simpan UCI + tulis
-- material.css). Sinkron seperti /scheme. Sejak 2.1.0 juga
-- menerima nilai slider opacity (glass_header / glass_dock /
-- glass_side / glass_card, persen) — opsional: yang tidak
-- dikirim mempertahankan nilai tersimpan; yang dikirim tapi di
-- luar rentang ditolak 400.
function action_material()
	if not require_post() then return end
	local http = luci.http
	http.prepare_content("application/json")
	local id = http.formvalue("material") or ""
	if id ~= "glass" and id ~= "standar" and id ~= "blackrgb" then
		http.status(400, "Bad Request")
		return http.write(luci.jsonc.stringify({ ok = false, error = "material tidak dikenal" }))
	end
	local sent = {}
	for name, r in pairs(GLASS_RANGES) do
		local raw = http.formvalue(r.key)
		if raw ~= nil then
			local v = tonumber(raw)
			if not v or v < r.min or v > r.max then
				http.status(400, "Bad Request")
				return http.write(luci.jsonc.stringify({ ok = false, error = "opacity " .. name .. " di luar rentang " .. r.min .. "-" .. r.max }))
			end
			sent[name] = math.floor(v)
		end
	end
	local uci = luci.model.uci.cursor()
	if not uci:get_first("boundlesstheme", "settings") then
		uci:section("boundlesstheme", "settings", "settings")
	end
	uci:set("boundlesstheme", "settings", "material", id)
	for name, v in pairs(sent) do
		uci:set("boundlesstheme", "settings", GLASS_RANGES[name].key, tostring(v))
	end
	uci:commit("boundlesstheme")
	if not write_material_css(id) then
		http.status(500, "Internal Server Error")
		return http.write(luci.jsonc.stringify({ ok = false, error = "gagal menulis material.css - tema belum terpasang?" }))
	end
	http.write(luci.jsonc.stringify({ ok = true, material = id, glass = current_glass() }))
end

function action_check()
	local st = theme_state()
	local lv = st.version or ""
	local rv, ref = remote_version()
	local has_update = (rv ~= "" and rv ~= lv)
	luci.http.prepare_content("application/json")
	luci.http.write(luci.jsonc.stringify({
		ok = true,
		["local"] = lv,
		remote = rv,
		update = has_update,
		notes = has_update and changelog_notes(rv, ref) or "",
	}))
end

function action_update()
	if not require_post() then return end
	local http = luci.http
	http.prepare_content("application/json")
	if chan_running(UPDATE) then
		http.status(409, "Conflict")
		return http.write(luci.jsonc.stringify({ ok = false, error = "pemasangan sedang berjalan" }))
	end
	if chan_running(MANAGE) then
		http.status(409, "Conflict")
		return http.write(luci.jsonc.stringify({ ok = false, error = "pengelolaan sedang berjalan" }))
	end
	local _, ref = remote_version()
	if not ref or ref == "" then ref = "main" end
	-- Unduh tarball repo gabungan pada ref rilis, lalu pasang DUA
	-- komponennya: tema (dari subfoldernya, ke /root/luci-theme-
	-- boundless) lalu aplikasi pengelola ini sendiri (update diri,
	-- pola hg680pcls - prosesnya detached jadi aman walau uhttpd
	-- restart di tengah). Baris terakhir menentukan exit code
	-- wrapper: kegagalan diakhiri nilai false, BUKAN `exit`, supaya
	-- rc tetap ditulis.
	local tarball
	if ref == "main" then
		tarball = "https://github.com/" .. BUNDLE_SLUG .. "/archive/refs/heads/main.tar.gz"
	else
		tarball = "https://github.com/" .. BUNDLE_SLUG .. "/archive/refs/tags/" .. ref .. ".tar.gz"
	end
	local body = string.format([[
TMPD=/tmp/boundlesstheme-bundle
rm -rf "$TMPD"
mkdir -p "$TMPD"
if curl -fsSL --connect-timeout 10 --max-time 120 %s -o "$TMPD/b.tar.gz" 2>/dev/null || wget -q --timeout=120 %s -O "$TMPD/b.tar.gz" 2>/dev/null; then
    tar -xzf "$TMPD/b.tar.gz" -C "$TMPD"
    TSRC=$(find "$TMPD" -maxdepth 3 -type d -name luci-theme-boundless | head -1)
    ASRC=$(find "$TMPD" -maxdepth 3 -type d -name luci-app-boundless-theme | head -1)
    OK=1
    if [ -n "$TSRC" ] && [ -f "$TSRC/install.sh" ]; then
        echo "[boundless] Memasang tema..."
        rm -rf /root/luci-theme-boundless
        cp -r "$TSRC" /root/luci-theme-boundless
        ( cd /root/luci-theme-boundless && sh install.sh ) || OK=0
    else
        echo "[boundless] Folder tema tidak ditemukan di dalam paket boundless-luci"
        OK=0
    fi
    if [ -n "$ASRC" ] && [ -f "$ASRC/install.sh" ]; then
        echo "[boundless] Memasang aplikasi pengelola (update diri)..."
        rm -rf /root/luci-app-boundless-theme
        cp -r "$ASRC" /root/luci-app-boundless-theme
        ( cd /root/luci-app-boundless-theme && sh install.sh ) || OK=0
    else
        echo "[boundless] Folder aplikasi tidak ditemukan di dalam paket boundless-luci"
        OK=0
    fi
    rm -rf "$TMPD"
    [ "$OK" = "1" ]
else
    echo "[boundless] Gagal mengunduh paket boundless-luci dari GitHub"
    false
fi]],
		luci.util.shellquote(tarball), luci.util.shellquote(tarball))
	chan_start(UPDATE, body)
	http.write(luci.jsonc.stringify({ ok = true, started = true, ref = ref }))
end

function action_updatelog()
	local r = chan_report(UPDATE)
	local st = theme_state()
	r["local"] = st.version
	r.installed = st.installed
	luci.http.prepare_content("application/json")
	luci.http.write(luci.jsonc.stringify(r))
end

-- action=rollback -> uninstall.sh tema tanpa argumen (tema sebelumnya
-- diaktifkan lagi, file Boundless tetap ada).
-- action=remove   -> uninstall.sh --remove-files (file ikut dihapus).
-- Bila unduhan uninstall.sh gagal (offline), fallback inline melakukan
-- hal yang setara supaya tombol tetap berfungsi.
function action_manage()
	if not require_post() then return end
	local http = luci.http
	http.prepare_content("application/json")
	local action = http.formvalue("action")
	if action ~= "rollback" and action ~= "remove" then
		http.status(400, "Bad Request")
		return http.write(luci.jsonc.stringify({ ok = false, error = "action tidak valid" }))
	end
	if chan_running(UPDATE) then
		http.status(409, "Conflict")
		return http.write(luci.jsonc.stringify({ ok = false, error = "pemasangan sedang berjalan" }))
	end
	if chan_running(MANAGE) then
		http.status(409, "Conflict")
		return http.write(luci.jsonc.stringify({ ok = false, error = "pengelolaan sedang berjalan" }))
	end
	local _, ref = remote_version()
	if not ref or ref == "" then ref = "main" end

	local args = (action == "remove") and " --remove-files" or ""
	local fallback
	if action == "rollback" then
		fallback = [[
PREV=$(cat /etc/boundless-previous-theme 2>/dev/null || echo "/luci-static/material")
[ "$PREV" = "/luci-static/boundless" ] && PREV="/luci-static/material"
echo "[boundless] (fallback) Mengembalikan tema aktif ke: $PREV"
uci set luci.main.mediaurlbase="$PREV"
uci -q delete luci.themes.Boundless
uci commit luci
rm -rf /tmp/luci-modulecache /tmp/luci-indexcache
/etc/init.d/uhttpd restart]]
	else
		fallback = [[
echo "[boundless] (fallback) Menghapus tema Boundless"
uci set luci.main.mediaurlbase='/luci-static/material'
uci -q delete luci.themes.Boundless
uci commit luci
rm -rf /www/luci-static/boundless /usr/share/ucode/luci/template/themes/boundless
rm -f /www/luci-static/resources/menu-boundless.js /etc/boundless-previous-theme
rm -rf /tmp/luci-modulecache /tmp/luci-indexcache
/etc/init.d/uhttpd restart]]
	end

	-- sleep 1: respons JSON ini terkirim dulu sebelum uhttpd restart.
	local body = string.format([[
sleep 1
if curl -fsSL --connect-timeout 10 --max-time 60 %s -o %s 2>/dev/null || wget -q --timeout=60 %s -O %s 2>/dev/null; then
    sh %s%s
else
    echo "[boundless] Gagal mengunduh uninstall.sh; memakai fallback lokal"
%s
fi]],
		luci.util.shellquote(REPO_RAW .. "/" .. ref .. "/" .. THEME_SUB .. "/uninstall.sh"),
		luci.util.shellquote(DL_SCRIPT),
		luci.util.shellquote(REPO_RAW .. "/" .. ref .. "/" .. THEME_SUB .. "/uninstall.sh"),
		luci.util.shellquote(DL_SCRIPT),
		luci.util.shellquote(DL_SCRIPT), args,
		fallback)
	chan_start(MANAGE, body)
	http.write(luci.jsonc.stringify({ ok = true, started = true, action = action, ref = ref }))
end

function action_managelog()
	local r = chan_report(MANAGE)
	luci.http.prepare_content("application/json")
	luci.http.write(luci.jsonc.stringify(r))
end
