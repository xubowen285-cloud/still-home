extends CanvasLayer
## Real UI shell around the unchanged R89 production scene. No simulated
## chapter flow, no checkpoint replacement, no input remap of Esc/H.
const STORAGE=preload("menu_storage.gd")
const BACKGROUND_SHA:="2c0525e2f1799447c6510a9d7bfebdd47989fb8f7d7f96da9df78e66ef86415b"
var storage=STORAGE.new()
var home:=""
var base:=""
var game:Node
var state:="title"
var selected_slot:=""
var previous_mouse:=Input.MOUSE_MODE_VISIBLE
var prefs:Dictionary={}
var actions:Dictionary={}
var last_feedback:=""
var screen:Control
var image:TextureRect
var veil:ColorRect
var panel:PanelContainer
var content:VBoxContainer
var scroll:ScrollContainer
var heading:Label
var status:Label
var volume_label:Label
var mouse_label:Label
var low_check:CheckButton
var hint:Label
var hint_left:=0.
var title_font:Font
var ui_font:Font
func setup(path:String)->bool:
 home=path.replace("\\","/").simplify_path()
 if storage.userdata(home).is_empty():return false
 base=String(get_script().resource_path).get_base_dir()
 var bg_path:=base.path_join("art/actual-r89-title-scene.png")
 if FileAccess.get_sha256(bg_path)!=BACKGROUND_SHA:return false
 var im:=Image.new();if im.load(bg_path)!=OK or im.get_size()!=Vector2i(1280,720):return false
 layer=100;process_mode=Node.PROCESS_MODE_ALWAYS
 var sys:=SystemFont.new();sys.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC"]);ui_font=sys
 var original:=load("res://remake47/font/FirstNightR47.otf") as Font
 if original:
  title_font=original.duplicate();title_font.fallbacks=[ui_font]
 else:title_font=ui_font
 prefs=storage.settings(home)
 apply_volume(false)
 screen=Control.new();screen.name="R90MenuScreen";screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(screen)
 screen.mouse_filter=Control.MOUSE_FILTER_STOP
 image=TextureRect.new();image.texture=ImageTexture.create_from_image(im);image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;image.mouse_filter=Control.MOUSE_FILTER_IGNORE;screen.add_child(image);image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 veil=ColorRect.new();veil.color=Color(.015,.012,.009,.16);veil.mouse_filter=Control.MOUSE_FILTER_STOP;screen.add_child(veil);veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel=PanelContainer.new();panel.name="R90MenuPanel";screen.add_child(panel)
 var frame:=StyleBoxFlat.new();frame.bg_color=Color(.018,.016,.013,.88);frame.border_width_left=2;frame.border_color=Color(.49,.35,.22,.95);frame.content_margin_left=25;frame.content_margin_right=25;frame.content_margin_top=23;frame.content_margin_bottom=23
 panel.add_theme_stylebox_override("panel",frame)
 scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;panel.add_child(scroll)
 content=VBoxContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content.add_theme_constant_override("separation",11);scroll.add_child(content)
 var theme:=Theme.new();theme.default_font=ui_font;theme.default_font_size=19;screen.theme=theme
 hint=Label.new();hint.text="F1　暂停";hint.add_theme_font_override("font",ui_font);hint.add_theme_font_size_override("font_size",15);hint.add_theme_color_override("font_color",Color(.76,.72,.65,.85));hint.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(hint);hint.hide()
 get_viewport().size_changed.connect(layout)
 show_title();layout()
 return true
func layout()->void:
 if not panel:return
 var size:=get_viewport().get_visible_rect().size
 var narrow:=size.x<800. or size.x/maxf(size.y,1.)<1.35
 panel.anchor_left=.10 if narrow else .57;panel.anchor_right=.90 if narrow else .96;panel.anchor_top=.08 if narrow else .10;panel.anchor_bottom=.92
 panel.offset_left=0;panel.offset_right=0;panel.offset_top=0;panel.offset_bottom=0
 screen.theme.default_font_size=clampi(roundi(size.y*.026),14,25)
 if is_instance_valid(heading):heading.add_theme_font_size_override("font_size",clampi(roundi(size.y*.064),26,60))
 hint.position=Vector2(size.x*.035,size.y*.84)
