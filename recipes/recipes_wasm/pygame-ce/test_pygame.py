def test_import():
    import pygame

    assert pygame.version.vernum >= (2, 5, 8)
    assert pygame.get_sdl_version()[0] == 2


def test_surface_and_draw():
    import pygame

    surface = pygame.Surface((32, 16))
    surface.fill((255, 0, 0))
    pygame.draw.rect(surface, (0, 0, 255), (4, 4, 8, 8))
    assert surface.get_at((0, 0))[:3] == (255, 0, 0)
    assert surface.get_at((5, 5))[:3] == (0, 0, 255)


def test_math_and_rect():
    import pygame

    assert pygame.Vector2(1, 2) + (3, 4) == pygame.Vector2(4, 6)
    assert pygame.Rect(0, 0, 10, 10).colliderect((5, 5, 10, 10))


def test_png_roundtrip():
    """SDL2_image with libpng (on emscripten pygame loads from paths only,
    not from file objects)"""
    import pygame

    surface = pygame.Surface((8, 4))
    surface.fill((10, 20, 30))
    pygame.image.save(surface, "/tmp/test_pygame.png")
    loaded = pygame.image.load("/tmp/test_pygame.png")
    assert loaded.get_size() == (8, 4)
    assert loaded.get_at((1, 1))[:3] == (10, 20, 30)


def test_font():
    """SDL2_ttf with the font pygame ships"""
    import pygame

    pygame.font.init()
    text = pygame.font.Font(None, 24).render("hello pygame", True, (255, 255, 255))
    assert text.get_width() > 24 and text.get_height() > 8


def test_display():
    """A window on a canvas (main thread only)."""
    import pygame
    import pyjs

    if not pyjs.js.Reflect.has(pyjs.js.globalThis, "document"):
        print("skip test_display: no document (worker)")
        return
    canvas = pyjs.js.document.createElement("canvas")
    canvas.id = "canvas"
    pyjs.js.document.body.appendChild(canvas)
    pyjs.set_canvas(canvas)

    pygame.display.init()
    screen = pygame.display.set_mode((64, 48))
    screen.fill((0, 255, 0))
    pygame.draw.circle(screen, (255, 0, 0), (32, 24), 10)
    pygame.display.flip()
    assert screen.get_size() == (64, 48)
    assert screen.get_at((32, 24))[:3] == (255, 0, 0)
    assert isinstance(pygame.event.get(), list)
    pygame.display.quit()
