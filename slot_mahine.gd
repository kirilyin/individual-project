extends Node2D

# Ссылки на барабаны
var reels = []
# Ссылка на метки и кнопки
@onready var score_label = $ScoreLabel
@onready var history_label = $HistoryLabel
@onready var speed_up_button = $SpeedUpButton
@onready var slow_down_button = $SlowDownButton
# Слайдеры для вероятностей символов
@onready var apelsin_slider = $ApelsinSlider
@onready var banan_slider = $BananSlider
@onready var klubnika_slider = $KlubnikaSlider
@onready var sliva_slider = $SlivaSlider
@onready var vishnya_slider = $VishnyaSlider
@onready var seven_slider = $SevenSlider
# Флаг, идет ли вращение
var is_spinning = false
# Флаг для вызова check_result только один раз
var needs_result_check = false
# Таймер для последовательной остановки барабанов
var stop_timer = 0.0
var base_stop_delay = 0.5 # Базовая задержка между остановками барабанов
var stop_delay = base_stop_delay
# Счет игрока
var score = 10 # Начальный счет, будет изменен при старте игрока
var initial_score = 10 # Начальный счет для логики выхода
# Стоимость одного вращения (зависит от увлеченности)
var player_spin_cost = 5 # Минимальная ставка 5
var initial_engagement = 20 # Для отслеживания начальной увлеченности
# Множители для символов
var symbol_multipliers = {
	"apelsin": 1,
	"vishnya": 1,
	"banan": 2, # Изменено на целое для консистентности
	"klubnika": 3, # Изменено на целое
	"sliva": 3, # Изменено на целое
	"seven": 5
}
# Вероятности символов (начальные значения для баланса)
var symbol_probabilities = [0.25 , 0.25, 0.19 , 0.13, 0.13, 0.05] # apelsin, banan, klubnika, sliva, vishnya, seven
# Номер текущего игрока
var player_number = 1
# Счетчик игроков, ушедших с нулевым балансом
var players_lost_all = 0
# Таймер для случайной задержки перед спином
var spin_delay_timer = 0.0
var base_spin_delay_min = 0.5
var base_spin_delay_max = 3.0
var next_spin_delay = 0.0 # Следующая случайная задержка
# Множитель скорости (1.0 = нормальная скорость)
var speed_multiplier = 1.0
# Банк автомата
var machine_bank = 1000 # Начальный банк автомата
# Шкала увлеченности игрока (0-100)
var player_engagement = 20
# Фактор скорости ставок на основе увлеченности
var engagement_speed_factor = 1.0
# Целевая отметка остановки (score * random multiplier)
var target_stop = 0
# История событий
var game_history = []
# Счетчики последовательных выигрышей и проигрышей
var consecutive_wins = 0
var consecutive_losses = 0

# Добавление записи в историю
func add_to_history(message: String):
	game_history.append(message)
	# Ограничиваем количество записей в истории (увеличиваем до 30)
	if game_history.size() > 25:
		game_history.pop_front()
	# Обновляем HistoryLabel
	if history_label:
		history_label.text = "История игры:\n" + "\n".join(game_history)

func update_score_label():
	if score_label:
		score_label.text = "Игрок " + str(player_number) + "\n" + \
			"Баланс: " + str(score) + " очков\n" + \
			"Увлеченность: " + str(player_engagement) + "\n" + \
			"Ставка: " + str(player_spin_cost) + "\n" + \
			"Цель: " + str(target_stop) + " очков\n" + \
			"Банк автомата: " + str(machine_bank) + "\n" + \
			"Проигравших всё: " + str(players_lost_all)

