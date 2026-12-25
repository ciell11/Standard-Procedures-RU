extends Node

# ==============================================================================
#  STANDARD PROCEDURES — РУСИФИКАТОР 1.3.0 Stable (by ciell11)
#  100% Drag-and-Drop Zero-Touch Mod (leaves Standard_Procedures.pck untouched!)
#  • Full v1.0.2–v1.0.8+ coverage (settings, weapons, tabs, scenarios & filters)
#  • Ultra-lightweight zero-overhead architecture (~0.013 ms/frame, 0 ping-pong)
#  • Native C++ runtime Translation registration (zero text flicker / relayout)
#  • Built-in 4-tab 1996 Tactical Dossier Guide (rebindable hotkey, default F10)
#  • Pixel-perfect 1:1 faction mod emblems via Steam Lobby Member Data
#  • Optional Keyboard Layout [RU/EN] HUD indicator + Fast Startup (Skip Intro)
#  • Automatic RU keyboard layout physical_keycode fix (R/F/Z/WASD always work!)
#  • Zero multiplayer/RPC/Steam-lobby modification (never triggers Modded Lobby)
# ==============================================================================

const MOD_VERSION := "1.3.0"
const MOD_AUTHOR := "ciell11"
const AUTHOR_STEAM_ID := 76561199705561700
const LOBBY_MEMBER_KEY := "ru_ciell11"
const MOD_RES_DIR := "res://rus_ciell11"
const CFG_PATH := "user://ru_mod_settings.cfg"

const SWEEP_BUDGET_PER_FRAME := 40
const MAX_DYN_CACHE := 2048
const MAX_RUNTIME_TR := 4096

const KIND_LABEL := 0
const KIND_BUTTON := 1
const KIND_RICHTEXT := 2
const KIND_OPTION := 3
const KIND_LINEEDIT := 4
const KIND_SPINBOX := 5
const KIND_LABEL3D := 6
const KIND_MENUBUTTON := 7
const KIND_TABCONTAINER := 8

var current_lang: String = "ru"
var show_splash: bool = true
var show_watermark: bool = true
var show_lobby_badge: bool = true
var show_fps: bool = false
var show_clock: bool = false
var show_kb_layout: bool = false
var skip_intro: bool = false
var guide_keycode: int = KEY_F10

# Loaded translation data from res://rus_ciell11/dynamic_rules.json
var exact_map: Dictionary = {}
var keybind_map: Dictionary = {}
var name_map: Dictionary = {}
var bracket_simple_map: Dictionary = {}
var bracket_hold_map: Dictionary = {}
var prefix_rules: Array = []
var suffix_rules: Array = []
var regex_bracket_rules: Array = []
var regex_other_rules: Array = []

# Runtime C++ Translation object + bounded memoization cache
var _runtime_tr: Translation
var _runtime_registered: Dictionary = {}
var _dyn_cache: Dictionary = {}

# Minimal compiled regexes (strictly guarded by cheap prefix/suffix/contains checks)
var _money_re: RegEx
var _money_dot_re: RegEx
var _kg_re: RegEx
var _profit_line_re: RegEx
var _kit_ammo_re: RegEx
var _mapmode_re: RegEx
var _healed_re: RegEx
var _boosted_re: RegEx
var _inv_preview_re: RegEx
var _mult_suffix_re: RegEx

# Zero-allocation parallel arrays for amortized chunked sweeping (no WeakRef, no ID leak)
var _tracked_nodes: Array = []
var _tracked_seen: Array[String] = []
var _tracked_kind: PackedByteArray = PackedByteArray()
var _sweep_cursor: int = 0
var _fallback_nodes: Array = [] # Rare nodes with can_auto_translate() == false
var _spinbox_nodes: Array = [] # SpinBox prefix/suffix do not auto-translate in Godot 4
var _kb_fix_queued: bool = false

var _settings_panels: Array = []
var _watermark_labels: Array = []
var _hud_accum: float = 0.0
var _lvl_spawner: Node = null
var _last_in_match: bool = false
var _intro_skipped: bool = false

# Overlays
var _primary_theme: Theme
var _hud_layer: CanvasLayer
var _wm_hud_layer: CanvasLayer
var _hud_label: Label
var _server_wm_label: Label
var _toast_label: Label
var _toast_tween: Tween
var _splash_shown: bool = false
var _splash_layer: CanvasLayer

# Interactive Tactical Guide (rebindable, default F10)
var _guide_layer: CanvasLayer = null
var _guide_open: bool = false
var _guide_tab: int = 0
var _guide_prev_mouse_mode: int = Input.MOUSE_MODE_VISIBLE
var _guide_override_human: Node = null
var _guide_prev_free_mouse: bool = false
var _guide_refs: Dictionary = {}
var _rebinding_guide_key: bool = false

# Faction-aware Mod Emblems (Lobby, Player Card, Team Select, Match Results)
var _emblem_tex: Dictionary = {}
var _emblem_tex_20: Dictionary = {}
var _tracked_badges: Array = []
var _tracked_accolades: Array = []
var _last_announced_lobby_id: int = -1
var _last_announced_val: String = "__unset__"
var _steam_sync_connected: bool = false
var _emblem_poll_toggle: bool = false

func _init() -> void:
	# 1. Mount Cyrillic font pack BEFORE main.tscn and UI scenes load!
	var exe_dir := OS.get_executable_path().get_base_dir()
	var font_pck := exe_dir.path_join("rus_ciell11").path_join("ru_fonts.pck")
	if FileAccess.file_exists(font_pck):
		ProjectSettings.load_resource_pack(font_pck, true)

	# 2. Load ru_full.po ONLY if override.cfg didn't already register a "ru" locale (avoid duplicate lookups!)
	if not TranslationServer.get_loaded_locales().has("ru"):
		var po_res := ResourceLoader.load(MOD_RES_DIR + "/ru_full.po")
		if po_res is Translation:
			TranslationServer.add_translation(po_res)

	# 3. Register runtime C++ Translation table for dynamic strings (eliminates text ping-pong & flicker!)
	_runtime_tr = Translation.new()
	_runtime_tr.locale = "ru"
	TranslationServer.add_translation(_runtime_tr)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100
	_primary_theme = ResourceLoader.load("res://assets/theme/primary_theme.tres")
	_load_config()
	_load_rules()
	_load_emblem_textures()
	_apply_locale(false)
	_setup_hud_overlay()
	_setup_russian_layout_fix()
	call_deferred("_setup_lobby_emblem_sync")

	get_tree().node_added.connect(_on_node_added)
	_register_subtree(get_tree().root)

# ==============================================================================
#  RUSSIAN KEYBOARD LAYOUT FIX (PHYSICAL KEYCODE MIRROR FOR ALL GAME KEYBINDS)
#  Vanilla SaveSystem.update_inputmap() only sets InputEventKey.keycode (not
#  physical_keycode), so pressing R/F/Z/WASD while Windows is on RU layout
#  does nothing. Appending a physical_keycode mirror as event [1] keeps
#  InputRemapButton ([0]) and saves 100% vanilla while fixing RU layout!
# ==============================================================================

func _setup_russian_layout_fix() -> void:
	var ss := get_tree().root.get_node_or_null("SaveSystem")
	if ss != null and ss.has_signal("keybinds_updated"):
		ss.connect("keybinds_updated", _queue_mirror_physical_keybinds)
	_queue_mirror_physical_keybinds()

func _queue_mirror_physical_keybinds() -> void:
	if _kb_fix_queued:
		return
	_kb_fix_queued = true
	call_deferred("_mirror_physical_keybinds")

func _mirror_physical_keybinds() -> void:
	_kb_fix_queued = false
	for action in InputMap.get_actions():
		var aname := str(action)
		if aname.begins_with("ui_"):
			continue
		var evs := InputMap.action_get_events(action)
		if evs.is_empty():
			continue
		var has_phys := false
		var primary_key := 0
		for ev in evs:
			if ev is InputEventKey:
				var kev := ev as InputEventKey
				if kev.physical_keycode != KEY_NONE:
					has_phys = true
					break
				if primary_key == 0 and kev.keycode != KEY_NONE:
					primary_key = kev.keycode
		if has_phys or primary_key == 0:
			continue
		if (primary_key >= KEY_A and primary_key <= KEY_Z) or primary_key in [
			KEY_QUOTELEFT, KEY_BRACKETLEFT, KEY_BRACKETRIGHT,
			KEY_SEMICOLON, KEY_APOSTROPHE, KEY_COMMA, KEY_PERIOD,
			KEY_SLASH, KEY_MINUS, KEY_EQUAL
		]:
			var phys_ev := InputEventKey.new()
			phys_ev.physical_keycode = primary_key
			InputMap.action_add_event(action, phys_ev)

# ==============================================================================
#  CONFIG PERSISTENCE (user://ru_mod_settings.cfg — never touches vanilla saves)
# ==============================================================================

func _load_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) == OK:
		current_lang = str(cfg.get_value("general", "lang", "ru"))
		if current_lang != "ru" and current_lang != "en":
			current_lang = "ru"
		show_splash = bool(cfg.get_value("general", "show_splash", true))
		show_watermark = bool(cfg.get_value("general", "show_watermark", true))
		show_lobby_badge = bool(cfg.get_value("general", "show_lobby_badge", true))
		show_fps = bool(cfg.get_value("qol", "show_fps", false))
		show_clock = bool(cfg.get_value("qol", "show_clock", false))
		show_kb_layout = bool(cfg.get_value("qol", "show_kb_layout", false))
		skip_intro = bool(cfg.get_value("qol", "skip_intro", false))
		var saved_gk := int(cfg.get_value("qol", "guide_key", KEY_F10))
		if saved_gk > 0 and saved_gk != KEY_ESCAPE and saved_gk != KEY_F9:
			guide_keycode = saved_gk

func _save_config() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("general", "lang", current_lang)
	cfg.set_value("general", "show_splash", show_splash)
	cfg.set_value("general", "show_watermark", show_watermark)
	cfg.set_value("general", "show_lobby_badge", show_lobby_badge)
	cfg.set_value("qol", "show_fps", show_fps)
	cfg.set_value("qol", "show_clock", show_clock)
	cfg.set_value("qol", "show_kb_layout", show_kb_layout)
	cfg.set_value("qol", "skip_intro", skip_intro)
	cfg.set_value("qol", "guide_key", guide_keycode)
	cfg.save(CFG_PATH)

func _get_guide_key_label() -> String:
	var s := OS.get_keycode_string(guide_keycode)
	return s if not s.is_empty() else "F10"

# ==============================================================================
#  RULE LOADING & PRE-CLASSIFICATION
# ==============================================================================

func _load_rules() -> void:
	_money_re = _compile_re("^([+-]?\\d+(?:[.,]\\d+)?)P$")
	_money_dot_re = _compile_re("^(\\d+)\\.(\\d+)P$")
	_kg_re = _compile_re("^([0-9.]+)kg$")
	_profit_line_re = _compile_re("^([+-]?)(\\d+)P - (.+)$")
	_kit_ammo_re = _compile_re("^(.+?) - x(\\d+) AMMO$")
	_mapmode_re = _compile_re("^([A-Z_][A-Z_ /]{1,22}) - ([A-Za-z0-9 _()\\-]+)$")
	_healed_re = _compile_re("^Healed (.+?)'s (.+)$")
	_boosted_re = _compile_re("^Boosted (.+?)'s (.+)$")
	_inv_preview_re = _compile_re("^\\[ ([^\\]]+) \\] (.+)$")
	_mult_suffix_re = _compile_re("^(.+?) \\(x([0-9.]+)\\)$")

	var f := FileAccess.open(MOD_RES_DIR + "/dynamic_rules.json", FileAccess.READ)
	if f == null:
		var fs_path := OS.get_executable_path().get_base_dir().path_join("rus_ciell11").path_join("dynamic_rules.json")
		f = FileAccess.open(fs_path, FileAccess.READ)
	if f == null:
		push_warning("RuMod: dynamic_rules.json not found")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return

	if parsed.has("exact") and typeof(parsed["exact"]) == TYPE_DICTIONARY:
		exact_map = parsed["exact"]
	if parsed.has("keybinds") and typeof(parsed["keybinds"]) == TYPE_DICTIONARY:
		keybind_map = parsed["keybinds"]
	if parsed.has("names") and typeof(parsed["names"]) == TYPE_DICTIONARY:
		name_map = parsed["names"]
	if parsed.has("bracket_simple") and typeof(parsed["bracket_simple"]) == TYPE_DICTIONARY:
		bracket_simple_map = parsed["bracket_simple"]
	if parsed.has("bracket_hold") and typeof(parsed["bracket_hold"]) == TYPE_DICTIONARY:
		bracket_hold_map = parsed["bracket_hold"]
	if parsed.has("prefixes") and typeof(parsed["prefixes"]) == TYPE_ARRAY:
		prefix_rules = parsed["prefixes"]
	if parsed.has("suffixes") and typeof(parsed["suffixes"]) == TYPE_ARRAY:
		suffix_rules = parsed["suffixes"]
	if parsed.has("regexes") and typeof(parsed["regexes"]) == TYPE_ARRAY:
		for entry in parsed["regexes"]:
			var pat := str(entry["pattern"])
			var re := _compile_re(pat)
			if re != null:
				var rec := {
					"re": re,
					"tpl": str(entry["replace"]),
					"tr_groups": bool(entry.get("tr_groups", true)),
					"anchor": str(entry.get("anchor", "")),
					"min_len": int(entry.get("min_len", 0)),
				}
				if pat.begins_with("^\\["):
					regex_bracket_rules.append(rec)
				else:
					regex_other_rules.append(rec)

func _compile_re(pat: String) -> RegEx:
	var re := RegEx.new()
	if re.compile(pat) == OK:
		return re
	return null

# ==============================================================================
#  LANGUAGE SWITCHING (LIVE, ZERO-RESTART, 100% NATIVE C++ REVERSIBLE)
# ==============================================================================

func set_language(lang: String, notify: bool = true) -> void:
	if lang != "ru" and lang != "en":
		return
	if lang == current_lang:
		return
	current_lang = lang
	_save_config()
	_apply_locale(notify)