func clear_menu()->void:
 actions.clear()
 for n in content.get_children():content.remove_child(n);n.queue_free()
 heading=null;status=null;volume_label=null;mouse_label=null;low_check=null
func label_line(text:String,color:Color=Color(.78,.75,.67),font_px:int=0)->Label:
 var item:=Label.new();item.text=text;item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;item.add_theme_color_override("font_color",color)
 if font_px>0:item.add_theme_font_size_override("font_size",font_px)
 content.add_child(item);return item
func add_title(text:String,small:String)->void:
 var mark:=label_line(small,Color(.70,.53,.34))
 mark.add_theme_font_size_override("font_size",14)
 heading=label_line(text,Color(.93,.88,.75));heading.add_theme_font_override("font",title_font)
 heading.add_theme_font_size_override("font_size",clampi(roundi(get_viewport().get_visible_rect().size.y*.064),26,60))
 var rule:=ColorRect.new();rule.custom_minimum_size.y=1;rule.color=Color(.53,.38,.25,.72);rule.mouse_filter=Control.MOUSE_FILTER_IGNORE;content.add_child(rule)
func button_style(c:Color,border:Color=Color.TRANSPARENT)->StyleBoxFlat:
 var b:=StyleBoxFlat.new();b.bg_color=c;b.border_color=border;b.border_width_left=2;b.content_margin_left=13;b.content_margin_right=8;b.content_margin_top=6;b.content_margin_bottom=6;return b
func action(id:String,text:String,callback:Callable,disabled:bool=false)->Button:
 var b:=Button.new();b.text=text;b.alignment=HORIZONTAL_ALIGNMENT_LEFT;b.custom_minimum_size.y=36;b.focus_mode=Control.FOCUS_ALL;b.disabled=disabled
 b.add_theme_stylebox_override("normal",button_style(Color(.08,.072,.06,.32)))
 b.add_theme_stylebox_override("hover",button_style(Color(.16,.12,.075,.8),Color(.72,.50,.27)))
 b.add_theme_stylebox_override("pressed",button_style(Color(.20,.15,.085,.9),Color(.80,.61,.36)))
 b.add_theme_stylebox_override("focus",button_style(Color.TRANSPARENT,Color(.82,.60,.31)))
 b.add_theme_stylebox_override("disabled",button_style(Color(.035,.03,.025,.3)))
 b.add_theme_color_override("font_color",Color(.86,.82,.74));b.add_theme_color_override("font_hover_color",Color(.98,.91,.78));b.add_theme_color_override("font_focus_color",Color(.98,.91,.78))
 content.add_child(b);actions[id]=b;b.pressed.connect(callback)
 return b
func focus_first(id:String="")->void:
 if actions.has(id):actions[id].grab_focus();return
 for n in actions.values():
  if n is Button and not n.disabled:n.grab_focus();return
func present(title:bool)->void:
 screen.show();image.visible=title;veil.color=Color(.015,.012,.009,.16 if title else .31);hint.hide();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
func show_title()->void:
 state="title";present(true);clear_menu()
 add_title("她还在家","STILL HOME  /  守夜")
 label_line("今晚，香别断。",Color(.77,.70,.58))
 var save:=storage.slot_state(home)
 var first:=""
 if save.is_empty():
  label_line("游戏内存档目录不可用。",Color(.88,.62,.42))
 else:
  for row in save.slots:
   if row.status=="checkpoint":
    var id:String="continue_"+str(row.slot)
    action(id,"继续守夜　·　存档 "+str(row.slot),start_slot.bind(String(row.name),false))
    if first.is_empty() or row.name==save["continue"]:first=id
  if not String(save["new"]).is_empty():
   var name_:String=save["new"]
   action("new","开始守夜" if String(save["continue"]).is_empty() else "新的一局　·　空存档",start_slot.bind(name_,true))
   if first.is_empty():first="new"
  for row in save.slots:
   if row.status in ["invalid","blocked"]:label_line("存档 "+str(row.slot)+" 无法读取，原文件保留。",Color(.82,.57,.38),14)
 action("options","操作与设置",show_options.bind(false))
 action("quit","退出游戏",quit_game)
 if not last_feedback.is_empty():status=label_line(last_feedback,Color(.79,.58,.37),14)
 label_line("继续时将读取最近的原游戏自动档。",Color(.50,.47,.40),13)
 layout();focus_first(first)
