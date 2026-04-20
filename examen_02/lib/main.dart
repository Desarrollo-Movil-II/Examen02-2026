import 'package:flame/collisions.dart';
import 'package:flame/events.dart';
import 'package:flame/flame.dart';
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flame_audio/flame_audio.dart';
import 'dart:math';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Flame.device.setPortrait();
  final shapeGame = GameTemplate();
  runApp(
    GameWidget(
      game: shapeGame,
      overlayBuilderMap: {
        'gameOver': (context, game) {
          final g = game as GameTemplate;
          return GameOverOverlay(
            hits: g.shipPlayer.hits,
            points: g.shipPlayer.points,
          );
        },
      },
    ),
  );
}

class GameTemplate extends FlameGame
    with HasKeyboardHandlerComponents, HasCollisionDetection {
  late Ship shipPlayer;
  late List<Square> squareEnemies; // Punto 3: lista de cuadrados
  int totalAttempts = 30; // Punto 7: intentos totales
  bool gameOver = false; // Punto 8: bandera de fin de juego

  @override
  Future<void> onLoad() async {
    super.onLoad();
    add(HeaderTitle());
    add(HudDisplay());
    add(shipPlayer = Ship(await loadSprite('triangle.png')));
    // Punto 3: Crear 3 cuadrados con posiciones X diferentes
    squareEnemies = [
      Square(await loadSprite('square.png'), startX: 80.0),
      Square(await loadSprite('square.png'), startX: 180.0),
      Square(await loadSprite('square.png'), startX: 280.0),
    ];
    for (final square in squareEnemies) {
      add(square);
    }

    // Load and cache the audio
    await FlameAudio.audioCache.load('ball.wav');
    await FlameAudio.audioCache.load('explosion.wav');
  }

  // Punto 8: revisa condiciones de fin de juego cada frame
  @override
  void update(double dt) {
    super.update(dt);

    if (gameOver) return;

    if (shipPlayer.hits > 5 || totalAttempts <= 0) {
      gameOver = true;
      _showGameOver();
      pauseEngine();
    }
  }

  void _showGameOver() {
    overlays.add('gameOver');
    pauseEngine();
  }
}

// Add a ship to the game, using triangle.png
class Ship extends SpriteComponent
    with HasGameReference<GameTemplate>, CollisionCallbacks {
  final spriteVelocity = 500;
  double screenPosition = 0.0;
  bool leftPressed = false;
  bool rightPressed = false;
  bool isCollision = false;
  bool upPressed = false;
  bool downPressed = false;
  int points = 100; // Punto 5: puntos iniciales
  int hits = 0;

  Ship(Sprite sprite) {
    debugMode = true;
    this.sprite = sprite;
    size = Vector2(50.0, 50.0);
    anchor = Anchor.center;
    position = Vector2(
      200.0,
      400.0,
    ); // Punto 1: Posición inicial más abajo, se ajusta en onGameResize
    add(RectangleHitbox());
    add(
      KeyboardListenerComponent(
        // keyUp: {
        // },
        keyDown: {
          LogicalKeyboardKey.keyA: (keysPressed) {
            return leftPressed = true;
          },
          LogicalKeyboardKey.keyD: (keysPressed) {
            return rightPressed = true;
          },
          LogicalKeyboardKey.keyW: (keysPressed) {
            return upPressed = true;
          },
          LogicalKeyboardKey.keyS: (keysPressed) {
            return downPressed = true;
          },
        },
      ),
    );
  }
  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    // Punto 1: Posicionar el triángulo a mitad de pantalla
    position = Vector2(size.x / 2, size.y / 2);
  }

  // Punto 6: descuenta puntos al recibir golpe
  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if (other is Square) {
      points -= 20;
      hits += 1;
      if (points < 0) points = 0;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (leftPressed == true) {
      screenPosition = position.x - spriteVelocity * dt;
      if (screenPosition > 0 + width / 2) {
        position.x = screenPosition;
        FlameAudio.play('ball.wav');
      }
      leftPressed = false;
    }
    if (rightPressed == true) {
      screenPosition = position.x + spriteVelocity * dt;
      if (screenPosition < game.size.x - width / 2) {
        position.x = screenPosition;
        FlameAudio.play('ball.wav');
      }
      rightPressed = false;
    }
    if (upPressed == true) {
      screenPosition = position.y - spriteVelocity * dt;
      if (screenPosition > 0 + height / 2) {
        position.y = screenPosition;
        FlameAudio.play('ball.wav');
      }
      upPressed = false;
    }
    if (downPressed == true) {
      screenPosition = position.y + spriteVelocity * dt;
      if (screenPosition < game.size.y - height / 2) {
        position.y = screenPosition;
        FlameAudio.play('ball.wav');
      }
      downPressed = false;
    }
  }
}

