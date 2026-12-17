extends Node2D

const SAVE_PATH = "user://legend3_save.json"
var hero_class := ""
var hero_pos := Vector2(640, 360)
var monsters: Array[Dictionary] = []
var xp := 0
var level := 1
var gold := 0
var kills := 0
var hp := 100
var attack_timer := 0.0
var spawn_timer := 0.0
var boss_spawned := false
var move_vector := Vector2.ZERO
var touch_id := -1
var message := "选择职业开始玛法远征"
var joystick_center := Vector2(115, 590)
var joystick_pos := joystick_center

func _ready():
    randomize()
    load_game()

func _process(delta):
    if hero_class == "":
        queue_redraw()
        return
    hero_pos += move_vector * 230.0 * delta
    hero_pos.x = clamp(hero_pos.x, 35.0, 1245.0)
    hero_pos.y = clamp(hero_pos.y, 90.0, 685.0)
    attack_timer -= delta
    spawn_timer -= delta
    if spawn_timer <= 0 and monsters.size() < 9 and not boss_spawned:
        spawn_monster(false)
        spawn_timer = 2.0
    for i in range(monsters.size() - 1, -1, -1):
        var m = monsters[i]
        var dir: Vector2 = hero_pos - m.pos
        if dir.length() > 34:
            m.pos += dir.normalized() * (75.0 if not m.boss else 48.0) * delta
        else:
            m.cooldown -= delta
            if m.cooldown <= 0:
                hp -= 5 if not m.boss else 14
                m.cooldown = 1.0
                if hp <= 0:
                    hp = 100
                    hero_pos = Vector2(640, 360)
                    message = "你已复活，继续远征！"
        monsters[i] = m
    if attack_timer <= 0:
        var target := -1
        var best := 170.0
        for i in range(monsters.size()):
            var d = hero_pos.distance_to(monsters[i].pos)
            if d < best:
                best = d
                target = i
        if target >= 0:
            monsters[target].hp -= 28 if hero_class == "战士" else 22
            attack_timer = 0.65
            if monsters[target].hp <= 0:
                var dead = monsters[target]
                monsters.remove_at(target)
                kills += 1
                xp += 20 if not dead.boss else 250
                gold += randi_range(3, 15) if not dead.boss else 200
                if xp >= level * 100:
                    xp -= level * 100
                    level += 1
                    hp = min(100, hp + 25)
                    message = "升级了！当前等级 %d" % level
                if dead.boss:
                    message = "赤月魔王已被击败！获得大量金币"
                elif kills >= 10 and not boss_spawned:
                    boss_spawned = true
                    spawn_monster(true)
                    message = "赤月魔王降临！"
                elif randf() < 0.35:
                    message = "怪物掉落了药水/装备！靠近继续战斗"
    queue_redraw()

func spawn_monster(boss: bool):
    var p = Vector2(randf_range(100, 1180), randf_range(140, 650))
    if p.distance_to(hero_pos) < 250:
        p.x = 1100 if hero_pos.x < 640 else 180
    monsters.append({"pos":p, "hp":180 if boss else 60, "boss":boss, "cooldown":1.0})

