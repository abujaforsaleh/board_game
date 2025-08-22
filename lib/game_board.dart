
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'node.dart';
import 'dart:async';
import 'dart:math';

// main.dart
import 'dart:async';
import 'dart:math';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

/// ----------------------
/// App & Options Screen
/// ----------------------
class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lau Kata Kati',
      theme: ThemeData(primarySwatch: Colors.brown),
      home: const OptionsPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

enum PlayMode { pvp, pvai }
enum ExpireBehavior { autoForfeit, autoPass }

class OptionsPage extends StatefulWidget {
  const OptionsPage({super.key});
  @override
  State<OptionsPage> createState() => _OptionsPageState();
}

class _OptionsPageState extends State<OptionsPage> {
  bool forceCapture = true;
  PlayMode playMode = PlayMode.pvp;
  bool timerEnabled = false;
  int timeLimit = 30; // seconds
  ExpireBehavior expireBehavior = ExpireBehavior.autoForfeit;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lau Kata Kati — Options')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Capture Rule', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          SwitchListTile(
            title: const Text('Force capture (mandatory jumps)'),
            value: forceCapture,
            onChanged: (v) => setState(() => forceCapture = v),
          ),
          const SizedBox(height: 12),
          const Text('Opponent', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          RadioListTile<PlayMode>(
            title: const Text('Player vs Player'),
            value: PlayMode.pvp,
            groupValue: playMode,
            onChanged: (v) => setState(() => playMode = v!),
          ),
          RadioListTile<PlayMode>(
            title: const Text('Player vs AI'),
            value: PlayMode.pvai,
            groupValue: playMode,
            onChanged: (v) => setState(() => playMode = v!),
          ),
          const SizedBox(height: 12),
          const Text('Timer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          SwitchListTile(
            title: const Text('Enable per-turn timer'),
            value: timerEnabled,
            onChanged: (v) => setState(() => timerEnabled = v),
          ),
          if (timerEnabled) ...[
            const SizedBox(height: 6),
            Row(children: [
              const Text('Time per turn:'),
              const SizedBox(width: 8),
              DropdownButton<int>(
                value: timeLimit,
                items: [15, 30, 45, 60, 90, 120].map((t) => DropdownMenuItem(value: t, child: Text('$t s'))).toList(),
                onChanged: (v) => setState(() => timeLimit = v!),
              ),
            ]),
            const SizedBox(height: 8),
            const Text('On timer expiry:'),
            RadioListTile<ExpireBehavior>(
              title: const Text('Auto-Forfeit (you lose)'),
              value: ExpireBehavior.autoForfeit,
              groupValue: expireBehavior,
              onChanged: (v) => setState(() => expireBehavior = v!),
            ),
            RadioListTile<ExpireBehavior>(
              title: const Text('Auto-Pass (skip turn)'),
              value: ExpireBehavior.autoPass,
              groupValue: expireBehavior,
              onChanged: (v) => setState(() => expireBehavior = v!),
            ),
          ],
          const Spacer(),
          Center(
            child: ElevatedButton(
              onPressed: () {
                // build Lau Kata Kati board nodes
                final nodes = generateLauKataKatiNodes(spacing: 90, offsetX: 120, offsetY: 120);
                PlayerType? aiColor;
                if (playMode == PlayMode.pvai) {
                  // randomly assign AI color
                  aiColor = Random().nextBool() ? PlayerType.red : PlayerType.blue;
                }
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => GameScreen(
                    nodes: nodes,
                    forceCapture: forceCapture,
                    aiEnabled: playMode == PlayMode.pvai,
                    aiColor: aiColor,
                    timerEnabled: timerEnabled,
                    timeLimit: timeLimit,
                    expireBehavior: expireBehavior,
                  ),
                ));
              },
              child: const Padding(padding: EdgeInsets.symmetric(horizontal: 18.0, vertical: 12.0), child: Text('Start Game')),
            ),
          )
        ]),
      ),
    );
  }
}

