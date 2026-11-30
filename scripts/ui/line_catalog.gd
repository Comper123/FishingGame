extends VBoxContainer

signal purchase_requested(quantity: int)

const PACKS := [1, 3, 5]
const CARD := preload("res://scenes/ui/components/line_offer.tscn")
var unit_price := 0
var buttons: Array[Button] = []


func setup(line: LineData) -> void:
	if line == null:
		return
	unit_price = line.price
	for quantity: int in PACKS:
		var card := CARD.instantiate()
		$Scroll/Cards.add_child(card)
		card.get_node("Layout/Image").texture = line.icon
		card.get_node("Layout/Pack").text = "МОНОЛЕСКА   /   %d ШТ." % quantity
		card.get_node("Layout/Name").text = line.display_name
		card.get_node("Layout/Specs").text = "%s м на катушку   ·   %s кг" % [String.num(line.length_m), String.num(line.breaking_strength_kg)]
		var button: Button = card.get_node("Layout/Buy")
		button.pressed.connect(func(): purchase_requested.emit(quantity))
		buttons.append(button)


func refresh(balance: int) -> void:
	for index in buttons.size():
		var price: int = unit_price * PACKS[index]
		var button := buttons[index]
		button.disabled = balance < price
		var action := "Мало серебра" if button.disabled else "Купить"
		button.text = "%s   ·   %.2f" % [action, price / 100.0]


func clear_feedback() -> void:
	$Feedback.text = ""


func confirm_purchase(quantity: int) -> void:
	$Feedback.text = "Добавлено в инвентарь: леска × %d" % quantity
