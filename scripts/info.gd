extends Node2D

@onready var cycle_count_label: Label = $CycleCount
@onready var ticker: Label = $Ticker
@onready var requirements: Label = $Requirements

@export var ticker_speed: float = 80.0
@export var ticker_gap: float = 200.0

var _ticker_x: float = 0.0
var _ticker_start_x: float = 0.0
var _ticker_ready: bool = false
var _approval: float = 70.0
var _credibility: float = 100.0
var _crisis_pulse_tween: Tween = null

const MESSAGES_HIGH_BOTH: Array[String] = [
	"Citizens trust the Mayor's office.  ★  Approval and credibility remain strong.  ★  The spin machine is working.  ★  Voters seem satisfied with official statements.",
	"The Mayor's numbers are holding.  ★  Journalists report a credible and popular administration.  ★  No major scandals dominating the news cycle today.",
]
const MESSAGES_LOW_APPROVAL: Array[String] = [
	"Voters growing restless.  ★  Mayor approval slides further.  ★  Citizens question leadership decisions.  ★  Bumper stickers reading 'NOT MY MAYOR' spotted downtown.",
	"Disapproval ratings climb.  ★  Local diners report heated debates about mayoral fitness.  ★  Opposition gaining ground in latest polls.",
]
const MESSAGES_LOW_CRED: Array[String] = [
	"Media watchdogs questioning story consistency.  ★  'Does anyone fact-check this guy?' asks local blogger.  ★  Journalists noting contradictions in recent headlines.",
	"Spin cycle detected.  ★  Readers noticing same talking points recycled.  ★  'They said the opposite last week' trending on social media.",
]
const MESSAGES_LOW_BOTH: Array[String] = [
	"BREAKING: Mayor approval in freefall.  ★  Credibility crisis deepens.  ★  Voters and press both losing faith.  ★  Election forecast shifting dramatically.",
	"Crisis mode.  ★  City in uproar over contradictory official statements.  ★  Mayor's approval at historic lows.",
]
const MESSAGES_CRITICAL: Array[String] = [
	"⚠ EMERGENCY: Mayor's office in full collapse.  ★  Multiple council members calling for resignation.  ★  Opposition leading by double digits.",
	"⚠ Public outrage reaching critical mass.  ★  The mayor is cooked. You are cooked. Everything is cooked.",
]

func _ready() -> void:
	GameManager.story_published.connect(_on_story_published)
	GameManager.cycle_changed.connect(_on_cycle_changed)
	_refresh_cycle_label()
	_refresh_requirements_label()
	_rebuild_ticker()

	var vp_width := get_viewport_rect().size.x
	_ticker_start_x = vp_width
	_ticker_x = _ticker_start_x
	ticker.position.x = _ticker_x
	_ticker_ready = true

func _process(delta: float) -> void:
	if not _ticker_ready or ticker.text.is_empty():
		return
	_ticker_x -= ticker_speed * delta
	ticker.position.x = _ticker_x
	var label_width := ticker.get_minimum_size().x
	if _ticker_x + label_width < 0.0:
		_ticker_x = _ticker_start_x

func _on_story_published(_spin: int, approval_delta: float, credibility_delta: float) -> void:
	_approval    = clamp(_approval    + approval_delta,     0.0, 100.0)
	_credibility = clamp(_credibility + credibility_delta,  0.0, 100.0)
	_refresh_cycle_label()
	_rebuild_ticker()
	_update_crisis_pulse()

func _on_cycle_changed(_cycle_index: int) -> void:
	_refresh_cycle_label()
	_refresh_requirements_label()

func _refresh_cycle_label() -> void:
	var cycle_num   := GameManager.current_cycle_index + 1
	var story_num   := GameManager.current_story_index + 1
	var story_total := GameManager.get_stories_in_cycle()
	cycle_count_label.text = "Cycle %d  —  Story %d / %d" % [cycle_num, story_num, story_total]

func _refresh_requirements_label() -> void:
	var req := GameManager.get_cycle_requirement()
	requirements.text = "Requirements for Cycle %d:\nApproval ≥ %d%%\nCredibility ≥ %d%%" \
		% [GameManager.current_cycle_index + 1, int(req["approval"]), int(req["credibility"])]

func _rebuild_ticker() -> void:
	var pool: Array[String]
	if _approval < 30.0 or _credibility < 20.0:
		pool = MESSAGES_CRITICAL
	elif _approval < 40.0 and _credibility < 40.0:
		pool = MESSAGES_LOW_BOTH
	elif _approval < 45.0:
		pool = MESSAGES_LOW_APPROVAL
	elif _credibility < 45.0:
		pool = MESSAGES_LOW_CRED
	else:
		pool = MESSAGES_HIGH_BOTH

	var msg := pool[randi() % pool.size()]
	ticker.text = msg + "     " + msg

func _update_crisis_pulse() -> void:
	var is_crisis := _approval < 30.0 or _credibility < 30.0
	if is_crisis and _crisis_pulse_tween == null:
		_crisis_pulse_tween = create_tween().set_loops()
		_crisis_pulse_tween.tween_property(ticker, "modulate", Color.RED, 0.5)
		_crisis_pulse_tween.tween_property(ticker, "modulate", Color.WHITE, 0.5)
	elif not is_crisis and _crisis_pulse_tween != null:
		_crisis_pulse_tween.kill()
		_crisis_pulse_tween = null
		ticker.modulate = Color.WHITE
