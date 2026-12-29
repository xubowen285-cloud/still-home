extends "res://remake52/ui_director.gd"
## R53 only changes actual inherited-label presentation. Dynamic small text
## blocks replace R52's fixed-size black cards. No phone/choice/input mutation.
const FIRST_HELP:="W/A/S/D 行走　鼠标观察　E 互动　H 减少闪烁　Esc"
var last_signature:=""
var visible_layout:Dictionary={}
func install(game:Node)->bool:
 # R52's super._ready already installed its presentation in this lineage.
 # Retire it before taking the original inherited node identities. No timers,
 # original text or story state altered; old tick is safely a no-op.
 var old:Variant=game.get("r52_ui")
 if old!=null and old.get("ready")==true:
  for l in [old.get("controls"),old.get("status"),old.get("history")]:
   if is_instance_valid(l):l.hide()
  old.uninstall()
 return super.install(game)
func panel(alpha:float,padding:float)->StyleBoxFlat:
 var b:=StyleBoxFlat.new()
 # Warm grey thin/translucent line backing, not opaque phone-card.
 b.bg_color=Color(.018,.021,.024,alpha)
 b.content_margin_left=padding;b.content_margin_right=padding
 b.content_margin_top=padding*.42;b.content_margin_bottom=padding*.42
 b.corner_radius_top_left=3;b.corner_radius_top_right=3
 b.corner_radius_bottom_left=3;b.corner_radius_bottom_right=3
 return b
func fit(l:Label,font_px:int,max_width:float,padding:float)->Vector2:
 var f:Font=l.get_theme_font("font")
 var natural:=0.
 for line:String in l.text.split("\n"):
  natural=maxf(natural,f.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,font_px).x)
 var width:=clampf(ceilf(natural)+2.*padding+3.,2.*padding+8.,max_width)
 var inside:=maxf(1.,width-2.*padding-2.)
 var text_size:=f.get_multiline_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,inside,font_px)
 # Native Label font leading and outline need a few pixels beyond measured
 # TextServer line height. Rect still shrinks with actual content.
 var height:=ceilf(maxf(f.get_height(font_px),text_size.y)+padding*.84+4.)
 return Vector2(width,height)
func fit_place(l:Label,size_px:int,max_width:float,padding:float,alpha:float,origin:Vector2,edge:String="left",valign:int=VERTICAL_ALIGNMENT_CENTER)->Rect2:
 var extent:=fit(l,size_px,max_width,padding)
 var pos:=origin
 if edge=="right":pos.x-=extent.x
 elif edge=="center":pos.x-=extent.x*.5
 if valign==VERTICAL_ALIGNMENT_BOTTOM:pos.y-=extent.y
 l.anchor_left=0.;l.anchor_top=0.;l.anchor_right=0.;l.anchor_bottom=0.
 l.offset_left=pos.x;l.offset_top=pos.y;l.offset_right=pos.x+extent.x;l.offset_bottom=pos.y+extent.y
 l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if edge=="center" else HORIZONTAL_ALIGNMENT_LEFT
 l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 l.add_theme_font_size_override("font_size",size_px)
 l.add_theme_stylebox_override("normal",panel(alpha,padding))
 return Rect2(pos,extent)
