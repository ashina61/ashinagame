extends RefCounted
## What costs Tuğra is asked twice on the button itself. A second tap too fast after the first is
## the same tap of a trembling finger, and a question nobody answers is forgotten.

const HURRY := 350
const FORGET := 5000
## So long after a work began, the button under the finger does not yet mean "finish it".
const FRESH := 1.0

var _what := ""
var _at := 0

func asked(what: String) -> bool:
	return _what == what and Time.get_ticks_msec() - _at < FORGET

## A tap on it: true when it was asked before and is now meant.
func tap(what: String) -> bool:
	if not asked(what):
		_what = what
		_at = Time.get_ticks_msec()
		return false
	if Time.get_ticks_msec() - _at < HURRY:
		return false
	_what = ""
	return true

## May this work be finished with this tap? Free of charge at once, for Tuğra only when sure.
func finish(gs: Node, job: Dictionary) -> bool:
	return gs.speedup_cost(job) == 0 or gs.now() - float(job["start"]) >= FRESH and tap(_key(job))

func finish_asked(job: Dictionary) -> bool:
	return asked(_key(job))

func _key(job: Dictionary) -> String:
	return "%s:%s:%d" % [job["plot"], job["building"], int(job["target_level"])]