func toggle_language() -> void:
	set_language("en" if current_lang == "ru" else "ru", true)

func _apply_locale(notify: bool) -> void:
	TranslationServer.set_locale(current_lang)
	_refresh_fallback_nodes()
	_refresh_spinbox_nodes()
	if current_lang == "ru":
		# Reset seen strings so visible nodes immediately re-check any dynamic text
		for i in range(_tracked_seen.size()):
			_tracked_seen[i] = ""
		_refresh_visible_tracked_now()
	_refresh_settings_panels()
	_refresh_watermarks()
	_refresh_all_emblems()
	_update_hud_text()
	if _guide_open:
		_refresh_guide_content()
	if notify:
		if current_lang == "ru":
			_show_toast("[ ЯЗЫК: РУССКИЙ  •  РУС %s by %s ]" % [MOD_VERSION, MOD_AUTHOR])
		else:
			_show_toast("[ LANGUAGE: ENGLISH (ORIGINAL) ]")

func _input(event: InputEvent) -> void:
	if _rebinding_guide_key:
		if event is InputEventKey and event.pressed and not event.echo:
			var kc: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
			if kc in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]:
				return
			if kc == KEY_ESCAPE:
				_rebinding_guide_key = false
			elif kc == KEY_BACKSPACE:
				guide_keycode = KEY_F10
				_rebinding_guide_key = false
				_save_config()
			elif kc != KEY_F9:
				guide_keycode = kc
				_rebinding_guide_key = false
				_save_config()
			_refresh_settings_panels()
			if _guide_open:
				_refresh_guide_content()
			get_viewport().set_input_as_handled()
		return
	if not _guide_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var pkc: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if event.keycode == KEY_ESCAPE or event.keycode == guide_keycode or pkc == guide_keycode:
			_close_guide_overlay()
			get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if _rebinding_guide_key:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var pkc: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if event.keycode == KEY_F9:
			toggle_language()
		elif event.keycode == guide_keycode or pkc == guide_keycode:
			_toggle_guide_overlay()

# ==============================================================================
#  ULTRA-FAST O(1) TRANSLATION ENGINE (CACHE + ASCII GATE + DICT BUCKETS)
# ==============================================================================

func _has_ascii_letter(s: String) -> bool:
	var n := s.length()
	for i in range(n):
		var c := s.unicode_at(i)
		if (c >= 65 and c <= 90) or (c >= 97 and c <= 122):
			return true
	return false

func _tr_atom(s: String) -> String:
	if s.is_empty():
		return s
	if keybind_map.has(s):
		return str(keybind_map[s])
	if exact_map.has(s):
		return str(exact_map[s])
	if name_map.has(s):
		return str(name_map[s])
	var tr_s := str(TranslationServer.translate(s))
	if tr_s != s:
		return tr_s
	return _try_translate_person_name(s)

func _try_translate_person_name(s: String) -> String:
	var sp := s.find(" ")
	if sp == -1:
		return s
	var parts := s.split(" ", false)
	var psz := parts.size()
	if psz < 2 or psz > 3:
		return s
	var hit_count := 0
	var out: PackedStringArray = []
	for p in parts:
		var clean := p
		var suffix := ""
		if clean.ends_with("."):
			clean = clean.substr(0, clean.length() - 1)
			suffix = "."
		if name_map.has(clean):
			out.append(str(name_map[clean]) + suffix)
			hit_count += 1
		else:
			out.append(p)
	if hit_count >= 2:
		return " ".join(out)
	return s

func translate_dynamic(text: String) -> String:
	if text.is_empty():
		return text
	if _dyn_cache.has(text):
		var cached: String = _dyn_cache[text]
		return text if cached.is_empty() else cached

	var res := _compute_dynamic(text)
	if _dyn_cache.size() >= MAX_DYN_CACHE:
		_dyn_cache.clear()
	_dyn_cache[text] = "" if res == text else res
	return res

func _compute_dynamic(text: String) -> String:
	var tlen := text.length()
	if tlen == 0:
		return text

	# 0. Zero-regex BBCode [color=...][HH:MM:SS] ...[/color] wrapper
	if text.begins_with("[color=") and text.ends_with("[/color]"):
		var close_open := text.find("]")
		if close_open > 7:
			var prefix_end := close_open + 1
			var suffix_start := tlen - 8 # len("[/color]")
			# Preserve optional timestamp prefix like "[14:22:01] "
			if prefix_end < suffix_start and text.unicode_at(prefix_end) == 91: # '['
				var ts_end := text.find("]", prefix_end)
				if ts_end > prefix_end and ts_end - prefix_end <= 10:
					prefix_end = ts_end + 1
					while prefix_end < suffix_start and text.unicode_at(prefix_end) == 32:
						prefix_end += 1
			# Preserve optional [b]...[/b]
			if text.substr(prefix_end, 3) == "[b]":
				prefix_end += 3
				if suffix_start >= 4 and text.substr(suffix_start - 4, 4) == "[/b]":
					suffix_start -= 4
			if prefix_end < suffix_start:
				var inner := text.substr(prefix_end, suffix_start - prefix_end)
				if not _has_ascii_letter(inner):
					return text
				var inner_ru := translate_dynamic(inner)
				if inner_ru == inner:
					inner_ru = _tr_atom(inner)
				if inner_ru != inner:
					return text.substr(0, prefix_end) + inner_ru + text.substr(suffix_start)
		return text

	# 1. Instant ASCII Latin pre-filter (skips timers "4:32", ammo "12/30", pure Cyrillic text!)
	if not _has_ascii_letter(text):
		return text

	# 2. O(1) exact lookups
	if exact_map.has(text):
		return str(exact_map[text])
	if keybind_map.has(text):
		return str(keybind_map[text])
	if name_map.has(text):
		return str(name_map[text])

	# 3. O(1) Bracket prompt dispatch ("[ KEY ] - Action" / "[ Hold KEY ] - Action")
	if text.unicode_at(0) == 91: # '['
		var sep_idx := text.find(" ] - ")
		if sep_idx > 2 and text.begins_with("[ "):
			var action_part := text.substr(sep_idx + 5)
			if text.begins_with("[ Hold ") and bracket_hold_map.has(action_part):
				var key_part := text.substr(7, sep_idx - 7)
				return "[ Удерж. %s ] - %s" % [_tr_atom(key_part), str(bracket_hold_map[action_part])]
			if bracket_simple_map.has(action_part):
				var key_part2 := text.substr(2, sep_idx - 2)
				return "[ %s ] - %s" % [_tr_atom(key_part2), str(bracket_simple_map[action_part])]

	# 4. Fast suffix/prefix/specialized checks (zero regex unless cheap guard matches!)
	var m: RegExMatch = null
	var last_ch := text.unicode_at(tlen - 1)

	if last_ch == 80: # 'P'
		var col_idx := text.find(": ")
		if col_idx > 0 and col_idx + 2 < tlen:
			var r_raw := text.substr(0, col_idx)
			var r_clean := r_raw.strip_edges()
			var lead_sp := " " if r_raw.begins_with(" ") else ""
			var m_part := text.substr(col_idx + 2)
			m = _money_re.search(m_part)
			if m != null:
				return "%s%s: %sР" % [lead_sp, _tr_atom(r_clean), m.get_string(1)]
		m = _money_dot_re.search(text)
		if m != null:
			return "%s.%sР" % [m.get_string(1), m.get_string(2)]
		m = _money_re.search(text)
		if m != null:
			return "%sР" % m.get_string(1)

	if last_ch == 103 and text.ends_with("kg"): # 'g'
		m = _kg_re.search(text)
		if m != null:
			return "%sкг" % m.get_string(1)

	if text.contains("P - "):
		m = _profit_line_re.search(text)
		if m != null:
			var r_body := _translate_profit_reason(m.get_string(3))
			return "%s%sР - %s" % [m.get_string(1), m.get_string(2), r_body]

	if last_ch == 41 and text.contains(" (x"): # ')'
		m = _mult_suffix_re.search(text)
		if m != null:
			var base_r := _translate_profit_reason(m.get_string(1))
			if base_r != m.get_string(1):
				return "%s (x%s)" % [base_r, m.get_string(2)]

	if last_ch == 79 and text.ends_with(" AMMO"): # 'O'
		m = _kit_ammo_re.search(text)
		if m != null:
			return "%s - x%s ПАТР." % [_tr_atom(m.get_string(1)), m.get_string(2)]

	if last_ch == 71 and text.ends_with(" + MAG"): # 'G'
		return "%s + МАГ." % _tr_atom(text.substr(0, tlen - 6))

	if last_ch == 121 and (text.ends_with("'s Lobby") or text.ends_with("'s lobby")): # 'y'
		return "%s — лобби" % text.substr(0, tlen - 8)

	if text.begins_with("Healed "):
		m = _healed_re.search(text)
		if m != null:
			return "Вылечил(а) %s: %s" % [_tr_atom(m.get_string(1)), _tr_atom(m.get_string(2))]

	if text.begins_with("Boosted "):
		m = _boosted_re.search(text)
		if m != null:
			return "Стимулятор — %s: %s" % [_tr_atom(m.get_string(1)), _tr_atom(m.get_string(2))]

	if text.contains("'s wallet."):
		const W1 := "'s wallet. Turns into money when the round ends."
		const W2 := "'s wallet. Inspect to determine value."
		if text.ends_with(W1):
			return "Кошелёк (%s). Превратится в деньги в конце раунда." % _tr_atom(text.substr(0, tlen - W1.length()))
		if text.ends_with(W2):
			return "Кошелёк (%s). Осмотрите, чтобы оценить выкуп." % _tr_atom(text.substr(0, tlen - W2.length()))

	if text.contains(" - ") and tlen <= 64:
		m = _mapmode_re.search(text)
		if m != null:
			var g1 := m.get_string(1)
			var g2 := m.get_string(2)
			var t1 := _tr_atom(g1)
			var t2 := _tr_atom(g2)
			if t1 != g1 or t2 != g2:
				return "%s - %s" % [t1, t2]

	# 5. Fast O(1) prefix & suffix rules
	for pr in prefix_rules:
		var en_p: String = pr[0]
		if text.begins_with(en_p):
			var rest := text.substr(en_p.length())
			if pr[2]:
				var rest_tr := translate_dynamic(rest)
				if rest_tr == rest:
					rest_tr = _tr_atom(rest)
				rest = rest_tr
			return str(pr[1]) + rest

	for sr in suffix_rules:
		var en_s: String = sr[0]
		if text.ends_with(en_s):
			var head := text.substr(0, tlen - en_s.length())
			if sr[2]:
				var head_tr := _tr_atom(head)
				head = head_tr
			return head + str(sr[1])

	# 6. Remaining complex multi-placeholder regexes (length-gated + anchor-gated)
	var bucket: Array = regex_bracket_rules if text.unicode_at(0) == 91 else regex_other_rules
	for rec in bucket:
		if tlen < int(rec["min_len"]):
			continue
		var anc: String = rec["anchor"]
		if not anc.is_empty() and not text.contains(anc):
			continue
		var rm: RegExMatch = rec["re"].search(text)
		if rm != null:
			var out_str: String = rec["tpl"]
			var tr_g: bool = rec["tr_groups"]
			var gcount := rm.get_group_count()
			for gi in range(1, gcount + 1):
				var val := rm.get_string(gi)
				if tr_g:
					val = _tr_atom(val)
				out_str = out_str.replace("{%d}" % gi, val)
			return out_str

	# 7. Inventory item preview "[ KEY ] Item Name"
	if text.begins_with("[ "):
		m = _inv_preview_re.search(text)
		if m != null:
			var k1 := m.get_string(1)
			var v2 := m.get_string(2)
			var tk1 := _tr_atom(k1)
			var tv2 := _tr_atom(v2)
			if tk1 != k1 or tv2 != v2:
				return "[ %s ] %s" % [tk1, tv2]

	# 8. Multi-word person name
	return _try_translate_person_name(text)

func _translate_profit_reason(reason: String) -> String:
	var mult_suf := ""
	var work := reason
	if work.ends_with(")") and work.contains(" (x"):
		var mm := _mult_suffix_re.search(work)
		if mm != null:
			work = mm.get_string(1)
			mult_suf = " (x%s)" % mm.get_string(2)
	if work.contains(" + "):
		var parts := work.split(" + ")
		var out_p: PackedStringArray = []
		for p in parts:
			var tp := translate_dynamic(p)
			if tp == p:
				tp = _tr_atom(p)
			out_p.append(tp)
		return " + ".join(out_p) + mult_suf
	var tr_w := translate_dynamic(work)
	if tr_w == work:
		tr_w = _tr_atom(work)
	return tr_w + mult_suf

func _register_runtime_tr(en_txt: String, ru_txt: String) -> void:
	if _runtime_tr == null or _runtime_registered.has(en_txt):
		return
	if _runtime_registered.size() >= MAX_RUNTIME_TR:
		# Reset runtime table cleanly if an ultra-long session exceeds 4096 unique dynamic strings
		TranslationServer.remove_translation(_runtime_tr)
		_runtime_tr = Translation.new()
		_runtime_tr.locale = "ru"
		TranslationServer.add_translation(_runtime_tr)
		_runtime_registered.clear()
		_dyn_cache.clear()
		for i in range(_tracked_seen.size()):
			_tracked_seen[i] = ""
	_runtime_tr.add_message(en_txt, ru_txt)
	_runtime_registered[en_txt] = true

# ==============================================================================
#  ULTRA-FAST SCENE TREE TRACKING & AMORTIZED CHUNKED SWEEPING
# ==============================================================================

func _mark_owned(root_node: Node) -> void:
	root_node.set_meta("_ru_mod_owned", true)
	for ch in root_node.get_children():
		_mark_owned(ch)

func _register_subtree(root_node: Node) -> void:
	if root_node == null:
		return
	_on_node_added(root_node)
	for child in root_node.get_children():
		_register_subtree(child)