class Square extends SpriteComponent
    with HasGameReference<GameTemplate>, CollisionCallbacks {
  double spriteVelocity =
      100; // Punto 4 lo haremos aleatorio en el siguiente paso
  double screenPosition = 0.0;
  bool isCollision = false;
  final double startX; // Punto 3: posición X de inicio
  final Random _random = Random(); // Punto 4: generador aleatorio

  // Punto 4: velocidad aleatoria entre 80 y 250
  double _randomVelocity() => 80 + _random.nextDouble() * 170;

  Square(Sprite sprite, {required this.startX}) {
    debugMode = true;
    this.sprite = sprite;
    size = Vector2(50.0, 50.0);
    position = Vector2(startX, 0.0);
    add(RectangleHitbox());
    spriteVelocity = _randomVelocity(); // Punto 4: velocidad inicial aleatoria
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if (other is Ship) {
      isCollision = true;
      spriteVelocity = _randomVelocity();
      position.x = game.shipPlayer.position.x;
      position.y = 0.0;
      if (game.totalAttempts > 0) {
        game.totalAttempts -= 1;
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (game.gameOver) return; // Punto 8: no moverse si el juego terminó

    // Fall down the screen
    screenPosition = position.y + spriteVelocity * dt;
    if (screenPosition < game.size.y - height / 2) {
      position.y = screenPosition;
    } else {
      // Punto 7: restar 1 intento al reiniciar
      if (game.totalAttempts > 0) {
        game.totalAttempts -= 1;
      }
      // Punto 4: nueva velocidad aleatoria
      spriteVelocity = _randomVelocity();
      position.x = game.shipPlayer.position.x;
      position.y = 0.0;
    }

    if (isCollision) {
      FlameAudio.play('explosion.wav');
      isCollision = false;
    }
  }
}

class HeaderTitle extends TextBoxComponent {
  final double xHeaderPosition = 100.0;
  final double yHeaderPosition = 20.0;

  final textPaint = TextPaint(
    style: const TextStyle(
      color: Colors.white,
      fontSize: 22.0,
      fontFamily: 'Awesome Font',
    ),
  );

  HeaderTitle() {
    position = Vector2(xHeaderPosition, yHeaderPosition);
  }

  @override
  void render(Canvas canvas) {
    textPaint.render(canvas, "Super Square Attack", position);
  }
}

class GameOverOverlay extends StatelessWidget {
  final int hits;
  final int points;

  const GameOverOverlay({super.key, required this.hits, required this.points});

  String _getStatus() {
    if (points >= 80) return '🏆 Excelente!';
    if (points >= 60) return '👍 Bien!';
    if (points >= 40) return '😐 Regular';
    if (points >= 20) return '😟 Mal';
    return '💀 Destruido!';
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.85),
          border: Border.all(color: Colors.purpleAccent, width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'JUEGO TERMINADO',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Golpes recibidos: $hits',
              style: const TextStyle(color: Colors.red, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              'Puntos restantes: $points',
              style: const TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              _getStatus(),
              style: const TextStyle(color: Colors.yellow, fontSize: 20),
            ),
          ],
        ),
      ),
    );
  }
}

class HudDisplay extends Component with HasGameReference<GameTemplate> {
  final textPaint = TextPaint(
    style: const TextStyle(
      color: Colors.white,
      fontSize: 16.0,
      fontFamily: 'Awesome Font',
    ),
  );

  final hitsPaint = TextPaint(
    style: const TextStyle(
      color: Colors.red,
      fontSize: 16.0,
      fontFamily: 'Awesome Font',
    ),
  );

  final attemptsPaint = TextPaint(
    style: const TextStyle(
      color: Colors.yellow,
      fontSize: 16.0,
      fontFamily: 'Awesome Font',
    ),
  );

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final ship = game.shipPlayer;
    final attempts = game.totalAttempts;

    textPaint.render(canvas, '❤ Puntos   : ${ship.points}', Vector2(10, 60));
    hitsPaint.render(canvas, '✖ Golpes   : ${ship.hits}', Vector2(10, 85));
    attemptsPaint.render(canvas, '◎ Intentos : $attempts', Vector2(10, 110));
  }
}
