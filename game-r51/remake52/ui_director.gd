extends RefCounted
## R52 presentation adapter. Scene/interaction/phone/low-flash logic remains the
## authority; never change inherited message or context text or consume input.
const ORIGINAL_HELP:="W/A/S/D 行走　鼠标观察　E 互动　Esc 释放鼠标　F10 保存退出"
const INTRO_HELP:="W/A/S/D 行走　鼠标观察　E 互动"
const WALK_HELP:="W/A/S/D 行走　鼠标观察　E 互动　H 减少闪烁　F10 保存退出　Esc 继续"
const SEAT_HELP:="鼠标观察　F 下车　H 减少闪烁　F10 保存退出　Esc 继续"
const END_ONLY=["F10 保存退出","守夜仍未结束　·　F10 保存退出"]
var host:Node
var layer:CanvasLayer
var labels:Dictionary={}
var saved:Dictionary={}
var controls:Label
var status:Label
var history:Label
var context_hidden:=false
var intro_left:=5.0
var status_left:=0.0
var history_open:=false
var last_view:=Vector2.ZERO
var last_mode:=""
var ready:=false
var failure:=""
func refuse(reason:String)->bool:
 failure=reason
 return false
func existing(prop:String)->Label:
 var value:Variant=host.get(prop)
 if value is Label and value.get_parent()==layer:return value
 return null
func saved_layout(l:Label)->Dictionary:
 var o:Dictionary={}
 for key in ["anchor_left","anchor_top","anchor_right","anchor_bottom","offset_left","offset_top","offset_right","offset_bottom","horizontal_alignment","vertical_alignment","autowrap_mode","visible","self_modulate"]:
  o[key]=l.get(key)
 o["font_size_override"]=l.has_theme_font_size_override("font_size")
 o["font_size"]=l.get_theme_font_size("font_size")
 o["normal_override"]=l.has_theme_stylebox_override("normal")
 o["normal"]=l.get_theme_stylebox("normal")
 return o
func create_label(lname:String,source:Label)->Label:
 var l:=Label.new()
 l.name=lname
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 l.add_theme_font_override("font",source.get_theme_font("font"))
 l.add_theme_color_override("font_color",Color("#eee9dc"))
 l.add_theme_color_override("font_shadow_color",Color(0.,0.,0.,.95))
 l.add_theme_constant_override("shadow_offset_x",1)
 l.add_theme_constant_override("shadow_offset_y",1)
 l.visible=false
 layer.add_child(l)
 return l
func install(game:Node)->bool:
 if ready:return refuse("UI already installed")
 host=game
 var actual:Variant=host.get("ui")
 if not actual is CanvasLayer:return refuse("actual inherited CanvasLayer missing")
 layer=actual
 for key in ["subtitle","prompt","phone_label","next_hint","accessibility_status","r38_failure_label"]:
  var l:=existing(key)
  if not l:return refuse("actual inherited UI identity missing: "+key)
  labels[key]=l
 for child in layer.get_children():
  if child is Label:
   if child.text==ORIGINAL_HELP:
    if labels.has("prior_help"):return refuse("ambiguous original help label")
    labels["prior_help"]=child
   elif child.text=="·" and not labels.has("reticle"):
    labels["reticle"]=child
 if not labels.has("prior_help") or not labels.has("reticle"):return refuse("original help or reticle not identified")
 for key in labels:
  if not saved.has(labels[key]):saved[labels[key]]=saved_layout(labels[key])
 controls=create_label("R52ActualControls",labels.subtitle)
 status=create_label("R52ActualStatus",labels.subtitle)
 history=create_label("R52ActualPhoneHistory",labels.phone_label)
 labels.prior_help.hide()
 ready=true
 tick(0.)
 return true
func panel(alpha:float,padding:float)->StyleBoxFlat:
 var b:=StyleBoxFlat.new()
 b.bg_color=Color(.035,.033,.03,alpha)
 b.content_margin_left=padding;b.content_margin_right=padding
 b.content_margin_top=padding*.5;b.content_margin_bottom=padding*.5
 return b
func place(l:Label,r:Rect2,font_size:int,horizontal:int=HORIZONTAL_ALIGNMENT_CENTER,alpha:float=0.,padding:float=0.)->void:
 l.anchor_left=r.position.x;l.anchor_top=r.position.y;l.anchor_right=r.end.x;l.anchor_bottom=r.end.y
 l.offset_left=0.;l.offset_top=0.;l.offset_right=0.;l.offset_bottom=0.
 l.horizontal_alignment=horizontal;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 l.add_theme_font_size_override("font_size",font_size)
 l.add_theme_stylebox_override("normal",panel(alpha,padding))
func seated()->bool:
 var cabin:Variant=host.get("r48_cabin")
 return cabin!=null and cabin.has_method("is_seated") and cabin.is_seated()
func failure_active()->bool:
 return labels.r38_failure_label.visible and not labels.r38_failure_label.text.is_empty()
