class_name RigData
extends Resource
## Ossos e pesos já calculados de um modelo (gerado por tools/bake_rig.gd). O jogo só lê, não calcula.
@export var bones: Array = []          # cada osso: {n: nome, p: índice do pai, a: início, b: fim}
@export var bone_idx: PackedByteArray  # 4 índices de osso por vértice (todas as malhas em sequência)
@export var bone_wt: PackedByteArray   # 4 pesos (0..255) por vértice