func show_pause()->void:
 state="pause";present(false);clear_menu()
 add_title("守夜暂停","STILL HOME  /  F1")
 label_line("时间暂歇。",Color(.77,.70,.58))
 action("resume","继续守夜",resume_game)
 action("options","操作与设置",show_options.bind(true))
 action("title","返回标题　·　保留最近自动档",return_title)
 action("quit","退出游戏",quit_game)
 if not last_feedback.is_empty():status=label_line(last_feedback,Color(.79,.58,.37),14)
 layout();focus_first("resume")
func show_options(in_game:bool)->void:
 state="options_pause" if in_game else "options_title"
 present(not in_game);clear_menu()
 add_title("操作与设置","STILL HOME  /  SETTINGS")
 volume_label=label_line("总音量　"+str(int(prefs.volume))+"%")
 var slider:=HSlider.new();slider.min_value=0;slider.max_value=100;slider.step=5;slider.value=float(prefs.volume);slider.custom_minimum_size.y=24;content.add_child(slider);actions["volume"]=slider;slider.value_changed.connect(volume_changed)
 mouse_label=label_line("鼠标灵敏度　"+str(int(prefs.mouse_percent))+"%")
 var mouse_slider:=HSlider.new();mouse_slider.min_value=50;mouse_slider.max_value=200;mouse_slider.step=5;mouse_slider.value=float(prefs.mouse_percent);mouse_slider.custom_minimum_size.y=24;content.add_child(mouse_slider);actions["mouse"]=mouse_slider;mouse_slider.value_changed.connect(mouse_changed)
 low_check=CheckButton.new();low_check.text="减少闪烁";content.add_child(low_check);actions["low"]=low_check
 var current_low:bool=bool(game.reduced_flicker) if is_instance_valid(game) else (bool(prefs.low_value) if bool(prefs.low_pending) else storage.read_original_low(home))
 low_check.set_pressed_no_signal(current_low);low_check.toggled.connect(low_changed)
 label_line("降低强烈光线变化，仍保留原故事线索。",Color(.60,.57,.50),14)
 label_line("WASD 移动　鼠标 观察\nE 互动　F1 暂停　H 减少闪烁\nTab 复看短信　Shift 情境内轻步（并非安全保证）\nEsc 释放鼠标；F 及选择以画面提示为准。",Color(.78,.74,.65),16)
 status=label_line(last_feedback,Color(.79,.58,.37),14)
 action("back","完成并返回",finish_options)
 layout();focus_first("back")
func mouse_changed(value:float)->void:
 prefs.mouse_percent=clampi(roundi(value),50,200);mouse_label.text="鼠标灵敏度　"+str(int(prefs.mouse_percent))+"%"
 if is_instance_valid(game) and game.has_method("set_mouse_percent"):game.set_mouse_percent(int(prefs.mouse_percent))
func volume_changed(value:float)->void:
 prefs.volume=clampi(roundi(value),0,100);volume_label.text="总音量　"+str(int(prefs.volume))+"%";apply_volume(true)
func apply_volume(show_error:bool)->bool:
 if AudioServer.bus_count<1 or AudioServer.get_bus_name(0)!="Master":
  if show_error:set_feedback("实际主音量总线不可用。")
  return false
 var v:=clampi(int(prefs.get("volume",100)),0,100)
 AudioServer.set_bus_mute(0,v==0)
 if v>0:AudioServer.set_bus_volume_db(0,linear_to_db(float(v)/100.))
 return true
func low_changed(value:bool)->void:
 if is_instance_valid(game):
  if not game.set_reduced_flicker(value):
   low_check.set_pressed_no_signal(game.reduced_flicker);set_feedback("低闪设置保存失败，请确认游戏目录可写。");return
  prefs.low_pending=false;prefs.low_value=bool(game.reduced_flicker);set_feedback("实际低闪模式已更新。")
 else:prefs.low_pending=true;prefs.low_value=value;set_feedback("进入游戏时会通过原低闪设置生效。")
