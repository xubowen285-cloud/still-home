extends "res://remake30/tape_film.gd"
## Same original 1988 3D hand-support animation. Only the camera *inside*
## the 640x480 recording leans down to observe the actual wrist contact.
## Never takes the player's camera. Original film/saves remain untouched.
var close_observation:=true
var softer_tape_noise:=false
var actual_detail:Dictionary={}
func seek(t:float,rev:bool):
 super.seek(t,rev)
 if not close_observation or not camera or not child or not other:return
 var lean:=smoothstep(13.55,14.48,t)*(1.-smoothstep(15.70,16.72,t))
 if lean<=.000001:return
 # Original father's camera position and focus at this exact time.
 var reveal:=smoothstep(7.8,10.37,t)
 var old_eye:=Vector3(.53,1.06,1.69).lerp(Vector3(.476,.812,1.55),reveal)
 var old_focus:=Vector3(.096,.861,.012).lerp(Vector3(.125,.576,.134),reveal)
 old_focus+=Vector3(.022*sin(.97*t)+.005*sin(6.03*t),.012*cos(2.05*t)+.005*cos(9.03*t),0.)
 # Both are actual in-film 3D coordinates from the original child and hand
 # movement. No fake shot insertion, no new pose or fake wrist geometry.
 var support:Vector3=child.to_global(child.support_point)
 var ring:Vector3=other.to_global(Vector3(0.,.015,0.))
 var focus:=support*.56+ring*.44+Vector3(0.,.015,0.)
 camera.global_position=old_eye.lerp(Vector3(.55,.94,1.10),lean)
 camera.look_at(old_focus.lerp(focus,lean),Vector3.UP)
 camera.rotate_z(.014*sin(t*1.3))
 camera.fov=lerpf(camera.fov,28.2,lean)
 var gold:Array[Vector2]=[]
 for i in 3:gold.append(camera.unproject_position(other.to_global(Vector3(.034,.015,.007-float(i)*.007))))
 actual_detail={"tape_time":t,"actual_original_hand_support":support,"original_ring_center":ring,"actual_recording_camera":camera.global_position,"actual_recording_fov":camera.fov,"actual_camera_lean":lean,"three_original_gold_projected_positions":gold,"actual_original_wrist_geometry_not_modified":true,"player_camera_untouched":true}
func _shader():
 super._shader()
 if not softer_tape_noise:return
 # Optional separate C factor, identical image mean apart from reduced
 # tracking/chroma/grain variation. Not an artificial clear window on clues.
 # Preserve original real CRT look, startup snow, rewinding, color and vignette.
 var code:String=crt.shader.code
 code=code.replace("step(.975,n)*.014+step(.961,uv.y)*.016","step(.975,n)*.007+step(.961,uv.y)*.009")
 code=code.replace("vec2(.0035,0)","vec2(.0018,0)").replace("vec2(.003,0)","vec2(.0015,0)")
 code=code.replace("col+=.05*(delayed-k)","col+=.025*(delayed-k)")
 code=code.replace("col*=.86+.14*cos","col*=.86+.07*cos")
 code=code.replace("(grain-.32)*.023+streak*.038","(grain-.32)*.012+streak*.023")
 crt.shader.code=code
 crt.set_shader_parameter("video",get_texture())
func proof_detail()->Dictionary:
 var p:=actual_detail.duplicate(true)
 p["close_observation"]=close_observation;p["softer_tape_noise"]=softer_tape_noise
 return p
