
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'node.dart';


import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'node.dart';

class GameBoard extends StatefulWidget {
  final List<Map<String, dynamic>> boardData;
  const GameBoard({super.key, required this.boardData});

  @override
  State<GameBoard> createState() => _GameBoardState();
}

class _GameBoardState extends State<GameBoard> {
  late List<Node> nodes;

  // Pieces now have a stable identity for animations
  late List<Piece> pieces;

  // Selection state
  int? selectedNodeId;
  Set<int> legalDestinations = <int>{};

  // Turn & capture-chain state
  PlayerType currentTurn = PlayerType.red; // Red starts
  bool inCaptureChain = false;
  String? activeCapturingPieceId; // piece forced to continue chain

  // Settings
  bool forceCapture = true; // ✅ user-toggleable (settings)

  // Captured counts (displayed in banner)
  int redCaptured = 0;  // how many Blue pieces Red has captured
  int blueCaptured = 0; // how many Red pieces Blue has captured

  // Undo history (step-by-step, including within a capture chain)
  final List<GameSnapshot> _history = [];

  // --- UI Constants ---
  static const double pieceRadius = 18.0;
  static const double nodeHitboxRadius = 22.0;

  // --- Numeric helpers ---
  static const double _eps = 0.01;
  bool _approxEq(double a, double b, [double eps = _eps]) => (a - b).abs() <= eps;

  @override
  void initState() {
    super.initState();

    nodes = widget.boardData
        .map((e) => Node(
      id: e['id'],
      x: e['x'].toDouble(),
      y: e['y'].toDouble(),
      neighbors: List<int>.from(e['neighbors']),
    ))
        .toList();

    _setupInitialPieces();
  }

  void _setupInitialPieces() {
    pieces = [];

    // Player 1 (Red) pieces on the first 16 nodes
    for (int i = 0; i < 16 && i < nodes.length; i++) {
      pieces.add(Piece(id: 'red_$i', player: PlayerType.red, nodeId: nodes[i].id));
    }

    // Player 2 (Blue) pieces on the last 16 nodes
    for (int i = 0; i < 16 && i < nodes.length; i++) {
      final nodeId = nodes[nodes.length - 1 - i].id;
      if (!pieces.any((p) => p.nodeId == nodeId)) {
        pieces.add(Piece(id: 'blue_$i', player: PlayerType.blue, nodeId: nodeId));
      }
    }

    // Reset gameplay state
    selectedNodeId = null;
    legalDestinations.clear();
    currentTurn = PlayerType.red;
    inCaptureChain = false;
    activeCapturingPieceId = null;
    redCaptured = 0;
    blueCaptured = 0;
    _history.clear();
  }

  // ----- Helpers over board model -----
  Node _nodeById(int id) => nodes.firstWhere((n) => n.id == id);
  Node? _findNodeByXY(double x, double y) {
    for (final n in nodes) {
      if (_approxEq(n.x, x) && _approxEq(n.y, y)) return n;
    }
    return null;
  }

  Iterable<Piece> _piecesOf(PlayerType t) => pieces.where((p) => p.player == t);

  bool _isEmptyNode(int nodeId) => !pieces.any((p) => p.nodeId == nodeId);

  bool _isAdjacent(Node a, Node b) => a.neighbors.contains(b.id);

  // Adjacent (non-capturing) moves for a piece (graph edges only)
  List<int> _adjacentMovesFor(Piece piece) {
    final n = _nodeById(piece.nodeId);
    return n.neighbors.where(_isEmptyNode).toList();
  }

  // Capture destinations for a piece using strict midpoint and connectivity checks
  List<int> _captureDestinationsFor(Piece piece) {
    final startNode = _nodeById(piece.nodeId);
    final List<int> result = [];

    for (final midId in startNode.neighbors) {
      final midNode = _nodeById(midId);

      // middle must host an opponent piece
      final opponent = pieces.firstWhereOrNull(
            (p) => p.nodeId == midId && p.player != piece.player,
      );
      if (opponent == null) continue;

      // Destination is the reflection of start across mid
      final destX = startNode.x + (midNode.x - startNode.x) * 2.0;
      final destY = startNode.y + (midNode.y - startNode.y) * 2.0;
      final destNode = _findNodeByXY(destX, destY);
      if (destNode == null) continue;

      // Ensure graph connectivity mid -> dest, and dest is empty
      final connected = midNode.neighbors.contains(destNode.id);
      final empty = _isEmptyNode(destNode.id);

      if (connected && empty) {
        result.add(destNode.id);
      }
    }

    return result;
  }

