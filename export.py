import os,bpy
os.chdir(os.path.dirname(os.path.abspath(__file__)))
s=bpy.context.scene
bpy.ops.object.select_all(action='DESELECT')
for ob in s.objects:
 if ob.type in ('MESH','FONT','CURVE'):ob.select_set(True)
bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
bpy.ops.object.convert(target='MESH')
for m in bpy.data.materials:
 if m.use_nodes:
  p=m.node_tree.nodes.get('Principled BSDF')
  if p:
   for k in ['Base Color','Normal']:
    for link in list(p.inputs[k].links):m.node_tree.links.remove(link)
   p.inputs['Base Color'].default_value=m.diffuse_color
bpy.ops.export_scene.gltf(filepath=os.path.abspath('game/assets/workshop.glb'),export_format='GLB',export_apply=True,export_lights=False,export_cameras=False)