/// ----------------------
/// Board model: Nodes
/// ----------------------
class Node {
  final int id;
  final double x;
  final double y;
  final List<int> neighbors;
  Node({required this.id, required this.x, required this.y, required this.neighbors});
}

/// Pre-defined Lau Kata Kati 25-node layout with neighbors.
/// spacing & offsets let the painter scale/position on screen.
List<Node> generateLauKataKatiNodes({double spacing = 80, double offsetX = 100, double offsetY = 100}) {
  // neighbor mapping (explicit graph)
  final Map<int, List<int>> neighbors = {
    0: [1, 5, 6],
    1: [0, 2, 6],
    2: [1, 3, 6, 7, 8],
    3: [2, 4, 8],
    4: [3, 8, 9],
    5: [0, 6, 10],
    6: [0, 1, 2, 5, 7, 10, 11, 12],
    7: [2, 6, 8, 12],
    8: [2, 3, 4, 7, 9, 12, 13, 14],
    9: [4, 8, 14],
    10: [5, 6, 11, 15],
    11: [6, 10, 12, 15, 16, 17],
    12: [6, 7, 8, 11, 13, 16, 17, 18],
    13: [8, 12, 14, 17, 18, 19],
    14: [8, 9, 13, 19],
    15: [10, 11, 16, 20],
    16: [11, 12, 15, 17, 20, 21, 22],
    17: [11, 12, 13, 16, 18, 21, 22, 23],
    18: [12, 13, 17, 19, 22, 23, 24],
    19: [13, 14, 18, 24],
    20: [15, 16, 21],
    21: [16, 17, 20, 22],
    22: [16, 17, 18, 21, 23],
    23: [17, 18, 22, 24],
    24: [18, 19, 23],
  };

  final List<Node> nodes = [];
  // 5x5 layout used for coordinates; all 25 ids exist
  for (int r = 0; r < 5; r++) {
    for (int c = 0; c < 5; c++) {
      final id = r * 5 + c;
      final x = offsetX + c * spacing;
      final y = offsetY + r * spacing;
      nodes.add(Node(id: id, x: x, y: y, neighbors: neighbors[id] ?? []));
    }
  }
  return nodes;
}

/// ----------------------
/// Game screen with full logic
/// ----------------------
class GameScreen extends StatefulWidget {
  final List<Node> nodes;
  final bool forceCapture;
  final bool aiEnabled;
  final PlayerType? aiColor; // which side AI plays
  final bool timerEnabled;
  final int timeLimit;
  final ExpireBehavior expireBehavior;

