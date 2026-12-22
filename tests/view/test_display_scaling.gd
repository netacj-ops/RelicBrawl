extends GutTest
## Decision 169 (FINAL_PLAN section 5): the desktop build fills any window by fractions of a pixel, as the web build
## already did (WEB-7); a window that is a whole multiple of 960 x 540 still gets that whole number. Both draw with
## the Compatibility renderer, so the desktop looks like the browser (the plan's RE row).


func test_the_desktop_fills_the_window_by_fractions() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/stretch/scale_mode"), "fractional", "the desktop build")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/scale_mode.web", "fractional"), "fractional", "the web build")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items", "laid out at 960 x 540 and drawn at the window's own size: the Warchief's sheets hold more detail than one px a px")


func test_the_desktop_draws_with_the_web_renderer() -> void:
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "gl_compatibility", "the desktop build")
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method.web", "gl_compatibility"), "gl_compatibility", "the web build")
