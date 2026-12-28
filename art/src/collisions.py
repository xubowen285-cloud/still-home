"""Low-poly stand-alone collider kit. Use GLB or the z-up metre manifest."""
import bpy,json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
def build():
    c=bpy.data.collections.new('Physics · 碰撞体')
    bpy.context.scene.collection.children.link(c)
    data=[]
    def aabb(label,x1,y1,x2,y2,bottom,top,target=''):
        v=[(a,b,z) for z in (-.5,.5) for b in (-.5,.5) for a in (-.5,.5)]
        n='COL_'+label
        m=bpy.data.meshes.new(n)
        m.from_pydata(v,[],[(0,2,3,1),(4,5,7,6),(0,1,5,4),(1,3,7,5),(3,2,6,7),(2,0,4,6)])
        o=bpy.data.objects.new(n,m)
        c.objects.link(o)
        o.location=((x1+x2)/2,(y1+y2)/2,(bottom+top)/2)
        o.scale=(x2-x1,y2-y1,top-bottom)
        o.display_type='WIRE';o.hide_render=True
        o['collider']='box';o['follow']=target
        data.append(dict(name=n,min=[x1,y1,bottom],max=[x2,y2,top],follow=target))
    aabb('Ground',-33,-25,33,25,-.23,-.004)
    aabb('Porch',-4.02,-1.07,4.02,5.07,-.006,.18)
    aabb('Step',-1.26,-1.576,1.26,-1.07,-.006,.084)
    aabb('KitchenFloor',-5.14,-5.617,-1.923,-.887,-.006,.08)
    aabb('NorthWall',-5.14,4.766,5.14,5.05,0,3.3)
    aabb('HallRoof',-3.84,-.26,3.84,4.82,2.908,3.34)
    aabb('HallLintel',-.84,-.24,.84,0,2.41,3.03)
    for side in [-1,1]:
        def mirror(label,x1,y1,x2,y2,h,t=''):
            aabb(label+str(side),min(x1*side,x2*side),y1,max(x1*side,x2*side),y2,0,h,t)
        mirror('Wall',5,-8.22,5.24,4.32,1.96)
        mirror('BackFence',3.6,4.042,5.12,4.33,1.96)
        mirror('End',3.6,-.24,3.84,4.82,3.3)
        mirror('HallFront',.772,-.265,3.67,.02,3.26)
        mirror('OpenDoor',.659,-.123,.815,.66,2.46,'A06_OpenDoor'+str(side))
        mirror('Column',.97,-1.04,1.29,-.72,3.09)
        mirror('PorchColumn',3.48,-1.04,3.79,-.72,3.1)
        mirror('GateWall',1.04,-8.33,5.17,-7.94,1.94)
        mirror('Gate',0,-8.21,1.04,-7.99,2.35,'C03_Gate'+str(side))
    aabb('KitchenBack',-5.16,-5.61,-4.89,-.93,0,2.6)
    aabb('KitchenNorth',-5.04,-1.103,-1.923,-.9,0,2.6)
    aabb('KitchenSouth',-5.04,-5.61,-1.923,-5.4,0,2.6)
    aabb('KitchenRight',-2.17,-5.56,-1.935,-3.79,0,2.6)
    aabb('KitchenLeft',-2.17,-2.71,-1.935,-.918,0,2.6)
    aabb('KitchenDoor',-2.292,-4.862,-2.176,-3.779,.096,2.091,'B02_KitchenDoor')
    aabb('Ladder',4.176,-1.164,4.948,-.576,0,2.614)
    aabb('KitchenRoof',-5.1,-5.61,-1.94,-.918,2.495,2.64)
    for label,x,y,u,v,z in [
        ('Stove',-4.906,-3.66,-3.76,-1.648,1.05),('ChoppingBoard',-4.61,-1.75,-2.44,-1.14,1.02),
        ('Coal',-4.83,-5.38,-2.68,-4.54,1.05),('Well',2.216,-3.56,3.738,-2.178,1.22),
        ('Tree',3.71,-2.18,4.21,-1.514,2.58),('Garden',2.031,-7.732,4.997,-4.154,.61),
        ('Rack',-1.955,-2.59,-1.13,-1.305,1.18),('Firewood',-4.74,-6.305,-2.313,-5.55,1.15),
        ('Roadster',-3.754,-7.86,-1.85,-7.194,1.18),('TV',-3.613,1.477,-2.871,2.94,1.65),
        ('Chair',2.73,1.31,3.594,2.71,1.12),('Sideboard',-3.574,3.978,-1.347,4.8,1.35),
        ('Coffin',1.268,3.361,3.543,4.602,1.35),('OfferingTable',-1.05,3.866,1.05,4.784,1.37),
        ('Pickles',1.832,-.833,3.091,-.31,.71),('Tools',-1.947,-5.39,-1.537,-4.18,1.35)]:
        aabb(label,x,y,u,v,0,z)
    (ROOT/'models'/'collision.json').write_text(json.dumps(dict(unit='m',up='Z',boxes=data),indent=2),encoding='utf-8')
    bpy.ops.object.select_all(action='DESELECT')
    for o in c.objects:o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(ROOT/'models'/'collision.glb'),export_format='GLB',
        use_selection=True,export_animations=False,export_extras=True)
    c.hide_render=c.hide_viewport=True