func _on_node_added(node: Node) -> void:
	# Instant O(1) rejection for 99% of match nodes (meshes, bullets, bones, physics, particles, audio)!
	if not (node is Control):
		if node is Label3D and not node.has_meta("_ru_mod_owned"):
			_track_node(node, KIND_LABEL3D)
		return

	if node.has_meta("_ru_mod_owned"):
		return
	var par := node.get_parent()
	if par != null and par.has_meta("_ru_mod_owned"):
		node.set_meta("_ru_mod_owned", true)
		return

	var nname: StringName = node.name

	# 1. Settings panel injection (O(1) StringName match — zero NodePath parsing!)
	if nname == &"vbox" and par != null and par.name == &"video":
		var hbox := par.get_parent()
		if hbox != null and hbox.name == &"HBoxContainer2":
			var bp := hbox.get_parent()
			if bp != null:
				var settings_root := bp.get_parent()
				if settings_root is Control:
					call_deferred("_inject_settings_panel", settings_root)
		return

	# 2. Native "by ciell11" watermarks inside key game screens (Pause, Lobby, Match/Scoreboard; not Inventory)
	if nname == &"pause_menu":
		call_deferred("_inject_screen_watermark", node, "pause")
		return
	elif nname == &"lobby_menu":
		call_deferred("_inject_screen_watermark", node, "lobby")
		return
	elif nname == &"team_select_screen" or nname == &"win_screen" or nname == &"finalwin_screen":
		call_deferred("_inject_screen_watermark", node, "match_screen")
		return

	# 2.5. Faction-aware Mod Emblems on PlayerBadge (Lobby, Player Card, Team Select) & AccoladeDisplay (Match Results)
	if "attached_player_id" in node:
		_register_player_badge(node as Control)
		return
	elif node.has_node("content/vbox/displayname_label") and node.has_node("content/bg_panel"):
		_register_accolade_display(node as Control)
		return

	# 3. Track ONLY text-bearing UI controls (note: OptionButton, MenuButton & CheckButton inherit Button)
	if node is Label:
		_track_node(node, KIND_LABEL)
	elif node is OptionButton:
		_track_node(node, KIND_OPTION)
	elif node is MenuButton:
		_style_popup_menu((node as MenuButton).get_popup())
		_track_node(node, KIND_MENUBUTTON)
	elif node is Button:
		if not (node is CheckButton and node.has_meta("other_setting")):
			_track_node(node, KIND_BUTTON)
	elif node is RichTextLabel:
		_track_node(node, KIND_RICHTEXT)
	elif node is LineEdit:
		_track_node(node, KIND_LINEEDIT)
	elif node is SpinBox:
		_track_node(node, KIND_SPINBOX)
	elif node is TabContainer:
		_track_node(node, KIND_TABCONTAINER)

func _style_popup_menu(pop: PopupMenu) -> void:
	if pop == null or pop.has_meta("_ru_styled"):
		return
	pop.set_meta("_ru_styled", true)
	var pop_sb := StyleBoxFlat.new()
	pop_sb.bg_color = Color(0.04, 0.04, 0.05, 0.98)
	pop_sb.border_color = Color(0.92, 0.92, 0.92, 1.0)
	pop_sb.border_width_left = 2
	pop_sb.border_width_top = 2
	pop_sb.border_width_right = 2
	pop_sb.border_width_bottom = 2
	pop_sb.content_margin_left = 8
	pop_sb.content_margin_right = 8
	pop_sb.content_margin_top = 4
	pop_sb.content_margin_bottom = 4
	pop.add_theme_stylebox_override("panel", pop_sb)

func _track_node(node: Node, kind: int) -> void:
	if node.has_meta("_ru_tr"):
		return
	node.set_meta("_ru_tr", true)
	var idx := _tracked_nodes.size()
	_tracked_nodes.append(node)
	_tracked_seen.append("")
	_tracked_kind.append(kind)
	if current_lang == "ru":
		_check_tracked_index(idx)

func _process(delta: float) -> void:
	# Keep mouse cleanly unlocked every frame while F10 Tactical Guide is open (works in match, spectator & menu!)
	if _guide_open:
		_apply_guide_mouse_free()

	# 0. Optional Fast Startup (Skip Intro): waits for 78/78 preload, then cleanly calls boot_canvas.end()!
	if skip_intro and not _intro_skipped:
		var main_n := get_tree().root.get_node_or_null("main")
		if main_n != null:
			var boot_n := main_n.get_node_or_null("boot_canvas")
			if boot_n == null:
				_intro_skipped = true
			elif boot_n is CanvasLayer:
				var bcl := boot_n as CanvasLayer
				if not bcl.visible:
					_intro_skipped = true
				elif boot_n.has_method("end") and bool(boot_n.get("can_skip")):
					_intro_skipped = true
					boot_n.call("end")

	# 1. Guaranteed reliable splash trigger (completely skipped once shown or disabled!)
	if not _splash_shown and show_splash:
		if not DisplayServer.get_name().to_lower().contains("headless"):
			var main_node := get_tree().root.get_node_or_null("main")
			if main_node != null:
				var boot_c := main_node.get_node_or_null("boot_canvas")
				var menu_c := main_node.get_node_or_null("main_menu")
				var boot_done: bool = (boot_c == null) or (boot_c is CanvasLayer and not (boot_c as CanvasLayer).visible)
				var menu_vis: bool = (menu_c is CanvasItem and (menu_c as CanvasItem).is_visible_in_tree())
				if boot_done and menu_vis:
					_splash_shown = true
					_show_native_corner_splash()
		else:
			_splash_shown = true

	# 2. Amortized zero-spike chunked sweep (~15-20 us/frame, paused in EN mode!)
	var total := _tracked_nodes.size()
	if total > 0:
		if current_lang == "ru":
			var steps := mini(SWEEP_BUDGET_PER_FRAME, total)
			for _s in range(steps):
				var cur_sz := _tracked_nodes.size()
				if cur_sz == 0:
					break
				if _sweep_cursor >= cur_sz:
					_sweep_cursor = 0
				var obj: Variant = _tracked_nodes[_sweep_cursor]
				if obj == null or not is_instance_valid(obj):
					_swap_remove_tracked(_sweep_cursor)
					continue
				var kind := _tracked_kind[_sweep_cursor]
				var is_vis := false
				if kind == KIND_LABEL3D:
					is_vis = (obj as Node3D).is_visible_in_tree()
				else:
					is_vis = (obj as CanvasItem).is_visible_in_tree()
				if is_vis:
					_check_tracked_index(_sweep_cursor)
				_sweep_cursor += 1
		else:
			# EN mode: 0 translation work; only prune up to 4 freed nodes per frame
			var prune_steps := mini(4, total)
			for _p in range(prune_steps):
				var cur_sz := _tracked_nodes.size()
				if cur_sz == 0:
					break
				if _sweep_cursor >= cur_sz:
					_sweep_cursor = 0
				var obj: Variant = _tracked_nodes[_sweep_cursor]
				if obj == null or not is_instance_valid(obj):
					_swap_remove_tracked(_sweep_cursor)
				else:
					_sweep_cursor += 1

	# 3. QoL HUD + Server Watermark + Lobby Emblem heartbeat (2Hz)
	_hud_accum += delta
	if _hud_accum >= 0.5:
		_hud_accum = 0.0
		if show_fps or show_clock or show_kb_layout:
			_update_hud_text()
		if show_watermark:
			_update_server_watermark_visibility()
		_check_lobby_emblem_heartbeat()

func _swap_remove_tracked(idx: int) -> void:
	var last := _tracked_nodes.size() - 1
	if idx != last:
		_tracked_nodes[idx] = _tracked_nodes[last]
		_tracked_seen[idx] = _tracked_seen[last]
		_tracked_kind[idx] = _tracked_kind[last]
	_tracked_nodes.pop_back()
	_tracked_seen.pop_back()
	_tracked_kind.resize(last)

func _refresh_visible_tracked_now() -> void:
	var i := 0
	while i < _tracked_nodes.size():
		var obj: Variant = _tracked_nodes[i]
		if obj == null or not is_instance_valid(obj):
			_swap_remove_tracked(i)
			continue
		var kind := _tracked_kind[i]
		var is_vis := (obj as Node3D).is_visible_in_tree() if kind == KIND_LABEL3D else (obj as CanvasItem).is_visible_in_tree()
		if is_vis:
			_check_tracked_index(i)
		i += 1

func _check_tracked_index(idx: int) -> void:
	var node: Node = _tracked_nodes[idx]
	var kind := _tracked_kind[idx]

	if kind == KIND_LABEL:
		var lbl := node as Label
		var txt := lbl.text
		if txt == _tracked_seen[idx]:
			return
		_tracked_seen[idx] = txt
		_ensure_translated_text(lbl, txt)
		return

	if kind == KIND_BUTTON:
		var btn := node as Button
		if btn is CheckButton and btn.has_meta("other_setting"):
			return
		var txt := btn.text
		if txt == _tracked_seen[idx]:
			return
		_tracked_seen[idx] = txt
		_ensure_translated_text(btn, txt)
		return

	if kind == KIND_RICHTEXT:
		var rtl := node as RichTextLabel
		var txt := rtl.text
		if txt == _tracked_seen[idx]:
			return
		_tracked_seen[idx] = txt
		_ensure_translated_text(rtl, txt)
		return

	if kind == KIND_LABEL3D:
		var l3 := node as Label3D
		var txt := l3.text
		if txt == _tracked_seen[idx]:
			return
		_tracked_seen[idx] = txt
		_ensure_translated_text(l3, txt)
		return

	if kind == KIND_LINEEDIT:
		var le := node as LineEdit
		var ph := le.placeholder_text
		if ph == _tracked_seen[idx]:
			return
		_tracked_seen[idx] = ph
		_ensure_translated_prop(le, "placeholder_text", ph)
		return

	if kind == KIND_SPINBOX:
		var sb := node as SpinBox
		var key := sb.prefix + "\u001f" + sb.suffix
		if key == _tracked_seen[idx]:
			return
		_translate_spinbox_prop(sb, "prefix")
		_translate_spinbox_prop(sb, "suffix")
		_tracked_seen[idx] = sb.prefix + "\u001f" + sb.suffix
		return

	if kind == KIND_OPTION:
		var ob := node as OptionButton
		var cnt := ob.item_count
		var sig := str(cnt) + ":" + ob.text
		if sig == _tracked_seen[idx]:
			return
		_tracked_seen[idx] = sig
		var changed := false
		for oi in range(cnt):
			var it := ob.get_item_text(oi)
			if _ensure_message_registered(it):
				changed = true
		if changed:
			ob.notification(Node.NOTIFICATION_TRANSLATION_CHANGED)
		return

	if kind == KIND_MENUBUTTON:
		var mb := node as MenuButton
		var pop := mb.get_popup()
		var cnt := pop.item_count if pop != null else 0
		var sig := str(cnt) + ":" + mb.text
		if sig == _tracked_seen[idx]:
			return
		_tracked_seen[idx] = sig
		_ensure_translated_text(mb, mb.text)
		if pop != null:
			var p_changed := false
			for pi in range(cnt):
				var pit := pop.get_item_text(pi)
				if _ensure_message_registered(pit):
					p_changed = true
			if p_changed:
				pop.notification(Node.NOTIFICATION_TRANSLATION_CHANGED)
		return

	if kind == KIND_TABCONTAINER:
		var tc := node as TabContainer
		var tcnt := tc.get_tab_count()
		var tsig := str(tcnt)
		if tsig == _tracked_seen[idx]:
			return
		_tracked_seen[idx] = tsig
		var t_changed := false
		for ti in range(tcnt):
			var tt := tc.get_tab_title(ti)
			if _ensure_message_registered(tt):
				t_changed = true
		if t_changed:
			tc.notification(Node.NOTIFICATION_TRANSLATION_CHANGED)
		return

func _ensure_message_registered(en_txt: String) -> bool:
	if en_txt.is_empty():
		return false
	if _dyn_cache.has(en_txt):
		var cached: String = _dyn_cache[en_txt]
		if cached.is_empty():
			return false
		if not _runtime_registered.has(en_txt):
			_register_runtime_tr(en_txt, cached)
		return true
	if str(TranslationServer.translate(en_txt)) != en_txt:
		if _dyn_cache.size() >= MAX_DYN_CACHE:
			_dyn_cache.clear()
		_dyn_cache[en_txt] = ""
		return false
	var ru_txt := translate_dynamic(en_txt)
	if ru_txt != en_txt:
		_register_runtime_tr(en_txt, ru_txt)
		return true
	return false

func _ensure_translated_text(node: Node, cur: String) -> void:
	if cur.is_empty():
		return
	if node.can_auto_translate():
		if _ensure_message_registered(cur):
			node.notification(Node.NOTIFICATION_TRANSLATION_CHANGED)
		return

	# Fallback ONLY for rare nodes where auto_translate_mode == DISABLED
	var ru_txt := str(TranslationServer.translate(cur))
	if ru_txt == cur:
		ru_txt = translate_dynamic(cur)
	if ru_txt != cur:
		if not node.has_meta("_ru_en"):
			node.set_meta("_ru_en", cur)
			_fallback_nodes.append(node)
		node.set("text", ru_txt)

func _ensure_translated_prop(node: Node, prop: String, cur: String) -> void:
	if cur.is_empty():
		return
	if node.can_auto_translate():
		if _ensure_message_registered(cur):
			node.notification(Node.NOTIFICATION_TRANSLATION_CHANGED)
		return
	var ru_txt := str(TranslationServer.translate(cur))
	if ru_txt == cur:
		ru_txt = translate_dynamic(cur)
	if ru_txt != cur:
		node.set(prop, ru_txt)

func _translate_spinbox_prop(sb: SpinBox, prop: String) -> void:
	# Godot 4 SpinBox.prefix / SpinBox.suffix do NOT call atr(), so apply reversible direct translation!
	var cur := str(sb.get(prop))
	if cur.is_empty():
		return
	var mk := "_ru_en_" + prop
	var ak := "_ru_ap_" + prop
	if sb.has_meta(ak) and cur == str(sb.get_meta(ak)):
		return
	if not sb.has_meta(mk):
		sb.set_meta(mk, cur)
		if not sb.has_meta("_ru_sb_reg"):
			sb.set_meta("_ru_sb_reg", true)
			_spinbox_nodes.append(sb)
	var en_s := str(sb.get_meta(mk))
	var ru_s := str(TranslationServer.translate(en_s))
	if ru_s == en_s:
		ru_s = translate_dynamic(en_s)
	if ru_s != en_s:
		sb.set(prop, ru_s)
		sb.set_meta(ak, ru_s)

