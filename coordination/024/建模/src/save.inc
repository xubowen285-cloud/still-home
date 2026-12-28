buf=bytearray();doc={'asset':{'version':'2.0','generator':'End lanes / T024'},'buffers':[{}],'bufferViews':[],'accessors':[],'materials':[{'name':'Twilight_courts','doubleSided':True,'pbrMetallicRoughness':{'baseColorTexture':{'index':0},'metallicFactor':0,'roughnessFactor':.885},'normalTexture':{'index':1,'scale':.86}}],'images':[],'textures':[{'source':0},{'source':1}],'meshes':[],'nodes':[],'scenes':[{'nodes':list(range(len(ALL)))}],'scene':0}
def store(data):
    n=len(doc['bufferViews']);doc['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=len(data)));buf.extend(data);buf.extend(b'\0'*(-len(buf)%4));return n
def attr(data,typ):
    n=len(doc['accessors']);ix=typ=='SCALAR';view=store(data.astype('<u2' if ix else '<f4').tobytes());a=dict(bufferView=view,componentType=5123 if ix else 5126,count=len(data),type=typ)
    if not ix:a.update(min=data.astype('f').min(0).tolist(),max=data.astype('f').max(0).tolist())
    doc['accessors'].append(a);return n
for f in ['base','n']:doc['images'].append({'bufferView':store((D/(f+'.jpg')).read_bytes()),'mimeType':'image/jpeg','name':'Court_'+f})
total=0
for i,b in enumerate(ALL):
    p,n,uv,c,idx=b.data();total+=len(idx)//3;print(b.name,len(p),len(idx)//3);attrs=dict(POSITION=attr(p,'VEC3'),NORMAL=attr(n,'VEC3'),TEXCOORD_0=attr(uv,'VEC2'),COLOR_0=attr(c,'VEC3'))
    doc['meshes'].append(dict(name=b.name,primitives=[dict(attributes=attrs,indices=attr(idx,'SCALAR'),material=0)]));doc['nodes'].append({'name':b.name,'mesh':i,'translation':[0,0,0]})
doc['buffers'][0]['byteLength']=len(buf);js=json.dumps(doc,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
(D/'courts.glb').write_bytes(struct.pack('<4s4I',b'glTF',2,28+len(js)+len(buf),len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x004E4942)+buf)
print('triangles',total)


