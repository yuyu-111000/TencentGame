extends Node

const SAVE_SERVICE_SCRIPT := preload("res://game/state/save_service.gd")
const VIEW_ROUTER_SCRIPT := preload("res://game/core/view_router.gd")
const STORY_DIRECTOR_SCRIPT := preload("res://game/core/story_director.gd")
const SCENE_VIEW_SCRIPT := preload("res://game/interaction/scene_view.gd")
const HOTSPOT_SCRIPT := preload("res://game/interaction/hotspot.gd")

const START_VIEW: StringName = &"apartment.bedroom"

@onready var _view_title: Label = %ViewTitle
@onready var _view_description: Label = %ViewDescription
@onready var _hotspots: VBoxContainer = %Hotspots
@onready var _status_label: Label = %StatusText
@onready var _day_label: Label = %Day
@onready var _game_state = get_node("/root/GameState")

var _save_service
var _view_router: ViewRouter
var _story_director: StoryDirector


func _ready() -> void:
	_save_service = SAVE_SERVICE_SCRIPT.new(_game_state)
	_view_router = VIEW_ROUTER_SCRIPT.new()
	_story_director = STORY_DIRECTOR_SCRIPT.new()
	add_child(_view_router)
	add_child(_story_director)
	_view_router.setup(_game_state)
	_story_director.setup(_game_state)
	_register_views()
	_register_events()
	_view_router.view_changed.connect(_on_view_changed)
	_story_director.event_completed.connect(_on_story_message)
	_story_director.event_rejected.connect(_on_story_message)
	_game_state.state_replaced.connect(_refresh_current_view)
	if not _game_state.has_value(&"world.day"):
		_game_state.set_value(&"world.day", 1)
	_view_router.restore_saved_view(START_VIEW)
	_refresh_current_view()
	_set_status("公寓灰盒已启动。点击一个观察目标。")


func _register_views() -> void:
	var views: Array = [
		SCENE_VIEW_SCRIPT.new(
			&"apartment.bedroom",
			"公寓 · 卧室",
			"你从一张过分整洁的床上醒来。房间熟悉，却说不出原因。",
			[
				{"id": "bedroom.notebook", "label": "查看床头柜", "action": "event", "target": "event.apartment.notebook_obtained"},
				{"id": "bedroom.wardrobe", "label": "检查衣柜", "action": "event", "target": "event.apartment.wardrobe_examined"},
				{"id": "bedroom.hallway", "label": "看向走廊", "action": "view", "target": "apartment.hallway"},
				{"id": "bedroom.sleep", "label": "在床上入睡", "action": "event", "target": "event.apartment.sleep"},
			]
		),
		SCENE_VIEW_SCRIPT.new(
			&"apartment.hallway",
			"公寓 · 走廊",
			"狭长的走廊连接着卧室和厨房。镜子里的光似乎慢了半拍。",
			[
				{"id": "hallway.mirror", "label": "靠近镜子", "action": "view", "target": "apartment.mirror"},
				{"id": "hallway.kitchen", "label": "进入厨房", "action": "view", "target": "apartment.kitchen"},
				{"id": "hallway.bedroom", "label": "返回卧室", "action": "view", "target": "apartment.bedroom"},
			]
		),
		SCENE_VIEW_SCRIPT.new(
			&"apartment.kitchen",
			"公寓 · 厨房",
			"水槽边没有水渍。收音机仍在重复今天的天气。",
			[
				{"id": "kitchen.radio", "label": "打开收音机", "action": "event", "target": "event.apartment.radio_examined"},
				{"id": "kitchen.hallway", "label": "返回走廊", "action": "view", "target": "apartment.hallway"},
			]
		),
		SCENE_VIEW_SCRIPT.new(
			&"apartment.mirror",
			"公寓 · 镜子特写",
			"镜面蒙着一层薄灰。你看见一个轮廓，却无法确认那是不是自己。",
			[
				{"id": "mirror.inspect", "label": "凝视镜面", "action": "event", "target": "event.apartment.mirror_awakening", "required_flag": "inventory.notebook.obtained"},
				{"id": "mirror.back", "label": "退回走廊", "action": "view", "target": "apartment.hallway"},
			]
		),
	]
	for view in views:
		_view_router.register_view(view)


