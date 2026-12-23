# One sun for the town and for every building in it.
import bpy,math
from mathutils import Vector
def sahne(S,exposure=.35):
    sun=bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN')); sun.data.energy=4.6; sun.data.angle=math.radians(1.6); sun.data.color=(1,.86,.66); S.collection.objects.link(sun)
    r2=1/math.sqrt(2); right,view=Vector((r2,r2,0)),Vector((r2,-r2,0)); to=(-right*.92+view*.38).normalized()*math.cos(math.radians(38))+Vector((0,0,math.sin(math.radians(38)))); sun.rotation_euler=to.to_track_quat('Z','Y').to_euler()
    S.world=bpy.data.worlds.new('w'); S.world.use_nodes=True; bg=S.world.node_tree.nodes['Background']; bg.inputs[0].default_value=(.52,.66,.92,1); bg.inputs[1].default_value=.62
    S.view_settings.view_transform='AgX'; S.view_settings.look='AgX - Medium High Contrast'; S.view_settings.exposure=exposure