  // Is there any capture available for this player anywhere?
  bool _anyCaptureFor(PlayerType color) {
    for (final p in _piecesOf(color)) {
      if (_captureDestinationsFor(p).isNotEmpty) return true;
    }
    return false;
  }

  // Given a proposed move, return the captured opponent (if any) enforcing midpoint rule
  Piece? _capturedPieceForMove(Piece mover, int destinationId) {
    final startNode = _nodeById(mover.nodeId);
    final destNode = _nodeById(destinationId);

    // Adjacent move cannot capture
    if (_isAdjacent(startNode, destNode)) return null;

    // Midpoint by geometry
    final midX = (startNode.x + destNode.x) / 2.0;
    final midY = (startNode.y + destNode.y) / 2.0;
    final midNode = _findNodeByXY(midX, midY);
    if (midNode == null) return null;

    // Ensure mid is common neighbor of start & dest
    if (!startNode.neighbors.contains(midNode.id) || !destNode.neighbors.contains(midNode.id)) {
      return null;
    }

    // Ensure opponent at mid
    return pieces.firstWhereOrNull(
          (p) => p.nodeId == midNode.id && p.player != mover.player,
    );
  }

  bool _hasAnyMoveFor(PlayerType color) {
    // If any capture exists, that's enough to say they have a move
    if (_anyCaptureFor(color)) return true;
    // Otherwise, check for any adjacent move
    for (final p in _piecesOf(color)) {
      if (_adjacentMovesFor(p).isNotEmpty) return true;
    }
    return false;
  }