func _register_events() -> void:
	_story_director.register_event(&"event.apartment.notebook_obtained", {
		"completion_flag": "inventory.notebook.obtained",
		"message": "你在抽屉里找到一本旧笔记本。第一页只写着：别相信今天。",
		"repeat_message": "抽屉已经空了。笔记本在你手中。",
	})
	_story_director.register_event(&"event.apartment.wardrobe_examined", {
		"completion_flag": "clue.apartment.medal_found",
		"message": "衣柜深处挂着军大衣，口袋里有一枚磨损严重的勋章。",
		"repeat_message": "军大衣上没有姓名，只有被拆掉的标签。",
	})
	_story_director.register_event(&"event.apartment.radio_examined", {
		"completion_flag": "clue.apartment.radio_heard",
		"message": "广播重复了一遍天气预报，但第二次报出的日期不同。",
		"repeat_message": "播音员仍在重复那两个互相矛盾的日期。",
	})
	_story_director.register_event(&"event.apartment.mirror_awakening", {
		"required_flags": ["inventory.notebook.obtained"],
		"completion_flag": "awakening.apartment.mirror.seen",
		"set_values": {"world.degradation_level": 1},
		"message": "镜中的公寓消失了两秒。白墙、病床和监护仪的声音随即被灰尘覆盖。",
		"repeat_message": "镜子恢复了沉默，只剩下你模糊的轮廓。",
		"blocked_message": "你本能地避开镜面。也许应该先找点能记录事情的东西。",
	})
	_story_director.register_event(&"event.apartment.sleep", {
		"set_values": {"world.day": 2, "world.degradation_level": 1},
		"completion_flag": "world.first_sleep.completed",
		"message": "你再次醒来。家具没有移动，但它们之间的距离似乎变了。",
		"repeat_message": "你闭上眼，却再也无法入睡。",
	})


func _on_view_changed(_previous_id: StringName, _current_id: StringName) -> void:
	_refresh_current_view()


func _refresh_current_view() -> void:
	if _view_router == null:
		return
	var view := _view_router.get_current_view()
	if view == null:
		return
	_view_title.text = view.title
	_view_description.text = _describe_view_state(view)
	_day_label.text = "Day %d" % int(_game_state.get_value(&"world.day", 1))
	for child in _hotspots.get_children():
		child.queue_free()
	for definition in view.actions:
		var hotspot := HOTSPOT_SCRIPT.new() as Hotspot
		if not hotspot.configure(definition):
			hotspot.queue_free()
			continue
		hotspot.refresh_availability(_game_state)
		hotspot.action_requested.connect(_on_hotspot_action)
		_hotspots.add_child(hotspot)


func _describe_view_state(view: SceneView) -> String:
	var text := view.description
	if int(_game_state.get_value(&"world.degradation_level", 0)) > 0:
		text += "\n\n有些东西已经与记忆中的位置对不上了。"
	if view.view_id == &"apartment.mirror" and _game_state.has_flag(&"awakening.apartment.mirror.seen"):
		text += "\n\n镜面边缘残留着医院消毒水般的白光。"
	return text


func _on_hotspot_action(_hotspot_id: StringName, action: StringName, target_id: StringName) -> void:
	match action:
		&"view":
			if not _view_router.open_view(target_id):
				_set_status("现在还无法前往那里。")
		&"event":
			_story_director.trigger_event(target_id)
			_refresh_current_view()
		_:
			_set_status("这个交互尚未实现。")


func _on_story_message(_event_id: StringName, message: String) -> void:
	_set_status(message)


func _on_save_pressed() -> void:
	var save_error: Error = _save_service.save_game()
	_set_status("进度已保存。" if save_error == OK else "保存失败：%s" % error_string(save_error))


func _on_load_pressed() -> void:
	var load_error: Error = _save_service.load_game()
	if load_error == OK:
		_view_router.restore_saved_view(START_VIEW)
		_refresh_current_view()
		_set_status("进度已读取。")
	elif load_error == ERR_FILE_NOT_FOUND:
		_set_status("尚未找到存档。")
	else:
		_set_status("读取失败：%s" % error_string(load_error))


func _on_reset_state_pressed() -> void:
	_game_state.reset_state()
	_game_state.set_value(&"world.day", 1)
	_view_router.open_view(START_VIEW)
	_refresh_current_view()
	_set_status("运行状态已重置，存档文件未删除。")


func _set_status(message: String) -> void:
	_status_label.text = message
