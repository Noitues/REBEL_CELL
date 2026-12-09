class_name FwActInfo
extends RefCounted
## What one wedge will do this turn (the engine's `info`): the type it acts as, how many times, its value, reach and statuses. Read once
## before the wedge's first action (tools/proto_web/export_fourwedge ENGINE_ORDER C3); the forecast and the real SEND IT use the same numbers.

var type_name: String = ""
var drain: bool = false
var hay: bool = false
var times: int = 1
var amp: int = 0
var sts: Array[String] = []
var reach: int = 1
var all: bool = false
var pointed: bool = false
var aim: bool = false
var pred: bool = false
var hot: bool = false
var blast: int = 0
var probe: bool = false
## True when the wedge's action goes to the other side (ATTACK, STATUS, a drained HEAL).
var ofs: bool = false
var val: int = 0
var bomb: bool = false
var armed: bool = false
var reflect: bool = false
var delay: bool = false
var cascade: bool = false
var follow: bool = false
var ramp: bool = false
var counter: bool = false
## v23: the number of THORNS cards this DEFEND wedge holds: each ally it guards gets cfg.thorns x this many THORNS per action.
var thorns: int = 0
## EXPLOIT sits on the wedge: its value is +cfg.exploit for each different status on the wedge it lands on.
var exploit: bool = false
## v20: this wedge is one of yours holding the family's signature card; EXTRA MAG's number on it; the statuses the tag minors add; AIM's extra
## reach (LONG ARM); BACKDOOR (your ATTACK also reaches every corp wedge with VIRUS).
var sg: bool = false
var shot: int = 0
var xst: Array[String] = []
var aim_reach: int = 0
var backdoor: bool = false
## v21 CROSSFIRE NEXUS: the corp wedges the neighbouring ATTACK wedges of yours reach, added to this wedge's targets (sorted; empty = none).
var nx: Array[int] = []