  const GameScreen({
    super.key,
    required this.nodes,
    required this.forceCapture,
    required this.aiEnabled,
    required this.aiColor,
    required this.timerEnabled,
    required this.timeLimit,
    required this.expireBehavior,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late List<Node> nodes;
  late List<Piece> pieces;

  int? selectedNodeId;
  Set<int> legalDestinations = {};

  PlayerType currentTurn = PlayerType.red;
  bool inCaptureChain = false;
  String? activeCapturingPieceId;

  // move list (latest at top)
  final List<String> moveList = [];

  // undo history
  final List<GameSnapshot> _history = [];

  // timer
  Timer? _turnTimer;
  int turnTimeLeft = 0;

  // settings copies
  late bool forceCapture;
  late bool aiEnabled;
  PlayerType? aiColor;
  late bool timerEnabled;
  late int timeLimit;
  late ExpireBehavior expireBehavior;

  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    nodes = widget.nodes;
    forceCapture = widget.forceCapture;
    aiEnabled = widget.aiEnabled;
    aiColor = widget.aiColor;
    timerEnabled = widget.timerEnabled;
    timeLimit = widget.timeLimit;
    expireBehavior = widget.expireBehavior;

    _setupInitialPieces();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (timerEnabled) _startTurnTimer();
      if (aiEnabled && aiColor == currentTurn) _scheduleAITurn();
    });
  }

  @override
  void dispose() {
    _turnTimer?.cancel();
    super.dispose();
  }

  void _setupInitialPieces() {
    pieces = [];
    // Place 12 pieces for Red on top rows (ids 0..11)
    for (int id = 0; id <= 11 && id < nodes.length; id++) {
      pieces.add(Piece(id: 'red_$id', player: PlayerType.red, nodeId: id));
    }
    // Place 12 pieces for Blue on bottom rows (ids 13..24)
    for (int id = 13; id <= 24 && id < nodes.length; id++) {
      pieces.add(Piece(id: 'blue_$id', player: PlayerType.blue, nodeId: id));
    }
    // center node 12 remains empty

    selectedNodeId = null;
    legalDestinations.clear();
    currentTurn = PlayerType.red;
    inCaptureChain = false;
    activeCapturingPieceId = null;
    moveList.clear();
    _history.clear();
    turnTimeLeft = timerEnabled ? timeLimit : 0;
  }

  // helpers
  Node _nodeById(int id) => nodes.firstWhere((n) => n.id == id);
  static const double _eps = 0.01;
  bool _approxEq(double a, double b, [double eps = _eps]) => (a - b).abs() <= eps;

  Node? _findNodeByXY(double x, double y) {
    for (final n in nodes) {
      if (_approxEq(n.x, x) && _approxEq(n.y, y)) return n;
    }
    return null;
  }

  Iterable<Piece> _piecesOf(PlayerType t) => pieces.where((p) => p.player == t);
  bool _isEmptyNode(int nodeId, [List<Piece>? list]) => (list ?? pieces).every((p) => p.nodeId != nodeId);
  bool _isAdjacent(Node a, Node b) => a.neighbors.contains(b.id);

  List<int> _adjacentMovesFor(Piece piece, [List<Piece>? list]) {
    final n = _nodeById(piece.nodeId);
    return n.neighbors.where((nid) => _isEmptyNode(nid, list)).toList();
  }

  List<int> _captureDestinationsFor(Piece piece, [List<Piece>? list]) {
    final startNode = _nodeById(piece.nodeId);
    final working = list ?? pieces;
    final List<int> result = [];

    for (final midId in startNode.neighbors) {
      final midNode = _nodeById(midId);
      final opponent = working.firstWhereOrNull((p) => p.nodeId == midId && p.player != piece.player);
      if (opponent == null) continue;

      final destX = startNode.x + (midNode.x - startNode.x) * 2.0;
      final destY = startNode.y + (midNode.y - startNode.y) * 2.0;
      final destNode = _findNodeByXY(destX, destY);
      if (destNode == null) continue;
      final connected = midNode.neighbors.contains(destNode.id);
      final empty = _isEmptyNode(destNode.id, working);
      if (connected && empty) result.add(destNode.id);
    }

    return result;
  }

  bool _anyCaptureFor(PlayerType color, [List<Piece>? list]) {
    for (final p in (list ?? pieces).where((p) => p.player == color)) {
      if (_captureDestinationsFor(p, list).isNotEmpty) return true;
    }
    return false;
  }

  Piece? _capturedPieceForMove(Piece mover, int destinationId, [List<Piece>? list]) {
    final startNode = _nodeById(mover.nodeId);
    final destNode = _nodeById(destinationId);
    if (_isAdjacent(startNode, destNode)) return null;

    final midX = (startNode.x + destNode.x) / 2.0;
    final midY = (startNode.y + destNode.y) / 2.0;
    final midNode = _findNodeByXY(midX, midY);
    if (midNode == null) return null;
    if (!startNode.neighbors.contains(midNode.id) || !destNode.neighbors.contains(midNode.id)) return null;

    return (list ?? pieces).firstWhereOrNull((p) => p.nodeId == midNode.id && p.player != mover.player);
  }

  bool _hasAnyMoveFor(PlayerType color) {
    if (_anyCaptureFor(color)) return true;
    for (final p in _piecesOf(color)) {
      if (_adjacentMovesFor(p).isNotEmpty) return true;
    }
    return false;
  }

  void _flipTurnAndMaybeEnd() {
    _stopTurnTimer();

    currentTurn = currentTurn == PlayerType.red ? PlayerType.blue : PlayerType.red;

    // check win
    final redCount = _piecesOf(PlayerType.red).length;
    final blueCount = _piecesOf(PlayerType.blue).length;
    PlayerType? winner;
    if (redCount == 0) winner = PlayerType.blue;
    if (blueCount == 0) winner = PlayerType.red;
    if (winner == null && !_hasAnyMoveFor(currentTurn)) winner = currentTurn == PlayerType.red ? PlayerType.blue : PlayerType.red;

    if (winner != null) {
      _endGame(winner);
      return;
    }

    if (timerEnabled) _startTurnTimer();
    if (aiEnabled && aiColor == currentTurn) _scheduleAITurn();
  }

  void _endGame(PlayerType winner) {
    _stopTurnTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Game Over'),
          content: Text('${winner == PlayerType.red ? 'Red' : 'Blue'} wins!'),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK')),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                setState(() => _setupInitialPieces());
              },
              child: const Text('Restart'),
            ),
          ],
        ),
      );
    });
  }

  // Undo/support snapshots
  void _saveSnapshot() {
    _history.add(GameSnapshot(
      pieces: pieces.map((p) => p.copy()).toList(),
      currentTurn: currentTurn,
      inCaptureChain: inCaptureChain,
      activeCapturingPieceId: activeCapturingPieceId,
      selectedNodeId: selectedNodeId,
      legalDestinations: Set<int>.from(legalDestinations),
      moveList: List<String>.from(moveList),
      turnTimeLeft: turnTimeLeft,
      forceCapture: forceCapture,
      aiEnabled: aiEnabled,
      aiColor: aiColor,
      timerEnabled: timerEnabled,
      timeLimit: timeLimit,
      expireBehavior: expireBehavior,
    ));
  }

  void _applySnapshot(GameSnapshot s) {
    pieces = s.pieces.map((p) => p.copy()).toList();
    currentTurn = s.currentTurn;
    inCaptureChain = s.inCaptureChain;
    activeCapturingPieceId = s.activeCapturingPieceId;
    selectedNodeId = s.selectedNodeId;
    legalDestinations = Set<int>.from(s.legalDestinations);
    moveList.clear();
    moveList.addAll(s.moveList);
    turnTimeLeft = s.turnTimeLeft;
    forceCapture = s.forceCapture;
    aiEnabled = s.aiEnabled;
    aiColor = s.aiColor;
    timerEnabled = s.timerEnabled;
    timeLimit = s.timeLimit;
    expireBehavior = s.expireBehavior;

    _stopTurnTimer();
    if (timerEnabled) _startTurnTimer();
  }

  void _undo() {
    if (_history.isEmpty) return;
    setState(() {
      final snap = _history.removeLast();
      _applySnapshot(snap);
    });
  }

  void _recordMove(String text) {
    moveList.insert(0, text);
  }

  void _recomputeLegalDestinationsFor(Piece piece) {
    if (inCaptureChain) {
      legalDestinations = _captureDestinationsFor(piece).toSet();
      return;
    }

    final mustCaptureNow = forceCapture && _anyCaptureFor(currentTurn);
    if (mustCaptureNow) {
      legalDestinations = _captureDestinationsFor(piece).toSet();
    } else {
      final set = <int>{}..addAll(_adjacentMovesFor(piece))..addAll(_captureDestinationsFor(piece));
      legalDestinations = set;
    }
  }

  void _onNodeTapped(int nodeId) {
    setState(() {
      final tappedPiece = pieces.firstWhereOrNull((p) => p.nodeId == nodeId);

      // pick/select piece
      if (selectedNodeId == null) {
        if (tappedPiece == null) return;
        if (tappedPiece.player != currentTurn) return;
        if (inCaptureChain && tappedPiece.id != activeCapturingPieceId) return;
        selectedNodeId = nodeId;
        _recomputeLegalDestinationsFor(tappedPiece);
        return;
      }

      final selectedPiece = pieces.firstWhere((p) => p.nodeId == selectedNodeId);

      // switch selection if tapping another own piece (and not in chain)
      if (!inCaptureChain && tappedPiece != null && tappedPiece.player == currentTurn && tappedPiece.nodeId != selectedPiece.nodeId) {
        selectedNodeId = tappedPiece.nodeId;
        _recomputeLegalDestinationsFor(tappedPiece);
        return;
      }

      // must be legal destination
      if (!legalDestinations.contains(nodeId)) return;

      final captured = _capturedPieceForMove(selectedPiece, nodeId);
      if (captured != null) {
        _saveSnapshot();

        // perform capture (remove opponent in mid)
        final midId = captured.nodeId;
        pieces.removeWhere((p) => p.nodeId == midId && p.player != selectedPiece.player);

        _recordMove('${selectedPiece.player == PlayerType.red ? 'Red' : 'Blue'} captures: ${selectedPiece.nodeId} -> $nodeId (mid $midId)');

        selectedPiece.nodeId = nodeId;

        final nextCaptures = _captureDestinationsFor(selectedPiece);
        if (nextCaptures.isNotEmpty) {
          inCaptureChain = true;
          activeCapturingPieceId = selectedPiece.id;
          selectedNodeId = selectedPiece.nodeId;
          legalDestinations = nextCaptures.toSet();
        } else {
          inCaptureChain = false;
          activeCapturingPieceId = null;
          selectedNodeId = null;
          legalDestinations.clear();
          _flipTurnAndMaybeEnd();
        }
      } else {
        // normal move
        final mustCaptureNow = forceCapture && _anyCaptureFor(currentTurn);
        if (mustCaptureNow) return; // shouldn't happen because legalDestinations excludes non-captures when forced

        _saveSnapshot();
        _recordMove('${selectedPiece.player == PlayerType.red ? 'Red' : 'Blue'} moves: ${selectedPiece.nodeId} -> $nodeId');

        selectedPiece.nodeId = nodeId;
        selectedNodeId = null;
        legalDestinations.clear();
        _flipTurnAndMaybeEnd();
      }
    });
  }

  // Timer helpers
  void _startTurnTimer() {
    _turnTimer?.cancel();
    turnTimeLeft = timeLimit;
    _turnTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() {
        turnTimeLeft--;
        if (turnTimeLeft <= 0) {
          _turnTimer?.cancel();
          _onTurnTimerExpired();
        }
      });
    });
  }

  void _stopTurnTimer() {
    _turnTimer?.cancel();
    _turnTimer = null;
  }

  void _onTurnTimerExpired() {
    if (expireBehavior == ExpireBehavior.autoForfeit) {
      final winner = currentTurn == PlayerType.red ? PlayerType.blue : PlayerType.red;
      _endGame(winner);
    } else {
      _recordMove('${currentTurn == PlayerType.red ? 'Red' : 'Blue'} timed out (auto-pass)');
      selectedNodeId = null;
      legalDestinations.clear();
      inCaptureChain = false;
      activeCapturingPieceId = null;
      _flipTurnAndMaybeEnd();
    }
  }

  // AI
  void _scheduleAITurn() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      if (aiEnabled && aiColor == currentTurn) _performAIMove();
    });
  }

  Future<void> _performAIMove() async {
    final aiPieces = pieces.where((p) => p.player == aiColor).toList();
    final allSequences = <_AISequence>[];

    for (final p in aiPieces) {
      final sequences = _findAllCaptureSequencesForPiece(p, pieces.map((e) => e.copy()).toList());
      for (final seq in sequences) {
        allSequences.add(_AISequence(pieceId: p.id, steps: seq));
      }
    }

    _saveSnapshot();

    if (allSequences.isNotEmpty) {
      // pick longest capture chain (greedy). tie: random
      allSequences.sort((a, b) => b.steps.length.compareTo(a.steps.length));
      final topLen = allSequences.first.steps.length;
      final top = allSequences.where((s) => s.steps.length == topLen).toList();
      final chosen = top[_rng.nextInt(top.length)];

      final mover = pieces.firstWhere((p) => p.id == chosen.pieceId);
      // execute steps with small delay to show captures
      for (final step in chosen.steps) {
        await Future.delayed(const Duration(milliseconds: 260));
        setState(() {
          final captured = pieces.firstWhere((x) => x.nodeId == step.midNodeId && x.player != mover.player);
          pieces.remove(captured);
          mover.nodeId = step.destNodeId;
          _recordMove('${mover.player == PlayerType.red ? 'Red' : 'Blue'} captures: ${step.startNodeId} -> ${step.destNodeId} (mid ${step.midNodeId})');
        });
      }
      setState(() {
        inCaptureChain = false;
        activeCapturingPieceId = null;
      });
      await Future.delayed(const Duration(milliseconds: 200));
      _flipTurnAndMaybeEnd();
    } else {
      // choose random adjacent move
      final moves = <_AIMove>[];
      for (final p in aiPieces) {
        final adjs = _adjacentMovesFor(p);
        for (final d in adjs) moves.add(_AIMove(pieceId: p.id, destId: d));
      }
      if (moves.isEmpty) {
        _recordMove('${aiColor == PlayerType.red ? 'Red' : 'Blue'} has no moves');
        _flipTurnAndMaybeEnd();
        return;
      }
      final chosen = moves[_rng.nextInt(moves.length)];
      final mover = pieces.firstWhere((p) => p.id == chosen.pieceId);
      await Future.delayed(const Duration(milliseconds: 280));
      setState(() {
        _recordMove('${mover.player == PlayerType.red ? 'Red' : 'Blue'} moves: ${mover.nodeId} -> ${chosen.destId}');
        mover.nodeId = chosen.destId;
      });
      await Future.delayed(const Duration(milliseconds: 120));
      _flipTurnAndMaybeEnd();
    }
  }

  // Find all capture sequences from a piece in a snapshot
  List<List<_AISeqStep>> _findAllCaptureSequencesForPiece(Piece piece, List<Piece> piecesSnapshot) {
    final List<List<_AISeqStep>> results = [];
    List<Piece> clone(List<Piece> src) => src.map((p) => p.copy()).toList();

    void dfs(Piece mover, List<Piece> working, List<_AISeqStep> path) {
      final captures = _captureDestinationsFor(mover, working);
      if (captures.isEmpty) {
        if (path.isNotEmpty) results.add(List<_AISeqStep>.from(path));
        return;
      }
      for (final dest in captures) {
        final startId = mover.nodeId;
        final startNode = _nodeById(mover.nodeId);
        final destNode = _nodeById(dest);
        final midX = (startNode.x + destNode.x) / 2.0;
        final midY = (startNode.y + destNode.y) / 2.0;
        final midNode = _findNodeByXY(midX, midY)!;

        // simulate
        final newPieces = clone(working);
        final captured = newPieces.firstWhere((p) => p.nodeId == midNode.id && p.player != mover.player);
        newPieces.removeWhere((p) => p.nodeId == midNode.id && p.player != mover.player);
        final moverCopy = newPieces.firstWhere((p) => p.id == mover.id);
        moverCopy.nodeId = dest;

        final step = _AISeqStep(startNodeId: startId, destNodeId: dest, midNodeId: midNode.id);
        path.add(step);
        dfs(moverCopy, newPieces, path);
        path.removeLast();
      }
    }

    dfs(piece.copy(), clone(piecesSnapshot), []);
    return results;
  }

  // UI: settings popup
  void _openSettings() async {
    await showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SwitchListTile(title: const Text('Force capture'), value: forceCapture, onChanged: (v) => setModal(() => setState(() => forceCapture = v))),
                SwitchListTile(title: const Text('Enable timer'), value: timerEnabled, onChanged: (v) => setModal(() => setState(() => timerEnabled = v))),
                if (timerEnabled) ListTile(title: const Text('Time limit'), subtitle: Text('$timeLimit s')),
                const SizedBox(height: 8),
                ElevatedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
              ]),
            );
          },
        );
      },
    );
  }

  void _restart() {
    setState(() {
      _stopTurnTimer();
      _setupInitialPieces();
      if (timerEnabled) _startTurnTimer();
      if (aiEnabled && aiColor == currentTurn) _scheduleAITurn();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Lau Kata Kati • ${currentTurn == PlayerType.red ? 'Red' : 'Blue'}\'s turn'),
        actions: [
          IconButton(onPressed: _history.isEmpty ? null : _undo, icon: const Icon(Icons.undo), tooltip: 'Undo'),
          IconButton(onPressed: _restart, icon: const Icon(Icons.restart_alt), tooltip: 'Restart'),
          IconButton(onPressed: _openSettings, icon: const Icon(Icons.settings), tooltip: 'Settings'),
        ],
      ),
      body: Row(children: [
        // Board area
        Expanded(
          child: Stack(children: [
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(image: DecorationImage(image: AssetImage('assets/wood_texture.jpg'), fit: BoxFit.cover)),
                child: Stack(children: [
                  CustomPaint(size: Size.infinite, painter: BoardPainter(nodes)),
                  // nodes tappable
                  ...nodes.map((node) {
                    final isSelected = selectedNodeId == node.id;
                    return Positioned(
                      left: node.x - 22,
                      top: node.y - 22,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _onNodeTapped(node.id),
                        child: _SelectionIndicator(isSelected: isSelected, radius: 22),
                      ),
                    );
                  }).toList(),
                  // move hints
                  ...legalDestinations.map((destId) {
                    final n = _nodeById(destId);
                    return Positioned(left: n.x - 10, top: n.y - 10, child: IgnorePointer(child: _MoveHint()));
                  }).toList(),
                  // pieces
                  ...pieces.map((piece) {
                    final n = _nodeById(piece.nodeId);
                    return AnimatedPositioned(
                      key: ValueKey(piece.id),
                      duration: const Duration(milliseconds: 280),
                      left: n.x - 18,
                      top: n.y - 18,
                      child: IgnorePointer(ignoring: true, child: _GamePiece(player: piece.player, radius: 18)),
                    );
                  }).toList(),
                  // top banner
                  Positioned(
                    left: 12,
                    right: 12,
                    top: 8,
                    child: _TopBanner(
                      moveListLength: moveList.length,
                      forceCapture: forceCapture,
                      turnTimeLeft: timerEnabled ? turnTimeLeft : null,
                      aiInfo: aiEnabled ? 'AI: ${aiColor == PlayerType.red ? 'Red' : 'Blue'}' : null,
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),

        // Move list sidebar
        Container(
          width: 300,
          decoration: BoxDecoration(color: Colors.black.withOpacity(0.03), border: Border(left: BorderSide(color: Colors.grey.shade300))),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(children: [
                Row(children: [const Text('Moves', style: TextStyle(fontWeight: FontWeight.bold)), const Spacer(), Text('Mode: ${forceCapture ? 'Forced' : 'Flexible'}')]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: ElevatedButton.icon(onPressed: () => setState(() => _history.clear()), icon: const Icon(Icons.delete_forever), label: const Text('Clear History'))),
                ])
              ]),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                reverse: false,
                itemCount: moveList.length,
                itemBuilder: (context, index) {
                  final text = moveList[index];
                  return ListTile(title: Text(text, style: const TextStyle(fontSize: 12)));
                },
              ),
            )
          ]),
        )
      ]),
    );
  }
}

