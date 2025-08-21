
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

  static const double _eps = 0.01;

  bool _isAdjacent(Node a, Node b) => a.neighbors.contains(b.id);

  bool _approxEq(double a, double b, [double eps = _eps]) => (a - b).abs() <= eps;

  Node? _findNodeByXY(double x, double y) {
    for (final n in nodes) {
      if (_approxEq(n.x, x) && _approxEq(n.y, y)) return n;
    }
    return null;
  }


  // Player pieces: Map<nodeId, playerType>
  // Using an enum for player types is cleaner than strings.
  //Map<int, PlayerType> pieces = {};
  late List<Piece> pieces;
  int? selectedNodeId;

  // --- Game Configuration Constants ---
  static const double pieceRadius = 18.0;
  static const double nodeHitboxRadius = 22.0;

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

    pieces = [];

    // Player 1 (Red) pieces on the first 16 nodes
    for (int i = 0; i < 16 && i < nodes.length; i++) {
      pieces.add(Piece(id: 'red_$i', player: PlayerType.red, nodeId: nodes[i].id));
    }

    // Player 2 (Blue) pieces on the last 16 nodes
    for (int i = 0; i < 16 && i < nodes.length; i++) {
      final nodeId = nodes[nodes.length - 1 - i].id;
      // Only add if not already taken
      if (!pieces.any((p) => p.nodeId == nodeId)) {
        pieces.add(Piece(id: 'blue_$i', player: PlayerType.blue, nodeId: nodeId));
      }
    }
  }
  Piece? _isValidCaptureMove(Piece piece, int destinationId) {
    final startNode = nodes.firstWhere((n) => n.id == piece.nodeId);
    final destNode  = nodes.firstWhere((n) => n.id == destinationId);

    // Destination must be empty
    if (pieces.any((p) => p.nodeId == destinationId)) return null;

    // Must NOT be adjacent (captures are jumps of length 2)
    if (_isAdjacent(startNode, destNode)) return null;

    // Candidate middle nodes are common neighbors of start and dest
    final commonMids = startNode.neighbors.toSet().intersection(destNode.neighbors.toSet());

    if (commonMids.isEmpty) return null;

    // Enforce that the middle is the GEOMETRIC midpoint between start and dest
    final midX = (startNode.x + destNode.x) / 2.0;
    final midY = (startNode.y + destNode.y) / 2.0;

    // Find the node that actually sits at the midpoint
    final midNode = _findNodeByXY(midX, midY);
    if (midNode == null) return null;

    // And ensure it's one of the graph mid candidates AND has an opponent
    if (!commonMids.contains(midNode.id)) return null;

    final opponent = pieces.firstWhereOrNull(
          (p) => p.nodeId == midNode.id && p.player != piece.player,
    );

    return opponent; // null if none (i.e., not a valid capture)
  }





  void _onNodeTapped(int nodeId) {
    setState(() {
      if (selectedNodeId != null) {
        final selectedPiece = pieces.firstWhere((p) => p.nodeId == selectedNodeId);
        final isDestinationEmpty = !pieces.any((p) => p.nodeId == nodeId);

        // Try capture FIRST (only triggers if it's truly a jump with correct midpoint)
        final capturedPiece = _isValidCaptureMove(selectedPiece, nodeId);
        if (isDestinationEmpty && capturedPiece != null) {
          // Perform capture
          pieces.remove(capturedPiece);
          selectedPiece.nodeId = nodeId;

          // Multi-jump continuation
          if (_hasMoreCaptures(selectedPiece)) {
            selectedNodeId = selectedPiece.nodeId; // keep selected; must continue jumps
          } else {
            selectedNodeId = null; // end turn
          }
          return;
        }

        // If no capture is being made here, only allow a normal adjacent move
        // when there is NO available capture for THIS PLAYER anywhere.
        final anyCaptureForCurrentPlayer = pieces
            .where((p) => p.player == selectedPiece.player)
            .any(_hasMoreCaptures);

        if (!anyCaptureForCurrentPlayer) {
          final startNode = nodes.firstWhere((n) => n.id == selectedNodeId);
          final isAdjacentMove = startNode.neighbors.contains(nodeId);

          if (isAdjacentMove && isDestinationEmpty) {
            selectedPiece.nodeId = nodeId;
          }
        }

        selectedNodeId = null;
      } else if (pieces.any((p) => p.nodeId == nodeId)) {
        selectedNodeId = nodeId;
      }
    });
  }



  bool _hasMoreCaptures(Piece piece) {
    final startNode = nodes.firstWhere((n) => n.id == piece.nodeId);

    // For each neighbor as a potential middle
    for (final midId in startNode.neighbors) {
      final midNode = nodes.firstWhere((n) => n.id == midId);

      // Must be an opponent at the middle
      final opponent = pieces.firstWhereOrNull(
            (p) => p.nodeId == midId && p.player != piece.player,
      );
      if (opponent == null) continue;

      // Compute the landing spot as the reflection of start across mid:
      final destX = startNode.x + (midNode.x - startNode.x) * 2.0;
      final destY = startNode.y + (midNode.y - startNode.y) * 2.0;

      final destNode = _findNodeByXY(destX, destY);
      if (destNode == null) continue;

      // Must be connected mid -> dest in the graph, and dest must be empty
      final connected = midNode.neighbors.contains(destNode.id);
      final empty = !pieces.any((p) => p.nodeId == destNode.id);

      if (connected && empty) return true;
    }

    return false;
  }







  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lau Kata Kati'),
        backgroundColor: Colors.brown[800],
      ),
      // Use a Container to set a background image for the board
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            // Replace with your own asset image for a nice background
            image: AssetImage("assets/wood_texture.jpg"),
            fit: BoxFit.cover,
          ),
        ),
        // Center the board and add some padding
        child: Center(
          child: Padding(
            padding: const EdgeInsets.only(left: 26.0, top: 20),
            child: Stack(
              children: [
                // 1. Draw the board lines using the CustomPainter
                CustomPaint(
                  size: Size.infinite,
                  painter: BoardPainter(nodes),
                ),

                // 2. Render all the tappable areas and selection highlights
                ...nodes.map((node) {
                  // Inside the ...nodes.map((node) { ... })
                  // Inside the ...nodes.map((node) { ... })
                  return Positioned(
                    left: node.x - nodeHitboxRadius,
                    top: node.y - nodeHitboxRadius,
                    child: GestureDetector(
                      // Add this behavior property:
                      behavior: HitTestBehavior.opaque, // Or HitTestBehavior.translucent
                      onTap: () {
                        //print('TAPPED NODE ID FROM GestureDetector with _SelectionIndicator: ${node.id}');
                        _onNodeTapped(node.id);
                      },
                      child: _SelectionIndicator(
                        isSelected: selectedNodeId == node.id,
                        radius: nodeHitboxRadius,
                      ),
                    ),
                  );

                }),

                // 3. Render the visible game pieces on top
                ...pieces.map((piece) {
                  final node = nodes.firstWhere((n) => n.id == piece.nodeId);

                  return AnimatedPositioned(
                    key: ValueKey(piece.id), // ✅ stable per piece
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    left: node.x - pieceRadius,
                    top: node.y - pieceRadius,
                    child: IgnorePointer(
                      child: _GamePiece(player: piece.player, radius: pieceRadius),
                    ),
                  );
                }),

                // Ensure it's a list for the Stack children---------------------------------------------------------
                //------------------------------------------------
                //--------------------------------------
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Piece {
  final String id; // unique identity for animation
  final PlayerType player;
  int nodeId; // current position on the board

  Piece({
    required this.id,
    required this.player,
    required this.nodeId,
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
          // To avoid drawing each line twice, only draw if the current
          // node's ID is less than its neighbor's.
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
        // Add a gradient for a subtle 3D effect
        gradient: RadialGradient(
          colors: colors,
          center: const Alignment(0.3, -0.3),
          radius: 0.8,
        ),
        // Add a shadow to lift the piece off the board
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

/// A widget that displays a glowing ring around a selected node.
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


