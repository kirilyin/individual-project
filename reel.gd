extends Node2D

# Скорость вращения символов (базовая)
var base_spin_speed = 600.0
# Текущая скорость (для замедления)
var current_speed = base_spin_speed
# Множитель скорости (управляется из slot_machine.gd)
var speed_multiplier = 1.0
# Флаг, указывающий, вращается ли барабан
var is_spinning = false
# Флаг для замедления
var is_slowing_down = false
# Флаг для плавной остановки
var is_stopping = false
# Целевое смещение для остановки
var target_offset = 0.0
# Массив символов (Sprite2D)
var symbols = []
# Высота символа
var symbol_height = 100.0
# Количество символов
var symbol_count = 4
# Текущая позиция смещения
var offset = 0.0
# Массив текстур для случайного выбора
var symbol_textures = [
	preload("res://sprites/apelsin.png"),
	preload("res://sprites/banan.jpg"),
	preload("res://sprites/klubnika.png"),
	preload("res://sprites/sliva.jpg"),
	preload("res://sprites/vishnya.png"),
	preload("res://sprites/seven.png") # Новый символ
]
# Вероятности для каждого символа (для баланса: apelsin, vishnya - дешевые, seven - дорогой)
var symbol_probabilities = [0.3, 0.25, 0.15, 0.15, 0.1, 0.05] # Сумма равна 1.0

func _ready():
	# Проверяем наличие Sprite2D в сцене
	if not has_node("Sprite2D"):
		push_error("Sprite2D node not found in scene!")
		return
	
	# Настройка символов
	for i in range(symbol_count):
		var sprite
		if i == 0:
			sprite = $Sprite2D
		else:
			sprite = $Sprite2D.duplicate()
			add_child(sprite)
		if sprite is Sprite2D:
			sprite.texture = get_weighted_random_texture()
			sprite.position.y = i * symbol_height - symbol_height
			symbols.append(sprite)
		$PointLight2D.position = Vector2(0, 100) # Центр области барабана
	# Инициализируем текущую скорость с учетом множителя
	current_speed = base_spin_speed * speed_multiplier

# Установить множитель скорости
func set_speed_multiplier(multiplier: float):
	speed_multiplier = multiplier
	# Обновляем текущую скорость, если не вращаемся
	if not is_spinning and not is_stopping:
		current_speed = base_spin_speed * speed_multiplier

# Функция для взвешенного случайного выбора текстуры
func get_weighted_random_texture():
	var rand = randf() # Генерируем число от 0 до 1
	var cumulative = 0.0
	for i in range(symbol_textures.size()):
		cumulative += symbol_probabilities[i]
		if rand <= cumulative:
			return symbol_textures[i]
	return symbol_textures[symbol_textures.size() - 1] # На случай ошибок округления

func _process(delta):
	if is_spinning or is_stopping:
		if is_slowing_down:
			# Замедление вращения
			current_speed = lerp(current_speed, 0.0, 0.1 * speed_multiplier)
			if current_speed < 1.0:
				# Начинаем плавную остановку
				is_slowing_down = false
				is_spinning = false
				is_stopping = true
				target_offset = round(offset / symbol_height) * symbol_height
				return
		
		if is_stopping:
			# Плавный переход к целевой позиции
			offset = lerp(offset, target_offset, 0.15 * speed_multiplier)
			if abs(offset - target_offset) < 0.1:
				# Завершаем остановку
				offset = target_offset
				is_stopping = false
				current_speed = base_spin_speed * speed_multiplier
				# Устанавливаем случайные текстуры
				for i in range(symbols.size()):
					var sprite = symbols[i]
					if sprite is Sprite2D:
						sprite.position.y = fmod(offset + i * symbol_height, symbol_height * symbol_count) - symbol_height
				return
		
		# Обновляем позицию каждого символа
		if is_spinning:
			offset += current_speed * delta * speed_multiplier
		for i in range(symbols.size()):
			var sprite = symbols[i]
			if sprite is Sprite2D:
				sprite.position.y = fmod(offset + i * symbol_height, symbol_height * symbol_count) - symbol_height
				# При достижении верхней границы меняем текстуру
				if sprite.position.y <= -symbol_height + current_speed * delta * speed_multiplier and is_spinning:
					sprite.texture = get_weighted_random_texture()
					sprite.position.y += symbol_height * symbol_count

# Запуск вращения
func start_spin():
	is_spinning = true
	is_slowing_down = false
	is_stopping = false
	current_speed = base_spin_speed * speed_multiplier

# Остановка вращения с замедлением
func slow_down():
	if is_spinning and not is_slowing_down and not is_stopping:
		is_slowing_down = true

# Полная остановка вращения
func stop_spin():
	is_slowing_down = true

# Установить вероятности символов
func set_symbol_probabilities(probabilities: Array):
	if probabilities.size() == symbol_textures.size():
		symbol_probabilities = probabilities.duplicate()
	else:
		push_error("Неверное количество вероятностей!")
