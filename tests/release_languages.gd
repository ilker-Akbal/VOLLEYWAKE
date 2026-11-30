extends SceneTree

const MAIN := preload("res://scenes/game/main.tscn")
var game: OrbitGame
var view: SubViewport
var failed: Array[String] = []
var seen: Dictionary = {}
var calls := 0
var output := ProjectSettings.globalize_path("res://build/release/1.0.0-build14/qa/languages")

func _initialize() -> void: call_deferred("exercise")

func check(ok: bool, reason: String) -> void:
	calls += 1
	if not ok and not failed.has(reason): failed.append(reason)

func screen(lang: String, name_: String, node: Node) -> void:
	await process_frame
	await process_frame
	var count := 0
	for control: Node in node.find_children("*","Control",true,false):
		var c := control as Control
		if not c.is_visible_in_tree() or not (c is Label or c is Button): continue
		var text := str(c.get("text"))
		if text.is_empty(): continue
		count += 1
		check(not ("_" in text and not " " in text),name_+" untranslated "+text)
		if c is Label and c.autowrap_mode != TextServer.AUTOWRAP_OFF:
			check(c.get_line_count() <= c.get_visible_line_count(),lang+"/"+name_+" clips "+text)
		if c is Label and text==game.tr("guest_backup_hint"):
			check(c.autowrap_mode!=TextServer.AUTOWRAP_OFF and c.size.x<=833,lang+" backup help extends beyond the card")
		if c is Button:
			var font := c.get_theme_font("font")
			var points := c.get_theme_font_size("font_size")
			for line: String in text.split("\n"):
				check(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x <= c.size.x+2,lang+"/"+name_+" button "+text)
	seen[lang+"/"+name_] = count
	if "--images" in OS.get_cmdline_user_args() and name_ in ["menu","settings","store","restore","map","loadout","appearance","upgrades","defense","account_options","backup","battle"]:
		await RenderingServer.frame_post_draw
		check(view.get_texture().get_image().save_png(output+"/"+lang+"-"+name_+".png")==OK,"save "+name_)

func exercise() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	for raw: String in ["tr","tr-TR","TR_tr","en-US","de","ja-JP",""]:
		check(ProfileStore.initial_language(raw)==("tr" if raw.to_lower().begins_with("tr") else "en"),raw)
	var en: Translation=load("res://resources/i18n/en.tres")
	var tr_: Translation=load("res://resources/i18n/tr.tres")
	var keys := en.get_message_list()
	check(keys.size()==tr_.get_message_list().size(),"language key count")
	for id: StringName in keys:
		check(not tr_.get_message(id).is_empty(),str(id))
	for font: Font in [Ink.MONO,Ink.DISPLAY,Ink.BODY]:
		for c: String in "çÇğĞıIiİöÖşŞüÜ": check(font.has_char(c.unicode_at(0)),"font "+c)
	view=SubViewport.new()
	view.size=Vector2i(1080,1920)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	game=MAIN.instantiate();game.developer_preview=true;game.profile=ProfileStore.new("")
	view.add_child(game)
	var file := OS.get_temp_dir()+"/volley-language-"+str(Time.get_ticks_usec())+".json"
	var store := ProfileStore.new(file)
	game.profile=store;game.ui.profile=store;game.ui.overlay.profile=store
	game.set_physics_process(false);game.audio.audible=false
	for lang: String in ["en","tr"]:
		store.data.language="tr" if lang=="en" else "en"
		game._command(&"language")
		check(TranslationServer.get_locale().get_slice("_",0)==lang and ProfileStore.new(file).data.language==lang,"runtime change + persisted "+lang)
		game.ui.overlay.render(&"",false);game.ui.refresh(false)
		await screen(lang,"menu",game.ui.menu)
		for page: String in ["settings","audio_options","control_options","language_options","account_options","about","display_options","map","upgrades","arsenal","missions","history","modes","hangar","challenges","achievements","store"]:
			if page == "store": game.ui.overlay.store.open()
			game.ui.overlay.render(StringName(page),false)
			await screen(lang,page,game.ui.overlay)
		game.account.bridge=RefCounted.new()
		game.account.backup_enabled=true
		game.ui.overlay.render(&"account_options",false)
		await screen(lang,"backup",game.ui.overlay)
		game.account.backup_enabled=false
		game.account.bridge=null
		game._command(&"hangar")
		for tab: String in ["loadout","upgrades","appearance"]:
			game.ui.overlay.collection.hangar._tab(tab)
			await screen(lang,tab,game.ui.overlay)
		game.ui.overlay.collection.hangar._category("equipment")
		await screen(lang,"defense",game.ui.overlay)
		game.ui.overlay.collection.hangar._category("weapons")
		game.ui.overlay.store.open()
		game.ui.overlay.render(&"store",false)
		game.ui.overlay.store._select("remove_ads")
		await screen(lang,"remove_ads",game.ui.overlay)
		game.ui.overlay.store._back()
		game.ui.overlay.store._tab("purchases")
		await screen(lang,"restore",game.ui.overlay)
		game._command(&"play");await screen(lang,"battle",game.ui)
		game.run.choices.assign(["tri_pulse","multi_shot","pulse"])
		game.ui.overlay.render(&"choose",false);await screen(lang,"draft",game.ui.overlay)
		game.run.end_early();game.ui.overlay.render(&"result",false);await screen(lang,"result",game.ui.overlay)
		game._command(&"menu")
	UIKit.text_scale=1.5
	view.size=Vector2i(720,1280)
	game.ui.overlay.store.open()
	game.ui.overlay.render(&"store",false)
	await screen("tr","store-large",game.ui.overlay)
	game.ui.overlay.collection.hangar.switch("loadout")
	game.ui.overlay.render(&"hangar",false)
	await screen("tr","hangar-large",game.ui.overlay)
	UIKit.text_scale=1.0
	for suffix: String in ["",".bak",".new",".intent",".purchase-history"]:
		if FileAccess.file_exists(file+suffix):DirAccess.remove_absolute(file+suffix)
	var f:=FileAccess.open(output+"/screens.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":calls,"keys":keys.size(),"screens":seen,"failures":failed},"  ")+"\n");f.close()
	print("RELEASE LANGUAGES checks=",calls," strings=",keys.size()," screens=",seen.size()," failed=",failed.size())
	for reason: String in failed: printerr(reason)
	quit(0 if failed.is_empty() else 1)
