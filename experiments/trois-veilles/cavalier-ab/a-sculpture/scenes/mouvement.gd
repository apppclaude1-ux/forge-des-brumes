extends RefCounted
## Animation procédurale : +Z avant, +X côté armé, Y vertical.
## Toutes les transformations sont relatives à la pose de montage importée.

const PIVOTS := [
    "CorpsMonture", "Encolure", "TeteMonture", "OreilleG", "OreilleD", "Queue", "QueueBout",
    "AvantG", "AvantD", "GenouAvantG", "GenouAvantD", "SabotAvantG", "SabotAvantD",
    "ArriereG", "ArriereD", "JarretG", "JarretD", "SabotArriereG", "SabotArriereD",
    "Bassin", "Buste", "Tete", "BrasD", "CoudeD", "PoignetD", "BrasG", "CoudeG",
    "CapeA", "CapeB", "CapeC",
]

var _nodes: Dictionary = {}
var _rest_rotation: Dictionary = {}
var _rest_position: Dictionary = {}
var _missing := PackedStringArray()

func setup(actor: Node3D) -> void:
    _nodes.clear()
    _rest_rotation.clear()
    _rest_position.clear()
    _missing.clear()
    if actor == null:
        for pivot in PIVOTS:
            _missing.append(pivot)
        return
    for pivot in PIVOTS:
        var part := (actor if actor.name == pivot else actor.find_child(pivot, true, false)) as Node3D
        if part == null:
            _missing.append(pivot)
            continue
        _nodes[pivot] = part
        _rest_rotation[pivot] = part.rotation
        _rest_position[pivot] = part.position

## Validation statique : doit renvoyer [] pour le GLB complet.
func missing_pivots() -> PackedStringArray:
    return _missing.duplicate()

func _rot(pivot: String, x: float = 0.0, y: float = 0.0, z: float = 0.0) -> void:
    var node := _nodes.get(pivot) as Node3D
    if is_instance_valid(node):
        var rest: Vector3 = _rest_rotation[pivot]
        node.rotation = rest + Vector3(x, y, z)

func _pos(pivot: String, x: float = 0.0, y: float = 0.0, z: float = 0.0) -> void:
    var node := _nodes.get(pivot) as Node3D
    if is_instance_valid(node):
        var rest: Vector3 = _rest_position[pivot]
        node.position = rest + Vector3(x, y, z)

func _ease(from: float, to: float, time: float) -> float:
    var p := clampf((time - from) / (to - from), 0.0, 1.0)
    return p * p * (3.0 - 2.0 * p)

func _leg(side: String, front: bool, phase: float, amount: float) -> void:
    var hip_id := ("Avant" if front else "Arriere") + side
    var joint_id := ("GenouAvant" if front else "Jarret") + side
    var hoof_id := ("SabotAvant" if front else "SabotArriere") + side
    var body := _nodes.get("CorpsMonture") as Node3D
    var hip_node := _nodes.get(hip_id) as Node3D
    var joint_node := _nodes.get(joint_id) as Node3D
    var hoof_node := _nodes.get(hoof_id) as Node3D
    if not is_instance_valid(body) or not is_instance_valid(hoof_node) or not is_instance_valid(hip_node) or not is_instance_valid(joint_node):
        return
    var p1: Vector3 = _rest_position[joint_id]
    var p2: Vector3 = _rest_position[hoof_id]
    var h0: Vector3 = _rest_position[hip_id]
    var u := Vector2(p1.y,p1.z)
    var v := Vector2(p2.y,p2.z)
    var a := u.length()
    var b := v.length()
    if a < .08 or b < .08 or hip_node.get_parent()!=body or joint_node.get_parent()!=hip_node or hoof_node.get_parent()!=joint_node:
        # Keep simple, coherent preview motion on a reduced diagnostic rig.
        var ext:=sin(phase)
        var bend:=pow(maxf(0.0,cos(phase)),1.6)*amount*(.57 if front else -.44)
        _rot(hip_id,-ext*amount*.30)
        _rot(joint_id,bend)
        _rot(hoof_id,ext*amount*.30-bend)
        return
    if amount < .002:
        _rot(hip_id)
        _rot(joint_id)
        _rot(hoof_id)
        return
    # Appui 57 % : annule environ 1,13 m/s sur le plan sagittal.
    # Retour : raccord cubique des vitesses, et cloche sans cuspide verticale.
    const STANCE := .57
    const HALF_EXCURSION := .1872
    var cycle := fposmod(phase/TAU,1.0)
    var z := lerpf(HALF_EXCURSION,-HALF_EXCURSION,cycle/STANCE)
    var lift := 0.0
    var swivel := 0.0
    if cycle > STANCE:
        var w := (cycle-STANCE)/(1.0-STANCE)
        var return_tangent := -2.0*HALF_EXCURSION*(1.0-STANCE)/STANCE
        var hermite := w*w*(3.0-2.0*w)
        z=lerpf(-HALF_EXCURSION,HALF_EXCURSION,hermite)+return_tangent*(2.0*w*w*w-3.0*w*w+w)
        lift=.143*pow(sin(w*PI),2.0)
        swivel=.14*sin(TAU*w)*sin(PI*w)
    var rest_body := Transform3D(Basis.from_euler(_rest_rotation["CorpsMonture"]),_rest_position["CorpsMonture"])
    var wanted := body.transform.affine_inverse() * (rest_body * (h0+p1+p2+Vector3(0,lift,z)*amount))
    var dest := Vector2(wanted.y-h0.y,wanted.z-h0.z)
    var reach:=clampf(dest.length(),absf(a-b)+.002,a+b-.002)
    var rest_joint := u.angle_to(v)
    var joint_angle := (1.0 if rest_joint>0.0 else -1.0)*acos(clampf((reach*reach-a*a-b*b)/(2.0*a*b),-1.0,1.0))
    var proximal := dest.angle()-atan2(b*sin(joint_angle),a+b*cos(joint_angle))
    var hip := wrapf(proximal-u.angle(),-PI,PI)
    var joint := wrapf(joint_angle-rest_joint,-PI,PI)
    _rot(hip_id,hip)
    _rot(joint_id,joint)
    _rot(hoof_id,-hip-joint-body.rotation.x+float(_rest_rotation["CorpsMonture"].x)+swivel*amount)

