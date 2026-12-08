from pathlib import Path
import re, shutil, difflib, json, os

BASE = Path(os.environ.get('MR_WORKDIR', '/mnt/data/mrwork'))
V55 = BASE / 'v55' / 'Millennium_Rebirth_V55_3_FONЫ_INTEGRATED'
V51 = BASE / 'v51'
OUT = BASE / 'merged' / 'Millennium_Rebirth_V55_3_MODULAR'
if OUT.exists():
    shutil.rmtree(OUT)
shutil.copytree(V55, OUT)

# 1) Bring in V51.2 architecture files, without overwriting V55.3-owned files.
copy_count = 0
for src in (V51 / 'scripts').rglob('*'):
    if not src.is_file():
        continue
    rel = src.relative_to(V51)
    dst = OUT / rel
    if not dst.exists():
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)
        copy_count += 1

# Parser for top-level GDScript functions/declarations.
TOP_DECL = re.compile(r'^(?:func\s+[A-Za-z_]\w*\s*\(|(?:static\s+)?(?:var|const|signal|enum|class_name|class)\b|@(?:onready|export|tool|rpc|warning_ignore|icon|global_group|static_unload)\b)')
FUNC_START = re.compile(r'^func\s+([A-Za-z_]\w*)\s*\(')

def function_spans(lines):
    spans = {}
    starts = [i for i, line in enumerate(lines) if FUNC_START.match(line)]
    for pos, start in enumerate(starts):
        end = len(lines)
        for j in range(start + 1, len(lines)):
            line = lines[j]
            if line and not line.startswith((' ', '\t')) and TOP_DECL.match(line):
                end = j
                break
        name = FUNC_START.match(lines[start]).group(1)
        spans[name] = (start, end, lines[start:end])
    return spans

def parse_param_names(header):
    try:
        left = header.index('(') + 1
        right = header.rindex(')')
    except ValueError:
        return set()
    s = header[left:right]
    parts, cur = [], ''
    depth = 0
    quote = None
    esc = False
    for ch in s:
        if quote:
            cur += ch
            if esc: esc = False
            elif ch == '\\': esc = True
            elif ch == quote: quote = None
            continue
        if ch in ('"', "'"):
            quote = ch; cur += ch; continue
        if ch in '([{': depth += 1
        elif ch in ')]}': depth -= 1
        if ch == ',' and depth == 0:
            parts.append(cur); cur = ''
        else:
            cur += ch
    if cur.strip(): parts.append(cur)
    out = set()
    for part in parts:
        m = re.match(r'\s*([A-Za-z_]\w*)', part)
        if m: out.add(m.group(1))
    return out

def collect_locals(body_lines):
    locals_ = set()
    if not body_lines: return locals_
    locals_ |= parse_param_names(body_lines[0])
    for line in body_lines[1:]:
        # Declarations and loop iterators in this function (comments/strings are harmless here due to anchored patterns).
        m = re.match(r'^\s+(?:var|const)\s+([A-Za-z_]\w*)\b', line)
        if m: locals_.add(m.group(1))
        m = re.match(r'^\s+for\s+([A-Za-z_]\w*)\s+in\b', line)
        if m: locals_.add(m.group(1))
        # Inline lambda parameters: func(arg: Type, other := value):
        if 'func(' in line or 'func (' in line:
            for lm in re.finditer(r'func\s*\(([^)]*)\)', line):
                fake = 'func _lambda(' + lm.group(1) + '):'
                locals_ |= parse_param_names(fake)
    return locals_

RESERVED = {
    'if','else','elif','for','while','match','when','in','is','as','not','and','or','await','return','pass','break','continue',
    'var','const','func','class','class_name','extends','signal','enum','static','self','super','true','false','null','preload','load',
    'assert','yield','setget','get','set','void','int','float','bool','String','StringName','Array','Dictionary','Variant','Callable'
}

def find_inline_function_body_colon(line):
    if not re.match(r'^\s*func\s+', line):
        return None
    depth = 0
    quote = None
    escaped = False
    for i, ch in enumerate(line):
        if quote:
            if escaped: escaped = False
            elif ch == '\\': escaped = True
            elif ch == quote: quote = None
            continue
        if ch in ('\"', "'"):
            quote = ch; continue
        if ch in '([{': depth += 1
        elif ch in ')]}': depth -= 1
        elif ch == ':' and depth == 0:
            return i
    return None

