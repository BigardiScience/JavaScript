extends GutTest
## Contrato das flags, inclusive de checkpoints de versões anteriores.

func test_namespaces_e_snapshots() -> void:
	var store: FlagStore = autofree(FlagStore.new())
	watch_signals(store)
	store.set_flag(&"I", &"radio", true)
	store.set_flag(&"I", &"radio", true)
	store.set_flag(&"II", &"radio", false)
	assert_signal_emit_count(store, "flag_changed", 2)
	var saved := store.snapshot(&"I")
	saved.radio = false
	assert_true(store.get_flag(&"I", &"radio"))
	store.reset_chapter(&"I")
	assert_false(store.has_flag(&"I", &"radio"))
	assert_true(store.has_flag(&"II", &"radio"))

func test_checkpoint_legado() -> void:
	var store: FlagStore = autofree(FlagStore.new())
	store.restore(&"I", {"sucata": 2, "falou_fumiko": true, "obj_t": Vector3.ZERO})
	assert_eq(store.get_flag(&"I", &"sucata"), 2)
	assert_true(store.get_flag(&"I", &"falou_fumiko"))
	assert_false(store.has_flag(&"I", &"obj_t"))
