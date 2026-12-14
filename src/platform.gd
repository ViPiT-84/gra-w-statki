class_name Platform
extends RefCounted
## Wersja przeglądarkowa (decyzja 024). W przeglądarce nie ma UDP (gra sieciowa przez ENet),
## nie ma zamykania okna, renderer to Compatibility (WebGL 2), a eksport jest bez wątków.
## Argument `--web` po `--` udaje przeglądarkę na komputerze (zrzuty, menu_fit).


static func is_web() -> bool:
	return OS.has_feature("web") or "--web" in OS.get_cmdline_user_args()


## Renderer Compatibility (OpenGL, WebGL 2): bez GeometryInstance3D.transparency, shadery
## kompilowane przy pierwszym rysowaniu.
static func compatibility_renderer() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"
