extends GdUnitTestSuite
## Who stands on the field and who walks in, hour by hour. Seeded.

const DT := 1.0 / 60.0
const K := Liftable.Kind


func _count(items: Array[Liftable], kinds: Array) -> int:
	return items.filter(func(i: Liftable) -> bool: return i.kind in kinds).size()


## Advances the field for `seconds`, as Run does, and returns the items.
func _play(pasture: Pasture, items: Array[Liftable], seconds: float, hour: int, lure := NAN) -> Array[Liftable]:
	var t := 0.0
	while t < seconds:
		items.append_array(pasture.tick(DT, hour, items))
		pasture.wander(DT, items, lure)
		t += DT
	return items


func test_opening_puts_a_calf_under_the_ufo_and_the_junk_in_place() -> void:
	var items := Pasture.new(Tuning.new(), 1).opening(160.0)
	var calves := items.filter(func(i: Liftable) -> bool: return i.kind == K.CALF and i.x == 160.0)
	assert_int(calves.size()).is_equal(1)
	var scarecrows := items.filter(func(i: Liftable) -> bool: return i.kind == K.SCARECROW)
	assert_int(scarecrows.size()).is_equal(1)
	assert_float(scarecrows[0].x).is_equal(250.0)
	var laundry := items.filter(func(i: Liftable) -> bool: return i.kind == K.LAUNDRY).map(func(i: Liftable) -> float: return i.x)
	laundry.sort()
	assert_array(laundry).is_equal([72.0, 88.0])
	assert_int(_count(items, [K.PRIZE, K.CHICKEN, K.DOG])).is_equal(0)
	assert_int(_count(items, [K.CALF, K.COW])).is_equal(4)


func test_same_seed_same_arrivals() -> void:
	var a := Pasture.new(Tuning.new(), 9)
	var b := Pasture.new(Tuning.new(), 9)
	var ia: Array[Liftable] = []
	var ib: Array[Liftable] = []
	_play(a, ia, 20.0, 1)
	_play(b, ib, 20.0, 1)
	assert_int(ia.size()).is_equal(ib.size())
	for n in ia.size():
		assert_int(ia[n].kind).is_equal(ib[n].kind)
		assert_float(ia[n].x).is_equal(ib[n].x)


func test_herd_stays_at_four_without_thefts() -> void:
	var pasture := Pasture.new(Tuning.new(), 2)
	var items := _play(pasture, pasture.opening(160.0), 60.0, 0)
	assert_int(_count(items, [K.CALF, K.COW])).is_equal(4)


func test_stolen_cows_are_replaced_from_the_right() -> void:
	var pasture := Pasture.new(Tuning.new(), 2)
	var items := pasture.opening(160.0)
	items = items.filter(func(i: Liftable) -> bool: return i.kind != K.COW and i.kind != K.CALF)
	var arrivals := pasture.tick(3.0, 0, items)
	assert_int(arrivals.size()).is_equal(1)
	assert_float(arrivals[0].x).is_equal(330.0)
	assert_float(arrivals[0].vel_x).is_less(0.0)


func test_prize_cow_comes_out_at_one_and_stays_by_the_house() -> void:
	var pasture := Pasture.new(Tuning.new(), 3)
	var items := _play(pasture, pasture.opening(160.0), 5.0, 1)
	var prizes := items.filter(func(i: Liftable) -> bool: return i.kind == K.PRIZE)
	assert_int(prizes.size()).is_equal(1)
	var t := 0.0
	while t < 60.0:
		_play(pasture, items, 1.0, 1)
		assert_float(prizes[0].x).is_between(58.0, 110.0)
		t += 1.0


func test_no_prize_cow_before_one() -> void:
	var pasture := Pasture.new(Tuning.new(), 3)
	var items := _play(pasture, pasture.opening(160.0), 30.0, 0)
	assert_int(_count(items, [K.PRIZE, K.CHICKEN, K.DOG])).is_equal(0)


func test_never_more_than_two_chickens() -> void:
	var pasture := Pasture.new(Tuning.new(), 4)
	var items := pasture.opening(160.0)
	for second in 60:
		_play(pasture, items, 1.0, 1)
		assert_int(_count(items, [K.CHICKEN])).is_less_equal(2)
	assert_int(_count(items, [K.CHICKEN])).is_equal(2)


func test_chickens_run_to_the_beam() -> void:
	var tuning := Tuning.new()
	var pasture := Pasture.new(tuning, 5)
	var chicken := Liftable.make(K.CHICKEN, 120.0, tuning)
	var items: Array[Liftable] = [chicken]
	for frame in 120:
		pasture.wander(DT, items, 200.0)
	assert_float(chicken.x).is_greater(160.0)