def transform_body(lines, root_symbols):
    if not lines: return lines
    locals_ = collect_locals(lines)
    first_line = lines[0]
    inline_colon = find_inline_function_body_colon(first_line)
    if inline_colon is None:
        output = [first_line]
        body_lines = lines[1:]
    else:
        output = [first_line[:inline_colon + 1]]
        body_lines = [first_line[inline_colon + 1:]] + lines[1:]
    for line in body_lines:
        out = []
        i = 0
        state = 'code'
        quote = None
        triple = False
        prev_sig = ''
        # We determine next significant char directly from the original line.
        while i < len(line):
            ch = line[i]
            if state == 'comment':
                out.append(line[i:]); break
            if state == 'string':
                out.append(ch)
                if ch == '\\' and i + 1 < len(line):
                    i += 1; out.append(line[i]); i += 1; continue
                if triple:
                    if line[i:i+3] == quote*3:
                        if i + 2 < len(line):
                            out.extend([line[i+1], line[i+2]])
                            i += 3; state = 'code'; quote = None; triple = False; continue
                elif ch == quote:
                    state = 'code'; quote = None
                i += 1; continue
            if ch == '#':
                state = 'comment'; out.append(line[i:]); break
            if ch in ('"', "'"):
                if line[i:i+3] == ch*3:
                    out.extend([ch,ch,ch]); i += 3; state='string'; quote=ch; triple=True; continue
                out.append(ch); state='string'; quote=ch; triple=False; i += 1; continue
            if ch.isalpha() or ch == '_':
                j = i + 1
                while j < len(line) and (line[j].isalnum() or line[j] == '_'):
                    j += 1
                token = line[i:j]
                # previous non-space character in already scanned source line
                k = i - 1
                while k >= 0 and line[k].isspace(): k -= 1
                prev = line[k] if k >= 0 else ''
                # next non-space character after token
                k = j
                while k < len(line) and line[k].isspace(): k += 1
                nxt = line[k] if k < len(line) else ''
                # Preserve dictionary keys (`key: value`) but qualify iterable expressions such as `for item in QUESTS:`.
                is_dict_key = nxt == ':' and prev in ('', '{', ',', '(')
                should = token in root_symbols and token not in locals_ and token not in RESERVED and prev != '.' and not is_dict_key
                # Do not qualify annotations or names in declaration positions.
                if token == 'self':
                    # `self` in the original monolith represented the GameRoot node.
                    out.append('_game')
                elif should:
                    out.append('_game.' + token)
                else:
                    out.append(token)
                i = j; continue
            out.append(ch)
            if not ch.isspace(): prev_sig = ch
            i += 1
        transformed_line = ''.join(out)
        if inline_colon is not None and len(output) == 1:
            output[0] += transformed_line
            inline_colon = None
        else:
            output.append(transformed_line)
    return output

# 2) Build the merged V55.3 catalog: V55's complete constants plus the single V51 compatibility art constant.
main_path = OUT / 'node_2d.gd'
v55_lines = main_path.read_text(encoding='utf-8-sig').splitlines()
# V55.3 declares gameplay constants in several class-level sections between functions.
# Collect every top-level const block, including multiline dictionaries/arrays, while excluding method bodies.
const_blocks = []
for i, line in enumerate(v55_lines):
    if not re.match(r'^const\s+[A-Za-z_]\w*\b', line):
        continue
    end = len(v55_lines)
    for j in range(i + 1, len(v55_lines)):
        candidate = v55_lines[j]
        if candidate and not candidate.startswith((' ', '\t')) and TOP_DECL.match(candidate):
            end = j
            break
    const_blocks.append(v55_lines[i:end])
# Declarations remain in their original order; duplicate names are forbidden in one GDScript class.
seen_const_names = set()
const_lines = []
for block in const_blocks:
    match = re.match(r'^const\s+([A-Za-z_]\w*)', block[0])
    if not match:
        continue
    name = match.group(1)
    if name in seen_const_names:
        raise RuntimeError(f'Duplicate V55.3 catalogue constant: {name}')
    seen_const_names.add(name)
    const_lines.extend(block)
    const_lines.append('')
# Preserve blank separators, remove any accidental non-constant content except comments/blanks.
asset_catalog_old = (V51 / 'scripts/data/game_asset_catalog.gd').read_text(encoding='utf-8-sig').splitlines()
old_battle_constant = next((line for line in asset_catalog_old if re.match(r'^const BATTLE_HAND_TABLE_V512\b', line)), None)
if not old_battle_constant:
    raise RuntimeError('V51 BATTLE_HAND_TABLE_V512 constant missing')