  void _flipTurnAndMaybeEnd() {
    currentTurn = currentTurn == PlayerType.red ? PlayerType.blue : PlayerType.red;

    // Game-over checks
    final redCount = _piecesOf(PlayerType.red).length;
    final blueCount = _piecesOf(PlayerType.blue).length;

    PlayerType? winner;
    if (redCount == 0) winner = PlayerType.blue;
    if (blueCount == 0) winner = PlayerType.red;

    if (winner == null && !_hasAnyMoveFor(currentTurn)) {
      // Current player to move has no legal moves -> opponent wins
      winner = currentTurn == PlayerType.red ? PlayerType.blue : PlayerType.red;
    }

    if (winner != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Game Over'),
            content: Text('${winner == PlayerType.red ? 'Red' : 'Blue'} wins!'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text('OK'),
              )
            ],
          ),
        );
      });
    }
  }

  // ------- Undo support -------
  void _saveSnapshot() {
    _history.add(
      GameSnapshot(
        pieces: pieces.map((p) => p.copy()).toList(),
        currentTurn: currentTurn,
        inCaptureChain: inCaptureChain,
        activeCapturingPieceId: activeCapturingPieceId,
        selectedNodeId: selectedNodeId,
        legalDestinations: Set<int>.from(legalDestinations),
        redCaptured: redCaptured,
        blueCaptured: blueCaptured,
        forceCapture: forceCapture,
      ),
    );
  }

  void _applySnapshot(GameSnapshot s) {
    pieces = s.pieces.map((p) => p.copy()).toList();
    currentTurn = s.currentTurn;
    inCaptureChain = s.inCaptureChain;
    activeCapturingPieceId = s.activeCapturingPieceId;
    selectedNodeId = s.selectedNodeId;
    legalDestinations = Set<int>.from(s.legalDestinations);
    redCaptured = s.redCaptured;
    blueCaptured = s.blueCaptured;
    forceCapture = s.forceCapture;
  }

  void _undo() {
    if (_history.isEmpty) return;
    setState(() {
      final snap = _history.removeLast();
      _applySnapshot(snap);
    });
  }

  // ------ Compute legal destinations for current selection ------
  void _recomputeLegalDestinationsFor(Piece piece) {
    if (inCaptureChain) {
      legalDestinations = _captureDestinationsFor(piece).toSet();
      return;
    }

    final mustCapture = forceCapture && _anyCaptureFor(currentTurn);
    if (mustCapture) {
      legalDestinations = _captureDestinationsFor(piece).toSet();
    } else {
      // Flexible mode: allow either adjacent moves or captures; we show both as hints.
      final set = <int>{}..addAll(_adjacentMovesFor(piece))..addAll(_captureDestinationsFor(piece));
      legalDestinations = set;
    }
  }

  void _onNodeTapped(int nodeId) {
    setState(() {
      final tappedPiece = pieces.firstWhereOrNull((p) => p.nodeId == nodeId);

      // --- No selection yet ---
      if (selectedNodeId == null) {
        if (tappedPiece == null) return; // empty / opponent tap ignored
        if (tappedPiece.player != currentTurn) return; // not your turn

        // During a capture chain, only the active capturing piece can be touched
        if (inCaptureChain && tappedPiece.id != activeCapturingPieceId) return;

        selectedNodeId = nodeId;
        _recomputeLegalDestinationsFor(tappedPiece);
        return;
      }

      // --- A piece is already selected ---
      final selectedPiece = pieces.firstWhere((p) => p.nodeId == selectedNodeId);

      // If we tapped another of our pieces and we're NOT in a chain, switch selection
      if (!inCaptureChain && tappedPiece != null && tappedPiece.player == currentTurn && tappedPiece.nodeId != selectedPiece.nodeId) {
        selectedNodeId = tappedPiece.nodeId;
        _recomputeLegalDestinationsFor(tappedPiece);
        return;
      }

      // Only allow moving to a legal destination
      if (!legalDestinations.contains(nodeId)) {
        // illegal tap -> ignore
        return;
      }

      // Decide if capture or normal move
      final captured = _capturedPieceForMove(selectedPiece, nodeId);
      if (captured != null) {
        // Save for undo (before we change state)
        _saveSnapshot();

        // Capture
        pieces.remove(captured);
        if (selectedPiece.player == PlayerType.red) {
          redCaptured++;
        } else {
          blueCaptured++;
        }
        selectedPiece.nodeId = nodeId;

        // Continue chain if possible
        final nextCaptures = _captureDestinationsFor(selectedPiece);
        if (nextCaptures.isNotEmpty) {
          inCaptureChain = true;
          activeCapturingPieceId = selectedPiece.id;
          selectedNodeId = selectedPiece.nodeId;
          legalDestinations = nextCaptures.toSet();
        } else {
          // Chain ends
          inCaptureChain = false;
          activeCapturingPieceId = null;
          selectedNodeId = null;
          legalDestinations.clear();
          _flipTurnAndMaybeEnd();
        }
      } else {
        // Normal move (allowed when either forceCapture=false, or no capture exists)
        final mustCaptureNow = forceCapture && _anyCaptureFor(currentTurn);
        if (mustCaptureNow) {
          // should not happen because legalDestinations excludes non-captures
          return;
        }

        // Save for undo
        _saveSnapshot();

        selectedPiece.nodeId = nodeId;
        selectedNodeId = null;
        legalDestinations.clear();
        _flipTurnAndMaybeEnd();
      }
    });
  }

  void _openSettings() async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.settings),
                      const SizedBox(width: 8),
                      const Text('Settings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      Text(forceCapture ? 'Forced capture' : 'Flexible capture', style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Force capture (mandatory jumps)'),
                    subtitle: const Text('If ON, you must capture whenever possible. If OFF, you may move normally.'),
                    value: forceCapture,
                    onChanged: (v) {
                      setModalState(() => forceCapture = v);
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    leading: const Icon(Icons.restore),
                    title: const Text('Reset to defaults'),
                    onTap: () {
                      setModalState(() => forceCapture = true);
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _restart() {
    setState(() {
      _setupInitialPieces();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Lau Kata Kati • ${currentTurn == PlayerType.red ? 'Red' : 'Blue'}\'s turn'),
        backgroundColor: Colors.brown[800],
        actions: [
          IconButton(
            tooltip: 'Undo',
            onPressed: _history.isEmpty ? null : _undo,
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            tooltip: 'Restart',
            onPressed: _restart,
            icon: const Icon(Icons.restart_alt),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage("assets/wood_texture.jpg"),
            fit: BoxFit.cover,
          ),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.only(left: 26.0, top: 20),
            child: Stack(
              children: [
                // 1) Board lines
                CustomPaint(
                  size: Size.infinite,
                  painter: BoardPainter(nodes),
                ),

                // 2) Node tappable areas + selection ring
                ...nodes.map((node) {
                  final isSelected = selectedNodeId == node.id;
                  return Positioned(
                    left: node.x - nodeHitboxRadius,
                    top: node.y - nodeHitboxRadius,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _onNodeTapped(node.id),
                      child: _SelectionIndicator(
                        isSelected: isSelected,
                        radius: nodeHitboxRadius,
                      ),
                    ),
                  );
                }),

                // 3) Move hints for current selection (legal destinations)
                ...legalDestinations.map((destId) {
                  final node = _nodeById(destId);
                  return Positioned(
                    left: node.x - 10,
                    top: node.y - 10,
                    child: IgnorePointer(
                      child: _MoveHint(),
                    ),
                  );
                }),

                // 4) Pieces (animated)
                ...pieces.map((piece) {
                  final node = _nodeById(piece.nodeId);
                  return AnimatedPositioned(
                    key: ValueKey(piece.id),
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    left: node.x - pieceRadius,
                    top: node.y - pieceRadius,
                    child: IgnorePointer(
                      ignoring: true,
                      child: _GamePiece(player: piece.player, radius: pieceRadius),
                    ),
                  );
                }),

                // 5) Top banner with captured counts and mode
                Positioned(
                  left: 16,
                  right: 16,
                  top: 8,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.35),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DefaultTextStyle(
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        child: Row(
                          children: [
                            _Dot(color: Colors.red),
                            const SizedBox(width: 6),
                            Text('Red captured: $redCaptured'),
                            const SizedBox(width: 14),
                            _Dot(color: Colors.blue),
                            const SizedBox(width: 6),
                            Text('Blue captured: $blueCaptured'),
                            const Spacer(),
                            Text(forceCapture ? 'Mode: Forced' : 'Mode: Flexible'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Piece {
  final String id; // stable identity for animation
  final PlayerType player;
  int nodeId; // current position on the board

  Piece({
    required this.id,
    required this.player,
    required this.nodeId,
  });

  Piece copy() => Piece(id: id, player: player, nodeId: nodeId);
}

class GameSnapshot {
  final List<Piece> pieces;
  final PlayerType currentTurn;
  final bool inCaptureChain;
  final String? activeCapturingPieceId;
  final int? selectedNodeId;
  final Set<int> legalDestinations;
  final int redCaptured;
  final int blueCaptured;
  final bool forceCapture;

  GameSnapshot({
    required this.pieces,
    required this.currentTurn,
    required this.inCaptureChain,
    required this.activeCapturingPieceId,
    required this.selectedNodeId,
    required this.legalDestinations,
    required this.redCaptured,
    required this.blueCaptured,
    required this.forceCapture,
  });
}

/// Enum for player types for better type safety.
enum PlayerType { red, blue }

/// A painter to draw the lines of the game board.
class BoardPainter extends CustomPainter {
  final List<Node> nodes;
  BoardPainter(this.nodes);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withOpacity(0.6)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final nodeMap = {for (var node in nodes) node.id: node};

    for (final node in nodes) {
      final p1 = Offset(node.x, node.y);
      for (final neighborId in node.neighbors) {
        final neighborNode = nodeMap[neighborId];
        if (neighborNode != null) {
          final p2 = Offset(neighborNode.x, neighborNode.y);
          if (node.id < neighborId) {
            canvas.drawLine(p1, p2, paint);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A widget that renders the visual representation of a game piece.
class _GamePiece extends StatelessWidget {
  final PlayerType player;
  final double radius;

  const _GamePiece({required this.player, required this.radius});

  @override
  Widget build(BuildContext context) {
    final colors = player == PlayerType.red
        ? [Colors.red.shade700, Colors.red.shade400]
        : [Colors.blue.shade700, Colors.blue.shade400];

    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: colors,
          center: const Alignment(0.3, -0.3),
          radius: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 4,
            offset: const Offset(2, 2),
          ),
        ],
      ),
    );
  }
}

/// Selection ring around a node
class _SelectionIndicator extends StatelessWidget {
  final bool isSelected;
  final double radius;

  const _SelectionIndicator({this.isSelected = false, required this.radius});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: isSelected
          ? BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.transparent,
        border: Border.all(color: Colors.yellow.shade600, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.yellow.shade400,
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ],
      )
          : null,
    );
  }
}

/// Small hint shown on legal destination nodes
class _MoveHint extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.15),
        border: Border.all(color: Colors.white70, width: 1.5),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  const _Dot({required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}