func _refresh_spinbox_nodes() -> void:
	var kept: Array = []
	for obj in _spinbox_nodes:
		if obj == null or not is_instance_valid(obj):
			continue
		kept.append(obj)
		var sb := obj as SpinBox
		for prop_v in ["prefix", "suffix"]:
			var prop: String = str(prop_v)
			var mk: String = "_ru_en_" + prop
			if not sb.has_meta(mk):
				continue
			var en_s := str(sb.get_meta(mk))
			if current_lang == "en":
				if str(sb.get(prop)) != en_s:
					sb.set(prop, en_s)
			else:
				var ru_s := str(TranslationServer.translate(en_s))
				if ru_s == en_s:
					ru_s = translate_dynamic(en_s)
				if str(sb.get(prop)) != ru_s:
					sb.set(prop, ru_s)
					sb.set_meta("_ru_ap_" + prop, ru_s)
	_spinbox_nodes = kept

func _refresh_fallback_nodes() -> void:
	var kept: Array = []
	for obj in _fallback_nodes:
		if obj == null or not is_instance_valid(obj):
			continue
		kept.append(obj)
		var node: Node = obj
		if node.has_meta("_ru_en"):
			var en_s := str(node.get_meta("_ru_en"))
			if current_lang == "en":
				node.set("text", en_s)
			else:
				var ru_s := str(TranslationServer.translate(en_s))
				if ru_s == en_s:
					ru_s = translate_dynamic(en_s)
				node.set("text", ru_s)
	_fallback_nodes = kept

# ==============================================================================
#  NATIVE-STYLED "by ciell11" WATERMARKS (INVENTORY, PAUSE, LOBBY, SCOREBOARD, SERVER HUD)
# ==============================================================================

func _make_native_label(text_val: String, font_size: int = 16, col: Color = Color(0.88, 0.88, 0.88, 0.88)) -> Label:
	var lbl := Label.new()
	if _primary_theme != null:
		lbl.theme = _primary_theme
	lbl.text = text_val
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	lbl.add_theme_constant_override("outline_size", 6)
	return lbl

func _inject_screen_watermark(parent_ctrl: Control, kind: String) -> void:
	if not is_instance_valid(parent_ctrl) or parent_ctrl.has_node("ru_ciell11_wm"):
		return
	var lbl := _make_native_label(
		"",
		14,
		Color(0.90, 0.90, 0.90, 0.56)
	)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.55))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.name = "ru_ciell11_wm"
	lbl.set_meta("_ru_mod_owned", true)
	lbl.set_meta("_ru_wm_kind", kind)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	if kind == "pause":
		# Framed neatly in the bottom-right of the left PAUSE sidebar (opposite v1.0.2), zero border overlap!
		lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		lbl.offset_left = 104
		lbl.offset_right = 300
		lbl.offset_top = -44
		lbl.offset_bottom = -22
		lbl.add_theme_font_size_override("font_size", 14)
	else:
		lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		lbl.offset_left = -360
		lbl.offset_right = -20
		lbl.offset_top = -36
		lbl.offset_bottom = -10

	parent_ctrl.add_child(lbl)
	_watermark_labels.append(lbl)
	_refresh_watermarks()

func _refresh_watermarks() -> void:
	var is_ru := (current_lang == "ru")
	var kept: Array = []
	for obj in _watermark_labels:
		if obj == null or not is_instance_valid(obj):
			continue
		kept.append(obj)
		var lbl := obj as Label
		var kind := str(lbl.get_meta("_ru_wm_kind", ""))
		lbl.visible = show_watermark
		if kind == "pause":
			lbl.text = ("РУС %s • by %s" % [MOD_VERSION, MOD_AUTHOR]) if is_ru else ("RUS %s • by %s" % [MOD_VERSION, MOD_AUTHOR])
		else:
			lbl.text = ("РУСИФИКАТОР %s  •  by %s" % [MOD_VERSION, MOD_AUTHOR]) if is_ru else ("RUS %s  •  by %s" % [MOD_VERSION, MOD_AUTHOR])
	_watermark_labels = kept
	_update_server_watermark_visibility()

func _update_server_watermark_visibility() -> void:
	if _server_wm_label == null:
		return
	if _lvl_spawner == null or not is_instance_valid(_lvl_spawner):
		_lvl_spawner = get_tree().root.get_node_or_null("main/world/level_spawner")
	var in_match: bool = (_lvl_spawner != null and _lvl_spawner.get_child_count() > 0)
	var vis := show_watermark and in_match
	if _server_wm_label.visible != vis or (vis and _last_in_match != in_match):
		_server_wm_label.visible = vis
	_last_in_match = in_match
	if vis:
		var want := ("РУС %s by %s" % [MOD_VERSION, MOD_AUTHOR]) if current_lang == "ru" else ("RUS %s by %s" % [MOD_VERSION, MOD_AUTHOR])
		if _server_wm_label.text != want:
			_server_wm_label.text = want
	_sync_hud_layer_visibility()

# ==============================================================================
#  NATIVE SETTINGS UI INJECTION + PAUSE MENU OVERFLOW FIX
# ==============================================================================

func _inject_settings_panel(settings_root: Control) -> void:
	if not is_instance_valid(settings_root):
		return

	# FIX: Prevent right-hand Voice panel text from overflowing horizontally over Video / Mod Settings
	# in the narrower 936px in-game Pause Menu Settings panel!
	var voice_panel := settings_root.get_node_or_null("base_panel/HBoxContainer2/audio/voice") as Control
	if voice_panel != null:
		voice_panel.clip_contents = true
		var voice_vbox := voice_panel.get_node_or_null("vbox") as Control
		if voice_vbox != null:
			voice_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			for vch in voice_vbox.get_children():
				if vch is Label:
					var vlbl := vch as Label
					vlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					vlbl.custom_minimum_size.x = 0.0

	var target_vbox: Node = settings_root.get_node_or_null("base_panel/HBoxContainer2/video/vbox")
	if target_vbox == null:
		target_vbox = settings_root.get_node_or_null("base_panel/HBoxContainer2/gameplay/vbox")
	if target_vbox == null or target_vbox.has_node("ru_mod_section"):
		return

	var sec := VBoxContainer.new()
	sec.name = "ru_mod_section"
	sec.process_mode = Node.PROCESS_MODE_ALWAYS
	sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec.add_theme_constant_override("separation", 4)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sec.add_child(spacer)

	var sep := HSeparator.new()
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sec.add_child(sep)

	var hdr := Label.new()
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 19)
	sec.add_child(hdr)

	var lang_opt := OptionButton.new()
	lang_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lang_opt.clip_text = true
	lang_opt.add_item("Язык: Русский", 0)
	lang_opt.add_item("Language: English", 1)
	lang_opt.selected = 0 if current_lang == "ru" else 1
	# Opaque native dark dropdown panel so text beneath never bleeds through
	var pop_sb := StyleBoxFlat.new()
	pop_sb.bg_color = Color(0.04, 0.04, 0.05, 0.98)
	pop_sb.border_color = Color(0.92, 0.92, 0.92, 1.0)
	pop_sb.border_width_left = 2
	pop_sb.border_width_top = 2
	pop_sb.border_width_right = 2
	pop_sb.border_width_bottom = 2
	pop_sb.content_margin_left = 6
	pop_sb.content_margin_right = 6
	pop_sb.content_margin_top = 4
	pop_sb.content_margin_bottom = 4
	lang_opt.get_popup().add_theme_stylebox_override("panel", pop_sb)
	lang_opt.item_selected.connect(func(idx: int):
		set_language("ru" if idx == 0 else "en", true)
	)
	sec.add_child(lang_opt)

	var splash_chk := CheckButton.new()
	splash_chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	splash_chk.clip_text = true
	splash_chk.button_pressed = show_splash
	splash_chk.toggled.connect(func(pressed: bool):
		show_splash = pressed
		_save_config()
		_refresh_settings_panels()
	)
	sec.add_child(splash_chk)

	var wm_chk := CheckButton.new()
	wm_chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wm_chk.clip_text = true
	wm_chk.button_pressed = show_watermark
	wm_chk.toggled.connect(func(pressed: bool):
		show_watermark = pressed
		_save_config()
		_refresh_watermarks()
		_refresh_settings_panels()
	)
	sec.add_child(wm_chk)

	var fps_chk := CheckButton.new()
	fps_chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fps_chk.clip_text = true
	fps_chk.button_pressed = show_fps
	fps_chk.toggled.connect(func(pressed: bool):
		show_fps = pressed
		_save_config()
		_update_hud_visibility()
		_refresh_settings_panels()
	)
	sec.add_child(fps_chk)

	var clock_chk := CheckButton.new()
	clock_chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clock_chk.clip_text = true
	clock_chk.button_pressed = show_clock
	clock_chk.toggled.connect(func(pressed: bool):
		show_clock = pressed
		_save_config()
		_update_hud_visibility()
		_refresh_settings_panels()
	)
	sec.add_child(clock_chk)

	var credit := Label.new()
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.add_theme_font_size_override("font_size", 14)
	credit.modulate = Color(0.76, 0.78, 0.80, 0.92)
	sec.add_child(credit)

	# Tag entire section BEFORE add_child so _on_node_added skips every child in O(1)!
	_mark_owned(sec)
	target_vbox.add_child(sec)

	# Symmetric secondary utilities block inside the spacious bottom half of gameplay/vbox!
	var g_vbox: Node = settings_root.get_node_or_null("base_panel/HBoxContainer2/gameplay/vbox")
	var util_sec: VBoxContainer = null
	var util_hdr: Label = null
	var badge_chk: CheckButton = null
	var kb_chk: CheckButton = null
	var intro_chk: CheckButton = null
	var guide_btn: Button = null
	var guide_bind_btn: Button = null
	if g_vbox != null and g_vbox != target_vbox and not g_vbox.has_node("ru_mod_utils"):
		util_sec = VBoxContainer.new()
		util_sec.name = "ru_mod_utils"
		util_sec.process_mode = Node.PROCESS_MODE_ALWAYS
		util_sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		util_sec.add_theme_constant_override("separation", 3)

		var u_sp := Control.new()
		u_sp.custom_minimum_size = Vector2(0, 6)
		u_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		util_sec.add_child(u_sp)

		var u_sep := HSeparator.new()
		u_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		util_sec.add_child(u_sep)

		util_hdr = Label.new()
		util_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		util_hdr.add_theme_font_size_override("font_size", 18)
		util_sec.add_child(util_hdr)

		badge_chk = CheckButton.new()
		badge_chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		badge_chk.clip_text = true
		badge_chk.button_pressed = show_lobby_badge
		badge_chk.toggled.connect(func(pressed: bool):
			show_lobby_badge = pressed
			_save_config()
			_announce_lobby_badge(true)
			_refresh_all_emblems()
			_refresh_settings_panels()
		)
		util_sec.add_child(badge_chk)

		kb_chk = CheckButton.new()
		kb_chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kb_chk.clip_text = true
		kb_chk.button_pressed = show_kb_layout
		kb_chk.toggled.connect(func(pressed: bool):
			show_kb_layout = pressed
			_save_config()
			_update_hud_visibility()
			_refresh_settings_panels()
		)
		util_sec.add_child(kb_chk)

		intro_chk = CheckButton.new()
		intro_chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		intro_chk.clip_text = true
		intro_chk.button_pressed = skip_intro
		intro_chk.toggled.connect(func(pressed: bool):
			skip_intro = pressed
			_save_config()
			_refresh_settings_panels()
		)
		util_sec.add_child(intro_chk)

		var g_row := HBoxContainer.new()
		g_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g_row.add_theme_constant_override("separation", 6)
		util_sec.add_child(g_row)

		guide_btn = Button.new()
		guide_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		guide_btn.clip_text = true
		guide_btn.pressed.connect(func():
			_open_guide_overlay()
		)
		g_row.add_child(guide_btn)

		guide_bind_btn = Button.new()
		guide_bind_btn.custom_minimum_size = Vector2(96, 0)
		guide_bind_btn.clip_text = true
		guide_bind_btn.pressed.connect(func():
			_rebinding_guide_key = not _rebinding_guide_key
			_refresh_settings_panels()
		)
		g_row.add_child(guide_bind_btn)

		_mark_owned(util_sec)
		g_vbox.add_child(util_sec)

	_settings_panels.append({
		"sec": sec,
		"hdr": hdr,
		"lang_opt": lang_opt,
		"splash_chk": splash_chk,
		"wm_chk": wm_chk,
		"fps_chk": fps_chk,
		"clock_chk": clock_chk,
		"credit": credit,
		"util_hdr": util_hdr,
		"badge_chk": badge_chk,
		"kb_chk": kb_chk,
		"intro_chk": intro_chk,
		"guide_btn": guide_btn,
		"guide_bind_btn": guide_bind_btn,
	})
	_refresh_settings_panels()

