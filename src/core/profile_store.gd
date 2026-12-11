class_name ProfileStore
extends RefCounted
## Zapis i odczyt profilu gracza jako JSON. Zapis idzie przez plik tymczasowy,
## a poprzednia wersja zostaje jako kopia .bak, więc przerwany zapis nie niszczy postępu.

const DEFAULT_PATH := "user://profil.json"


static func load_profile(path: String = DEFAULT_PATH) -> PlayerProfile:
	for candidate in [path, path + ".bak"]:
		var parsed: Variant = _read_json(candidate)
		if typeof(parsed) == TYPE_DICTIONARY:
			return PlayerProfile.from_dict(parsed)
	return PlayerProfile.new()


static func save_profile(profile: PlayerProfile, path: String = DEFAULT_PATH) -> bool:
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(profile.to_dict(), "\t"))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(tmp, path) == OK


static func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	return JSON.parse_string(file.get_as_text())