func layout(view:Vector2,show_phone:bool)->void:
 var aspect:=view.x/maxf(1.,view.y)
 var narrow:=aspect<1.6
 var scale:=clampf(view.y/720.,.46,1.35)
 var sub_size:=maxi(12,roundi(24.*scale))
 var prompt_size:=maxi(10,roundi(19.*scale))
 var small:=maxi(10,roundi(17.*scale))
 var phone_size:=maxi(11,roundi(23.*scale))
 var pad:=maxf(3.,8.*scale)
 # Bottom dialogue keeps the lower-middle hand region unobstructed.
 place(labels.subtitle,Rect2(.12,.855,.76,.125),sub_size,HORIZONTAL_ALIGNMENT_CENTER,.58,pad)
 place(labels.prompt,Rect2(.14,.775,.72,.075),prompt_size,HORIZONTAL_ALIGNMENT_CENTER,.50,pad*.5)
 # Original tiny reticle unchanged; no new aim marker.
 # Phone has a distinct upper-right pocket. At narrow widths it expands
 # horizontally rather than shrinking text to an unreadable size.
 var phone_left:=.34 if narrow else .52
 var phone_height:=.36 if view.y<=360. else .235
 place(labels.phone_label,Rect2(phone_left,.075,.96-phone_left,phone_height),phone_size,HORIZONTAL_ALIGNMENT_LEFT,.84,pad)
 place(history,Rect2(phone_left,.075,.96-phone_left,phone_height),phone_size,HORIZONTAL_ALIGNMENT_LEFT,.84,pad)
 place(labels.next_hint,Rect2(phone_left,(.075+phone_height+.012) if show_phone else .075,.96-phone_left,.062),small,HORIZONTAL_ALIGNMENT_RIGHT,.56,pad*.45)
 place(labels.accessibility_status,Rect2(.035,.10,.28 if not narrow else .29,.075),small,HORIZONTAL_ALIGNMENT_LEFT,.68,pad)
 place(status,Rect2(.035,.18,.28 if not narrow else .29,.075),small,HORIZONTAL_ALIGNMENT_LEFT,.68,pad)
 place(controls,Rect2(.035,.015,.93,.06),small,HORIZONTAL_ALIGNMENT_LEFT,.60,pad*.5)
 place(labels.r38_failure_label,Rect2(.16,.35,.68,.30),sub_size+2,HORIZONTAL_ALIGNMENT_CENTER,.74,pad)
func content_visible(l:Label,on:bool)->void:
 # Modulating presentation doesn't change inherited text, visibility,
 # timers, progression predicates, or any actual state stored by the game.
 var c:Color=saved[l]["self_modulate"]
 c.a=c.a if on else 0.
 l.self_modulate=c
func tick(dt:float)->void:
 if not ready or not is_instance_valid(host):return
 intro_left=maxf(0.,intro_left-maxf(0.,dt))
 status_left=maxf(0.,status_left-maxf(0.,dt))
 var failed:=failure_active()
 var phone_actual:bool=labels.phone_label.visible and not labels.phone_label.text.is_empty()
 var phone_history:bool=history_open and not history.text.is_empty() and not phone_actual
 var show_phone:bool=phone_actual or phone_history
 var view:=host.get_viewport().get_visible_rect().size
 var mode:=str(show_phone)
 if last_view!=view or last_mode!=mode:
  layout(view,show_phone);last_view=view;last_mode=mode
 var help_open:=not bool(host.get("qa")) and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED
 var in_seat:=seated()
 controls.text=SEAT_HELP if in_seat else (WALK_HELP if help_open else INTRO_HELP)
 controls.visible=not failed and (help_open or intro_left>0.)
 status.visible=not failed and status_left>0. and not status.text.is_empty()
 history.visible=not failed and phone_history
 # Remove only exact old constant end automation, not real choices or F10
 # on the failure/recovery label. All underlying inherited strings remain.
 context_hidden=labels.prompt.text in END_ONLY and not help_open
 content_visible(labels.prompt,not failed and not context_hidden and not labels.prompt.text.is_empty())
 content_visible(labels.subtitle,not failed and not labels.subtitle.text.is_empty())
 content_visible(labels.phone_label,not failed and phone_actual)
 content_visible(labels.next_hint,not failed and not labels.next_hint.text.is_empty())
 content_visible(labels.accessibility_status,not failed and not labels.accessibility_status.text.is_empty())
 # Keep original visible failure and retry text, don't invent state or dismiss it.
 content_visible(labels.r38_failure_label,failed)
 content_visible(labels.reticle,not failed and not show_phone)
func show_context()->void:
 # Brief controls reminder without replacing the existing interaction prompt.
 intro_left=5.
func show_status(text:String,seconds:float=2.5)->void:
 if not ready:return
 status.text=text
 status_left=maxf(0.,seconds)
func set_phone_history(text:String,opened:bool)->void:
 if not ready:return
 history.text=text
 history_open=opened
func proof()->Dictionary:
 if not ready:return {"ready":false,"failure":failure}
 var out:Dictionary={}
 for key in labels:
  var l:Label=labels[key]
  out[key]={"text":l.text,"visible":l.visible,"presentation_alpha":l.self_modulate.a,"rect":str(l.get_global_rect()),"font_px":l.get_theme_font_size("font_size"),"actual_node":str(l.get_path())}
 for l in [controls,status,history]:
  out[str(l.name)]={"text":l.text,"visible":l.visible,"rect":str(l.get_global_rect()),"font_px":l.get_theme_font_size("font_size")}
 return {"ready":ready,"layout":out,"viewport":str(last_view),"context_hidden":context_hidden,"no_story_or_input_mutation":true}
func uninstall()->void:
 if not ready:return
 for l in saved:
  if not is_instance_valid(l):continue
  var row:Dictionary=saved[l]
  for key in ["anchor_left","anchor_top","anchor_right","anchor_bottom","offset_left","offset_top","offset_right","offset_bottom","horizontal_alignment","vertical_alignment","autowrap_mode","visible","self_modulate"]:
   l.set(key,row[key])
  if row.font_size_override:l.add_theme_font_size_override("font_size",row.font_size)
  else:l.remove_theme_font_size_override("font_size")
  if row.normal_override:l.add_theme_stylebox_override("normal",row.normal)
  else:l.remove_theme_stylebox_override("normal")
 for l in [controls,status,history]:
  if is_instance_valid(l):l.queue_free()
 ready=false