func set_feedback(text:String)->void:
 last_feedback=text
 if is_instance_valid(status):status.text=text
func persist_settings()->bool:
 var pass_:bool=storage.write_settings(home,prefs)
 if not pass_:set_feedback("设置文件不可写或损坏，原文件保留，本次调整仅当前有效。")
 return pass_
func finish_options()->void:
 persist_settings()
 if is_instance_valid(game) and get_tree().paused:show_pause()
 else:show_title()
func start_slot(slot:String,fresh:bool)->void:
 if state!="title":return
 var state_:Dictionary=storage.slot_state(home)
 var matched:=false
 for row in state_.get("slots",[]):
  if row.name==slot and row.status==("empty" if fresh else "checkpoint"):matched=true;break
 if not matched:set_feedback("存档状态已变化，请重新选择。");show_title();return
 state="loading";clear_menu();add_title("正在进入旧屋…","STILL HOME");layout()
 await get_tree().process_frame
 var s:=load(base.path_join("../r99-listening/entry.gd").simplify_path()) as Script
 if not s or not s.can_instantiate():set_feedback("游戏源不可用，存档未修改。");show_title();return
 var g=s.new()
 if not g.choose_slot(slot):g.free();set_feedback("存档选择被拒绝。");show_title();return
 if g.has_method("set_mouse_percent"):g.set_mouse_percent(int(prefs.mouse_percent))
 get_tree().paused=false;get_tree().root.add_child(g);get_tree().current_scene=g
 game=g;selected_slot=slot
 if not game.active:await return_title();set_feedback("原游戏入口未能完成。");show_title();return
 if bool(prefs.low_pending):
  if game.set_reduced_flicker(bool(prefs.low_value)):
   prefs.low_pending=false;persist_settings()
  else:set_feedback("低闪设置未能保存。")
 state="playing";screen.hide();hint_left=5.;hint.show()
func pause_game()->void:
 if state!="playing" or not is_instance_valid(game) or not game.active:return
 if game.has_method("r99_suspend_listening"):game.r99_suspend_listening()
 previous_mouse=Input.mouse_mode;get_tree().paused=true;show_pause()
func resume_game()->void:
 if not is_instance_valid(game):show_title();return
 get_tree().paused=false;state="playing";screen.hide();Input.mouse_mode=previous_mouse;hint.hide()
func detach_game()->void:
 var old=game
 game=null
 get_tree().paused=false
 get_tree().current_scene=null
 hint.hide()
 if is_instance_valid(old):
  if old.has_method("r90_release_visual"):
   if not old.r90_release_visual():push_warning("R90 original visual owner release refused")
  if old.has_method("r97_prepare_dispose"):old.r97_prepare_dispose()
  old.get_parent().remove_child(old)
  old.queue_free()
 selected_slot=""
func return_title()->void:
 detach_game()
 await get_tree().process_frame
 show_title()
func quit_game()->void:
 if state=="quitting":return
 state="quitting"
 persist_settings()
 detach_game()
 # No suspended script coroutine owns the menu at shutdown.
 # SceneTree's own one-shot native callback has no script or game reference.
 var tree:=get_tree()
 tree.process_frame.connect(tree.quit.bind(0),CONNECT_ONE_SHOT)
func _input(ev:InputEvent)->void:
 if ev is InputEventKey and ev.pressed and not ev.echo:
  if ev.physical_keycode==KEY_F1 or ev.keycode==KEY_F1:
   if state=="playing":pause_game();get_viewport().set_input_as_handled()
   elif state in ["pause","options_pause"]:
    if state=="options_pause":persist_settings()
    resume_game();get_viewport().set_input_as_handled()
  elif (ev.physical_keycode==KEY_ESCAPE or ev.keycode==KEY_ESCAPE) and state in ["options_title","options_pause"]:
   finish_options();get_viewport().set_input_as_handled()
func _process(dt:float)->void:
 if hint and hint.visible:
  hint_left=maxf(0.,hint_left-dt)
  if hint_left<=0.:hint.hide()
