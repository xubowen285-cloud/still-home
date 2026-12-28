class Mesh:
    def __init__(self,name):self.p=[];self.uv=[];self.colors=[];self.idx=[];self.name=name
    def poly(self,pts,uv,tile,shade=1.,ao=None,rev=False):
        k=len(self.p);self.p.extend(pts);x,y,w,h=tile
        self.uv.extend([((x+4+u*(w-8))/2048,(y+4+v*(h-8))/2048) for u,v in uv]);s=np.ones(3)*shade
        self.colors.extend([s*(ao[j] if ao is not None else 1.) for j in range(len(pts))]);
        for j in range(2,len(pts)):self.idx.extend([k,k+j,k+j-1] if rev else [k,k+j-1,k+j])
    def data(self):
        p=np.array(self.p);tri=np.array(self.idx).reshape(-1,3);a,b,c=p[tri].transpose(1,0,2);norm=np.zeros_like(p);cross=np.cross(b-a,c-a)
        for j in range(3):np.add.at(norm,tri[:,j],cross)
        nn=np.linalg.norm(norm,axis=-1);assert nn.min()>1e-11 and len(p)<65000
        return p,norm/nn[:,None],np.array(self.uv),np.clip(self.colors,0,1.25),np.array(self.idx)
def face(o,r,u,mat,shade=1.,rect=(0.,0.,1.,1.),ao=None):
    a,b,c,d=rect;m.poly([o,o+r,o+r+u,o+u],[(a,d),(c,d),(c,b),(a,b)],mat,shade,ao)
def box(o,sz,mat,shade=1.,axes=(X,Y,Z),skip=()):
    vec=[a*b for a,b in zip(axes,sz)]
    for i in range(3):
        a=vec[(i+1)%3];b=vec[(i+2)%3]
        if sz[(i+1)%3]<sz[(i+2)%3]:a,b=b,-a
        for side in [-1,1]:
            if (i,side) in skip:continue
            r=a*side;u=b;w=np.linalg.norm(r);h=np.linalg.norm(u)
            rect=(.09,.08,.09+min(.85,w*.62),.08+min(.85,h*.9)) if mat!=pine and mat!=red else (.1,.024,min(.96,.1+h*1.52),min(.97,.024+w*.66))
            if mat in (pine,red):r,u=u,-r
            face(o+vec[i]*side*.5-(r+u)*.5,r,u,mat,np.array(shade)*(.68 if i==1 and side==-1 else 1.),rect)

