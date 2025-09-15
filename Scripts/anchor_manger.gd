# AnchorManager.gd
extends Node

# --- 인스펙터에서 설정할 변수들 ---
# 1. 생성할 앵커 씬을 여기에 연결합니다.
@export var anchor_scene: PackedScene
# 2. 플레이어 노드를 여기에 연결합니다.
@export var player_node_path: NodePath

# --- 생성 영역 및 규칙 설정 ---
# 한 번에 앵커를 생성할 영역의 가로 폭
@export var spawn_area_width = 480
# 한 번에 앵커를 생성할 영역의 세로 높이
@export var spawn_area_height = 640
# 위 영역 안에 몇 개의 앵커를 생성할지 결정 (밀도)
@export var anchor_density = 5

# --- 삭제 규칙 설정 ---
# 플레이어보다 얼마나 아래로 내려가면 앵커를 삭제할지 결정
@export var cleanup_distance = 1000.0

# --- 내부 변수 ---
var player: CharacterBody2D
# 마지막으로 앵커 묶음을 생성한 y좌표를 기록
var last_spawn_y = 0


func _ready():
	# 플레이어 노드 경로를 이용해 실제 플레이어 노드를 찾아 변수에 저장
	player = get_node(player_node_path)
	# 게임 시작 시 초기 앵커들을 한 번 생성
	spawn_anchors()


func _process(delta):
	# 플레이어가 존재하지 않으면 아무것도 하지 않음 (안전장치)
	if not is_instance_valid(player):
		return
	
	# 💡 Godot에서는 y좌표가 아래로 갈수록 증가합니다. (위로 가면 감소)
	# 플레이어가 마지막 생성 지점보다 한 화면 높이만큼 더 올라갔다면
	if player.global_position.y < last_spawn_y - spawn_area_height:
		# 새로운 앵커들을 생성하고, 오래된 앵커들을 정리합니다.
		spawn_anchors()
		cleanup_anchors()


func spawn_anchors():
	# 마지막 생성 지점을 현재 플레이어 위치 기준으로 업데이트
	last_spawn_y = player.global_position.y
	
	print("Spawning new anchors...")
	
	# anchor_density 숫자만큼 앵커 생성을 반복
	for i in range(anchor_density):
		# 1. 앵커 씬으로부터 새로운 앵커 인스턴스를 만듦
		var new_anchor = anchor_scene.instantiate()
		
		# 2. 생성될 위치를 무작위로 계산
		# x좌표: 플레이어 주변의 spawn_area_width 범위 내에서 무작위
		var random_x = randf_range(player.global_position.x - spawn_area_width / 2, player.global_position.x + spawn_area_width / 2)
		# y좌표: 현재 플레이어보다 위쪽의 spawn_area_height 범위 내에서 무작위
		var random_y = randf_range(last_spawn_y - spawn_area_height, last_spawn_y)
		
		# 3. 계산된 위치로 앵커를 이동
		new_anchor.global_position = Vector2(random_x, random_y)
		
		# 4. 씬에 앵커를 실제로 추가 (수정된 부분!) ✅
		get_parent().add_child.call_deferred(new_anchor)


func cleanup_anchors():
	print("Cleaning up old anchors...")
	# 현재 씬에 있는 모든 "anchor" 그룹의 노드를 가져옴
	var anchors = get_tree().get_nodes_in_group("anchor")
	
	for anchor in anchors:
		# 만약 앵커가 플레이어보다 cleanup_distance만큼 아래에 있다면
		if anchor.global_position.y > player.global_position.y + cleanup_distance:
			# 해당 앵커를 씬에서 안전하게 제거
			anchor.queue_free()