func update_sliders():
	# Устанавливаем значения слайдеров для баланса (0-100, вероятность * 100)
	if apelsin_slider:
		apelsin_slider.min_value = 0
		apelsin_slider.max_value = 100
		apelsin_slider.value = 25.0 # Высокая вероятность для дешевого символа
	if banan_slider:
		banan_slider.min_value = 0
		banan_slider.max_value = 100
		banan_slider.value = 19.0
	if klubnika_slider:
		klubnika_slider.min_value = 0
		klubnika_slider.max_value = 100
		klubnika_slider.value = 13.0
	if sliva_slider:
		sliva_slider.min_value = 0
		sliva_slider.max_value = 100
		sliva_slider.value = 13.0
	if vishnya_slider:
		vishnya_slider.min_value = 0
		vishnya_slider.max_value = 100
		vishnya_slider.value = 25.0 
	if seven_slider:
		seven_slider.min_value = 0
		seven_slider.max_value = 100
		seven_slider.value = 5.0 # Низкая вероятность для дорогого символа
	# Обновляем вероятности после установки слайдеров
	_on_slider_changed(0.0)

func _on_slider_changed(_value: float):
	# Получаем значения со слайдеров
	var total = 0.0
	total += apelsin_slider.value if apelsin_slider else 25.0
	total += vishnya_slider.value if vishnya_slider else 25.0
	total += banan_slider.value if banan_slider else 19.0
	total += klubnika_slider.value if klubnika_slider else 13.0
	total += sliva_slider.value if sliva_slider else 13.0
	total += seven_slider.value if seven_slider else 5.0
	
	# Нормализуем вероятности
	if total > 0:
		symbol_probabilities[0] = (apelsin_slider.value if apelsin_slider else 30.0) / total
		symbol_probabilities[1] = (banan_slider.value if banan_slider else 25.0) / total
		symbol_probabilities[2] = (klubnika_slider.value if klubnika_slider else 15.0) / total
		symbol_probabilities[3] = (sliva_slider.value if sliva_slider else 15.0) / total
		symbol_probabilities[4] = (vishnya_slider.value if vishnya_slider else 10.0) / total
		symbol_probabilities[5] = (seven_slider.value if seven_slider else 5.0) / total
	else:
		symbol_probabilities = [0.25 , 0.25, 0.19 , 0.13, 0.13, 0.05]
	
	# Обновляем вероятности во всех барабанах
	for reel in reels:
		reel.set_symbol_probabilities(symbol_probabilities)

func _ready():
	# Собираем все барабаны в массив
	reels = [$Reel1, $Reel2, $Reel3]

	# Проверяем наличие HistoryLabel
	if not history_label:
		push_warning("HistoryLabel not found in scene!")
	else:
		history_label.text = "История игры:\n"
	# Подключаем сигналы слайдеров
	if score_label:
		# Устанавливаем случайный начальный счет
		new_player_setup()
	if apelsin_slider:
		apelsin_slider.value_changed.connect(_on_slider_changed)
	if banan_slider:
		banan_slider.value_changed.connect(_on_slider_changed)
	if klubnika_slider:
		klubnika_slider.value_changed.connect(_on_slider_changed)
	if sliva_slider:
		sliva_slider.value_changed.connect(_on_slider_changed)
	if vishnya_slider:
		vishnya_slider.value_changed.connect(_on_slider_changed)
	if seven_slider:
		seven_slider.value_changed.connect(_on_slider_changed)
	# Подключаем сигналы кнопок ускорения/замедления
	if speed_up_button:
		speed_up_button.pressed.connect(_on_speed_up_pressed)
	if slow_down_button:
		slow_down_button.pressed.connect(_on_slow_down_pressed)
	# Устанавливаем вероятности и множитель скорости во всех барабанах
	for reel in reels:
		reel.set_symbol_probabilities(symbol_probabilities)
		reel.set_speed_multiplier(speed_multiplier)
	# Устанавливаем начальные значения слайдеров
	update_sliders()
	# Устанавливаем первую случайную задержку перед спином
	update_delays()
	

func new_player_setup():
	score = randi_range(50, 100) # Целое число для начального счета
	initial_score = score
	player_engagement = randi_range(20, 80) # Целое число для начальной увлеченности
	initial_engagement = player_engagement # Сохраняем начальную увлеченность
	# Начальная ставка
	player_spin_cost = 5 # Целое число, минимальная ставка
	# Целевая остановка: начальный счет * случайный множитель (1.5–5.0)
	target_stop = int(score * randf_range(1.5, 5.0)) # Округляем до целого
	# Фактор скорости ставок: выше увлеченность — быстрее ставки
	engagement_speed_factor = 1.0 - (float(player_engagement) / 100.0) * 0.7
	# Сбрасываем счетчики последовательных выигрышей и проигрышей
	consecutive_wins = 0
	consecutive_losses = 0
	update_score_label()
	var history_message = "Игрок " + str(player_number) + " начал с " + str(score) + " очков, увлеченность: " + str(player_engagement) + ", ставка: " + str(player_spin_cost) + ", цель: " + str(target_stop)
	add_to_history(history_message)
	spin_delay_timer = 0.0
	update_delays()

