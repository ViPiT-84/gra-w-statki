extends SceneTree
## Nagrywa muzykę z MusicBank do `assets/music/*.pcm` dla wersji przeglądarkowej (decyzja 024).
## Uruchamiać po każdej zmianie MusicBank (liczenie trwa kilka minut):
##   godot --headless --script res://tools/bake_music.gd


func _init() -> void:
	var bank := MusicBank.new()
	for kind in MusicPlayer.BAKED.size():
		var stream := bank.track(kind)
		var f := FileAccess.open(MusicPlayer.BAKED[kind], FileAccess.WRITE)
		f.store_buffer(stream.data)
		f.close()
		print("zapisano ", MusicPlayer.BAKED[kind], " (", stream.get_length(), " s)")
	quit()
