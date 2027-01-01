extends Node

signal coins_changed(new_balance: int)
signal coins_earned(amount: int, reason: String)

var selected_level: int = 1
var highest_unlocked_level: int = 1
var coins: int = 0


func is_level_unlocked(level_number: int) -> bool:
	return level_number >= 1 and level_number <= highest_unlocked_level


func unlock_after_completion(completed_level: int) -> void:
	if completed_level >= 1 and completed_level < 3:
		highest_unlocked_level = maxi(highest_unlocked_level, completed_level + 1)

func add_coins(amount: int, reason: String = "Delivery Reward") -> void:
	if amount <= 0:
		return

	coins += amount
	coins_changed.emit(coins)
	coins_earned.emit(amount, reason)

	print("+", amount, " coins | ", reason)
	print("Wallet Balance: ", coins)


func spend_coins(amount: int) -> bool:
	if amount <= 0 or coins < amount:
		print("Not enough coins!")
		return false

	coins -= amount
	coins_changed.emit(coins)

	print("-", amount, " coins")
	print("Wallet Balance: ", coins)

	return true


func has_enough_coins(amount: int) -> bool:
	return coins >= amount


func reset_wallet() -> void:
	coins = 0
	coins_changed.emit(coins)
