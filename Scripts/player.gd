extends CharacterBody2D

# --- 기본 움직임 변수 ---
@export var move_speed = 150.0
@export var jump_velocity = -300.0

# --- 로프 관련 변수 ---
@export var swing_force = 200.0
@export var max_rope_length = 300.0
@export var rope_retract_duration = 0.2 # 로프 회수 속도
@export var rope_wind_speed = 500.0 # 우클릭 로프를 감는 속도 

# 로프 상태 저장 변수
var anchor_point = Vector2.ZERO
var current_rope_length = 0.0
var rope_end_point = Vector2.ZERO
var is_rope_in_motion = false


# --- 캐릭터 상태 관리 ---
enum State { GROUND, SWINGING }
var current_state = State.GROUND
# var facing_direction = 1 # 더 이상 필요 없으므로 삭제 또는 주석 처리

# --- 노드 레퍼런스 ---
@onready var rope_raycast: RayCast2D = $RayCast2D
@onready var rope_line: Line2D = $Line2D

# --- 물리 관련 ---
var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")


# --- 메인 물리 프로세스 ---
func _physics_process(delta):
	if current_state == State.SWINGING:
		# 좌클릭(rope)도, 우클릭(wind_rope)도 누르고 있지 않다면
		if not Input.is_action_pressed("rope") and not Input.is_action_pressed("wind_rope"):
			stop_swinging()

	match current_state:
		State.GROUND:
			ground_state(delta)
		State.SWINGING:
			swinging_state(delta)
	
	update_rope_visuals()


# ## 1. 지상 상태 로직 ##
func ground_state(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	# WASD 이동 처리 (facing_direction 업데이트 코드 제거)
	var direction := Input.get_axis("move_left", "move_right")
	if direction:
		velocity.x = direction * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)

	move_and_slide()
	
	if Input.is_action_just_pressed("rope"):
		fire_rope()


# ## 2. 스윙 상태 로직 ##
func swinging_state(delta):
	# ## 추가: 마우스 우클릭으로 로프 감기 ##
	if Input.is_action_pressed("rewind_rope"):
		# current_rope_length가 0보다 작아지지 않도록 max 함수 사용
		current_rope_length = max(0, current_rope_length - rope_wind_speed * delta)
	velocity.y += gravity * delta
	
	var direction = Input.get_axis("move_left", "move_right")
	if direction:
		var rope_direction = (anchor_point - global_position).normalized()
		velocity -= rope_direction.orthogonal() * swing_force * direction * delta

	move_and_slide()

	var distance_to_anchor = global_position.distance_to(anchor_point)
	
	if distance_to_anchor > current_rope_length:
		var vector_from_anchor = global_position - anchor_point
		global_position = anchor_point + vector_from_anchor.normalized() * current_rope_length
		velocity = velocity.slide(vector_from_anchor.normalized())


# ## 3. 로프 발사 로직 (⭐핵심 수정) ##
func fire_rope():
	if is_rope_in_motion or current_state == State.SWINGING:
		return

	is_rope_in_motion = true

	# ## 마우스 커서 방향으로 발사하도록 수정 ##
	var fire_direction = get_local_mouse_position().normalized()
	
	var target_point = fire_direction * max_rope_length
	
	rope_end_point = target_point
	rope_line.visible = true

	rope_raycast.target_position = target_point
	rope_raycast.force_raycast_update()

	if rope_raycast.is_colliding() and rope_raycast.get_collider().is_in_group("anchor"):
		is_rope_in_motion = false
		start_swinging(rope_raycast.get_collision_point())
	else:
		retract_rope()


# 로프 회수 애니메이션을 시작하는 함수
func retract_rope():
	var tween = create_tween()
	tween.tween_property(self, "rope_end_point", Vector2.ZERO, rope_retract_duration)
	tween.finished.connect(_on_rope_retracted)


# 로프 회수가 끝났을 때 호출되는 함수
func _on_rope_retracted():
	is_rope_in_motion = false


# ## 4. 스윙 시작/중단 로직 ##
func start_swinging(point: Vector2):
	current_state = State.SWINGING
	anchor_point = point
	current_rope_length = global_position.distance_to(anchor_point)


func stop_swinging():
	current_state = State.GROUND
	current_rope_length = 0


# ## 5. 로프 시각 효과 업데이트 ##
func update_rope_visuals():
	if current_state == State.SWINGING:
		rope_line.visible = true
		rope_line.clear_points()
		rope_line.add_point(Vector2.ZERO)
		rope_line.add_point(to_local(anchor_point))
	elif is_rope_in_motion:
		rope_line.visible = true
		rope_line.clear_points()
		rope_line.add_point(Vector2.ZERO)
		rope_line.add_point(rope_end_point)
	else:
		rope_line.visible = false
