extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_death_zone_body_entered(body):
	# 들어온 body가 "player" 그룹에 속해 있는지 확인합니다.
	if body.is_in_group("player"):
		# 씬 리로드를 안전한 시점까지 지연시킵니다.
		get_tree().call_deferred("reload_current_scene")