func test_chickens_wander_on_their_own_without_a_beam() -> void:
	var tuning := Tuning.new()
	var pasture := Pasture.new(tuning, 5)
	var chicken := Liftable.make(K.CHICKEN, 120.0, tuning)
	var items: Array[Liftable] = [chicken]
	var xs := {}
	for frame in 600:
		pasture.wander(DT, items, NAN)
		xs[roundi(chicken.x)] = true
	assert_int(xs.size()).is_greater(10)


func test_one_dog_comes_home_at_three_and_lies_down_by_the_kennel() -> void:
	var pasture := Pasture.new(Tuning.new(), 6)
	var items := _play(pasture, pasture.opening(160.0), 60.0, 3)
	var dogs := items.filter(func(i: Liftable) -> bool: return i.kind == K.DOG)
	assert_int(dogs.size()).is_equal(1)
	assert_float(dogs[0].x).is_equal_approx(190.0, 0.01)
	_play(pasture, items, 5.0, 3)
	assert_float(dogs[0].x).is_equal_approx(190.0, 0.01)


func test_no_dog_before_three() -> void:
	# The first two hours teach the farmer; the kennel is empty until 03:00.
	var pasture := Pasture.new(Tuning.new(), 6)
	var items := pasture.opening(160.0)
	for hour in [0, 1, 2]:
		_play(pasture, items, 30.0, hour)
		assert_int(_count(items, [K.DOG])).override_failure_message("a dog at 0%d:00" % hour).is_equal(0)


func test_the_dog_does_not_come_back_once_taken() -> void:
	var pasture := Pasture.new(Tuning.new(), 6)
	var items := _play(pasture, pasture.opening(160.0), 30.0, 3)
	items = items.filter(func(i: Liftable) -> bool: return i.kind != K.DOG)
	_play(pasture, items, 30.0, 4)
	assert_int(_count(items, [K.DOG])).is_equal(0)


func test_held_or_lifted_animals_do_not_walk() -> void:
	var tuning := Tuning.new()
	var pasture := Pasture.new(tuning, 7)
	var held := Liftable.make(K.COW, 150.0, tuning)
	held.vel_x = 9.0
	held.held = true
	var lifted := Liftable.make(K.CALF, 200.0, tuning)
	lifted.vel_x = 14.0
	lifted.progress = 0.3
	var items: Array[Liftable] = [held, lifted]
	for frame in 120:
		pasture.wander(DT, items, NAN)
	assert_float(held.x).is_equal(150.0)
	assert_float(lifted.x).is_equal(200.0)


func test_animals_on_the_pasture_stay_on_it() -> void:
	var pasture := Pasture.new(Tuning.new(), 8)
	var items := pasture.opening(160.0)
	var t := 0.0
	while t < 120.0:
		_play(pasture, items, 0.5, 1, 300.0 if int(t) % 20 < 10 else 70.0)
		for item in items:
			if item.kind in [K.CALF, K.COW, K.CHICKEN] and item.x <= 312.0:
				assert_float(item.x).is_between(64.0, 312.0)
		t += 0.5


func test_a_cow_taken_from_the_herd_is_replaced() -> void:
	var tuning := Tuning.new()
	var pasture := Pasture.new(tuning, 3)
	var items: Array[Liftable] = []
	for i in tuning.herd_target - 1:
		items.append(Liftable.make(Liftable.Kind.COW, 100.0 + i * 30.0, tuning))
	var arrived: Array[Liftable] = []
	var t := 0.0
	while t < tuning.arrival_every + 0.1:
		arrived.append_array(pasture.tick(1.0 / 60.0, 0, items))
		t += 1.0 / 60.0
	var herd := 0
	for a in arrived:
		if a.kind == Liftable.Kind.COW or a.kind == Liftable.Kind.CALF:
			herd += 1
	assert_int(herd).is_equal(1)


func test_the_next_prize_cow_comes_twelve_seconds_after_one_is_taken() -> void:
	var pasture := Pasture.new(Tuning.new(), 3)
	var items := _play(pasture, pasture.opening(160.0), 40.0, 1) # it has grazed for a while
	assert_int(_count(items, [K.PRIZE])).is_equal(1)
	items = items.filter(func(i: Liftable) -> bool: return i.kind != K.PRIZE)
	items = _play(pasture, items, 11.0, 1)
	assert_int(_count(items, [K.PRIZE])).is_equal(0)
	items = _play(pasture, items, 2.0, 1)
	assert_int(_count(items, [K.PRIZE])).is_equal(1)
