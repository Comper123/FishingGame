class_name PlayerWallet
extends Node


signal balance_changed(new_balance: int)

# Значение хранится в сотых долях:
# 2500 означает 25.00 серебра.
@export_range(0, 100_000_000, 1, "or_greater")
var starting_balance: int = 2500


var balance: int = 0


func _ready() -> void:
	var profile: Dictionary = (SaveManager.current_data.get("profile", {}))
	balance = maxi(int(profile.get("money", starting_balance)), 0)
	balance_changed.emit(balance)


# Проверяет, хватает ли денег
func can_afford(amount: int) -> bool:
	return amount >= 0 and balance >= amount


# Пытаемся потратить деньги
func try_spend(amount: int) -> bool:
	if amount < 0:
		push_warning("Нельзя потратить отрицательное количество денег")
		return false
	if not can_afford(amount):
		return false
	balance -= amount
	balance_changed.emit(balance)
	return true
	

# Добавляем деньги игроку
func add_silver(amount: int) -> void:
	if amount <= 0:
		return
	balance += amount
	balance_changed.emit(balance)


# Возвращает баланс в формате 25.00
func get_formatted_balance() -> String:
	return "%.2f" % (balance / 100.0)
	

# Устанавливаем баланс
func set_balance(new_balance: int) -> void:
	balance = maxi(new_balance, 0)
	balance_changed.emit(balance)


func update_save_data() -> void:
	var profile: Dictionary = (SaveManager.current_data.get("profile", {}))
	profile["money"] = balance
	SaveManager.current_data["profile"] = profile
