extends RefCounted
## Presentation only: real inherited phone/history and context labels.
## No generated message, no input ownership, no timer, no event state change.
var host:Node
var ui:RefCounted
var installed:=false
var applied:=false
var report:Dictionary={}
var cached_signature:=""
var cached_phone_style:StyleBox
var cached_hint_style:StyleBox
var layout_writes:=0
func install(game:Node)->bool:
 if installed or not game:return false
 var owner:Variant=game.get("r53_ui")
 if not owner or not owner.ready or not owner.labels.has("phone_label") or not owner.labels.has("next_hint") or not is_instance_valid(owner.history):return false
 var phone:Label=owner.labels.phone_label;var hint:Label=owner.labels.next_hint
 if phone!=game.get("phone_label") or hint!=game.get("next_hint") or phone.get_parent()!=owner.layer or hint.get_parent()!=owner.layer or owner.history.get_parent()!=owner.layer:return false
 host=game;ui=owner;installed=true
 return true
func backing(alpha:float,pad:float,accent:bool)->StyleBoxFlat:
 var b:=StyleBoxFlat.new()
 b.bg_color=Color(.023,.026,.025,alpha)
 b.content_margin_left=pad+3. if accent else pad
 b.content_margin_right=pad
 b.content_margin_top=pad*.55;b.content_margin_bottom=pad*.55
 b.corner_radius_top_left=4;b.corner_radius_bottom_left=4;b.corner_radius_top_right=4;b.corner_radius_bottom_right=4
 if accent:
  b.border_width_left=2;b.border_color=Color(.69,.61,.46,.95)
 return b
func measure(l:Label,px:int,max_w:float,pad:float,accent:bool)->Vector2:
 var f:=l.get_theme_font("font")
 var left:=pad+3. if accent else pad
 var natural:=0.
 for line in l.text.split("\n"):
  natural=maxf(natural,f.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
 var w:=minf(max_w,ceilf(natural)+left+pad+6.)
 var fit_w:=maxf(1.,w-left-pad-4.)
 var text_h:=f.get_multiline_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,fit_w,px).y
 return Vector2(w,ceilf(maxf(text_h,f.get_height(px))+pad*1.1+6.))
func place(l:Label,pos:Vector2,extent:Vector2,px:int,pad:float,accent:bool)->void:
 l.anchor_left=0.;l.anchor_top=0.;l.anchor_right=0.;l.anchor_bottom=0.
 l.offset_left=pos.x;l.offset_top=pos.y;l.offset_right=pos.x+extent.x;l.offset_bottom=pos.y+extent.y
 l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 l.add_theme_font_size_override("font_size",px)
 l.add_theme_stylebox_override("normal",backing(.79 if accent else .65,pad,accent))
func tick()->bool:
 if not installed or not is_instance_valid(host) or not ui.ready:return false
 var phone:Label=ui.labels.phone_label;var history:Label=ui.history;var hint:Label=ui.labels.next_hint
 var live:=phone.visible and phone.self_modulate.a>.01 and not phone.text.is_empty()
 var archived:=history.visible and not history.text.is_empty() and not live
 if ui.failure_active() or not (live or archived):
  if applied:rollback()
  return true
 var l:=phone if live else history
 var v:Vector2=host.get_viewport().get_visible_rect().size
 if v.x<280. or v.y<200.:return false
 var scale:=clampf(v.y/720.,.42,1.35)
 var margin:=maxf(8.,v.x*.035);var top:=maxf(5.,v.y*.025)
 if ui.controls.visible:top=maxf(top,ui.controls.get_global_rect().end.y+5.)
 # Small 4:3 diagnostic display must fit long actual warning without
 # letting the old phone pocket hide the lower center interaction.
 var width:=v.x*(.60 if v.y<=360. else .43)
 var pad:=maxf(4.,10.*scale)
 var min_px:=12 if v.y<=360. else 13;var px:=maxi(min_px,roundi(25.*scale));var hint_px:=maxi(11,roundi(17.*scale))
 var show_hint:=hint.visible and hint.self_modulate.a>.01 and not hint.text.is_empty()
 var sig:=JSON.stringify([str(v),live,archived,l.text,hint.text,show_hint,top,ui.last_signature,l.get_theme_font("font").get_instance_id()])
 if applied and sig==cached_signature and l.get_theme_stylebox("normal")==cached_phone_style and (not show_hint or hint.get_theme_stylebox("normal")==cached_hint_style):return true
 var extent:=measure(l,px,width,pad,true)
 var hx:=measure(hint,hint_px,width,pad*.65,false) if show_hint else Vector2.ZERO
 var gap:=maxf(4.,5.*scale)
 while px>min_px and top+extent.y+hx.y+gap>v.y*.61:
  px-=1;extent=measure(l,px,width,pad,true)
 if top+extent.y+hx.y+gap>v.y*.66:
  # No clipping or fabricated shortened warning. Return original layout.
  if applied:rollback()
  report={"refusal":"actual message exceeds safe pocket","text_unchanged":true};return false
 var pos:=Vector2(margin,top)
 place(l,pos,extent,px,pad,true)
 if show_hint:place(hint,pos+Vector2(0.,extent.y+gap),hx,hint_px,pad*.65,false)
 # Preserve existing owner proof's content layout bookkeeping, no source state.
 ui.visible_layout["phone" if live else "history"]=Rect2(pos,extent)
 if show_hint:ui.visible_layout["hint"]=Rect2(pos+Vector2(0.,extent.y+gap),hx)
 applied=true;cached_signature=sig;cached_phone_style=l.get_theme_stylebox("normal");cached_hint_style=hint.get_theme_stylebox("normal") if show_hint else null;layout_writes+=1
 report={"actual_live":live,"actual_history":archived,"actual_text":l.text,"actual_hint":hint.text if show_hint else "","actual_font_px":px,"actual_phone_rect":l.get_global_rect(),"actual_hint_rect":hint.get_global_rect() if show_hint else Rect2(),"viewport":v,"actual_existing_font":l.get_theme_font("font").resource_path,"original_text_time_input_unchanged":true,"full_screen_ui_added":false,"left_pocket_alpha":.79}
 return true
func rollback()->bool:
 if not installed or not ui.ready:return false
 applied=false;cached_signature="";cached_phone_style=null;cached_hint_style=null;ui.last_signature="";ui.tick(0.)
 return true
func proof()->Dictionary:return report.duplicate(true)



