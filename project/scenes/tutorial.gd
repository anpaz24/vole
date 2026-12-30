extends ColorRect
@onready var root_split: HSplitContainer = $"../.."
@onready var instructions_panel: Control = $"../../InstructionsControl"
@onready var start_button: Button = $"../TutorialButton"
@onready var mascot_peek: TextureRect = $"../TutorialButton/EduardoPeek"
@onready var memory_box: Control = $"../Machine/MemoryContainer"
@onready var mem_tabs: TabContainer = $"../Machine/MemoryContainer/TabContainer"
@onready var bus_box: Control = $"../Machine/BusContainer"
@onready var gen_regs_col: Control = $"../Machine/CPUContainer/HBoxContainer/Col1"
@onready var sys_regs_box: Control = $"../Machine/CPUContainer/HBoxContainer/Col2/SysRegsContainer"
@onready var controls_box: Control = $"../Machine/CPUContainer/HBoxContainer/Col2/ButtonsContainer"
@onready var units_col: Control = $"../Machine/CPUContainer/HBoxContainer/Col3"
@onready var highlight_frame: Panel = $HighlightFrame
@onready var bubble: PanelContainer = $TutorialBubble
@onready var title_label: Label = $TutorialBubble/Content/TitleLabel
@onready var body_label: Label = $TutorialBubble/Content/BodyLabel
@onready var step_label: Label = $TutorialBubble/Content/NavRow/StepLabel
@onready var back_button: Button = $TutorialBubble/Content/NavRow/BackButton
@onready var next_button: Button = $TutorialBubble/Content/NavRow/NextButton
@onready var skip_button: Button = $TutorialBubble/Content/NavRow/SkipButton

var click_sfx: AudioStream = load("res://assets/sfx/click.ogg")

# Polearoid :P
const POLAROID_COLORS: Array[Color] = [
	Color("#E03A3E"), # red
	Color("#F5821F"), # orange
	Color("#FDB827"), # yellow
	Color("#61BB46"), # green
	Color("#009DDC")  # blue
]
var btn_style: StyleBoxFlat
var color_idx := 0
var color_timer := 0.0
var is_hovering_btn := false
var hover_tween: Tween

var steps: Array[Dictionary] = []
var step_index := 0
var active_target: Control = null
var prev_z := 0
var prev_z_rel := true
var prev_split := 0
var prev_tab := 0
var pulse_tween: Tween
var move_tween: Tween

func _ready() -> void:
	visible = false
	highlight_frame.visible = false
	_setup_highlight_style()
	_setup_tutorial_button()
	_setup_mascot()
	_setup_steps()

	start_button.pressed.connect(start)
	start_button.mouse_entered.connect(_on_btn_hover_enter)
	start_button.mouse_exited.connect(_on_btn_hover_exit)
	back_button.pressed.connect(_prev_step)
	next_button.pressed.connect(_next_step)
	skip_button.pressed.connect(close)
	get_parent().resized.connect(_on_layout_changed)

	# faster rainbow cycle when hovering
func _process(delta: float) -> void:
	var interval = 0.13 if is_hovering_btn else 0.55
	color_timer += delta
	if color_timer >= interval:
		color_timer = 0.0
		color_idx = (color_idx + 1) % POLAROID_COLORS.size()
		_apply_button_color(POLAROID_COLORS[color_idx])

func _setup_tutorial_button() -> void:
	btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color(0.14, 0.16, 0.16, 0.95)
	btn_style.set_border_width_all(2)
	btn_style.set_corner_radius_all(8)
	start_button.add_theme_stylebox_override("normal", btn_style)
	start_button.add_theme_stylebox_override("hover", btn_style)
	start_button.add_theme_stylebox_override("pressed", btn_style)
	start_button.add_theme_stylebox_override("focus", btn_style)
	_apply_button_color(POLAROID_COLORS[0])


func _apply_button_color(col: Color) -> void:
	btn_style.border_color = col
	start_button.add_theme_color_override("font_color", col)
	start_button.add_theme_color_override("font_hover_color", col)
	start_button.add_theme_color_override("font_pressed_color", Color.WHITE)
# EDUARDO
func _setup_mascot() -> void:
	mascot_peek.pivot_offset = mascot_peek.size / 2.0
	mascot_peek.position = Vector2(2, -4)
	mascot_peek.rotation_degrees = 0.0
	mascot_peek.modulate.a = 0.0

