# A tile of open sea for the maps' moving water. b3/bin/python v40/deniz_doku.py <out.png>   (640 units, twice over: cut and blended by haritaya.py)
import sys,os
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/..'); sys.path[:0]=['v40']
from arac import *; from isik import sahne
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; x,q=np.meshgrid(np.linspace(-900,900,60),np.linspace(-1400,1400,60)); z=np.full(x.shape,-70.)
g=bpy.data.materials.new('dip'); g.use_nodes=True; g.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.02,.09,.11,1); sheet(S,'dip',x,q,z,g); sheet(S,'deniz',x,q,z*0,water_mat(1.7),None,water_col(z,x,q)); sahne(S,.35); camera(S,-400,-400,400,400,1.,sys.argv[1],24); bpy.ops.render.render(write_still=True)
