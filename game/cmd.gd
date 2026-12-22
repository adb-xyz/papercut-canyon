class_name Cmd
extends RefCounted
# What one player wants this step. People and bots fill in the same thing.
var move := Vector3.ZERO
var act := false
var tool := false
var skill := false
var act_held := false
var abil := false
var emote := -1
var aim := Vector3.ZERO # bots aim with this; people aim with the stick
