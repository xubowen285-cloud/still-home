import pathlib, hashlib, numpy as np
from PIL import Image
p=pathlib.Path(__file__).resolve().parent
parent=p.parents[1]/'r80b-paper-single-skin/art'
origin=parent/'face_single_paper.png'
assert hashlib.sha256(origin.read_bytes()).hexdigest()=='c4e35c5d7238eb9a443f4deebd494e6a5d5b38c9f7d5505634284bf877914aac'
src=np.asarray(Image.open(origin).convert('RGB')); a=src.astype(float)/255
lin=lambda x:np.where(x<=.04045,x/12.92,((x+.055)/1.055)**2.4)
srgb=lambda x:np.where(x<=.0031308,12.92*x,1.055*np.maximum(x,0)**(1/2.4)-.055)
# Godot material tint is unchanged; preserve predicted diffuse luminance
# through a neutral grey-white paper color. This is a source model, not
# an asserted GPU luminance measurement.
tint=np.array([.84,.80,.72])
old=lin(a)*tint
Y=np.sum(old*np.array([.2126,.7152,.0722]),axis=2)
white=Y[:,:,None]*np.array([1.01,1.0,.96])
new=srgb(np.clip(white/tint,0,1))
# Exactly preserve black hair, black eyes, old ink, nose lines, and red lip.
# Smooth transition on paper fibres avoids a hard recoloring seam.
light=np.clip((src.mean(2)-140)/60,0,1)
light=light*light*(3-2*light)
out=np.rint(np.clip(a*(1-light[:,:,None])+new*light[:,:,None],0,1)*255).astype(np.uint8)
assert np.array_equal(src[light==0],out[light==0])
Image.fromarray(out).save(p/'face_neutral_paper.png')
print('SHA',hashlib.sha256((p/'face_neutral_paper.png').read_bytes()).hexdigest(), 'dark original ink pixels exact',np.sum(light==0),'paper mean before',src[light==1].mean(0),'after',out[light==1].mean(0))