func pose(speed: float, time: float, attack: float) -> void:
    var pace := clampf(speed, 0.0, 1.0)
    var gait := TAU * time * 1.72
    var idle := sin(time * 2.67)
    var pulse := cos(gait * 2.0)
    var lean := sin(gait)
    var prepare := 0.0
    var release := 0.0
    var active := 0.0
    if attack >= 0.0 and attack <= 1.0:
        active = attack
        prepare = _ease(0.0, 0.44, active) * (1.0 - _ease(0.44, 0.59, active))
        release = _ease(0.43, 0.57, active) * (1.0 - _ease(0.69, 1.0, active))

    # La respiration et le pas déplacent les volumes, jamais le nœud racine.
    _rot("CorpsMonture", -0.027 * lean * pace, 0.009 * lean * pace, 0.047 * lean * pace)
    _pos("CorpsMonture", 0.0, (-0.027 + 0.014 * pulse) * pace + 0.005 * idle)
    _leg("G", true, gait, pace)
    _leg("D", true, gait + PI, pace)
    _leg("G", false, gait + PI * 0.83, pace)
    _leg("D", false, gait + PI * 1.83, pace)

    _rot("Encolure", 0.035 * idle + 0.048 * lean * pace - 0.039 * prepare, 0.058 * sin(time * 1.1))
    _rot("TeteMonture", -0.034 * idle - 0.049 * lean * pace + release * 0.040)
    _rot("OreilleG", 0.14 * sin(time * 3.27) * pow(maxf(0.0, sin(time * 1.27)), 5.0), -0.045)
    _rot("OreilleD", 0.15 * sin(time * 3.9 + 1.4) * pow(maxf(0.0, sin(time * 1.06 + 2.1)), 4.0), 0.05)
    _rot("Queue", 0.10 * pace + 0.065 * idle, 0.17 * sin(time * 3.4), 0.045 * lean * pace)
    _rot("QueueBout", 0.11 * sin(time * 4.1 - 0.65), 0.21 * sin(time * 3.4 - 0.72))

    _pos("Bassin", -0.013 * lean * pace + 0.051 * release - 0.031 * prepare, 0.024 * pulse * pace + idle * 0.004 - 0.026 * release)
    _rot("Bassin", 0.027 * lean * pace, -prepare * 0.093 + release * 0.126, -0.033 * lean * pace)
    _rot("Buste", -0.210 * prepare + 0.128 * release - 0.034 * lean * pace,
        -0.39 * prepare + 0.35 * release, -0.16 * prepare + 0.24 * release)
    _rot("Tete", 0.08 * prepare - 0.102 * release - 0.012 * idle,
        0.25 * prepare - 0.30 * release + 0.045 * sin(time * 1.13), -0.03 * lean * pace)

    # La lame descend dans le bind : rotation +X l'amène d'abord en arrière,
    # puis la rotation négative l'entraîne vers +Z. L'épaule s'écarte pour
    # éviter de traverser le cavalier ; le coude et le poignet accentuent le passage.
    _rot("BrasD", 1.37 * prepare - 1.91 * release + 0.075 * lean * pace,
        0.17 * prepare + 0.12 * release, 0.47 * prepare + 0.34 * release)
    _rot("CoudeD", 0.84 * prepare - 0.30 * release,
        0.19 * prepare, 0.13 * prepare - 0.10 * release)
    _rot("PoignetD", 0.23 * prepare - 0.36 * release, 0.12 * prepare + 0.19 * release)
    _rot("BrasG", -0.11 * prepare + 0.20 * release - 0.03 * lean * pace,
        -0.13 * prepare + 0.17 * release, -0.12 * release)
    _rot("CoudeG", 0.27 * prepare - 0.18 * release + 0.026 * idle)
    for i in range(3):
        var gust := time * 5.2 - float(i) * 0.74
        var piece: String = ["CapeA", "CapeB", "CapeC"][i]
        var loose := 0.055 + float(i) * 0.029
        _rot(piece, (0.05 + pace * 0.16) / (1.0 + float(i)) + sin(gust) * loose * (0.65 + pace * 0.35) + release * 0.13,
            -prepare * 0.09 + release * 0.14 + 0.050 * cos(gust), 0.045 * sin(gust + 0.7) - 0.075 * release)
