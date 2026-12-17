extends SceneTree
func press(g,k):
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=k
	g._input(e)
func _initialize():
	call_deferred("test")
func test():
	var g=load("res://Ward.tscn").instantiate()
	root.add_child(g)
	print(g.sites)
	assert(g.sites.size()==3)
	press(g,KEY_ENTER)
	for i in 4:
		press(g,KEY_C)
		g._process(.05)
	assert(g.feed==-1)
	for p in g.sites:
		g.player=p+Vector3.UP*1.55
		assert(g.route()!=g.beast.position)
		press(g,KEY_E)
		for i in 25: g._process(.04)
	assert(g.solved.size()==3)
	g.player=Vector3(22.5,1.55,25.5)
	for k in g.code: press(g,KEY_0+int(k))
	print(g.mode)
	assert(g.mode=="win")
	g.mode="run"
	for i in 800: g._process(.05)
	print(g.mode)
	assert(g.mode=="dead")
	quit()