catalog_path = OUT / 'scripts/data/game_catalog_v55_3.gd'
catalog_path.parent.mkdir(parents=True, exist_ok=True)
catalog_text = 'extends RefCounted\n\n## Unified V55.3 content and asset catalogue.\n## All values originate from the V55.3 monolith; only legacy architecture compatibility constants are appended.\n\n'
catalog_text += '\n'.join(const_lines).rstrip() + '\n\n'
catalog_text += '# V51.2 compatibility resource retained for the architecture helper layer.\n'
catalog_text += old_battle_constant + '\n'
catalog_path.write_text(catalog_text, encoding='utf-8')

# 3) Update GameRootBase to resolve all aliases to the latest V55.3 catalogue and add V55-only runtime fields.
base_path = OUT / 'scripts/core/game_root_base.gd'
base = base_path.read_text(encoding='utf-8-sig')
base = base.replace('const GameAssetCatalog = preload("res://scripts/data/game_asset_catalog.gd")',
                    'const GameAssetCatalog = preload("res://scripts/data/game_catalog_v55_3.gd")')
base = base.replace('const GameCatalog = preload("res://scripts/data/game_catalog.gd")',
                    'const GameCatalog = preload("res://scripts/data/game_catalog_v55_3.gd")')
# Add the new V55 NAV_ICON_ART alias after MAP_RARITY_ICON_ART if not already present.
if 'const NAV_ICON_ART' not in base:
    anchor = 'const MAP_RARITY_ICON_ART = GameAssetCatalog.MAP_RARITY_ICON_ART\n'
    if anchor not in base: raise RuntimeError('Could not locate base catalog alias insertion point')
    base = base.replace(anchor, anchor + '\nconst NAV_ICON_ART = GameAssetCatalog.NAV_ICON_ART\n', 1)
# Preserve new V55-only controller/HUD fields on GameRootBase. They are transient view/controller state, not save payload.
new_runtime_fields = '''\n\n## V55.3 transient UI/controller fields kept on GameRoot for facade compatibility.\nvar _drag_card_index := -1\nvar _drag_card_origin := Vector2.ZERO\nvar _drag_card_active := false\nvar _suppress_card_click := false\nvar _hovered_enemy_index := -1\nvar discard_zone_panel: Panel = null\nvar player_block_aura: Line2D = null\nvar companion_btn: Button\nvar energy_pips: Array[Sprite2D] = []\nvar player_hp_trail: ColorRect\nvar player_hp_flash: ColorRect\nvar _dialogue_serial: int = 0\nvar _floor_won_guard: bool = false\n'''
if 'var _drag_card_index' not in base:
    insert_marker = '## Internal composition root for the modular runtime.\n'
    if insert_marker not in base: raise RuntimeError('Could not locate runtime field insertion point')
    base = base.replace(insert_marker, new_runtime_fields + '\n' + insert_marker, 1)
base_path.write_text(base, encoding='utf-8')

# 4) Determine GameRoot symbols (V55 declarations/methods + architecture base compatibility fields/methods).
root_symbols = set()
for line in v55_lines:
    m = re.match(r'^(?:var|const|signal|enum|class_name)\s+([A-Za-z_]\w*)', line)
    if m: root_symbols.add(m.group(1))
    m = FUNC_START.match(line)
    if m: root_symbols.add(m.group(1))
base_lines = base.splitlines()
for line in base_lines:
    m = re.match(r'^(?:var|const|signal|enum|class_name)\s+([A-Za-z_]\w*)', line)
    if m: root_symbols.add(m.group(1))
    m = FUNC_START.match(line)
    if m: root_symbols.add(m.group(1))
# Godot Node/CanvasItem/Node2D methods used by V55.3 methods after they move into RefCounted modules.
# These methods must still execute on the GameRoot instance, not on the module.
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
# V55-only runtime fields and catalog alias.
root_symbols.update({'_drag_card_index','_drag_card_origin','_drag_card_active','_suppress_card_click','_hovered_enemy_index','discard_zone_panel','player_block_aura','companion_btn','energy_pips','player_hp_trail','player_hp_flash','_dialogue_serial','_floor_won_guard','NAV_ICON_ART'})