func _draw():
    draw_rect(Rect2(0, 0, 1280, 720), Color("#263b2d"))
    for x in range(0, 1280, 64):
        for y in range(80, 720, 64):
            draw_rect(Rect2(x, y, 62, 62), Color("#2c4935"), false, 1.0)
    draw_rect(Rect2(0, 0, 1280, 78), Color("#151b24"))
    draw_string(ThemeDB.fallback_font, Vector2(25, 32), "玛法远征  |  %s  Lv.%d  HP:%d  EXP:%d  金币:%d  击杀:%d" % [hero_class, level, hp, xp, gold, kills], HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(25, 62), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#f6d27a"))
    if hero_class == "":
        draw_string(ThemeDB.fallback_font, Vector2(470, 235), "选择你的职业", HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color.WHITE)
        draw_button(Rect2(280, 300, 200, 90), "战士")
        draw_button(Rect2(540, 300, 200, 90), "法师")
        draw_button(Rect2(800, 300, 200, 90), "道士")
        return
    draw_circle(hero_pos, 23, Color("#e8d18b"))
    draw_circle(hero_pos + Vector2(0, -28), 11, Color("#f2c9a0"))
    draw_string(ThemeDB.fallback_font, hero_pos + Vector2(-25, 48), hero_class, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
    for m in monsters:
        draw_circle(m.pos, 28 if m.boss else 17, Color("#a22e38") if m.boss else Color("#6c9a54"))
        draw_string(ThemeDB.fallback_font, m.pos + Vector2(-30, -25), "赤月魔王" if m.boss else "怪物", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
        draw_rect(Rect2(m.pos.x-22, m.pos.y+22, 44, 5), Color("#552222"))
        draw_rect(Rect2(m.pos.x-22, m.pos.y+22, 44.0 * float(m.hp) / (180.0 if m.boss else 60.0), 5), Color("#e34b4b"))
    draw_circle(joystick_center, 62, Color(0.1,0.1,0.1,0.45))
    draw_circle(joystick_pos, 27, Color(0.8,0.8,0.8,0.65))
    draw_button(Rect2(1080, 555, 150, 85), "技能")
    draw_button(Rect2(1080, 650, 150, 55), "药水")

func draw_button(r: Rect2, label: String):
    draw_rect(r, Color("#7b512b"), true)
    draw_rect(r, Color("#e8c27b"), false, 3)
    draw_string(ThemeDB.fallback_font, r.position + Vector2(20, r.size.y/2+8), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color.WHITE)

func _input(event):
    if event is InputEventScreenTouch:
        if event.pressed:
            if hero_class == "":
                if Rect2(280,300,200,90).has_point(event.position): choose_class("战士")
                elif Rect2(540,300,200,90).has_point(event.position): choose_class("法师")
                elif Rect2(800,300,200,90).has_point(event.position): choose_class("道士")
            elif event.position.distance_to(joystick_center) < 100:
                touch_id = event.index
                update_joystick(event.position)
            elif Rect2(1080,650,150,55).has_point(event.position):
                hp = min(100, hp + 35)
                message = "使用了生命药水"
            elif Rect2(1080,555,150,85).has_point(event.position):
                for i in range(monsters.size()):
                    if hero_pos.distance_to(monsters[i].pos) < 300:
                        monsters[i].hp -= 65
                message = "释放职业技能！"
        elif event.index == touch_id:
            touch_id = -1
            move_vector = Vector2.ZERO
            joystick_pos = joystick_center
    elif event is InputEventScreenDrag and event.index == touch_id:
        update_joystick(event.position)
    elif event is InputEventMouseButton and event.pressed:
        if hero_class == "":
            if Rect2(280,300,200,90).has_point(event.position): choose_class("战士")
            elif Rect2(540,300,200,90).has_point(event.position): choose_class("法师")
            elif Rect2(800,300,200,90).has_point(event.position): choose_class("道士")
        elif Rect2(1080,650,150,55).has_point(event.position):
            hp = min(100, hp + 35)
        elif Rect2(1080,555,150,85).has_point(event.position):
            for i in range(monsters.size()):
                if hero_pos.distance_to(monsters[i].pos) < 300: monsters[i].hp -= 65

func update_joystick(p: Vector2):
    var v = p - joystick_center
    if v.length() > 55: v = v.normalized() * 55
    joystick_pos = joystick_center + v
    move_vector = v / 55.0

func choose_class(c: String):
    hero_class = c
    message = "开始冒险！击败怪物，十连胜召唤赤月魔王。"
    save_game()

func save_game():
    var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if f: f.store_string(JSON.stringify({"class":hero_class,"level":level,"xp":xp,"gold":gold,"kills":kills}))

func load_game():
    if not FileAccess.file_exists(SAVE_PATH): return
    var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
    if f:
        var d = JSON.parse_string(f.get_as_text())
        if d is Dictionary:
            hero_class = d.get("class","")
            level = d.get("level",1)
            xp = d.get("xp",0)
            gold = d.get("gold",0)
            kills = d.get("kills",0)
