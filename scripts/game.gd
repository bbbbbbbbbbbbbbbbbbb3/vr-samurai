extends Node
# Autoload `Game`: progression, skill trees, loot, endings, save/load.
signal xp_changed; signal leveled_up(level:int); signal boss_down(island_id:String); signal endgame_unlocked; signal message(text:String)

const TREES := {
	"buccaneer": ["Swordsmanship","Katana mastery","Reload speed","Zipline mobility"],
	"survivalist": ["Climb stamina","Max health","Tent durability","Sailing speed"],
	"bardic": ["Aura radius","Sonic damage","Rhythm forgiveness"],
	"kuro": ["Rune speed","Spell potency","Kuro mana pool","Shapeshift duration"],
	"beastmaster": ["Dog damage","Sniff range","Pack loyalty"],
	"genjutsu": ["Illusion duration","Clone count","Fear potency"],
}
var level := 1; var xp := 0; var skill_points := 0; var gold := 0
var skills := {}                    # "tree/skill" -> rank
var bosses_down := {}               # island_id -> true
var loot := []                      # cursed treasures
var totems := {}                    # "raven","golem","wolf","disguise" -> true
var scrolls := {}                   # "abyssal_flame","void_rift","blade_infusion","beast_domination"
var kuro_unlocked := false
var ending := ""                    # "pardon" | "empire" | ""
var skin_color := Color(0.85, 0.65, 0.5)
var inventory := {"meat": 3, "potion": 2, "stick": 2, "whistle": 1}
var dog_name := ""; var dog_breed := ""; var dog_loyalty := 0.0

func xp_needed() -> int: return 100 + (level - 1) * 75

func add_xp(n: int) -> void:
	xp += n
	while xp >= xp_needed():
		xp -= xp_needed(); level += 1; skill_points += 1
		leveled_up.emit(level); message.emit("Level %d! +1 skill point" % level)
	xp_changed.emit()

func rank(tree: String, skill: String) -> int: return skills.get(tree + "/" + skill, 0)
func bonus(tree: String, skill: String, per_rank := 0.1) -> float: return 1.0 + rank(tree, skill) * per_rank

func spend(tree: String, skill: String) -> bool:
	if skill_points <= 0 or rank(tree, skill) >= 5: return false
	skill_points -= 1; skills[tree + "/" + skill] = rank(tree, skill) + 1; return true

func mandatory_cleared() -> int:
	var n := 0
	for d in Islands.list:
		if d.mandatory and bosses_down.has(d.id): n += 1
	return n

func defeat_boss(island_id: String) -> void:
	if bosses_down.has(island_id): return
	bosses_down[island_id] = true; add_xp(500); gold += 1000
	loot.append("Cursed relic of " + island_id)
	boss_down.emit(island_id)
	if island_id == "kurogane": kuro_unlocked = true; message.emit("Kuro Magic unlocked!")
	if mandatory_cleared() == 11: endgame_unlocked.emit(); message.emit("Royal Capital unlocked - choose your ending!")

func choose_ending(which: String) -> void:
	ending = which
	message.emit("ROYAL PARDON - you are a legitimate noble!" if which == "pardon" else "PIRATE EMPIRE - you rule the seas!")

func save_game() -> void:
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	if f == null:
		push_error("Could not open save file: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify({"level":level,"xp":xp,"sp":skill_points,"gold":gold,"skills":skills,"bosses":bosses_down,
		"loot":loot,"totems":totems,"scrolls":scrolls,"kuro":kuro_unlocked,"ending":ending,"skin":skin_color.to_html(),
		"dog":[dog_name,dog_breed,dog_loyalty],"inv":inventory}))
	f.close()

func load_game() -> bool:
	if not FileAccess.file_exists("user://save.json"): return false
	var parsed := JSON.new()
	var error := parsed.parse(FileAccess.get_file_as_string("user://save.json"))
	if error != OK:
		push_error("Save file is invalid JSON: %s" % parsed.get_error_message())
		return false
	var d = parsed.data
	if typeof(d) != TYPE_DICTIONARY: return false
	level = d.get("level", level); xp = d.get("xp", xp); skill_points = d.get("sp", skill_points); gold = d.get("gold", gold)
	skills = d.get("skills", skills); bosses_down = d.get("bosses", bosses_down); loot = d.get("loot", loot)
	totems = d.get("totems", totems); scrolls = d.get("scrolls", scrolls); kuro_unlocked = d.get("kuro", kuro_unlocked)
	ending = d.get("ending", ending); skin_color = Color.html(d.get("skin", skin_color.to_html()))
	inventory = d.get("inv", inventory)
	var dog_data: Array = d.get("dog", [dog_name, dog_breed, dog_loyalty])
	dog_name = dog_data[0] if dog_data.size() > 0 else ""
	dog_breed = dog_data[1] if dog_data.size() > 1 else ""
	dog_loyalty = dog_data[2] if dog_data.size() > 2 else 0.0
	return true