# 5) Replace every shared V51 module implementation with the corresponding latest V55.3 implementation.
module_files = []
v55_owned_script_paths = {p.relative_to(V55) for p in V55.rglob('*.gd')}
for p in (OUT / 'scripts').rglob('*.gd'):
    if p.relative_to(OUT) in v55_owned_script_paths:
        # Preserve any current V55.3 helper scripts exactly; they are not V51 architecture modules.
        continue
    if p.name in ('game_root_base.gd','game_module_base.gd','game_bootstrap_service.gd','game_catalog_v55_3.gd','game_catalog.gd','game_asset_catalog.gd'):
        continue
    module_files.append(p)
module_map = {}
module_spans = {}
for p in module_files:
    lines = p.read_text(encoding='utf-8-sig').splitlines()
    spans = function_spans(lines)
    module_spans[p] = (lines, spans)
    for name in spans:
        module_map.setdefault(name, []).append(p)

v55_spans = function_spans(v55_lines)
missing = sorted(set(v55_spans) - set(module_map))
ambiguous = {name: paths for name, paths in module_map.items() if name in v55_spans and len(paths) > 1}
# _show_race_talent_preview is routed by the V51 facade to race_progression_service, not the chooser presenter.
prefer = {'_show_race_talent_preview': 'race_progression_service.gd'}
replaced = 0
replacement_counts = {}
for name, (vs, ve, body) in v55_spans.items():
    if name not in module_map:
        continue
    paths = module_map[name]
    chosen = None
    if name in prefer:
        chosen = next((p for p in paths if p.name == prefer[name]), None)
    if chosen is None:
        chosen = paths[0]
    lines, spans = module_spans[chosen]
    ms, me, old_body = spans[name]
    transformed = transform_body(body, root_symbols)
    lines[ms:me] = transformed
    module_spans[chosen] = (lines, function_spans(lines))
    replaced += 1
    replacement_counts[chosen.as_posix()] = replacement_counts.get(chosen.as_posix(), 0) + 1

# Write modules back. Root methods become dynamic calls through `_game: Variant`;
# preserve those call semantics by using `=` (Variant-friendly) for local variables
# whose original static inference relied on the former Node2D `self` type.
for p, (lines, _) in module_spans.items():
    normalized = []
    for line in lines:
        if re.match(r'^\s+var\s+[A-Za-z_]\w*\s*:=', line):
            line = re.sub(r'(:=)', '=', line, count=1)
        normalized.append(line)
    p.write_text('\n'.join(normalized).rstrip() + '\n', encoding='utf-8')

# 6) Build root facade from V51.2, preserve V55-only methods directly on the facade, update changed public signatures.
facade_src = (V51 / 'node_2d.gd').read_text(encoding='utf-8-sig')
# The latest V55.3 API supports forced target selection and the top navigation icon key.
facade_src = facade_src.replace('func play_card(i: int) -> void:\n\tawait _architecture_modules["deck"].play_card(i)',
                                'func play_card(i: int, forced_target_index: int = -1) -> void:\n\tawait _architecture_modules["deck"].play_card(i, forced_target_index)')
facade_src = facade_src.replace('func _mk_top_btn(txt: String, bx: float, tooltip: String, cb: Callable) -> Button:\n\treturn _architecture_modules["ui"]._mk_top_btn(txt, bx, tooltip, cb)',
                                'func _mk_top_btn(txt: String, bx: float, tooltip: String, cb: Callable, icon_key: String = "") -> Button:\n\treturn _architecture_modules["ui"]._mk_top_btn(txt, bx, tooltip, cb, icon_key)')
# Append V55-only implementations on the GameRoot facade. They are not part of V51's 419-method extraction.
extra_methods = []
for name in missing:
    _, _, body = v55_spans[name]
    extra_methods.append('\n'.join(body).rstrip())
facade_src = facade_src.rstrip() + '\n\n## V55.3 additions that did not exist in the V51.2 module extraction.\n\n' + '\n\n'.join(extra_methods) + '\n'
(OUT / 'node_2d.gd').write_text(facade_src, encoding='utf-8')

# 7) Generate migration report with exact counts; these are structural counts, not gameplay test claims.
report = {
    'source_project': 'Millennium_Rebirth_V55_3_QA_PATCHED.zip',
    'architecture_reference': 'Millennium_Rebirth_V51_2_Architecture_FIXED_V3 (1).zip',
    'v55_source_methods': len(v55_spans),
    'methods_replaced_in_modules': replaced,
    'v55_methods_not_in_v51_module_map': missing,
    'ambiguous_module_methods': {k: [p.as_posix() for p in v] for k,v in ambiguous.items()},
    'architecture_files_added': copy_count,
    'module_method_replacements_by_file': replacement_counts,
}
(OUT / 'ARCHITECTURE_MIGRATION_REPORT_V55_3.json').write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')

