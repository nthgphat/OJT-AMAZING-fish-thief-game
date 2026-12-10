extends Node
class_name Game


@onready var rare_slot_machine_button : Button = $RareSlotMachineButton
@onready var rare_slot_machine : ColorRect = $RareSlotMachine


var money : int = 0:
	set(new_money):
		money = new_money
		money_label.text = "Money: " + str(new_money)

var spins : int = 10:
	set(new_spins):
		spins = new_spins
		spins_label.text = "Spins: " + str(new_spins)

@onready var money_label : Label = $MoneyLabel
@onready var spins_label : Label = $SpinsLabel
@onready var message_label : Label = $MessageLabel


func _on_rare_slot_machine_button_pressed() -> void:
	rare_slot_machine.show()
