class_name YsoldeSeat
extends Node2D
## The keeper of the fire on her chair between the two flames (D4, H2-08). She does not turn round
## while the Breath is there; when it has grown small enough she looks up.

const FRAMES: SpriteFrames = preload("res://assets/characters/ysolde/chr_ysolde_v2_frames.tres")

var _figure: AnimatedSprite2D = null


func _ready() -> void:
	name = "YsoldeSeat"
	add_to_group(&"ysolde")
	_figure = AnimatedSprite2D.new()
	_figure.sprite_frames = FRAMES
	_figure.offset = Vector2(0, -20)
	add_child(_figure)
	_figure.play(&"sit")
	LightPool.attach(self, Vector2(0, -8), 84.0, Vfx.FIRE_ORANGE, 0.8)