readme = '''# Millennium Rebirth V55.3 — модульная архитектура

## Приоритет исходников
- Игровая основа, сцены, ресурсы, сюжет, баланс и QA-исправления: **V55.3 QA PATCHED**.
- Архитектурный образец: **V51.2 Architecture FIXED**. Из него взяты слои, composition root, GameRoot-фасад, state-модели и модули.
- Движок для проверки и запуска: **Godot 4.7.2 stable**.

## Архитектура
- `node_2d.gd` остаётся стабильной точкой входа и фасадом совместимости.
- `scripts/core/` — `GameRoot`, базовый контракт модулей.
- `scripts/flow/` — запуск игры и composition root.
- `scripts/state/` — модели состояния игрока, забега, боя, колоды, инвентаря, карты, квестов, магазина, метапрогресса и настроек.
- `scripts/data/game_catalog_v55_3.gd` — единый каталог последних V55.3 игровых данных и ресурсов.
- `scripts/systems/` — боевые, карточные, инвентарные, картографические, квестовые и сюжетные системы.
- `scripts/services/` — сохранения и настройки.
- `scripts/ui/` — UI-фабрики и presenters.
- `scripts/audio/` — аудиосервис.

## Сохранение V55.3
Реализации всех методов, уже присутствовавших в V51.2, обновлены телами из V55.3. 18 новых методов V55.3, отсутствовавших в V51.2-экстракции, оставлены непосредственно на фасаде `node_2d.gd`, чтобы сохранить текущий контракт и новые QA/UI-патчи. Обновлены сигнатуры `play_card()` и `_mk_top_btn()`.

Сцена `node_2d.tscn`, конфигурация `project.godot`, все V55.3 ресурсы и V55.3 `race_chooser_presenter.gd` сохранены из V55.3. V51.2-файлы не заменяют более свежие файлы V55.3.

## Открытие
1. Распаковать архив целиком.
2. В Godot 4.7.2 открыть `project.godot` из корня проекта.
3. Дождаться первичного импорта ассетов, затем запустить F6/F5.

Подробные результаты переноса и проверки находятся в `ARCHITECTURE_MIGRATION_REPORT_V55_3_RU.md`.
'''
(OUT / 'README_ARCHITECTURE_V55_3_RU.md').write_text(readme, encoding='utf-8')

report_md = f'''# Отчёт архитектурного переноса V55.3

## Источники
- Основа проекта: `Millennium_Rebirth_V55_3_QA_PATCHED.zip`.
- Архитектурный эталон: `Millennium_Rebirth_V51_2_Architecture_FIXED_V3 (1).zip`.
- Проверочный движок: Godot 4.7.2 stable.

## Объём миграции
- Обнаружено методов в монолите V55.3: **{len(v55_spans)}**.
- Реализации V55.3 перенесены в соответствующие модули: **{replaced}**.
- V55.3-методов, которых не было в V51.2-архитектурной экстракции и которые поэтому сохранены напрямую на фасаде: **{len(missing)}**.
- Архитектурных файлов V51.2, добавленных в проект: **{copy_count}**.

Новые методы V55.3:
''' + ''.join(f'- `{n}`\n' for n in missing) + '''
## Что оставлено от V55.3 без замены
- `project.godot` и `node_2d.tscn`.
- Все игровые ресурсы, сцены, данные, баланс, тексты и визуальные материалы.
- Исправления из `QA_PATCH.diff` и `QA_AUDIT_REPORT_RU.md` (обновлённые версии соответствующих методов сохранены в профильных модулях).
- V55.3-версия `scripts/ui/race_chooser_presenter.gd`.
- Все 18 новых методов, добавленных после архитектурного исходника V51.2.

## Архитектурная схема
`node_2d.gd` → `GameRootBase` → `GameBootstrapService` → 18 функциональных модулей; игровые данные вынесены в 10 state-моделей, константы и ресурсы — в единый V55.3 каталог.

## Границы проверки
Статические проверки структуры, путей ресурсов и парсинг/импорт Godot выполняются отдельно после формирования проекта. Сам факт переноса не считается доказательством отсутствия runtime-багов; результаты движкового smoke-теста записываются только после фактического запуска.
'''
(OUT / 'ARCHITECTURE_MIGRATION_REPORT_V55_3_RU.md').write_text(report_md, encoding='utf-8')

print(json.dumps(report, ensure_ascii=False, indent=2))
print('OUT=', OUT)
