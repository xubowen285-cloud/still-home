"""Isolated integration replay. Never import or write to the host game."""
import hashlib,shutil,subprocess,re
from pathlib import Path
qa=Path(__file__).resolve().parent;game=qa.parents[3]/'game';here=qa/'merged';here.mkdir(exist_ok=True)
def sha(file):return hashlib.sha256(file.read_bytes()).hexdigest()
shutil.copyfile(qa/'project.godot',here/'project.godot')
with (here/'game-hashes.txt').open('w',encoding='utf8') as f:
    for name in ('collision.gd','secret_call.gd','stalk_map.gd','village.gd','village_trees.gd','village_sound.gd'):
        shutil.copyfile(game/name,here/name);f.write(name+' '+sha(here/name)+'\n')
assert sha(game/'assets/cover_023.glb')==sha(qa.parent/'src/cover_023.glb')
assert sha(qa/'village_trees.gd')==sha(here/'village_trees.gd'),'rerun trees.ps1 first'
# The original GLB is represented by its packed copy in the isolated project only.
p=here/'village.gd';p.write_text(p.read_text(encoding='utf-8-sig').replace('rural_sound.build(self)','pass # no rural audio in the isolated geometry test'),encoding='utf8')
p=here/'collision.gd';p.write_text(p.read_text(encoding='utf-8-sig').replace('preload("res://assets/cover_023.glb")','load(ProjectSettings.globalize_path("res://").path_join("../../cover_023.res").simplify_path())'),encoding='utf8')
s=(qa/'check.gd').read_text(encoding='utf8').replace('.get_base_dir().path_join("..")','.get_base_dir().path_join("../..")').replace('physics.build(house)','''physics.build(house)
	physics.set_cover_active(false)
	var village=real_script("village.gd").new()
	root.add_child(village)
	village.build(self)
	var expected:Array=JSON.parse_string(FileAccess.get_file_as_string(base.path_join("qa/tree_data.json"))).posts
	var instances:=0
	for post in expected:
		var pos:=Vector3(post[0],post[3]*.5,post[1])
		var matched:=0
		for shape:CollisionShape3D in physics.get_node("Village").get_children():
			if shape.shape is CylinderShape3D and shape.position.distance_to(pos)<.0001 and absf(shape.shape.radius-post[2])<.0001:matched+=1
		if matched==1:instances+=1
	check(instances==expected.size() and instances>1,"actual village posts="+str(instances))
	check(village.find_child("OldLocust_RedRag",true,false)!=null,"village tree hook")''')
s=s.replace('var before:=layer.get_child_count()','var before:=layer.get_child_count()-4').replace('var visual:Node3D=cover.build(house,physics)','physics.set_cover_active(true)\n\tvar visual:Node3D=house.get_node("ChapterOneCovers")').replace('check(cover.build(house,physics)==visual and layer.get_child_count()==before+4,"idempotent install")','check(visual.visible and layer.get_child_count()==before+4,"merged cover visible")').replace('secret.g=self','secret.g=self\n\tsecret.ringing=true').replace('cover.set_active(house,physics,','physics.set_cover_active(').replace('check(visual.visible and layer.get_child_count()==before+4,"visual and physics reactivated")','''check(visual.visible and layer.get_child_count()==before+4,"visual and physics reactivated")
	for z in [30.5,48.5]:
		sweep([Vector3(-41.,0,z),Vector3(41.,0,z)],"full crossing "+str(z))
		route(Vector3(-40.,0,z),Vector3(40.,0,z),"long village crossing "+str(z))
	sweep([Vector3(0,0,13.),Vector3(0,0,59.)],"clear central road")
	sweep([Vector3(-3,0,32.),Vector3(-3,0,36.)],"marker blocks capsule",false)
	check(not physics.stalk_clear(Vector3(-3,1.395,32),Vector3(-3,1.52,36)),"marker blocks sight")
	route(Vector3(-3,0,32.),Vector3(-3,0,36.),"go around old locust",.15)''')
s=s.replace('var testing := false','''var testing := false
var sound = self
func play(label, _db, _point):
	print("sound event ", label)''')
(here/'merged.gd').write_text(s,encoding='utf8')
cmd=[str(Path.home()/'.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe'),'--headless','--path',str(here),'--log-file',str(here/'merged.log'),'--quit-after','900','-s','res://merged.gd']
res=subprocess.run(cmd,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=90);(here/'merged-console.txt').write_bytes(res.stdout)
text=res.stdout.decode('utf8',errors='replace');print('\n'.join(line for line in text.splitlines() if re.search(r'ERROR|FAIL|RESULT|WARNING|^   at:|actual village|crossing|marker',line))[:1300]);assert res.returncode==0 and not re.search('ERROR:|FAIL ',text) and 'failed=0' in text