#Eduardo peeks out from the button.
func _on_btn_hover_enter() -> void:
	is_hovering_btn = true
	color_timer = 0.0
	if hover_tween:
		hover_tween.kill()
	hover_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	hover_tween.tween_property(mascot_peek, "position", Vector2(26, -6), 0.22)
	hover_tween.tween_property(mascot_peek, "rotation_degrees", 22.0, 0.22)
	hover_tween.tween_property(mascot_peek, "modulate:a", 1.0, 0.12)


func _on_btn_hover_exit() -> void:
	is_hovering_btn = false
	if hover_tween:
		hover_tween.kill()
	hover_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	hover_tween.tween_property(mascot_peek, "position", Vector2(2, -4), 0.16)
	hover_tween.tween_property(mascot_peek, "rotation_degrees", 0.0, 0.16)
	hover_tween.tween_property(mascot_peek, "modulate:a", 0.0, 0.14)


func _setup_highlight_style() -> void:
	var style = StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = Color(0.55, 0.92, 0.78, 1.0)
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	highlight_frame.add_theme_stylebox_override("panel", style)
	highlight_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
#Steps messages
func _setup_steps() -> void:
	steps = [
		{
			"title": "Welcome to VOLEdu!",
			"body": "Curious how a computer works? With VOLEdu you can see how a small computer works step by step.",
			"target": null
		},
		{
			"title": "Main Memory (The Lockers)",
			"body": "Main Memory consists of 256 cells (from 00 to FF) which store 1 byte (2 hex digits) each. Here you will find both your data and your program.",
			"target": memory_box,
			"tab": 0
		},
		{
			"title": "How Instructions Fit in Memory",
			"body": "Instructions are always 4 hex digits long and occupy two adjacent cells e.g. '2105' occupies cells 00 (21) and 01 (05). Cells can be selected to enter hex values!",
			"target": memory_box,
			"tab": 0
		},
		{
			"title": "The Assembler (Easy Mode)",
			"body": "It may be hard to enter instructions in hex format ('2105') Try using the Assembler tab where you can enter instructions such as:\nLOAD R1, 05\nADD R3, R1, R2",
			"target": memory_box,
			"tab": 1
		},
		{
			"title": "Try Your First Program",
			"body": "You can load a sample program adding 5 + 5 and storing the result in memory cell 20 by clicking on 'Load example'. Click on 'Assemble' to convert the program to hex cells.",
			"target": memory_box,
			"tab": 1
		},
		{
			"title": "The Bus (Data Highway)",
			"body": "Bus is the link between Main Memory and CPU. All data/instructions flow through these links whenever CPU wants to access some data/number.",
			"target": bus_box,
			"tab": 0
		},
		{
			"title": "General Registers (R0 - RF)",
			"body": "Registers are fast storage area in CPU consisting of 16 registers (R0-RF). Numbers are stored in these registers for arithmetic operations. Note : R0 is reserved for comparison in jumps.",
			"target": gen_regs_col
		},
		{
			"title": "System Registers (PC & IR)",
			"body": "PC (Program Counter) stores the address of next memory location to be accessed. IR (Instruction Register) contains the current 4 digit instruction being executed. Use '= 0' to clear PC & IR.",
			"target": sys_regs_box
		},
		{
			"title": "Inside the Brain: CU, ALU & FPU",
			"body": "CU (Control Unit) is responsible for fetching and decoding instructions. ALU performs integer arithmetic and logical operations (AND,OR,XOR). FPU performs floating point arithmetic.",
			"target": units_col
		},
		{
			"title": "Run, Step & Speed Controls",
			"body": "Use 'Step' button to execute single instruction and observe changes. Use 'Run' button to auto run and use the Speed slider to decrease speed. Use 'Clear' button to clear everything.",
			"target": controls_box
		},
		{
			"title": "Cheat Sheet: Instructions Panel",
			"body": "This window can be expanded at any time! This gives information about opcodes,bits,bytes,hex etc.   Example: '2 RXY' stands for storing value XY in register R i.e.'2105' will store 05 in R1. Have fun programming!",
			"target": instructions_panel,
			"open_instructions": true
		}
	]

func start() -> void:
	if visible:
		return
	prev_split = root_split.split_offset
	prev_tab = mem_tabs.current_tab
	step_index = 0
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)
	_show_step(step_index, false)

func close() -> void:
	_stop_pulse()
	_restore_target()
	instructions_panel.modulate = Color.WHITE
	root_split.split_offset = prev_split
	mem_tabs.current_tab = prev_tab
	highlight_frame.visible = false
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _next_step() -> void:
	SoundManager.play(click_sfx)
	if step_index >= steps.size() - 1:
		close()
		return
	step_index += 1
	_show_step(step_index, true)


