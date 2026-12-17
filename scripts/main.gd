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
var joystick_center := Vector2(350, 640)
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
    draw_rect(Rect2(0, 0, 1280, 720), Color("#18251e"))
    draw_rect(Rect2(0, 0, 1280, 560), Color("#263b2d"))
    for x in range(0, 1280, 64):
        for y in range(0, 560, 64):
            var alternate = int(x / 64 + y / 64) % 2 == 0
            draw_rect(Rect2(x, y, 62, 62), Color("#34543a") if alternate else Color("#2d4934"))
    draw_rect(Rect2(0, 250, 1280, 72), Color("#66563b"))
    draw_rect(Rect2(0, 258, 1280, 56), Color("#786344"))
    for x in range(30, 1280, 150):
        var tree_y = 115 + (int(x / 150) % 3) * 45
        draw_circle(Vector2(x, tree_y), 24, Color("#203b2a"))
        draw_circle(Vector2(x - 7, tree_y - 7), 15, Color("#416a3d"))
    draw_rect(Rect2(0, 0, 1280, 48), Color(0.06, 0.07, 0.08, 0.82))
    draw_string(ThemeDB.fallback_font, Vector2(18, 30), "玛法大陆", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#e6d4a6"))
    draw_string(ThemeDB.fallback_font, Vector2(1110, 30), "安全区外", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#d9c28c"))
    if hero_class == "":
        draw_rect(Rect2(350, 150, 580, 270), Color(0.04, 0.05, 0.05, 0.92))
        draw_string(ThemeDB.fallback_font, Vector2(500, 220), "选择你的职业", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color("#f1dfb5"))
        draw_button(Rect2(390, 270, 145, 82), "战士")
        draw_button(Rect2(568, 270, 145, 82), "法师")
        draw_button(Rect2(746, 270, 145, 82), "道士")
        return
    draw_circle(hero_pos, 18, Color("#d7bd83"))
    draw_circle(hero_pos + Vector2(0, -22), 9, Color("#f0c9a0"))
    draw_string(ThemeDB.fallback_font, hero_pos + Vector2(-22, 39), hero_class, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
    for m in monsters:
        draw_circle(m.pos, 25 if m.boss else 15, Color("#922c36") if m.boss else Color("#71934d"))
        draw_circle(m.pos + Vector2(-4, -5), 6, Color("#c4b08a"))
        draw_string(ThemeDB.fallback_font, m.pos + Vector2(-30, -29), "赤月魔王" if m.boss else "怪物", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
        draw_rect(Rect2(m.pos.x-20, m.pos.y+20, 40, 4), Color("#401b1b"))
        draw_rect(Rect2(m.pos.x-20, m.pos.y+20, 40.0 * clamp(float(m.hp) / (180.0 if m.boss else 60.0), 0.0, 1.0), 4), Color("#df4545"))
    # 经典风格底部HUD：生命球、魔法球、聊天状态栏和右侧快捷操作
    draw_rect(Rect2(0, 560, 1280, 160), Color("#171411"))
    draw_rect(Rect2(0, 560, 1280, 5), Color("#8d7047"))
    draw_orb(Vector2(88, 640), 66, Color("#8d171c"), Color("#e34a42"), float(hp) / 100.0)
    draw_orb(Vector2(230, 640), 66, Color("#123d83"), Color("#398fe0"), 0.82)
    draw_string(ThemeDB.fallback_font, Vector2(49, 645), "%d" % hp, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(194, 645), "MP", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
    draw_circle(joystick_center, 48, Color(0.55, 0.48, 0.36, 0.34))
    draw_circle(joystick_pos, 21, Color(0.83, 0.77, 0.62, 0.72))
    draw_rect(Rect2(430, 575, 455, 130), Color("#090b0d"))
    draw_rect(Rect2(430, 575, 455, 130), Color("#806744"), false, 2)
    draw_string(ThemeDB.fallback_font, Vector2(448, 600), "系统消息 | %s" % message, HORIZONTAL_ALIGNMENT_LEFT, 410, 15, Color("#e2d19d"))
    draw_string(ThemeDB.fallback_font, Vector2(448, 631), "%s Lv.%d EXP:%d 金币:%d" % [hero_class, level, xp, gold], HORIZONTAL_ALIGNMENT_LEFT, 410, 15, Color("#d8d1c0"))
    draw_string(ThemeDB.fallback_font, Vector2(448, 680), "击杀：%d" % kills, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#b9b3a5"))
    draw_button(Rect2(1000, 590, 82, 82), "技能")
    draw_button(Rect2(1100, 590, 82, 82), "攻击")
    draw_button(Rect2(1190, 590, 78, 82), "药水")

func draw_orb(center: Vector2, radius: float, dark: Color, bright: Color, fill_ratio: float):
    draw_circle(center, radius + 5, Color("#b49a68"))
    draw_circle(center, radius, Color("#08090b"))
    var filled_height = radius * 2.0 * clamp(fill_ratio, 0.0, 1.0)
    var fill_rect = Rect2(center.x - radius + 4, center.y + radius - filled_height, (radius - 4) * 2, filled_height)
    draw_rect(fill_rect, dark)
    draw_arc(center, radius - 5, 0.0, TAU, 64, bright, 4.0)
    draw_arc(center + Vector2(-8, -8), radius * 0.62, 3.5, 5.5, 32, bright, 2.0)

func draw_button(r: Rect2, label: String):
    draw_rect(r, Color("#7b512b"), true)
    draw_rect(r, Color("#e8c27b"), false, 3)
    draw_string(ThemeDB.fallback_font, r.position + Vector2(20, r.size.y/2+8), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color.WHITE)

func _input(event):
    if event is InputEventScreenTouch:
        if event.pressed:
            if hero_class == "":
                if Rect2(390,270,145,82).has_point(event.position): choose_class("战士")
                elif Rect2(568,270,145,82).has_point(event.position): choose_class("法师")
                elif Rect2(746,270,145,82).has_point(event.position): choose_class("道士")
            elif event.position.distance_to(joystick_center) < 100:
                touch_id = event.index
                update_joystick(event.position)
            elif Rect2(1190,590,78,82).has_point(event.position):
                hp = min(100, hp + 35)
                message = "使用了生命药水"
            elif Rect2(1000,590,82,82).has_point(event.position):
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