func _on_speed_up_pressed():
	if speed_multiplier == 0.3:
		speed_multiplier = 1.0 / 3
	if speed_multiplier < 2:
		speed_multiplier *= 1.5
	else:
		speed_multiplier = 2.5
	update_delays()
	for reel in reels:
		reel.set_speed_multiplier(speed_multiplier)

func _on_slow_down_pressed():
	if speed_multiplier == 2.5:
		speed_multiplier = 3.375
	if speed_multiplier > 0.6:
		speed_multiplier /= 1.5
	else:
		speed_multiplier = 0.3
	update_delays()
	for reel in reels:
		reel.set_speed_multiplier(speed_multiplier)

func update_delays():
	# Обновляем задержки с учетом множителя скорости и увлеченности
	stop_delay = base_stop_delay / speed_multiplier
	var effective_min = base_spin_delay_min * engagement_speed_factor
	var effective_max = base_spin_delay_max * engagement_speed_factor
	next_spin_delay = randf_range(effective_min, effective_max) / speed_multiplier

func _process(delta):
	if is_spinning:
		stop_timer += delta
		# Останавливаем барабаны последовательно
		if stop_timer >= 2.0 / speed_multiplier and not reels[0].is_stopping and not reels[0].is_slowing_down:
			reels[0].slow_down()
		if stop_timer >= (2.0 + stop_delay) / speed_multiplier and not reels[1].is_stopping and not reels[1].is_slowing_down:
			reels[1].slow_down()
		if stop_timer >= (2.0 + 2 * stop_delay) / speed_multiplier and not reels[2].is_stopping and not reels[2].is_slowing_down:
			reels[2].slow_down()
		
		# Проверяем, остановились ли все барабаны
		if not reels[0].is_spinning and not reels[0].is_stopping and \
		   not reels[1].is_spinning and not reels[1].is_stopping and \
		   not reels[2].is_spinning and not reels[2].is_stopping:
			is_spinning = false
			if needs_result_check:
				needs_result_check = false
				check_result()
	else:
		# Ждем случайное время перед следующим спином
		if score >= player_spin_cost and score < target_stop and machine_bank > 0:
			spin_delay_timer += delta
			if spin_delay_timer >= next_spin_delay:
				# Автоматический спин
				score -= player_spin_cost
				machine_bank += player_spin_cost
				update_score_label()
				is_spinning = true
				needs_result_check = true
				for reel in reels:
					reel.start_spin()
				stop_timer = 0.0
				spin_delay_timer = 0.0
				update_delays()
		elif score >= target_stop:
			var history_message = "Игрок " + str(player_number) + " ушел, достигнув цели с " + str(score) + " очками!"
			add_to_history(history_message)
			player_number += 1
			new_player_setup()
		elif machine_bank <= 0:
			var history_message = "Автомат исчерпал банк! Игрок " + str(player_number) + " проигрывает с " + str(score) + " очками!"
			add_to_history(history_message)
			score = 0
			player_number += 1
			players_lost_all += 1
			new_player_setup()
		elif score < player_spin_cost: # Проверка нулевого или недостаточного баланса
			var history_message = "Игрок " + str(player_number) + " проиграл, так как баланс (" + str(score) + ") меньше ставки (" + str(player_spin_cost) + ")!"
			add_to_history(history_message)
			players_lost_all += 1
			player_number += 1
			new_player_setup()