func _prev_step() -> void:
	if step_index <= 0:
		return
	SoundManager.play(click_sfx)
	step_index -= 1
	_show_step(step_index, true)


func _show_step(idx: int, animate: bool) -> void:
	_restore_target()
	var data = steps[idx]

	if data.has("tab"):
		mem_tabs.current_tab = data["tab"]

	var open_ins = data.get("open_instructions", false)
	if open_ins:
		root_split.split_offset = -int(root_split.size.x * 0.34)
		instructions_panel.modulate = Color.WHITE
	else:
		root_split.split_offset = 0
		instructions_panel.modulate = Color(0.45, 0.45, 0.45)

	title_label.text = data["title"]
	body_label.text = data["body"]
	step_label.text = "%d / %d" % [idx + 1, steps.size()]
	back_button.disabled = (idx == 0)
	next_button.text = "Finish" if idx == steps.size() - 1 else "Next"

	active_target = data["target"]    #Bring highlighted section above the dark overlay
	if active_target != null and active_target != instructions_panel:
		prev_z = active_target.z_index
		prev_z_rel = active_target.z_as_relative
		active_target.z_as_relative = false
		active_target.z_index = 2

	bubble.custom_minimum_size = Vector2(340, 0)
	bubble.reset_size()
	await get_tree().process_frame #wait 1 frame so scaled sizes update before positioning
	_position_overlay(animate)


func _restore_target() -> void:
	if active_target != null and active_target != instructions_panel:
		active_target.z_index = prev_z
		active_target.z_as_relative = prev_z_rel
	active_target = null


func _position_overlay(animate: bool = false) -> void:
	if not visible:
		return

	var overlay_rect = get_global_rect()
	var pad := 16.0
	bubble.size = bubble.get_combined_minimum_size()

	if active_target == null:
		highlight_frame.visible = false
		_stop_pulse()
		var center_pos = overlay_rect.position + (overlay_rect.size - bubble.size) / 2.0
		bubble.global_position = center_pos
		_anim_bubble_pop()
		return

	var target_rect = active_target.get_global_rect()
	var frame_pos = target_rect.position - Vector2(6, 6)
	var frame_size = target_rect.size + Vector2(12, 12)

	if not highlight_frame.visible or not animate:
		highlight_frame.visible = true
		highlight_frame.global_position = frame_pos
		highlight_frame.size = frame_size
	else:
		if move_tween:
			move_tween.kill()
		move_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		move_tween.tween_property(highlight_frame, "global_position", frame_pos, 0.22)
		move_tween.tween_property(highlight_frame, "size", frame_size, 0.22)

	_start_pulse()

	var pos := Vector2.ZERO
	if active_target == instructions_panel: #fixed: # keep bubble on the left so the instructions panel doesnt steal clicks
		pos.x = overlay_rect.end.x - bubble.size.x - 24.0
		pos.y = overlay_rect.get_center().y - bubble.size.y / 2.0
	else:
		if target_rect.get_center().x < overlay_rect.get_center().x:
			pos.x = target_rect.end.x + 20.0
		else:
			pos.x = target_rect.position.x - bubble.size.x - 20.0
		pos.y = target_rect.get_center().y - bubble.size.y / 2.0

	pos.x = clampf(pos.x, overlay_rect.position.x + pad, overlay_rect.end.x - bubble.size.x - pad)
	pos.y = clampf(pos.y, overlay_rect.position.y + pad, overlay_rect.end.y - bubble.size.y - pad)
	bubble.global_position = pos
	_anim_bubble_pop()


func _start_pulse() -> void:
	_stop_pulse()
	highlight_frame.modulate.a = 1.0
	pulse_tween = create_tween().set_loops()
	pulse_tween.tween_property(highlight_frame, "modulate:a", 0.35, 0.65).set_trans(Tween.TRANS_SINE)
	pulse_tween.tween_property(highlight_frame, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_SINE)


func _stop_pulse() -> void:
	if pulse_tween:
		pulse_tween.kill()
		pulse_tween = null


func _anim_bubble_pop() -> void:
	bubble.pivot_offset = bubble.size / 2.0
	bubble.modulate.a = 0.0
	bubble.scale = Vector2(0.94, 0.94)
	var t = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(bubble, "modulate:a", 1.0, 0.16)
	t.tween_property(bubble, "scale", Vector2.ONE, 0.18)


func _on_layout_changed() -> void:
	if visible:
		_position_overlay(false)
