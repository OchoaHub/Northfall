extends Node

var entities = []

func register_entity(entity):
	entities.append(entity)

func remove_entity(entity):
	entities.erase(entity)
