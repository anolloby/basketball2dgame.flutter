import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:async';

// -----------------------------------------------------------------------
// 0. DATABASE HELPER CLASS
// -----------------------------------------------------------------------

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, 'basketball_score.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE scores(
        id INTEGER PRIMARY KEY,
        best_score INTEGER
      )
    ''');
    // Initialize the table with a score of 0
    await db.rawInsert('INSERT INTO scores (id, best_score) VALUES (1, 0)');
  }

  Future<int> getBestScore() async {
    final db = await database;
    final List<Map<String, dynamic>> maps =
        await db.query('scores', where: 'id = 1');
    if (maps.isNotEmpty) {
      return maps.first['best_score'] as int;
    }
    return 0;
  }

  Future<void> saveBestScore(int score) async {
    final db = await database;
    await db.update(
      'scores',
      {'best_score': score},
      where: 'id = ?',
      whereArgs: [1],
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}

// -----------------------------------------------------------------------
// 1. MAIN ENTRY POINT & MENU SCREEN
// -----------------------------------------------------------------------

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Bisaya Basketball',
      theme: ThemeData(fontFamily: 'Arial'),
      home: const MenuScreen(),
    );
  }
}

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final game = BasketballGame(isMenuMode: true);

    return Scaffold(
      body: Stack(
        children: [
          // Background Animation
          GameWidget(game: game),

          // 1. ABOUT ICON
          Positioned(
            top: 50,
            right: 20,
            child: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(Icons.info_outline,
                    color: Colors.white, size: 30),
              ),
              onPressed: () {
                _showAboutDialog(context);
              },
            ),
          ),

          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // 2. TOP TEXT TITLE
                Padding(
                  padding: const EdgeInsets.only(top: 80.0),
                  child: Column(
                    children: [
                      _buildStrokeText("I-SHOOT SA", 35, Colors.orange),
                      _buildStrokeText("BANGAG!", 60, Colors.redAccent),
                    ],
                  ),
                ),

                // 3. START BUTTON
                Padding(
                  padding: const EdgeInsets.only(bottom: 60.0),
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PlayableGameScreen(),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 50,
                        vertical: 20,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Colors.yellow, Colors.orange, Colors.red],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orange.withOpacity(0.8),
                            blurRadius: 20,
                            spreadRadius: 5,
                            offset: const Offset(0, 5),
                          )
                        ],
                      ),
                      child: const Text(
                        "SUGOD NA!",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          shadows: [
                            Shadow(
                              color: Colors.black,
                              offset: Offset(2, 2),
                              blurRadius: 2,
                            )
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.purple, Colors.deepPurpleAccent, Colors.blue],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.yellowAccent, width: 3),
              boxShadow: const [
                BoxShadow(
                    color: Colors.black45, blurRadius: 15, offset: Offset(5, 5))
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "BAHIN SA DULA",
                    style: TextStyle(
                      color: Colors.yellowAccent,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const Divider(
                      color: Colors.white54, thickness: 1, height: 20),
                  const Text(
                    "Ang “E Shot sa Bangag” usa ka simple pero lingaw nga basketball–inspired mini-game diin ang tumong sa player mao ang pagpabuto sa bola padulong sa “bangag” o ring gamit ang hustong kusog ug anggulo. Ang matag successful nga tira makadugang ug puntos, ug magkadugay magkalisod ang dula tungod kay mosaka ang kalisdanan sa distansya ug lihok sa ring.",
                    style: TextStyle(
                        color: Colors.white, fontSize: 16, height: 1.5),
                    textAlign: TextAlign.justify,
                  ),
                  const SizedBox(height: 15),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Unsaon Pagdula:",
                      style: TextStyle(
                          color: Colors.orangeAccent,
                          fontSize: 18,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 5),
                  _buildBulletPoint(
                      "I-drag ang bola aron makapili ug kusog sa tira."),
                  _buildBulletPoint("I-adjust ang anggulo sa pagbato."),
                  _buildBulletPoint(
                      "I-release aron ipa-“shot” ang bola padulong sa bangag."),
                  _buildBulletPoint(
                      "Mas daghang accurate shots = mas taas nga score."),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 8),
                      ),
                      child: const Text("OK, SABOT KO",
                          style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold)),
                    ),
                  )
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("• ",
              style: TextStyle(color: Colors.yellowAccent, fontSize: 18)),
          Expanded(
              child: Text(text,
                  style: const TextStyle(color: Colors.white70, fontSize: 15))),
        ],
      ),
    );
  }

  Widget _buildStrokeText(String text, double size, Color innerColor) {
    return Stack(
      children: [
        Text(
          text,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w900,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6
              ..color = Colors.black,
          ),
        ),
        Text(
          text,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w900,
            color: innerColor,
            shadows: const [
              Shadow(
                  blurRadius: 10.0,
                  color: Colors.black45,
                  offset: Offset(5.0, 5.0)),
            ],
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------
// 2. PLAYABLE GAME SCREEN
// -----------------------------------------------------------------------

class PlayableGameScreen extends StatelessWidget {
  const PlayableGameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GameWidget(
        game: BasketballGame(isMenuMode: false),
        overlayBuilderMap: {
          'GameOver': (context, BasketballGame game) {
            return Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.amber, width: 4),
                ),
                width: 320,
                height: 500,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/images/best score.gif', height: 100),
                    const SizedBox(height: 20),
                    const Text(
                      "KINAKUSGAN NGA ISKOR",
                      style: TextStyle(
                          color: Colors.amber,
                          fontSize: 20,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      "${game.bestScore}",
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 45,
                          fontWeight: FontWeight.bold),
                    ),
                    const Divider(color: Colors.white54),
                    const Text(
                      "IMONG ISKOR",
                      style: TextStyle(color: Colors.grey, fontSize: 18),
                    ),
                    Text(
                      "${game.score}",
                      style: const TextStyle(color: Colors.white, fontSize: 30),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 40, vertical: 15),
                      ),
                      onPressed: () => game.resetGame(),
                      child: const Text(
                        "DUWA BALIK",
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
// 3. FLAME GAME LOGIC
// -----------------------------------------------------------------------

class BasketballGame extends FlameGame with HasCollisionDetection {
  final bool isMenuMode;

  BasketballGame({this.isMenuMode = false});

  int score = 0;
  int bestScore = 0;
  int lives = 5;

  late Hoop hoop;
  late LivesHud livesHud;
  late TextComponent scoreText;
  final DatabaseHelper dbHelper = DatabaseHelper();

  @override
  Future<void> onLoad() async {
    super.onLoad();

    bestScore = await dbHelper.getBestScore();

    Sprite backgroundSprite = await loadSprite('backgroundcourt2.jpg');
    add(SpriteComponent()
      ..sprite = backgroundSprite
      ..size = size
      ..priority = -1);

    if (isMenuMode) {
      add(AnimatedGifComponent(
        gifAsset: 'assets/images/basketballroll.gif',
        position: Vector2(size.x / 2, size.y / 2),
        size: Vector2(300, 300),
        anchor: Anchor.center,
      ));
      return;
    }

    livesHud = LivesHud();
    add(livesHud);

    scoreText = TextComponent(
      text: '$score',
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 60,
          fontWeight: FontWeight.bold,
          shadows: [Shadow(blurRadius: 10, color: Colors.black)],
        ),
      ),
      anchor: Anchor.topRight,
      position: Vector2(size.x - 30, 40),
    );
    add(scoreText);

    hoop = Hoop();
    add(hoop);

    spawnBall();
  }

  void spawnBall() {
    if (lives > 0) {
      add(Ball());
    }
  }

  void onScored() {
    score++;
    if (score > bestScore) {
      bestScore = score;
      dbHelper.saveBestScore(bestScore);
    }
    scoreText.text = '$score';
    if (score >= 2) hoop.isMoving = true;
    Future.delayed(const Duration(milliseconds: 500), () => spawnBall());
  }

  void onMissed() async {
    lives--;
    livesHud.updateLives(lives);

    if (lives <= 0) {
      bestScore = await dbHelper.getBestScore();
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
    scoreText.text = '0';
    hoop.isMoving = false;
    hoop.position.x = size.x / 2;
    livesHud.updateLives(lives);
    children.whereType<Ball>().forEach((ball) => ball.removeFromParent());
    spawnBall();
  }
}

// -----------------------------------------------------------------------
// 4. COMPONENTS (FIXED DRAG & THROW)
// -----------------------------------------------------------------------

class Ball extends SpriteComponent
    with DragCallbacks, CollisionCallbacks, HasGameRef<BasketballGame> {
  Vector2 velocity = Vector2.zero();
  bool isThrown = false;
  bool isBeingDragged = false;
  bool hasScored = false;

  final double gravity = 900.0;
  // Sensitivity: Higher number = faster throw
  final double throwMultiplier = 50.0;

  Ball() : super(size: Vector2(80, 80), anchor: Anchor.center);

  @override
  Future<void> onLoad() async {
    sprite = await Sprite.load('ball.png');
    position = Vector2(gameRef.size.x / 2, gameRef.size.y - 120);
    add(CircleHitbox(radius: 25, anchor: Anchor.center, position: size / 2));
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isThrown && !hasScored) {
      velocity.y += gravity * dt;
      position += velocity * dt;
      double scaleFactor = (position.y / gameRef.size.y).clamp(0.5, 1.0);
      scale = Vector2.all(scaleFactor);

      // Miss conditions
      if (position.y > gameRef.size.y + 100 ||
          position.x < -50 ||
          position.x > gameRef.size.x + 50) {
        removeFromParent();
        gameRef.onMissed();
      }
    }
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

    // --- FIX START: Move the ball with the finger ---
    position += event.localDelta;
    // --- FIX END ---

    // Calculate velocity based on drag speed
    velocity = event.localDelta * throwMultiplier;
  }

  @override
  void onDragEnd(DragEndEvent event) {
    if (isThrown) return;
    isBeingDragged = false;
    isThrown = true;

    // --- FIX START: Removed the forced upward direction ---
    // Now it throws exactly where you flicked it.
    // We only add a tiny check to ensure it doesn't freeze if velocity is 0
    if (velocity.length == 0) {
      // If player just dropped it without flicking, let gravity take it
      velocity = Vector2(0, 100);
    }
    // --- FIX END ---
  }

  @override
  void onCollisionStart(
      Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is Hoop && !hasScored && isThrown) {
      hasScored = true;
      removeFromParent();
      gameRef.onScored();
    }
  }
}

class Hoop extends SpriteComponent with HasGameRef<BasketballGame> {
  bool isMoving = false;
  double time = 0;

  Hoop() : super(size: Vector2(150, 150), anchor: Anchor.center);

  @override
  Future<void> onLoad() async {
    sprite = await Sprite.load('ring.png');
    position = Vector2(gameRef.size.x / 2, 250);
    add(RectangleHitbox(
        size: Vector2(60, 40), position: Vector2(45, 60), isSolid: true));
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isMoving) {
      time += dt;
      position.x = (gameRef.size.x / 2) + sin(time * 2) * 120;
    }
  }
}

class LivesHud extends PositionComponent with HasGameRef<BasketballGame> {
  List<SpriteComponent> lifeBalls = [];

  @override
  Future<void> onLoad() async {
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

class AnimatedGifComponent extends PositionComponent {
  final String gifAsset;
  List<ui.Image> frames = [];
  List<double> frameDurations = [];
  int currentFrame = 0;
  double elapsedTime = 0;
  bool isLoaded = false;

  AnimatedGifComponent({
    required this.gifAsset,
    required Vector2 position,
    required Vector2 size,
    Anchor anchor = Anchor.topLeft,
  }) {
    this.position = position;
    this.size = size;
    this.anchor = anchor;
  }

  @override
  Future<void> onLoad() async {
    super.onLoad();
    final byteData = await rootBundle.load(gifAsset);
    final codec = await ui.instantiateImageCodec(byteData.buffer.asUint8List());
    for (int i = 0; i < codec.frameCount; i++) {
      final frameInfo = await codec.getNextFrame();
      frames.add(frameInfo.image);
      frameDurations.add(frameInfo.duration.inMilliseconds / 1000.0);
    }
    isLoaded = true;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isLoaded && frames.isNotEmpty) {
      elapsedTime += dt;
      if (elapsedTime >= frameDurations[currentFrame]) {
        elapsedTime = 0;
        currentFrame = (currentFrame + 1) % frames.length;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (isLoaded && frames.isNotEmpty) {
      final srcRect = Rect.fromLTWH(0, 0, frames[currentFrame].width.toDouble(),
          frames[currentFrame].height.toDouble());
      final dstRect = toRect();
      canvas.drawImageRect(frames[currentFrame], srcRect, dstRect, Paint());
    }
  }
}