/// ----------------------
/// Small helper classes
/// ----------------------
class _AISeqStep {
  final int startNodeId;
  final int destNodeId;
  final int midNodeId;
  _AISeqStep({required this.startNodeId, required this.destNodeId, required this.midNodeId});
}

class _AISequence {
  final String pieceId;
  final List<_AISeqStep> steps;
  _AISequence({required this.pieceId, required this.steps});
}

class _AIMove {
  final String pieceId;
  final int destId;
  _AIMove({required this.pieceId, required this.destId});
}

class Piece {
  final String id;
  final PlayerType player;
  int nodeId;
  Piece({required this.id, required this.player, required this.nodeId});
  Piece copy() => Piece(id: id, player: player, nodeId: nodeId);
}

class GameSnapshot {
  final List<Piece> pieces;
  final PlayerType currentTurn;
  final bool inCaptureChain;
  final String? activeCapturingPieceId;
  final int? selectedNodeId;
  final Set<int> legalDestinations;
  final List<String> moveList;
  final int turnTimeLeft;
  final bool forceCapture;
  final bool aiEnabled;
  final PlayerType? aiColor;
  final bool timerEnabled;
  final int timeLimit;
  final ExpireBehavior expireBehavior;

  GameSnapshot({
    required this.pieces,
    required this.currentTurn,
    required this.inCaptureChain,
    required this.activeCapturingPieceId,
    required this.selectedNodeId,
    required this.legalDestinations,
    required this.moveList,
    required this.turnTimeLeft,
    required this.forceCapture,
    required this.aiEnabled,
    required this.aiColor,
    required this.timerEnabled,
    required this.timeLimit,
    required this.expireBehavior,
  });
}

