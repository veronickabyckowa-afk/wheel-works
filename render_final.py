import bpy,os
root=os.path.dirname(os.path.abspath(__file__))
s=bpy.context.scene
s.render.engine='CYCLES';s.cycles.use_denoising=False;s.cycles.samples=48;s.cycles.adaptive_threshold=.10;s.render.resolution_x=1440;s.render.resolution_y=900;s.render.resolution_percentage=80
s.render.filepath=os.path.join(root,'renders','workshop_view_final.png')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(root,'Workshop_3D_Final.blend'))
bpy.ops.render.render(write_still=True)
