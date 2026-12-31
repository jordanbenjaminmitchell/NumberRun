extends RefCounted
## Bridge is a traversable raised path. Air remains independent; all tools aim in world coordinates.
const GROUND=443.0
const BRIDGE=395.0
const RAMP_START=360.0
const RAMP_END=420.0
static func plan(s):
 if s.day<3:return
 var family=s.Rivals.Branches.family(s.route)
 var quota=5 if family=="phase" else (4 if family in ["swift","gather"] else 2)
 for band in range(1,3):
  var entries=s.schedule.filter(func(entry):return entry.kind in ["minion","runner"] and int(entry.time/10)==band)
  # Spread flankers across the band instead of a hidden simultaneous lane dump.
  for i in range(mini(quota,entries.size())):
   var index=mini(entries.size()-1,int(float(i)*entries.size()/maxi(1,quota)))
   entries[index].lane="bridge"
static func assign(enemy:Dictionary,entry:Dictionary):
 if entry.get("lane","")=="bridge" and enemy.kind in ["minion","runner"]:
  enemy.lane="bridge";update(enemy)
static func update(enemy:Dictionary):
 if enemy.get("lane","")!="bridge":return
 enemy.y=lerpf(GROUND,BRIDGE,clampf((enemy.x-RAMP_START)/(RAMP_END-RAMP_START),0,1))
static func brief(s)->String:
 if s.day<3:return "Ground approach; flying enemies keep their own height. Aim at the body."
 return "Bridge flankers descend the ramp near the tower. Splash can catch both paths where they meet. All sockets reach every height inside their marked horizontal span."
