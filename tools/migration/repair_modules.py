import re, json, os
from pathlib import Path
BASE=Path(os.environ.get('MR_WORKDIR', '/mnt/data/mrwork'))
V55=BASE/'v55'/'Millennium_Rebirth_V55_3_FONЫ_INTEGRATED'
OUT=BASE/'merged'/'Millennium_Rebirth_V55_3_MODULAR'
script=(BASE/'merge_architecture.py').read_text(encoding='utf-8')
segment=script[script.index('# Parser for top-level GDScript functions/declarations.'):script.index('# 2) Build the merged V55.3 catalog:')]
ns={'re':re}
exec(segment,ns)
TOP_DECL=ns['TOP_DECL']; FUNC_START=ns['FUNC_START']; function_spans=ns['function_spans']; transform_body=ns['transform_body']
root_symbols=set()
for line in (V55/'node_2d.gd').read_text(encoding='utf-8-sig').splitlines():
    m=re.match(r'^(?:var|const|signal|enum|class_name)\s+([A-Za-z_]\w*)',line)
    if m: root_symbols.add(m.group(1))
    m=FUNC_START.match(line)
    if m: root_symbols.add(m.group(1))
base=(OUT/'scripts/core/game_root_base.gd').read_text(encoding='utf-8-sig')
for line in base.splitlines():
    m=re.match(r'^(?:var|const|signal|enum|class_name)\s+([A-Za-z_]\w*)',line)
    if m: root_symbols.add(m.group(1))
    m=FUNC_START.match(line)
    if m: root_symbols.add(m.group(1))
root_symbols.update({
    'add_child','remove_child','add_sibling','get_tree','get_viewport','get_global_mouse_position',
    'get_local_mouse_position','get_viewport_rect','get_children','get_node','get_node_or_null',
    'find_child','has_node','get_child','get_child_count','get_parent','call_deferred','queue_free',
    'is_inside_tree','is_queued_for_deletion','create_tween','set_process','set_process_input',
    'set_process_unhandled_input','is_processing','request_ready','get_path','get_instance_id',
    'get_meta','set_meta','has_meta','to_global','to_local','get_global_transform',
    'get_canvas_transform','get_world_2d','queue_redraw','get_tree_string','get_tree_string_pretty',
    'get_multiplayer','get_translation','get_rotation','get_scale','get_global_position',
    'get_position','set_position','set_global_position','set_global_rotation','set_global_scale',
    'get_global_rotation','get_global_scale','get_canvas_item','get_modulate','set_modulate',
    'get_visible','show','hide','grab_focus','release_focus','is_visible_in_tree'
})
changed=[]
for p in (OUT/'scripts').rglob('*.gd'):
    if p.name in ('game_root_base.gd','game_module_base.gd','game_bootstrap_service.gd','game_catalog_v55_3.gd','game_catalog.gd','game_asset_catalog.gd'):
        continue
    lines=p.read_text(encoding='utf-8-sig').splitlines()
    if not any('game_module_base.gd' in line for line in lines[:4] if line.lstrip().startswith('extends ')):
        continue
    spans=function_spans(lines)
    for name,(start,end,body) in sorted(spans.items(), key=lambda x:x[1][0], reverse=True):
        transformed=transform_body(body,root_symbols)
        lines[start:end]=transformed
    updated='\n'.join(lines).rstrip()+'\n'
    old=p.read_text(encoding='utf-8-sig')
    if updated != old:
        p.write_text(updated,encoding='utf-8')
        changed.append(str(p.relative_to(OUT)))
print(json.dumps({'root_symbols':len(root_symbols),'files_changed':changed},ensure_ascii=False,indent=2))