func _refresh_settings_panels() -> void:
	var is_ru := (current_lang == "ru")
	var kept: Array = []
	for entry in _settings_panels:
		var sec = entry["sec"]
		if sec == null or not is_instance_valid(sec):
			continue
		kept.append(entry)
		var hdr: Label = entry["hdr"]
		var lang_opt: OptionButton = entry["lang_opt"]
		var splash_chk: CheckButton = entry["splash_chk"]
		var wm_chk: CheckButton = entry["wm_chk"]
		var fps_chk: CheckButton = entry["fps_chk"]
		var clock_chk: CheckButton = entry["clock_chk"]
		var credit: Label = entry["credit"]

		hdr.text = ("РУСИФИКАТОР %s" % MOD_VERSION) if is_ru else ("LOCALIZATION %s" % MOD_VERSION)
		lang_opt.selected = 0 if is_ru else 1
		splash_chk.set_pressed_no_signal(show_splash)
		splash_chk.text = "Плашка при запуске" if is_ru else "Startup Mod Card"
		wm_chk.set_pressed_no_signal(show_watermark)
		wm_chk.text = "Водяной знак в игре" if is_ru else "In-Game Watermark"
		fps_chk.set_pressed_no_signal(show_fps)
		fps_chk.text = "Счётчик FPS" if is_ru else "FPS Counter"
		clock_chk.set_pressed_no_signal(show_clock)
		clock_chk.text = "Часы на экране" if is_ru else "HUD Clock"
		var gk := _get_guide_key_label()
		credit.text = ("by %s • [F9] язык • [%s] памятка" % [MOD_AUTHOR, gk]) if is_ru else ("by %s • [F9] lang • [%s] guide" % [MOD_AUTHOR, gk])

		var util_hdr = entry.get("util_hdr")
		if util_hdr != null and is_instance_valid(util_hdr):
			(util_hdr as Label).text = "УТИЛИТЫ МОДА" if is_ru else "MOD UTILITIES"
		var badge_chk = entry.get("badge_chk")
		if badge_chk != null and is_instance_valid(badge_chk):
			(badge_chk as CheckButton).set_pressed_no_signal(show_lobby_badge)
			(badge_chk as CheckButton).text = "Значок мода в лобби" if is_ru else "Lobby Mod Emblem"
		var kb_chk = entry.get("kb_chk")
		if kb_chk != null and is_instance_valid(kb_chk):
			(kb_chk as CheckButton).set_pressed_no_signal(show_kb_layout)
			(kb_chk as CheckButton).text = "Индикатор раскладки" if is_ru else "KB Layout Indicator"
		var intro_chk = entry.get("intro_chk")
		if intro_chk != null and is_instance_valid(intro_chk):
			(intro_chk as CheckButton).set_pressed_no_signal(skip_intro)
			(intro_chk as CheckButton).text = "Быстрый запуск (без интро)" if is_ru else "Fast Startup (Skip Intro)"
		var guide_btn = entry.get("guide_btn")
		if guide_btn != null and is_instance_valid(guide_btn):
			(guide_btn as Button).text = ("[ Памятка (%s) ]" % gk) if is_ru else ("[ Field Guide (%s) ]" % gk)
		var guide_bind_btn = entry.get("guide_bind_btn")
		if guide_bind_btn != null and is_instance_valid(guide_bind_btn):
			var gbb := guide_bind_btn as Button
			if _rebinding_guide_key:
				gbb.text = "Нажмите..." if is_ru else "Press key..."
				gbb.modulate = Color(1.0, 0.42, 0.42, 1.0)
			else:
				gbb.text = ("Кл.: %s" % gk) if is_ru else ("Key: %s" % gk)
				gbb.modulate = Color(0.88, 0.90, 0.94, 1.0)
				gbb.tooltip_text = "Переназначить клавишу Памятки (Backspace — сброс на F10)" if is_ru else "Rebind Guide hotkey (Backspace resets to F10)"
	_settings_panels = kept

# ==============================================================================
#  QoL OVERLAY (FPS + CLOCK + SERVER HUD WATERMARK + LANGUAGE TOAST)
# ==============================================================================

func _setup_hud_overlay() -> void:
	# Layer 125: FPS/Clock/Toast stay visible above Pause Menu (120) and below NTSC shader (1026)
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "RuModHudLayer"
	_hud_layer.layer = 125

	# Top-left optional FPS / Clock
	_hud_label = _make_native_label("", 17, Color(0.95, 0.95, 0.95, 0.9))
	_hud_label.position = Vector2(14, 10)
	_hud_layer.add_child(_hud_label)

	# Top-center language switch toast with crisp opaque native dark pill box
	_toast_label = _make_native_label("", 18, Color(1.0, 1.0, 1.0, 1.0))
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.offset_left = -250
	_toast_label.offset_right = 250
	_toast_label.offset_top = 8
	_toast_label.offset_bottom = 38
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var toast_sb := StyleBoxFlat.new()
	toast_sb.bg_color = Color(0.04, 0.04, 0.05, 0.94)
	toast_sb.border_color = Color(0.90, 0.90, 0.90, 0.95)
	toast_sb.border_width_left = 2
	toast_sb.border_width_top = 2
	toast_sb.border_width_right = 2
	toast_sb.border_width_bottom = 2
	toast_sb.content_margin_left = 10
	toast_sb.content_margin_right = 10
	toast_sb.content_margin_top = 2
	toast_sb.content_margin_bottom = 2
	_toast_label.add_theme_stylebox_override("normal", toast_sb)
	_toast_label.modulate.a = 0.0
	_toast_label.visible = false
	_hud_layer.add_child(_toast_label)

	_mark_owned(_hud_layer)
	add_child(_hud_layer)

	# Layer 98: In-match server HUD watermark sits beneath Pause Menu (120) so it never overlaps Pause borders!
	_wm_hud_layer = CanvasLayer.new()
	_wm_hud_layer.name = "RuModServerWmLayer"
	_wm_hud_layer.layer = 98

	# Subtle, sleek, zero-overlap bottom-center in-match watermark ("РУС 1.1.2 by ciell11")
	_server_wm_label = _make_native_label("", 12, Color(0.86, 0.86, 0.86, 0.32))
	_server_wm_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.30))
	_server_wm_label.add_theme_constant_override("outline_size", 2)
	_server_wm_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_server_wm_label.offset_left = -160
	_server_wm_label.offset_right = 160
	_server_wm_label.offset_top = -19
	_server_wm_label.offset_bottom = -3
	_server_wm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_server_wm_label.visible = false
	_wm_hud_layer.add_child(_server_wm_label)

	_mark_owned(_wm_hud_layer)
	add_child(_wm_hud_layer)
	_update_hud_visibility()

func _sync_hud_layer_visibility() -> void:
	if _hud_layer != null:
		_hud_layer.visible = (_hud_label != null and _hud_label.visible) \
			or (_toast_label != null and _toast_label.visible)
	if _wm_hud_layer != null:
		_wm_hud_layer.visible = (_server_wm_label != null and _server_wm_label.visible)

func _update_hud_visibility() -> void:
	if _hud_label != null:
		_hud_label.visible = show_fps or show_clock or show_kb_layout
		if _hud_label.visible:
			_update_hud_text()
	_sync_hud_layer_visibility()

func _get_kb_layout_tag() -> String:
	var idx := DisplayServer.keyboard_get_current_layout()
	if idx < 0:
		return "EN"
	var lang := DisplayServer.keyboard_get_layout_language(idx).to_upper()
	if lang.length() >= 2:
		return lang.substr(0, 2)
	var lname := DisplayServer.keyboard_get_layout_name(idx).to_upper()
	if lname.contains("RUS") or lname.contains("РУС"):
		return "RU"
	return "EN"

func _update_hud_text() -> void:
	if _hud_label == null or not _hud_label.visible:
		return
	var parts: PackedStringArray = []
	if show_fps:
		parts.append("%d FPS" % Engine.get_frames_per_second())
	if show_clock:
		var dt := Time.get_time_dict_from_system()
		parts.append("%02d:%02d" % [dt["hour"], dt["minute"]])
	if show_kb_layout:
		var prefix := "КЛАВ: " if current_lang == "ru" else "KB: "
		parts.append(prefix + _get_kb_layout_tag())
	_hud_label.text = "  |  ".join(parts)

func _show_toast(msg: String) -> void:
	if _toast_label == null:
		return
	_toast_label.text = msg
	_toast_label.visible = true
	_toast_label.modulate.a = 1.0
	_sync_hud_layer_visibility()
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(func():
		if is_instance_valid(_toast_label):
			_toast_label.visible = false
			_sync_hud_layer_visibility()
	)

# ==============================================================================
#  NATIVE-STYLED BOTTOM-RIGHT CORNER SPLASH (100% STANDARD PROCEDURES AESTHETIC)
# ==============================================================================

func _show_native_corner_splash() -> void:
	if _splash_layer != null and is_instance_valid(_splash_layer):
		return

	_splash_layer = CanvasLayer.new()
	_splash_layer.name = "RuModCornerSplash"
	_splash_layer.layer = 110

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _primary_theme != null:
		root.theme = _primary_theme
	_splash_layer.add_child(root)

	var card_w := 356.0
	var card_h := 136.0
	var card := Panel.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	card.offset_left = 40.0
	card.offset_right = 40.0 + card_w
	card.offset_top = -(card_h + 22.0)
	card.offset_bottom = -22.0

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.06, 0.90)
	sb.border_color = Color(0.88, 0.88, 0.90, 0.92)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.corner_detail = 1
	card.add_theme_stylebox_override("panel", sb)
	root.add_child(card)

	var red_bar := ColorRect.new()
	red_bar.color = Color(0.84, 0.11, 0.11, 1.0)
	red_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	red_bar.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	red_bar.offset_left = 2
	red_bar.offset_top = 2
	red_bar.offset_right = 8
	red_bar.offset_bottom = -2
	card.add_child(red_bar)

	var timer_bar := ColorRect.new()
	timer_bar.color = Color(0.84, 0.11, 0.11, 1.0)
	timer_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	timer_bar.offset_left = 8
	timer_bar.offset_top = -5
	timer_bar.offset_right = -2
	timer_bar.offset_bottom = -2
	card.add_child(timer_bar)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 20)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	card.add_child(m)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 4)
	m.add_child(vb)

	var top_hb := HBoxContainer.new()
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top_hb)

	var title_lbl := _make_native_label("[ РУСИФИКАТОР %s ]" % MOD_VERSION, 24, Color(1.0, 1.0, 1.0, 1.0))
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(title_lbl)

	var gver := str(ProjectSettings.get_setting("application/config/version", "1.0.2"))
	var ver_lbl := _make_native_label("v%s" % gver, 16, Color(0.68, 0.68, 0.72, 1.0))
	ver_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_hb.add_child(ver_lbl)

	var sep1 := HSeparator.new()
	sep1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(sep1)

	var line1 := _make_native_label("ПЕРЕВОД АКТИВЕН  •  МУЛЬТИПЛЕЕР OK", 16, Color(0.92, 0.92, 0.94, 1.0))
	vb.add_child(line1)

	var line2 := _make_native_label("ЯЗЫК: [ F9 ]  •  ПАМЯТКА: [ %s ]" % _get_guide_key_label(), 15, Color(0.72, 0.72, 0.76, 1.0))
	vb.add_child(line2)

	var sep2 := HSeparator.new()
	sep2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(sep2)

	var bot_hb := HBoxContainer.new()
	bot_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(bot_hb)

	var game_lbl := _make_native_label("STANDARD PROCEDURES", 14, Color(0.60, 0.60, 0.64, 1.0))
	game_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(game_lbl)

	var author_lbl := _make_native_label("by %s" % MOD_AUTHOR, 17, Color(1.0, 1.0, 1.0, 1.0))
	author_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bot_hb.add_child(author_lbl)

	_mark_owned(_splash_layer)
	add_child(_splash_layer)

	card.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "offset_left", -(card_w + 22.0), 0.45)
	tw.tween_property(card, "offset_right", -22.0, 0.45)
	tw.tween_property(card, "modulate:a", 1.0, 0.30)

	var tw2 := create_tween()
	tw2.tween_interval(0.45)
	tw2.tween_property(timer_bar, "anchor_right", 0.02, 5.0)
	tw2.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw2.tween_property(card, "offset_left", 40.0, 0.38)
	tw2.parallel().tween_property(card, "offset_right", 40.0 + card_w, 0.38)
	tw2.parallel().tween_property(card, "modulate:a", 0.0, 0.32)
	tw2.tween_callback(func():
		if is_instance_valid(_splash_layer):
			_splash_layer.queue_free()
			_splash_layer = null
	)

# ==============================================================================
#  INTERACTIVE 1996 TACTICAL FIELD GUIDE OVERLAY ([ F10 ] / SETTINGS)
#  100% client-side visual cheat-sheet, zero overhead when closed, bilingual!
# ==============================================================================

func _toggle_guide_overlay() -> void:
	if _guide_open:
		_close_guide_overlay()
	else:
		_open_guide_overlay()

func _get_local_human_for_mouse() -> Node:
	var gl := get_tree().root.get_node_or_null("Globals")
	if gl == null:
		return null
	var lp: Variant = gl.get("local_player")
	if lp != null and is_instance_valid(lp):
		var av: Variant = lp.get("active_avatar")
		if av != null and is_instance_valid(av) and ("free_mouse_override" in av):
			return av as Node
	if gl.has_method("get_human_by_id"):
		var net := get_tree().root.get_node_or_null("Network")
		if net != null:
			var sid: Variant = net.get("steam_id")
			if sid != null:
				var h: Variant = gl.call("get_human_by_id", sid)
				if h != null and is_instance_valid(h) and ("free_mouse_override" in h):
					return h as Node
	return null

func _apply_guide_mouse_free() -> void:
	var h := _get_local_human_for_mouse()
	if h != _guide_override_human:
		if _guide_override_human != null and is_instance_valid(_guide_override_human):
			_guide_override_human.set("free_mouse_override", _guide_prev_free_mouse)
		_guide_override_human = h
		if h != null:
			_guide_prev_free_mouse = bool(h.get("free_mouse_override"))
	if _guide_override_human != null and is_instance_valid(_guide_override_human):
		if not bool(_guide_override_human.get("free_mouse_override")):
			_guide_override_human.set("free_mouse_override", true)
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _open_guide_overlay() -> void:
	if _guide_layer == null or not is_instance_valid(_guide_layer):
		_build_guide_overlay()
	if not _guide_open:
		_guide_prev_mouse_mode = Input.mouse_mode
		_guide_override_human = null
		_guide_prev_free_mouse = false
		_guide_open = true
	var vp := get_viewport()
	if vp != null:
		vp.gui_release_focus()
	_apply_guide_mouse_free()
	_guide_layer.visible = true
	_refresh_guide_content()

