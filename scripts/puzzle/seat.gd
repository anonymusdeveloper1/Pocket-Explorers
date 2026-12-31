class_name Seat
extends Knob
## A place to sit down (Lily Lagoon). Whoever sits goes wherever the seat goes: every phone puts them there by itself, nothing is
## sent for it. The hand button does what the seat is for, the jump button gets off again.


func _ready() -> void: pass
func _process(_delta: float) -> void: pass


## Where somebody sits here right now, in the world. They look along its Z.
func place() -> Transform3D: return Transform3D(global_basis, global_position)
## Where they stand when they get off.
func off() -> Vector3: return global_position
## Do they sit there? Else they stand.
func folds() -> bool: return true
## What they do meanwhile, as the name of a clip.
func clip() -> String: return "idle"
## May they get off now?
func lets_go() -> bool: return true
## Host: they would like to.
func host_leave(_who: String) -> void: pass
## The stick was pushed in this direction of the world.
func pushed(_who: String, _dir: Vector3) -> void: pass


## Every phone: is it them who sits here now?
func seat_for(who: String, sits: bool, instant: bool) -> void:
	var p: Player = level.players.get(who)
	if p == null:
		return
	if sits and p.seat != self:
		p.sit_on(self, instant)
	elif not sits and p.seat == self:
		p.get_off(instant)
