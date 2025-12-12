import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

// -----------------------------------------------------------------------
// 1. FLUTTER WIDGET & OVERLAYS (Bisaya Interface)
// -----------------------------------------------------------------------

class MyGameScreen extends StatelessWidget {
  const MyGameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GameWidget(
        game: BasketballGame(),
        overlayBuilderMap: {
          'GameOver': (context, BasketballGame game) {
            return Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.orangeAccent, width: 3),
                ),
                width: 320,
                height: 500,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // The GIF
                    Image.asset('assets/images/best score.gif', height: 100),
                    const SizedBox(height: 20),
                    const Text(
                      "PINAKAKUSOG NGA ISKOR", // Best Score
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      "${game.bestScore}",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(color: Colors.white54, height: 30),
                    const Text(
                      "IMONG ISKOR KARON", // Current Score
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                    Text(
                      "${game.score}",
                      style: const TextStyle(color: Colors.white, fontSize: 28),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 40,
                          vertical: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      onPressed: () {
                        game.resetGame();
                      },
                      child: const Text(
                        "DUWA USAB", // Play Again
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------
// 2. MAIN GAME CLASS
// -----------------------------------------------------------------------

class BasketballGame extends FlameGame with HasCollisionDetection {
  int score = 0;
  int bestScore = 0;
  int lives = 5;

  late Hoop hoop;
  late LivesHud livesHud;

  @override
  Future<void> onLoad() async {
    super.onLoad();

    // 1. Add Background
    // Make sure 'backgroundcourt.png' is in your pubspec.yaml assets
    Sprite backgroundSprite = await loadSprite('backgroundcourt.jpg');
    add(SpriteComponent()
          ..sprite = backgroundSprite
          ..size = size
          ..priority = -1 // Ensures it stays behind everything
        );

    // 2. Add the Hoop (Ring)
    hoop = Hoop();
    add(hoop);

    // 3. Add the Lives Display (Top of screen)
    livesHud = LivesHud();
    add(livesHud);

    // 4. Spawn the first ball
    spawnBall();
  }

  void spawnBall() {
    if (lives > 0) {
      add(Ball());
    }
  }

  void onScored() {
    score++;
    if (score > bestScore) bestScore = score;

    // Make hoop move if player is doing well
    if (score >= 2) {
      hoop.isMoving = true;
    }

    // Spawn next ball faster
    Future.delayed(const Duration(milliseconds: 800), () => spawnBall());
  }

  void onMissed() {
    lives--;
    livesHud.updateLives(lives);

    if (lives <= 0) {
      gameOver();
    } else {
      Future.delayed(const Duration(milliseconds: 500), () => spawnBall());
    }
  }

  void gameOver() {
    overlays.add('GameOver');
    pauseEngine();
  }

  void resetGame() {
    overlays.remove('GameOver');
    resumeEngine();

    score = 0;
    lives = 5;
    hoop.isMoving = false;
    hoop.position.x = size.x / 2;
    livesHud.updateLives(lives);

    children.whereType<Ball>().forEach((ball) => ball.removeFromParent());
    spawnBall();
  }
}

// -----------------------------------------------------------------------
// 3. THE BALL COMPONENT (Physics Fixed)
// -----------------------------------------------------------------------

class Ball extends SpriteComponent
    with DragCallbacks, CollisionCallbacks, HasGameRef<BasketballGame> {
  Vector2 velocity = Vector2.zero();
  bool isThrown = false;
  bool isBeingDragged = false;
  bool hasScored = false;

  // Physics constants
  final double gravity = 1000.0; // Gravity force (pixels per second squared)
  final double throwMultiplier = 18.0; // Reduced force for realistic throw
  final double airResistance = 0.99; // Slight slowdown over time

  Ball() : super(size: Vector2(80, 80), anchor: Anchor.center);

  @override
  Future<void> onLoad() async {
    sprite = await Sprite.load('ball.png');
    // Start position: Bottom Center
    position = Vector2(gameRef.size.x / 2, gameRef.size.y - 120);

    // Smaller hitbox for collision to make scoring feel fair
    add(CircleHitbox(radius: 25, anchor: Anchor.center, position: size / 2));
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (isThrown && !hasScored) {
      // 1. Apply Gravity (pulls down on Y axis)
      velocity.y += gravity * dt;

      // 2. Apply Air Resistance (slows down X and Y slightly)
      velocity.x *= airResistance;

      // 3. Move Position
      position += velocity * dt;

      // 4. Pseudo-3D Scaling
      // Gets smaller as it goes up (to hoop), gets bigger as it falls back down
      double scaleFactor = (position.y / gameRef.size.y).clamp(0.4, 1.0);
      scale = Vector2.all(scaleFactor);

      // 5. Check if Missed (Off screen Logic)

      // Case A: Went off the top (very rare with gravity)
      if (position.y < -200) {
        miss();
      }
      // Case B: Went off the sides
      else if (position.x < -50 || position.x > gameRef.size.x + 50) {
        miss();
      }
      // Case C: Gravity pulled it back down below the screen
      // This fixes the "ball stuck on screen" issue
      else if (position.y > gameRef.size.y + height) {
        miss();
      }
    }
  }

  void miss() {
    removeFromParent();
    gameRef.onMissed();
  }

  @override
  void onDragStart(DragStartEvent event) {
    if (isThrown) return;
    isBeingDragged = true;
    velocity = Vector2.zero();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    if (isThrown) return;
    position += event.localDelta;
    // Calculate potential velocity based on drag speed
    // We limit this so you can't teleport the ball
    velocity = event.localDelta * throwMultiplier;
  }

  @override
  void onDragEnd(DragEndEvent event) {
    if (isThrown) return;
    isBeingDragged = false;
    isThrown = true;

    // Minimum upward force to ensure it leaves the hand if dragged slowly
    if (velocity.y > -200) velocity.y = -800;
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);

    if (other is Hoop && !hasScored && isThrown) {
      // Only score if the ball is "falling" downwards (velocity.y > 0)
      // and is small enough (simulating depth)
      if (velocity.y > 0 && scale.x < 0.7) {
        hasScored = true;
        removeFromParent();
        gameRef.onScored();
      }
    }
  }
}

// -----------------------------------------------------------------------
// 4. THE HOOP (RING) COMPONENT (Bigger & Lower)
// -----------------------------------------------------------------------

class Hoop extends SpriteComponent with HasGameRef<BasketballGame> {
  bool isMoving = false;
  double time = 0;

  // Increased size from 100 to 150
  Hoop() : super(size: Vector2(150, 150), anchor: Anchor.center);

  @override
  Future<void> onLoad() async {
    sprite = await Sprite.load('ring.png');

    // Lowered position from 100 to 250
    position = Vector2(gameRef.size.x / 2, 250);

    // Adjusted Hitbox to be in the "hole" of the bigger ring
    add(RectangleHitbox(
        size: Vector2(80, 30),
        position: Vector2(35, 75), // Centered inside the 150x150 sprite
        isSolid: true));
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isMoving) {
      time += dt;
      double centerX = gameRef.size.x / 2;
      double amplitude = 130;
      double speed = 1.5; // Slightly slower movement for fairness

      position.x = centerX + sin(time * speed) * amplitude;
    }
  }
}

// -----------------------------------------------------------------------
// 5. LIVES HUD (Bisaya Label Optional, currently just visual)
// -----------------------------------------------------------------------

class LivesHud extends PositionComponent with HasGameRef<BasketballGame> {
  List<SpriteComponent> lifeBalls = [];

  @override
  Future<void> onLoad() async {
    // Add text label "MGA KINABUHI" (Lives) above the balls?
    // For now, kept simple as requested.
    position = Vector2(20, 60);
    await updateLives(5);
  }

  Future<void> updateLives(int currentLives) async {
    removeAll(lifeBalls);
    lifeBalls.clear();

    Sprite ballSprite = await Sprite.load('ball.png');

    for (int i = 0; i < currentLives; i++) {
      SpriteComponent b = SpriteComponent(
        sprite: ballSprite,
        size: Vector2(30, 30),
        position: Vector2(i * 35, 0),
      );
      lifeBalls.add(b);
      add(b);
    }
  }
}