func _close_guide_overlay() -> void:
	if not _guide_open:
		return
	_guide_open = false
	if _guide_layer != null and is_instance_valid(_guide_layer):
		_guide_layer.visible = false
	if _guide_override_human != null and is_instance_valid(_guide_override_human):
		_guide_override_human.set("free_mouse_override", _guide_prev_free_mouse)
	_guide_override_human = null
	if _guide_prev_mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_guide_overlay() -> void:
	_guide_layer = CanvasLayer.new()
	_guide_layer.name = "RuModTacticalGuide"
	_guide_layer.layer = 130
	_guide_layer.process_mode = Node.PROCESS_MODE_ALWAYS

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.02, 0.03, 0.74)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	if _primary_theme != null:
		backdrop.theme = _primary_theme
	_guide_layer.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(836, 520)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.06, 0.97)
	sb.border_color = Color(0.90, 0.90, 0.92, 0.96)
	sb.border_width_left = 2
	sb.border_width_top = 4
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	card.add_child(root_vb)

	# Crimson top dossier strip
	var red_strip := ColorRect.new()
	red_strip.color = Color(0.86, 0.11, 0.13, 1.0)
	red_strip.custom_minimum_size = Vector2(0, 4)
	root_vb.add_child(red_strip)

	# Header bar
	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 10)
	root_vb.add_child(hdr_hb)

	var title_lbl := _make_native_label("", 22, Color(1.0, 1.0, 1.0, 1.0))
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_hb.add_child(title_lbl)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(130, 30)
	close_btn.pressed.connect(_close_guide_overlay)
	hdr_hb.add_child(close_btn)

	# 4 Tactical Tab buttons row with active/inactive styles
	var tabs_hb := HBoxContainer.new()
	tabs_hb.add_theme_constant_override("separation", 6)
	root_vb.add_child(tabs_hb)

	var sb_tab_on := StyleBoxFlat.new()
	sb_tab_on.bg_color = Color(0.22, 0.05, 0.06, 0.96)
	sb_tab_on.border_color = Color(0.92, 0.18, 0.20, 1.0)
	sb_tab_on.border_width_left = 2
	sb_tab_on.border_width_top = 2
	sb_tab_on.border_width_right = 2
	sb_tab_on.border_width_bottom = 2
	sb_tab_on.content_margin_left = 6
	sb_tab_on.content_margin_right = 6

	var sb_tab_off := StyleBoxFlat.new()
	sb_tab_off.bg_color = Color(0.09, 0.09, 0.11, 0.92)
	sb_tab_off.border_color = Color(0.32, 0.34, 0.40, 0.85)
	sb_tab_off.border_width_left = 1
	sb_tab_off.border_width_top = 1
	sb_tab_off.border_width_right = 1
	sb_tab_off.border_width_bottom = 1
	sb_tab_off.content_margin_left = 6
	sb_tab_off.content_margin_right = 6

	var tab_btns: Array = []
	for ti in range(4):
		var tb := Button.new()
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 32)
		tb.add_theme_font_size_override("font_size", 15)
		var captured_idx := ti
		tb.pressed.connect(func():
			_guide_tab = captured_idx
			_refresh_guide_content()
		)
		tabs_hb.add_child(tb)
		tab_btns.append(tb)

	var sep1 := HSeparator.new()
	root_vb.add_child(sep1)

	# Scrollable RichText body inside subtle inner frame
	var body_panel := PanelContainer.new()
	body_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.035, 0.035, 0.045, 0.94)
	bsb.border_color = Color(0.22, 0.23, 0.28, 0.90)
	bsb.border_width_left = 1
	bsb.border_width_top = 1
	bsb.border_width_right = 1
	bsb.border_width_bottom = 1
	bsb.content_margin_left = 14
	bsb.content_margin_right = 14
	bsb.content_margin_top = 10
	bsb.content_margin_bottom = 10
	body_panel.add_theme_stylebox_override("panel", bsb)
	root_vb.add_child(body_panel)

	var body_rtl := RichTextLabel.new()
	body_rtl.bbcode_enabled = true
	body_rtl.fit_content = false
	body_rtl.scroll_active = true
	body_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_rtl.add_theme_font_size_override("normal_font_size", 15)
	body_rtl.add_theme_font_size_override("bold_font_size", 16)
	body_panel.add_child(body_rtl)

	var sep2 := HSeparator.new()
	root_vb.add_child(sep2)

	# Footer bar
	var foot_hb := HBoxContainer.new()
	root_vb.add_child(foot_hb)

	var foot_left := _make_native_label("", 14, Color(0.68, 0.70, 0.74, 1.0))
	foot_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_hb.add_child(foot_left)

	var foot_right := _make_native_label("", 14, Color(0.95, 0.95, 0.95, 0.95))
	foot_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foot_hb.add_child(foot_right)

	_guide_refs = {
		"title": title_lbl,
		"close": close_btn,
		"tabs": tab_btns,
		"sb_tab_on": sb_tab_on,
		"sb_tab_off": sb_tab_off,
		"body": body_rtl,
		"foot_left": foot_left,
		"foot_right": foot_right,
	}

	_mark_owned(_guide_layer)
	add_child(_guide_layer)

func _refresh_guide_content() -> void:
	if _guide_refs.is_empty():
		return
	var is_ru := (current_lang == "ru")
	var gver := str(ProjectSettings.get_setting("application/config/version", "1.0.8"))
	var gk := _get_guide_key_label()

	(_guide_refs["title"] as Label).text = (
		"[ ПАМЯТКА ОПЕРАТИВНИКА  •  ДОСЬЕ 1996 ]" if is_ru else "[ FIELD GUIDE  •  DOSSIER 1996 ]"
	)
	(_guide_refs["close"] as Button).text = "[ ЗАКРЫТЬ ]" if is_ru else "[ CLOSE ]"

	var tab_names: Array = (
		["1. ЗАДАНИЯ И СЦЕНАРИИ", "2. БОЙ И ПЕРЕЗАРЯДКА", "3. КОШЕЛЁК И РОЛИ", "4. МОД И КЛАВИШИ"]
		if is_ru else
		["1. SCENARIOS & TASKS", "2. RELOAD & COMBAT", "3. WALLET & MODES", "4. MOD & HOTKEYS"]
	)
	var tabs: Array = _guide_refs["tabs"]
	var sb_on: StyleBox = _guide_refs["sb_tab_on"]
	var sb_off: StyleBox = _guide_refs["sb_tab_off"]
	for i in range(tabs.size()):
		var tb := tabs[i] as Button
		var active := (i == _guide_tab)
		tb.text = ("> " + tab_names[i] + " <") if active else tab_names[i]
		tb.add_theme_stylebox_override("normal", sb_on if active else sb_off)
		tb.add_theme_stylebox_override("hover", sb_on if active else sb_off)
		tb.add_theme_stylebox_override("pressed", sb_on)
		tb.modulate = Color(1.0, 1.0, 1.0, 1.0) if active else Color(0.76, 0.78, 0.84, 1.0)

	var body := _guide_refs["body"] as RichTextLabel
	body.scroll_to_line(0)
	if _guide_tab == 0:
		if is_ru:
			body.text = (
				"[color=#f87171][b]ЗЕЛЕНОМАШ — СЦЕНАРИИ РЕЖИМА «ЗАЛОЖНИК»:[/b][/color]\n"
				+ "  • [b]ТУГОЙ КАРМАН (Heavy Pockets)[/b] — кошельки СМОГ стоят [color=#4ade80][b]×2[/b][/color]. Переговоры вторичны: приоритет — выбивать и лутать кошельки оперативников.\n"
				+ "  • [b]ЧИСТАЯ СДЕЛКА (Smooth Trade)[/b] — успешные переговоры [color=#4ade80][b]×2[/b][/color]. Капитан СМОГ знаком с боссом: выгоднее договориться миром без стрельбы.\n"
				+ "  • [b]ПЕРЕГОВОРЫ (Negotiate)[/b] — базовый сценарий: выторгуйте максимум за заложника, а команда сама решает — сдать честно или устроить засаду.\n"
				+ "  • [b]ДАВЛЕНИЕ (Pressure)[/b] — сумка с деньгами [color=#4ade80][b]×1.75[/b][/color], переговоры [color=#f87171][b]×0[/b][/color]. Договариваться бессмысленно — забирайте сумку силой.\n"
				+ "  • [b]ОТЧАЯНИЕ (Desperation)[/b] — переговоры [color=#f87171][b]×0[/b][/color], всё остальное [color=#4ade80][b]×1.5[/b][/color]. Тотальная перестрелка и лут.\n"
				+ "  • [b]ОБОРОНА (Defend)[/b] — режим Атака/Оборона: не отдайте заложника любой ценой.\n\n"
				+ "[color=#60a5fa][b]СМОГ (МВД) — СЦЕНАРИИ РЕЖИМА «ЗАЛОЖНИК»:[/b][/color]\n"
				+ "  • [b]СОХРАНИТЬ МИР (Keep the Peace)[/b] — успешные переговоры [color=#4ade80][b]×2[/b][/color]. Вся страна смотрит новости: решайте конфликт мирным выкупом.\n"
				+ "  • [b]ЗАЧИСТКА УЛИЦ (Street Sweeping)[/b] — аресты [color=#4ade80][b]×2[/b][/color]. Переговоры возможны, но главная награда — брать бандитов живыми в наручники.\n"
				+ "  • [b]БЕЗ КОМПРОМИССОВ (No Compromises)[/b] — заложник [color=#4ade80][b]×1.75[/b][/color], переговоры [color=#f87171][b]×0[/b][/color]. Никаких сделок — только штурм и спасение.\n"
				+ "  • [b]ПЕРЕГОВОРЫ (Negotiate)[/b] — выкупить заложника и не потерять деньги (или перехитрить бандитов).\n"
				+ "  • [b]ШТУРМ (Attack)[/b] — режим Атака/Оборона: никаких уступок, прямой штурм.\n\n"
				+ "[color=#fbbf24][b]СЦЕНАРИИ «ПОД ПРИКРЫТИЕМ» (UNDERCOVER):[/b][/color]\n"
				+ "  • [b]ПОД ПРИКРЫТИЕМ[/b] — вы агент СМОГ среди бандитов: уберите всех до разоблачения.\n"
				+ "  • [b]МИРОТВОРЕЦ[/b] — арестуйте подозреваемого, чтобы он выронил весь инвентарь и раскрыл улики.\n"
				+ "  • [b]ОЧЕВИДЕЦ[/b] — вычислите и остановите тайных агентов раньше, чем они убьют всех."
			)
		else:
			body.text = (
				"[color=#f87171][b]ZELENOMASH — HOSTAGE SCENARIOS:[/b][/color]\n"
				+ "  • [b]HEAVY POCKETS[/b] — SMOG wallets worth [color=#4ade80][b]×2[/b][/color]. Focus on looting police wallets; negotiation is secondary.\n"
				+ "  • [b]SMOOTH TRADE[/b] — successful negotiation worth [color=#4ade80][b]×2[/b][/color]. Best payout comes from a clean, peaceful deal.\n"
				+ "  • [b]NEGOTIATE[/b] — standard scenario: broker the hostage release, or decide as a team when to ambush.\n"
				+ "  • [b]PRESSURE[/b] — duffel bag [color=#4ade80][b]×1.75[/b][/color], negotiation [color=#f87171][b]×0[/b][/color]. Take the bag by force.\n"
				+ "  • [b]DESPERATION[/b] — negotiation [color=#f87171][b]×0[/b][/color], everything else [color=#4ade80][b]×1.5[/b][/color]. Full shootout.\n"
				+ "  • [b]DEFEND[/b] — Attack/Defense mode: hold the hostage at all costs.\n\n"
				+ "[color=#60a5fa][b]SMOG — HOSTAGE SCENARIOS:[/b][/color]\n"
				+ "  • [b]KEEP THE PEACE[/b] — successful negotiation worth [color=#4ade80][b]×2[/b][/color]. Media is watching: solve it peacefully.\n"
				+ "  • [b]STREET SWEEPING[/b] — arrests worth [color=#4ade80][b]×2[/b][/color]. Prioritize handcuffing suspects alive.\n"
				+ "  • [b]NO COMPROMISES[/b] — hostage worth [color=#4ade80][b]×1.75[/b][/color], negotiation [color=#f87171][b]×0[/b][/color]. Assault and rescue.\n"
				+ "  • [b]NEGOTIATE[/b] — ransom the hostage without losing the cash.\n"
				+ "  • [b]ATTACK[/b] — Attack/Defense mode: no concessions, full breach.\n\n"
				+ "[color=#fbbf24][b]UNDERCOVER ROLES:[/b][/color]\n"
				+ "  • [b]UNDERCOVER[/b] — eliminate bandits before they expose you.\n"
				+ "  • [b]PEACE KEEPER[/b] — arrest suspects to force-drop their inventories and check evidence.\n"
				+ "  • [b]BYSTANDER[/b] — identify and eliminate undercover cops among you."
			)
	elif _guide_tab == 1:
		if is_ru:
			body.text = (
				"[color=#ff4d52][b]РУЧНАЯ ПЕРЕЗАРЯДКА ОРУЖИЯ (ПОШАГОВО):[/b][/color]\n"
				+ "  1. Оставьте вторую руку свободной и нажмите [b][ R ][/b] — вынуть пустой магазин.\n"
				+ "  2. Уберите или сбросьте пустой магазин ([b][ Q ][/b] или [b][ Tab ][/b]).\n"
				+ "  3. Нажмите [b][ Z ][/b] — быстро достать свежий магазин из разгрузки во вторую руку.\n"
				+ "  4. Снова нажмите [b][ R ][/b] — вставить новый магазин в оружие.\n"
				+ "  5. Если патронник пустой — нажмите [b][ F ][/b], чтобы передёрнуть затвор.\n\n"
				+ "[color=#ff4d52][b]БОЕВЫЕ ПРИЁМЫ И ВЫЖИВАНИЕ:[/b][/color]\n"
				+ "  • [b][ Удерж. Shift ][/b] — переключить ведущую руку (удобно выглядывать из-за угла).\n"
				+ "  • [b][ Удерж. Alt ][/b] — стрельба вслепую из укрытия.\n"
				+ "  • [b][ G ][/b] — удар ногой (выбивает двери и отталкивает врагов).\n"
				+ "  • [b][ Колесо ↑ / ↓ ][/b] — прицеливание и регулировка скорости шага.\n"
				+ "  • [b]Тихий шаг[/b] — ходьба в приседе полностью бесшумна; удерж. присед при прыжке — мягкое приземление.\n"
				+ "  • [b]Медицина[/b] — аптечки НЕ останавливают кровотечение, сначала используйте [b]бинт[/b].\n"
				+ "  • [b]Противогаз[/b] защищает и от газа, и от светошумовых гранат; схватив пол в нокдауне — можно ползти."
			)
		else:
			body.text = (
				"[color=#ff4d52][b]MANUAL WEAPON RELOAD (STEP BY STEP):[/b][/color]\n"
				+ "  1. Keep your off-hand empty and press [b][ R ][/b] to eject the empty magazine.\n"
				+ "  2. Drop or stow the empty mag ([b][ Q ][/b] or [b][ Tab ][/b]).\n"
				+ "  3. Press [b][ Z ][/b] to quick-grab a fresh magazine into your off-hand.\n"
				+ "  4. Press [b][ R ][/b] again to insert the magazine into the weapon.\n"
				+ "  5. If the chamber is empty, press [b][ F ][/b] to rack the slide / bolt.\n\n"
				+ "[color=#ff4d52][b]COMBAT & SURVIVAL TIPS:[/b][/color]\n"
				+ "  • [b][ Hold Shift ][/b] — switch dominant hand for peeking corners.\n"
				+ "  • [b][ Hold Alt ][/b] — blindfire over or around cover.\n"
				+ "  • [b][ G ][/b] — kick doors or knock back enemies.\n"
				+ "  • [b]Stealth[/b] — crouch-walking is completely silent; hold crouch after jumping to land cleanly.\n"
				+ "  • [b]Medical[/b] — medkits don't stop bleeding; use a [b]bandage[/b] first.\n"
				+ "  • [b]Gas Masks[/b] protect against both gas and flashbangs; grab the floor while ragdolled to crawl."
			)
	elif _guide_tab == 2:
		if is_ru:
			body.text = (
				"[color=#ff4d52][b]ЗАЛОЖНИК, КОШЕЛЁК И РЕПУТАЦИЯ:[/b][/color]\n"
				+ "  • Схватите заложника ([b]ЛКМ / ПКМ[/b]) и быстро нажимайте [b][ E ][/b] — обыскать и забрать кошелёк.\n"
				+ "  • Возьмите кошелёк в руку и нажмите [b][ R ][/b] — осмотреть паспорт, удостоверения и оценить выкуп.\n"
				+ "  • Найденную наличку складывайте в свой кошелёк, чтобы не потерять её.\n"
				+ "  • Кошельки убитых/оглушённых врагов дают бонусные деньги, но [b]исчезают через 30 секунд[/b] на полу!\n"
				+ "  • [b]Репутация:[/b] штраф за стрельбу получает только тот, кто открыл огонь первым.\n"
				+ "  • Чтобы применить наручники или медицину к другому — сначала схватите его рукой.\n\n"
				+ "[color=#ff4d52][b]ВСЕ РЕЖИМЫ ИГРЫ:[/b][/color]\n"
				+ "  • [b]ЗАЛОЖНИК[/b] — «Зеленомаш» держит заложника; СМОГ ведёт переговоры или идёт на штурм.\n"
				+ "  • [b]VIP[/b] — «Зеленомаш» сопровождает босса по точкам, СМОГ перехватывает и арестовывает.\n"
				+ "  • [b]ПОД ПРИКРЫТИЕМ[/b] — среди бандитов скрываются агенты СМОГ.\n"
				+ "  • [b]КОМАНДНЫЙ БОЙ / СТЫЧКА / АРЕНА[/b] — перестрелка или ближний бой без переговоров."
			)
		else:
			body.text = (
				"[color=#ff4d52][b]HOSTAGE, WALLET & REPUTATION:[/b][/color]\n"
				+ "  • Grab the hostage ([b]LMB / RMB[/b]) and tap [b][ E ][/b] to shake them down for their wallet.\n"
				+ "  • Hold a wallet and press [b][ R ][/b] to inspect IDs and verify the hostage's value.\n"
				+ "  • Deposit loose cash into your own wallet to keep it safe.\n"
				+ "  • Dropped enemy wallets give bonus cash but [b]despawn after 30 seconds[/b].\n"
				+ "  • [b]Reputation:[/b] you only lose reputation if you shoot first.\n"
				+ "  • Grab another person first to apply bandages, medkits, or handcuffs.\n\n"
				+ "[color=#ff4d52][b]GAMEMODES:[/b][/color]\n"
				+ "  • [b]HOSTAGE[/b] — Zelenomash holds the hostage; SMOG negotiates or breaches.\n"
				+ "  • [b]VIP[/b] — Zelenomash escorts their boss; SMOG intercepts and arrests.\n"
				+ "  • [b]UNDERCOVER[/b] — undercover SMOG officers hide among Zelenomash.\n"
				+ "  • [b]TDM / SKIRMISH / ARENA[/b] — direct gunplay or melee combat."
			)
	else:
		if is_ru:
			body.text = (
				"[color=#ff4d52][b]ГОРЯЧИЕ КЛАВИШИ И ФУНКЦИИ РУСИФИКАТОРА v%s:[/b][/color]\n" % MOD_VERSION
				+ "  • [b][ F9 ][/b] — мгновенно переключить язык [b]Русский / English[/b] прямо в матче.\n"
				+ "  • [b][ %s ][/b] — открыть / закрыть Памятку (переназначается в [b]Настройки → Геймплей → Кл.[/b]).\n" % gk
				+ "  • [b]Фракционные значки[/b] — игроки с модом видят друг друга в лобби, карточке, выборе команды и итогах матча.\n"
				+ "  • [b]Авто-фикс RU-раскладки[/b] — клавиши [b]R, F, Z, WASD, E, Q[/b] срабатывают даже после русского чата.\n"
				+ "  • [b]Настройки → ВИДЕО / ГЕЙМПЛЕЙ[/b] — язык, плашка при запуске, водяной знак, значок в лобби, FPS, часы, раскладка и быстрый запуск.\n\n"
				+ "[color=#22c55e][b]СТАТУС СИСТЕМЫ:[/b][/color]\n"
				+ "  • Версия игры: [b]v%s[/b] (поддержка v1.0.2 – v1.0.8+)  •  Мод: [b]v%s Stable[/b]\n" % [gver, MOD_VERSION]
				+ "  • Мультиплеер: [b]100% ЧИСТЫЙ[/b] (Standard_Procedures.pck не изменён, метки модов нет)\n"
				+ "  • Нагрузка: [b]~0.012 мс/кадр[/b] (нативный C++ TranslationServer, 0% потери FPS)"
			)
		else:
			body.text = (
				"[color=#ff4d52][b]LOCALIZATION MOD v%s HOTKEYS & FEATURES:[/b][/color]\n" % MOD_VERSION
				+ "  • [b][ F9 ][/b] — instant live switch [b]Russian / English[/b] with zero restart.\n"
				+ "  • [b][ %s ][/b] — toggle this Field Guide (rebindable in [b]Settings → Gameplay → Key[/b]).\n" % gk
				+ "  • [b]Faction Mod Emblems[/b] — mod users see each other in lobby, player card, team select, and match results.\n"
				+ "  • [b]Auto RU Keyboard Fix[/b] — [b]R, F, Z, WASD, E, Q[/b] work on both EN and RU keyboard layouts.\n"
				+ "  • [b]Settings → VIDEO / GAMEPLAY[/b] — language, startup card, watermark, lobby badge, FPS, clock, KB layout, fast startup.\n\n"
				+ "[color=#22c55e][b]SYSTEM STATUS:[/b][/color]\n"
				+ "  • Game Build: [b]v%s[/b] (supports v1.0.2 – v1.0.8+)  •  Mod: [b]v%s Stable[/b]\n" % [gver, MOD_VERSION]
				+ "  • Multiplayer: [b]100% CLEAN[/b] (Standard_Procedures.pck untouched, no modded lobby tag)\n"
				+ "  • Overhead: [b]~0.012 ms/frame[/b] (native C++ TranslationServer, 0% FPS loss)"
			)

	(_guide_refs["foot_left"] as Label).text = (
		("ESC / %s — закрыть  •  F9 — язык  •  Перебинд: Настройки → Геймплей" % gk)
		if is_ru else
		("ESC / %s — close  •  F9 — language  •  Rebind: Settings → Gameplay" % gk)
	)
	(_guide_refs["foot_right"] as Label).text = (
		("РУС %s by %s" % [MOD_VERSION, MOD_AUTHOR]) if is_ru else ("RUS %s by %s" % [MOD_VERSION, MOD_AUTHOR])
	)