func check_result():
	# Объявляем history_message в начале функции
	var history_message = ""
	
	# Получаем текстуры центральных символов
	var textures = []
	var texture_names = []
	for i in range(reels.size()):
		var reel = reels[i]
		# Находим спрайт с y ближе всего к 100
		var central_index = 0
		var min_distance = abs(reel.symbols[0].position.y - 100.0)
		for j in range(reel.symbols.size()):
			var distance = abs(reel.symbols[j].position.y - 100.0)
			if distance < min_distance:
				min_distance = distance
				central_index = j
		var sprite = reel.symbols[central_index]
		if sprite is Sprite2D and sprite.texture:
			textures.append(sprite.texture)
			texture_names.append(sprite.texture.resource_path.get_file().get_basename())
	
	# Проверяем выигрыш
	var win_amount = 0
	if textures.size() == 3:
		var symbol_name = textures[0].resource_path.get_file().get_basename()
		if textures[0] == textures[1] and textures[1] == textures[2]:
			# Большой выигрыш: все три символа совпадают
			win_amount = int(player_spin_cost * symbol_multipliers[symbol_name] * 3) # Целое число
			history_message = "Игрок " + str(player_number) + " выиграл " + str(win_amount)
		elif textures[0] == textures[1]:
			# Малый выигрыш: первые два символа совпадают
			win_amount = int(player_spin_cost * symbol_multipliers[symbol_name]) # Целое число
			history_message = "Игрок " + str(player_number) + " выиграл " + str(win_amount)
	
	# Обновляем увлеченность
	if win_amount > 0:
		if machine_bank >= win_amount:
			score += win_amount
			machine_bank -= win_amount
			# Увеличиваем увлеченность: +10% от суммы выигрыша * (1 + consecutive_wins)
			consecutive_wins += 1
			consecutive_losses = 0
			player_engagement = min(100, player_engagement + int(ceil(win_amount * 0.10 * (1 + consecutive_wins))))
		else:
			# Уменьшаем увлеченность при невозможности выплаты
			consecutive_losses += 1
			consecutive_wins = 0
			player_engagement = max(0, player_engagement - (20 + 5 * consecutive_losses))
			history_message = "Автомат не может выплатить выигрыш! Игрок " + str(player_number) + " теряет ставку."
	else:
		# Уменьшаем увлеченность при проигрыше: -10% от ставки * (1 + consecutive_losses)
		consecutive_losses += 1
		consecutive_wins = 0
		player_engagement = max(0, player_engagement - int(ceil(player_spin_cost * 0.10 * (1 + consecutive_losses))))
	
	# Обновляем ставку на основе увлеченности, текущего счета и последовательных выигрышей/проигрышей
	var engagement_factor = player_engagement / 100.0 # Нормализуем увлеченность (0.0–1.0)
	var score_factor = float(score) / initial_score # Сравниваем текущий счет с начальным
	var streak_factor = clamp(consecutive_wins - consecutive_losses, -3, 3) # Влияние полосы выигрышей/проигрышей
	var base_bet = 5 # Минимальная ставка
	var bet_modifier = (engagement_factor * 0.7 + score_factor * 0.2 + streak_factor * 0.05) # Взвешенная комбинация
	var random_factor = randf_range(0.9, 1.1) # Небольшая случайность (±10%)
	player_spin_cost = int(clamp(round(base_bet * (1.0 + bet_modifier) * random_factor), 5, min(score, 100))) # Целое число
	
	if history_message != "":
		add_to_history(history_message)
	
	# Обновляем счет
	update_score_label()
	
	# Логика ухода игрока
	if score >= target_stop:
		history_message = "Игрок " + str(player_number) + " ушел, достигнув цели с " + str(score) + " очками!"
		add_to_history(history_message)
		player_number += 1
		new_player_setup()
	elif score < player_spin_cost or score==0:
		history_message = "Игрок " + str(player_number) + " ушел, проиграв все деньги с " + str(score) + " очками!"
		add_to_history(history_message)
		players_lost_all += 1
		player_number += 1
		new_player_setup()
	elif player_engagement < 10:
		history_message = "Игрок " + str(player_number) + " ушел из-за низкой увлеченности (" + str(player_engagement) + ") с " + str(score) + " очками!"
		add_to_history(history_message)
		player_number += 1
		new_player_setup()