func layout(view:Vector2,show_phone:bool)->void:
 var scale:=clampf(view.y/720.,.46,1.35)
 var dialogue:=maxi(11,roundi(24.*scale))
 var psize:=maxi(10,roundi(19.*scale))
 var small:=maxi(10,roundi(17.*scale))
 var phone_size:=maxi(11,roundi(22.*scale))
 var pad:=maxf(3.,7.*scale)
 var margin:=maxf(6.,view.x*.035)
 var top:=maxf(4.,view.y*.025)
 var right:=view.x-margin
 var bottom:=view.y-maxf(5.,view.y*.035)
 var slim:=view.y<=360.
 var pwidth:=view.x*(.60 if slim else .43)
 var control_rect:=fit_place(controls,small,view.x-2.*margin,pad*.6,.28,Vector2(margin,top))
 # No full width HUD strip. Real caller/speaker remains in original text.
 # New actual phone text and its optional history share one compact pocket.
 var phone_y:=top+maxf(view.y*.054,control_rect.size.y+4.) if controls.visible else top
 var phone_rect:=fit_place(labels.phone_label,phone_size,pwidth,pad,.24 if labels.phone_label.text.contains("\n") else .37,Vector2(margin,phone_y))
 var history_rect:=fit_place(history,phone_size,pwidth,pad,.24 if labels.phone_label.text.contains("\n") else .37,Vector2(margin,phone_y))
 var shown_rect:=history_rect if history.visible else phone_rect
 var hint_y:=shown_rect.end.y+maxf(8.,9.*scale) if show_phone else phone_y
 var hint_rect:=fit_place(labels.next_hint,small,pwidth,pad*.5,.26,Vector2(margin,hint_y))
 # Settings/save notices stay to the opposite edge, independent of phone.
 var status_w:=view.x*(.30 if slim else .31)
 var accessibility_rect:=fit_place(labels.accessibility_status,small,status_w,pad*.55,.33,Vector2(right,phone_y),"right")
 var status_y:=accessibility_rect.end.y+maxf(3.,4.*scale) if not labels.accessibility_status.text.is_empty() else phone_y
 var status_rect:=fit_place(status,small,status_w,pad*.55,.33,Vector2(right,status_y),"right")
 # Dialogue hugs the bottom edge; controls/choices get a measured slim row
 # just above it, not the central field of action or a hand-inspection card.
 var sub_rect:=fit_place(labels.subtitle,dialogue,view.x*.80,pad*.55,.20,Vector2(view.x*.5,bottom),"center",VERTICAL_ALIGNMENT_BOTTOM)
 var prompt_y:=sub_rect.position.y-maxf(3.,5.*scale) if not labels.subtitle.text.is_empty() else bottom
 var prompt_rect:=fit_place(labels.prompt,psize,view.x*.86,pad*.65,.30,Vector2(view.x*.5,prompt_y),"center",VERTICAL_ALIGNMENT_BOTTOM)
 # Failure/recovery retains a centered legible original message. Existing
 # production threat fade is the only full-screen element when it triggers.
 var failure_w:=view.x*.80
 var fail_size:=fit(labels.r38_failure_label,dialogue+2,failure_w,pad)
 var fail_rect:=fit_place(labels.r38_failure_label,dialogue+2,failure_w,pad,.48,Vector2(view.x*.5,view.y*.5-fail_size.y*.5),"center")
 visible_layout={"phone":phone_rect,"history":history_rect,"hint":hint_rect,"subtitle":sub_rect,"prompt":prompt_rect,"accessibility":accessibility_rect,"status":status_rect,"controls":control_rect,"failure":fail_rect}
func tick(dt:float)->void:
 if not ready:return
 super.tick(dt)
 if not ready:return
 if controls.visible and intro_left>0. and not seated() and bool(host.get("qa")):
  controls.text=FIRST_HELP
 elif controls.visible and intro_left>0. and not seated() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  controls.text=FIRST_HELP
 var real_phone:bool=labels.phone_label.visible and not labels.phone_label.text.is_empty()
 var shown_phone:bool=real_phone or history.visible
 var signature:=JSON.stringify([str(last_view),shown_phone,controls.visible,controls.text,labels.phone_label.text,labels.prompt.text,labels.subtitle.text,labels.next_hint.text,labels.r38_failure_label.text,labels.accessibility_status.text,status.text,history.text,history.visible])
 if signature!=last_signature:
  last_signature=signature
  layout(last_view,shown_phone)
func event(kind:String,text:String,seconds:float=2.5)->bool:
 # Producer invokes only after the underlying actual result. No made-up
 # success state, input remapping or hidden alternate choice.
 if not kind in ["save_success","save_failure","setting","interaction_denied"] or text.strip_edges().is_empty():return false
 show_status(text,seconds)
 return ready
func proof()->Dictionary:
 var r:Dictionary=super.proof()
 r["content_fit_layout"]=visible_layout.duplicate(true)
 r["scope"]="R53 actual original-label content-fit micro HUD; no original strings/timers or game state mutation"
 return r