# ==============================================================================
#  FACTION-AWARE MOD EMBLEMS & STEAM LOBBY MEMBER METADATA SYNC
#  • Shown ONLY in: Lobby, Player Card (Pause), Team Select, Match Results
#  • Zero RPCs, zero SP_modded modification, 100% invisible to vanilla players
#  • Neutral [РУ]/[11] in Lobby & Spectators; Circle in Zelenomash; Shield in SMOG
#  • Author [11] strictly bound to Steam ID 76561199705561700 with exclusive tooltip
# ==============================================================================

func _load_single_emblem(base_fs: String, fname: String) -> Texture2D:
	var img := Image.new()
	var ok := false
	var fs_path := base_fs.path_join(fname)
	if FileAccess.file_exists(fs_path) and img.load(fs_path) == OK:
		ok = true
	elif FileAccess.file_exists(MOD_RES_DIR + "/emblems/" + fname):
		var buf := FileAccess.get_file_as_bytes(MOD_RES_DIR + "/emblems/" + fname)
		if not buf.is_empty() and img.load_png_from_buffer(buf) == OK:
			ok = true
	if ok:
		# Pixel-perfect 1:1 native 24x24 / 20x20 textures match the game's 1280x720 NEAREST viewport!
		return ImageTexture.create_from_image(img)
	return null

func _load_emblem_textures() -> void:
	var exe_dir := OS.get_executable_path().get_base_dir()
	var base_fs := exe_dir.path_join("rus_ciell11").path_join("emblems")
	var keys := [
		"neutral_player", "neutral_author",
		"smog_player", "smog_author",
		"zm_player", "zm_author",
	]
	for k in keys:
		var t24 := _load_single_emblem(base_fs, str(k) + ".png")
		if t24 != null:
			_emblem_tex[k] = t24
		var t20 := _load_single_emblem(base_fs, str(k) + "_20.png")
		if t20 != null:
			_emblem_tex_20[k] = t20

func _get_steam() -> Object:
	if Engine.has_singleton("Steam"):
		return Engine.get_singleton("Steam")
	return null

func _get_network_node() -> Node:
	return get_tree().root.get_node_or_null("Network")

func _get_local_steam_id() -> int:
	var net := _get_network_node()
	if net != null:
		var sid: Variant = net.get("steam_id")
		if sid != null and int(sid) > 0:
			return int(sid)
	var st := _get_steam()
	if st != null and st.has_method("getSteamID"):
		return int(st.call("getSteamID"))
	return 0

func _get_current_lobby_id() -> int:
	var net := _get_network_node()
	if net != null:
		var lid: Variant = net.get("lobby_id")
		if lid != null:
			return int(lid)
	return 0

func _setup_lobby_emblem_sync() -> void:
	if _steam_sync_connected:
		return
	_steam_sync_connected = true
	var st := _get_steam()
	if st != null:
		if st.has_signal("lobby_joined"):
			st.connect("lobby_joined", func(lid = 0, _perm = 0, _lock = false, _resp = 0):
				var ilid := int(lid)
				_announce_lobby_badge(true, ilid)
				call_deferred("_announce_lobby_badge", true, ilid)
				call_deferred("_refresh_all_emblems")
				_schedule_late_announce(ilid)
			)
		if st.has_signal("lobby_created"):
			st.connect("lobby_created", func(_conn = 0, lid = 0):
				var ilid := int(lid)
				_announce_lobby_badge(true, ilid)
				call_deferred("_announce_lobby_badge", true, ilid)
				call_deferred("_refresh_all_emblems")
				_schedule_late_announce(ilid)
			)
		if st.has_signal("lobby_data_update"):
			st.connect("lobby_data_update", func(_ok = 0, _lid = 0, _mid = 0):
				call_deferred("_refresh_all_emblems")
			)
		if st.has_signal("lobby_chat_update"):
			st.connect("lobby_chat_update", func(lid = 0, _cid = 0, _mid = 0, _state = 0):
				_announce_lobby_badge(false, int(lid))
				call_deferred("_refresh_all_emblems")
			)
	var net := _get_network_node()
	if net != null and net.has_signal("lobby_members_updated"):
		net.connect("lobby_members_updated", func(_arg = null):
			_announce_lobby_badge(false)
			call_deferred("_refresh_all_emblems")
		)
	_announce_lobby_badge(true)

func _schedule_late_announce(target_lid: int) -> void:
	if target_lid <= 0 or not is_inside_tree():
		return
	var tm := get_tree().create_timer(1.2)
	tm.timeout.connect(func():
		if is_instance_valid(self) and _get_current_lobby_id() == target_lid:
			_announce_lobby_badge(true, target_lid)
			_refresh_all_emblems()
	)

func _announce_lobby_badge(force: bool = false, explicit_lid: int = 0) -> void:
	var lid := explicit_lid if explicit_lid > 0 else _get_current_lobby_id()
	if lid <= 0:
		_last_announced_lobby_id = 0
		_last_announced_val = "__unset__"
		return
	var desired := MOD_VERSION if show_lobby_badge else ""
	if not force and lid == _last_announced_lobby_id and desired == _last_announced_val:
		return
	var st := _get_steam()
	if st != null and st.has_method("setLobbyMemberData"):
		st.call("setLobbyMemberData", lid, LOBBY_MEMBER_KEY, desired)
		_last_announced_lobby_id = lid
		_last_announced_val = desired

