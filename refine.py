import bpy, os
root=os.path.dirname(os.path.abspath(__file__))
s=bpy.context.scene
# Balanced lighting: no artificial blue/orange color cast, lower-contrast window panes, deeper steel tonality.
s.view_settings.exposure=-.25
s.view_settings.look='AgX - Medium High Contrast'
s.world.node_tree.nodes['Background'].inputs[1].default_value=.18
for l in bpy.data.lights:
 if l.type=='AREA': l.energy*=.62
m=bpy.data.materials['Window daylight backing'];p=m.node_tree.nodes['Principled BSDF'];p.inputs['Emission Strength'].default_value=.20
m=bpy.data.materials['Linear light diffuser'];m.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=1.6
# Keep main view wide enough to show production zones, bring work surfaces closer in image.
from mathutils import Vector
cam=bpy.data.objects['01 Eye-level / machining and casting'];cam.location=(.8,-5.7,1.72);cam.rotation_euler=(Vector((.15,3.55,1.48))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=25
s.camera=cam
s.render.engine='BLENDER_EEVEE_NEXT';s.render.resolution_x=1440;s.render.resolution_y=900;s.render.resolution_percentage=100
s.eevee.taa_render_samples=64
s.render.filepath=os.path.join(root,'renders','workshop_view_refined.png')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(root,'Workshop_3D_refined.blend'))
bpy.ops.render.render(write_still=True)