enum PlayerType { red, blue }

class BoardPainter extends CustomPainter {
  final List<Node> nodes;
  const BoardPainter(this.nodes);

  @override
  void paint(Canvas canvas, Size size) {
    // lines
    final linePaint = Paint()..color = Colors.black.withOpacity(0.65)..strokeWidth = 3.0..strokeCap = StrokeCap.round;
    final nodeMap = {for (var n in nodes) n.id: n};
    // draw each connection once
    final drawn = <String>{};
    for (final node in nodes) {
      for (final nb in node.neighbors) {
        final key = node.id < nb ? '${node.id}_$nb' : '${nb}_${node.id}';
        if (drawn.contains(key)) continue;
        drawn.add(key);
        final target = nodeMap[nb]!;
        canvas.drawLine(Offset(node.x, node.y), Offset(target.x, target.y), linePaint);
      }
    }

    // draw nodes as small circles
    final circlePaint = Paint()..color = Colors.black.withOpacity(0.8);
    for (final node in nodes) {
      canvas.drawCircle(Offset(node.x, node.y), 6.0, circlePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GamePiece extends StatelessWidget {
  final PlayerType player;
  final double radius;
  const _GamePiece({required this.player, required this.radius});
  @override
  Widget build(BuildContext context) {
    final colors = player == PlayerType.red ? [Colors.red.shade700, Colors.red.shade400] : [Colors.blue.shade700, Colors.blue.shade400];
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: colors, center: const Alignment(0.3, -0.3), radius: 0.8),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.35), blurRadius: 4, offset: const Offset(2, 2))],
      ),
    );
  }
}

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
        boxShadow: [BoxShadow(color: Colors.yellow.shade400, blurRadius: 8, spreadRadius: 2)],
      )
          : null,
    );
  }
}

class _MoveHint extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(width: 20, height: 20, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.15), border: Border.all(color: Colors.white70, width: 1.5)));
}

class _TopBanner extends StatelessWidget {
  final int moveListLength;
  final bool forceCapture;
  final int? turnTimeLeft;
  final String? aiInfo;
  const _TopBanner({required this.moveListLength, required this.forceCapture, required this.turnTimeLeft, required this.aiInfo});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: Colors.black.withOpacity(0.35), borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Row(children: [Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)), const SizedBox(width: 6), Text('Moves: $moveListLength', style: const TextStyle(color: Colors.white))]),
        const Spacer(),
        Text(forceCapture ? 'Mode: Forced' : 'Mode: Flexible', style: const TextStyle(color: Colors.white)),
        if (turnTimeLeft != null) ...[const SizedBox(width: 12), Text('Time: ${turnTimeLeft}s', style: const TextStyle(color: Colors.white))],
        if (aiInfo != null) ...[const SizedBox(width: 12), Text(aiInfo!, style: const TextStyle(color: Colors.white))],
      ]),
    );
  }
}