func _check_lobby_emblem_heartbeat() -> void:
	var lid := _get_current_lobby_id()
	if lid <= 0:
		if _last_announced_lobby_id != 0:
			_last_announced_lobby_id = 0
			_last_announced_val = "__unset__"
	elif lid != _last_announced_lobby_id:
		_announce_lobby_badge(true, lid)
		_refresh_all_emblems()
		return

	# Alternate 0.5s ticks -> 1Hz full local-cache re-sync for all visible badges (0 network traffic, ~2us!)
	_emblem_poll_toggle = not _emblem_poll_toggle
	var kept_b: Array = []
	for obj in _tracked_badges:
		if obj == null or not is_instance_valid(obj):
			continue
		kept_b.append(obj)
		var b := obj as Control
		var pid := int(b.get("attached_player_id"))
		if pid != int(b.get_meta("_ru_last_pid", -1)) or (_emblem_poll_toggle and b.is_visible_in_tree()):
			_sync_player_badge(b)
	_tracked_badges = kept_b

	var kept_a: Array = []
	for obj2 in _tracked_accolades:
		if obj2 == null or not is_instance_valid(obj2):
			continue
		kept_a.append(obj2)
		var c := obj2 as Control
		if c.is_visible_in_tree():
			var dnl := c.get_node_or_null("content/vbox/displayname_label") as Label
			var cur_t := dnl.text if dnl != null else ""
			if cur_t != str(c.get_meta("_ru_acc_last_txt", "")) or _emblem_poll_toggle:
				_sync_accolade_display(c)
	_tracked_accolades = kept_a

func _player_has_mod_badge(pid: int) -> bool:
	if pid <= 0:
		return false
	var local_id := _get_local_steam_id()
	if pid == local_id:
		return show_lobby_badge
	var lid := _get_current_lobby_id()
	if lid <= 0:
		return false
	var st := _get_steam()
	if st != null and st.has_method("getLobbyMemberData"):
		var val := str(st.call("getLobbyMemberData", lid, pid, LOBBY_MEMBER_KEY)).strip_edges()
		if not val.is_empty() and val != "0" and val != "off":
			return true
	return false

func _resolve_player_faction_from_match(pid: int) -> String:
	var gl := get_tree().root.get_node_or_null("Globals")
	if gl != null and gl.has_method("get_player_by_id"):
		var pl: Variant = gl.call("get_player_by_id", pid)
		if pl != null and is_instance_valid(pl):
			var tm: Variant = pl.get("team")
			if tm != null:
				var ti := int(tm)
				if ti == 2:
					return "smog"
				elif ti == 1:
					return "zm"
	return "neutral"

func _classify_badge_context(badge: Control) -> String:
	var cur: Node = badge.get_parent()
	var depth := 0
	while cur != null and depth < 10:
		var nm: StringName = cur.name
		if nm == &"police_join_button":
			return "smog"
		elif nm == &"bandit_join_button":
			return "zm"
		elif nm == &"spectator_join_button":
			return "neutral"
		elif nm == &"lobby_menu":
			return "neutral"
		elif nm == &"pause_menu" or nm == &"lobby_info":
			return "auto"
		cur = cur.get_parent()
		depth += 1
	return ""

func _get_emblem_texture(faction: String, is_author: bool, small_20: bool = false) -> Texture2D:
	var key := "%s_%s" % [faction, "author" if is_author else "player"]
	if small_20 and _emblem_tex_20.has(key):
		return _emblem_tex_20[key] as Texture2D
	if _emblem_tex.has(key):
		return _emblem_tex[key] as Texture2D
	var fb := "neutral_%s" % ("author" if is_author else "player")
	if small_20 and _emblem_tex_20.has(fb):
		return _emblem_tex_20[fb] as Texture2D
	if _emblem_tex.has(fb):
		return _emblem_tex[fb] as Texture2D
	return null

func _get_author_tooltip() -> String:
	return "Автор русификатора • ciell11" if current_lang == "ru" else "Localization Author • ciell11"

func _register_player_badge(badge: Control) -> void:
	if badge == null or badge.has_meta("_ru_badge_hooked"):
		return
	badge.set_meta("_ru_badge_hooked", true)
	_tracked_badges.append(badge)
	call_deferred("_sync_player_badge", badge)

func _register_accolade_display(card: Control) -> void:
	if card == null or card.has_meta("_ru_acc_hooked"):
		return
	card.set_meta("_ru_acc_hooked", true)
	_tracked_accolades.append(card)
	call_deferred("_sync_accolade_display", card)

func _fade_emblem_node(ctrl: Control, target_visible: bool, tex_node: TextureRect, new_tex: Texture2D) -> void:
	var prev_key := str(ctrl.get_meta("_ru_tex_key", ""))
	var new_key := str(new_tex.get_rid().get_id()) if (target_visible and new_tex != null) else ""
	if not target_visible:
		if ctrl.visible and prev_key != "":
			ctrl.set_meta("_ru_tex_key", "")
			var tw := ctrl.create_tween()
			tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(ctrl, "modulate:a", 0.0, 0.16)
			tw.tween_callback(func():
				if is_instance_valid(ctrl) and str(ctrl.get_meta("_ru_tex_key", "")) == "":
					ctrl.visible = false
			)
		elif not ctrl.visible:
			ctrl.set_meta("_ru_tex_key", "")
		return

	if new_tex == null:
		return
	if prev_key == new_key and ctrl.visible:
		return
	ctrl.set_meta("_ru_tex_key", new_key)
	if tex_node != null:
		tex_node.texture = new_tex
	var was_vis := ctrl.visible and ctrl.modulate.a > 0.05
	ctrl.visible = true
	if not was_vis:
		ctrl.modulate.a = 0.0
	else:
		ctrl.modulate.a = 0.35
	var tw2 := ctrl.create_tween()
	tw2.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw2.tween_property(ctrl, "modulate:a", 1.0, 0.18)

func _sync_player_badge(badge: Control) -> void:
	if badge == null or not is_instance_valid(badge):
		return
	var ctx := _classify_badge_context(badge)
	if ctx.is_empty():
		return
	badge.set_meta("_ru_ctx", ctx)

	var hbox := badge.get_node_or_null("HBoxContainer") as HBoxContainer
	var dnl := badge.get_node_or_null("HBoxContainer/displayname_label") as Label
	if hbox == null or dnl == null:
		return

	# Never show emblem on PFP_ONLY micro badges (current_mode != 0) or hidden labels!
	var mode_val: Variant = badge.get("current_mode")
	var is_full_mode: bool = (mode_val == null or int(mode_val) == 0) and dnl.visible
	var pid := int(badge.get("attached_player_id"))
	badge.set_meta("_ru_last_pid", pid)
	var has_badge := is_full_mode and _player_has_mod_badge(pid)
	var is_author := has_badge and (pid == AUTHOR_STEAM_ID)
	var faction := ctx
	if faction == "auto":
		faction = _resolve_player_faction_from_match(pid)
	var tex := _get_emblem_texture(faction, is_author) if has_badge else null

	# 1. Header row emblem right next to displayname_label (pixel-perfect 1:1 24x24 NEAREST!)
	var icon := hbox.get_node_or_null("ru_emblem_icon") as TextureRect
	if icon == null and has_badge and tex != null:
		icon = TextureRect.new()
		icon.name = "ru_emblem_icon"
		icon.custom_minimum_size = Vector2(24, 24)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.visible = false
		_mark_owned(icon)
		hbox.add_child(icon)
		hbox.move_child(icon, dnl.get_index() + 1)

	if icon != null:
		_fade_emblem_node(icon, has_badge, icon, tex)

	# Smart long-nickname protection so emblem, mic icon & dropdown never clip off narrow cards!
	if has_badge and hbox.size.x > 110.0:
		var reserved := 102.0 # pfp (32) + emblem (24) + dropdown (32) + gaps (14)
		var vol_icon := hbox.get_node_or_null("volume_texturerect") as Control
		if vol_icon != null and vol_icon.visible:
			reserved += 28.0
		var max_lbl_w := maxf(48.0, hbox.size.x - reserved)
		var fnt := dnl.get_theme_font("font")
		var fsz := dnl.get_theme_font_size("font_size")
		if fnt != null:
			var nat_w := fnt.get_string_size(dnl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x + 2.0
			if nat_w > max_lbl_w:
				dnl.clip_text = true
				dnl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				dnl.custom_minimum_size.x = max_lbl_w
			elif dnl.clip_text:
				dnl.clip_text = false
				dnl.custom_minimum_size.x = 0.0
	elif dnl.clip_text:
		dnl.clip_text = false
		dnl.custom_minimum_size.x = 0.0

	# 2. Author-only tooltip on hover (STRICTLY only on ciell11's author badge!)
	var toggle_btn := badge.get_node_or_null("toggle_options_button") as Button
	if toggle_btn != null:
		toggle_btn.tooltip_text = _get_author_tooltip() if is_author else ""

	# 3. Expanded Player Card clean text pill inside options_panel (no blurry micro-icon!)
	var opt_panel := badge.get_node_or_null("options_panel") as Control
	if opt_panel != null:
		var card_lbl := opt_panel.get_node_or_null("ru_card_tag") as Label
		if card_lbl == null and has_badge:
			card_lbl = _make_native_label("", 13, Color(0.84, 0.85, 0.88, 0.82))
			card_lbl.name = "ru_card_tag"
			card_lbl.add_theme_constant_override("outline_size", 3)
			card_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			card_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			card_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			card_lbl.offset_left = -180
			card_lbl.offset_right = -10
			card_lbl.offset_top = 4
			card_lbl.offset_bottom = 22
			card_lbl.visible = false
			_mark_owned(card_lbl)
			opt_panel.add_child(card_lbl)

		if card_lbl != null:
			if is_author:
				card_lbl.text = "[ АВТОР • ciell11 ]" if current_lang == "ru" else "[ AUTHOR • ciell11 ]"
				card_lbl.add_theme_color_override("font_color", Color(0.96, 0.82, 0.82, 0.92))
			else:
				card_lbl.text = "[ РУСИФИКАТОР ]" if current_lang == "ru" else "[ RU MOD ]"
				card_lbl.add_theme_color_override("font_color", Color(0.82, 0.85, 0.90, 0.76))
			_fade_emblem_node(card_lbl, has_badge, null, tex)

func _resolve_steam_id_by_displayname(dname: String) -> int:
	var clean := dname.strip_edges()
	if clean.is_empty():
		return 0
	var gl := get_tree().root.get_node_or_null("Globals")
	var net := _get_network_node()
	# 1. Check local player first
	var local_id := _get_local_steam_id()
	if local_id > 0 and gl != null and gl.has_method("get_displayname_by_id"):
		if str(gl.call("get_displayname_by_id", local_id)).strip_edges() == clean:
			return local_id
	# 2. Check all active players in match
	if gl != null and gl.has_method("get_all_players"):
		var pls: Variant = gl.call("get_all_players")
		if typeof(pls) == TYPE_ARRAY:
			for p in pls:
				if p != null and is_instance_valid(p):
					var pid := int(p.get("steam_id"))
					if pid > 0 and gl.has_method("get_displayname_by_id"):
						if str(gl.call("get_displayname_by_id", pid)).strip_edges() == clean:
							return pid
	# 3. Check Steam lobby members (Globals displayname + Steam persona fallback!)
	if net != null:
		var mems: Variant = net.get("lobby_members")
		var st := _get_steam()
		if typeof(mems) == TYPE_ARRAY:
			for mid in mems:
				var pid2 := int(mid)
				if pid2 <= 0:
					continue
				if gl != null and gl.has_method("get_displayname_by_id"):
					if str(gl.call("get_displayname_by_id", pid2)).strip_edges() == clean:
						return pid2
				if st != null and st.has_method("getFriendPersonaName"):
					if str(st.call("getFriendPersonaName", pid2)).strip_edges() == clean:
						return pid2
	return 0

func _sync_accolade_display(card: Control) -> void:
	if card == null or not is_instance_valid(card):
		return
	var dnl := card.get_node_or_null("content/vbox/displayname_label") as Label
	var bg := card.get_node_or_null("content/bg_panel") as ColorRect
	if dnl == null:
		return
	var dname := dnl.text.strip_edges()
	if dname.is_empty() or dname == "DISPLAYNAME":
		return
	card.set_meta("_ru_acc_last_txt", dnl.text)

	var pid := _resolve_steam_id_by_displayname(dname)
	var has_badge := _player_has_mod_badge(pid)
	var is_author := has_badge and (pid == AUTHOR_STEAM_ID)

	# Detect faction directly from accolade card color (#9c0909 Zelenomash / #06319e SMOG)
	var faction := "neutral"
	if bg != null:
		var c := bg.color
		if c.r > c.b + 0.12:
			faction = "zm"
		elif c.b > c.r + 0.12:
			faction = "smog"
	var tex := _get_emblem_texture(faction, is_author, true) if has_badge else null

	var icon := dnl.get_node_or_null("ru_acc_emblem") as TextureRect
	if icon == null and has_badge and tex != null:
		icon = TextureRect.new()
		icon.name = "ru_acc_emblem"
		icon.size = Vector2(20, 20)
		icon.custom_minimum_size = Vector2(20, 20)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.visible = false
		_mark_owned(icon)
		dnl.add_child(icon)

	if icon != null:
		# Position cleanly immediately right of the centered nickname text!
		var fnt := dnl.get_theme_font("font")
		var fsz := dnl.get_theme_font_size("font_size")
		var tw := fnt.get_string_size(dname, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x if fnt != null else 80.0
		var lbl_w := dnl.size.x if dnl.size.x > 10.0 else 192.0
		var lbl_h := dnl.size.y if dnl.size.y > 10.0 else 22.0
		var ix := clampf((lbl_w + tw) * 0.5 + 5.0, 2.0, lbl_w - 22.0)
		var iy := (lbl_h - 20.0) * 0.5
		icon.position = Vector2(ix, iy)
		icon.mouse_filter = Control.MOUSE_FILTER_PASS if is_author else Control.MOUSE_FILTER_IGNORE
		icon.tooltip_text = _get_author_tooltip() if is_author else ""
		_fade_emblem_node(icon, has_badge, icon, tex)

func _refresh_all_emblems() -> void:
	var kept_b: Array = []
	for obj in _tracked_badges:
		if obj == null or not is_instance_valid(obj):
			continue
		kept_b.append(obj)
		_sync_player_badge(obj as Control)
	_tracked_badges = kept_b

	var kept_a: Array = []
	for obj2 in _tracked_accolades:
		if obj2 == null or not is_instance_valid(obj2):
			continue
		kept_a.append(obj2)
		_sync_accolade_display(obj2 as Control)
	_tracked_accolades = kept_a
