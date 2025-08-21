
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'node.dart';


import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'node.dart';

import 'dart:async';
import 'dart:math';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'node.dart';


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
      appBar: AppBar(title: const Text('Lau Kata Kati - Options')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                  items: [15, 30, 45, 60, 90, 120]
                      .map((t) => DropdownMenuItem(value: t, child: Text('$t s')))
                      .toList(),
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
                  // Prepare board data (grid) and randomize AI side if needed
                  final boardData = _generateDefaultBoard(rows: 5, cols: 5, spacing: 86, offsetX: 150, offsetY: 150);
                  PlayerType? aiColor;
                  if (playMode == PlayMode.pvai) {
                    aiColor = Random().nextBool() ? PlayerType.red : PlayerType.blue;
                  }
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => GameScreen(
                      boardData: boardData,
                      forceCapture: forceCapture,
                      aiEnabled: playMode == PlayMode.pvai,
                      aiColor: aiColor,
                      timerEnabled: timerEnabled,
                      timeLimit: timeLimit,
                      expireBehavior: expireBehavior,
                    ),
                  ));
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18.0, vertical: 12.0),
                  child: Text('Start Game'),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}

List<Map<String, dynamic>> _generateDefaultBoard({required int rows, required int cols, double spacing = 80, double offsetX = 100, double offsetY = 100}) {
  final nodes = <Map<String, dynamic>>[];
  int id = 0;
  final positions = <List<int>>[];

  for (int r = 0; r < rows; r++) {
    for (int c = 0; c < cols; c++) {
      positions.add([r, c]);
    }
  }

  // create node entries
  for (final pos in positions) {
    final r = pos[0];
    final c = pos[1];
    final x = offsetX + c * spacing;
    final y = offsetY + r * spacing;
    nodes.add({'id': id, 'x': x, 'y': y, 'neighbors': <int>[]});
    id++;
  }

  // helper to compute index
  int idx(int r, int c) => r * cols + c;

  // connect neighbors in 8 directions (orthogonal + diagonal)
  for (int r = 0; r < rows; r++) {
    for (int c = 0; c < cols; c++) {
      final neighbors = <int>[];
      for (int dr = -1; dr <= 1; dr++) {
        for (int dc = -1; dc <= 1; dc++) {
          if (dr == 0 && dc == 0) continue;
          final nr = r + dr;
          final nc = c + dc;
          if (nr >= 0 && nr < rows && nc >= 0 && nc < cols) {
            neighbors.add(idx(nr, nc));
          }
        }
      }
      nodes[idx(r, c)]['neighbors'] = neighbors;
    }
  }

  return nodes;
}

class GameScreen extends StatefulWidget {
  final List<Map<String, dynamic>> boardData;
  final bool forceCapture;
  final bool aiEnabled;
  final PlayerType? aiColor; // null when ai disabled
  final bool timerEnabled;
  final int timeLimit;
  final ExpireBehavior expireBehavior;

  const GameScreen({super.key, required this.boardData, required this.forceCapture, required this.aiEnabled, required this.aiColor, required this.timerEnabled, required this.timeLimit, required this.expireBehavior});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late List<Node> nodes;
  late List<Piece> pieces;

  // selection / hints
  int? selectedNodeId;
  Set<int> legalDestinations = {};

  // turn & capture chain state
  PlayerType currentTurn = PlayerType.red;
  bool inCaptureChain = false;
  String? activeCapturingPieceId;

  // move list
  final List<String> moveList = [];

  // Timer
  Timer? _turnTimer;
  int turnTimeLeft = 0;

  // settings copy
  late bool forceCapture;
  late bool aiEnabled;
  PlayerType? aiColor;
  late bool timerEnabled;
  late int timeLimit;
  late ExpireBehavior expireBehavior;

  // Undo history
  final List<GameSnapshot> _history = [];

  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    nodes = widget.boardData.map((e) => Node(id: e['id'], x: e['x'].toDouble(), y: e['y'].toDouble(), neighbors: List<int>.from(e['neighbors']))).toList();

    forceCapture = widget.forceCapture;
    aiEnabled = widget.aiEnabled;
    aiColor = widget.aiColor;
    timerEnabled = widget.timerEnabled;
    timeLimit = widget.timeLimit;
    expireBehavior = widget.expireBehavior;

    _setupInitialPieces();

    // Start timer if the first turn belongs to AI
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

    // same placement as before: first 16 nodes red, last 16 blue
    for (int i = 0; i < 16 && i < nodes.length; i++) {
      pieces.add(Piece(id: 'red_$i', player: PlayerType.red, nodeId: nodes[i].id));
    }
    for (int i = 0; i < 16 && i < nodes.length; i++) {
      final nodeId = nodes[nodes.length - 1 - i].id;
      if (!pieces.any((p) => p.nodeId == nodeId)) pieces.add(Piece(id: 'blue_$i', player: PlayerType.blue, nodeId: nodeId));
    }

    selectedNodeId = null;
    legalDestinations.clear();
    currentTurn = PlayerType.red;
    inCaptureChain = false;
    activeCapturingPieceId = null;
    moveList.clear();
    _history.clear();
    turnTimeLeft = timerEnabled ? timeLimit : 0;
  }

  // Utility helpers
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

  // capture destinations considering provided pieces snapshot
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
    // stop timer for the current turn and flip
    _stopTurnTimer();

    currentTurn = currentTurn == PlayerType.red ? PlayerType.blue : PlayerType.red;

    // check win conditions
    final redCount = _piecesOf(PlayerType.red).length;
    final blueCount = _piecesOf(PlayerType.blue).length;

    PlayerType? winner;
    if (redCount == 0) winner = PlayerType.blue;
    if (blueCount == 0) winner = PlayerType.red;

    if (winner == null && !_hasAnyMoveFor(currentTurn)) {
      winner = currentTurn == PlayerType.red ? PlayerType.blue : PlayerType.red;
    }

    if (winner != null) {
      _endGame(winner);
      return;
    }

    // start timer for new turn
    if (timerEnabled) _startTurnTimer();

    // schedule AI move if needed
    if (aiEnabled && aiColor == currentTurn) {
      _scheduleAITurn();
    }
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

  // --------- Undo snapshot support (now stores full settings & moveList & timer) ----------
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

  // Record a textual move for the sidebar
  void _recordMove(String text) {
    moveList.insert(0, text); // latest on top
  }

  // recompute legal destinations for a selected piece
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

      if (selectedNodeId == null) {
        if (tappedPiece == null) return;
        if (tappedPiece.player != currentTurn) return;
        if (inCaptureChain && tappedPiece.id != activeCapturingPieceId) return;

        selectedNodeId = nodeId;
        _recomputeLegalDestinationsFor(tappedPiece);
        return;
      }

      final selectedPiece = pieces.firstWhere((p) => p.nodeId == selectedNodeId);

      if (!inCaptureChain && tappedPiece != null && tappedPiece.player == currentTurn && tappedPiece.nodeId != selectedPiece.nodeId) {
        selectedNodeId = tappedPiece.nodeId;
        _recomputeLegalDestinationsFor(tappedPiece);
        return;
      }

      if (!legalDestinations.contains(nodeId)) return;

      final captured = _capturedPieceForMove(selectedPiece, nodeId);
      if (captured != null) {
        _saveSnapshot();

        // capture move
        final midId = captured.nodeId;
        pieces.removeWhere((p) => p.nodeId == midId && p.player != selectedPiece.player);
        if (selectedPiece.player == PlayerType.red) {
          // red captured opponent piece -> redCaptured increment
          // We store counts in moveList text; counters not stored separately now
        }

        // find text for move
        final moveText = '${selectedPiece.player == PlayerType.red ? 'Red' : 'Blue'} captures: ${selectedPiece.nodeId} -> $nodeId (mid $midId)';
        _recordMove(moveText);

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
        final moveText = '${selectedPiece.player == PlayerType.red ? 'Red' : 'Blue'} moves: ${selectedPiece.nodeId} -> $nodeId';
        _recordMove(moveText);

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
      // auto-pass
      final moveText = '${currentTurn == PlayerType.red ? 'Red' : 'Blue'} timed out (auto-pass)';
      _recordMove(moveText);
      selectedNodeId = null;
      legalDestinations.clear();
      inCaptureChain = false;
      activeCapturingPieceId = null;
      _flipTurnAndMaybeEnd();
    }
  }

  // AI scheduling & move selection
  void _scheduleAITurn() {
    Future.delayed(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      if (aiEnabled && aiColor == currentTurn) _performAIMove();
    });
  }

  void _performAIMove() async {
    // choose best capture chain or random move
    final aiPieces = pieces.where((p) => p.player == aiColor).toList();
    final allSequences = <_AISequence>[];

    for (final p in aiPieces) {
      final sequences = _findAllCaptureSequencesForPiece(p, pieces.map((e) => e.copy()).toList());
      for (final seq in sequences) {
        allSequences.add(_AISequence(pieceId: p.id, steps: seq));
      }
    }

    _saveSnapshot(); // allow undo of the entire AI turn

    if (allSequences.isNotEmpty) {
      // pick the sequence with max captures (longest steps). tie-breaker random
      allSequences.sort((a, b) => b.steps.length.compareTo(a.steps.length));
      final topLen = allSequences.first.steps.length;
      final top = allSequences.where((s) => s.steps.length == topLen).toList();
      final chosen = top[_rng.nextInt(top.length)];

      // execute steps one-by-one with small delay for animation
      final mover = pieces.firstWhere((p) => p.id == chosen.pieceId);
      for (final step in chosen.steps) {
        // perform capture step
        await Future.delayed(const Duration(milliseconds: 250));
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
      // no captures: choose any adjacent move
      final moves = <_AIMove>[];
      for (final p in aiPieces) {
        final adjs = _adjacentMovesFor(p);
        for (final d in adjs) moves.add(_AIMove(pieceId: p.id, destId: d));
      }
      if (moves.isEmpty) {
        // no moves: flip turn
        _recordMove('${aiColor == PlayerType.red ? 'Red' : 'Blue'} has no moves');
        _flipTurnAndMaybeEnd();
        return;
      }
      final chosen = moves[_rng.nextInt(moves.length)];
      final mover = pieces.firstWhere((p) => p.id == chosen.pieceId);
      await Future.delayed(const Duration(milliseconds: 300));
      setState(() {
        _recordMove('${mover.player == PlayerType.red ? 'Red' : 'Blue'} moves: ${mover.nodeId} -> ${chosen.destId}');
        mover.nodeId = chosen.destId;
      });
      await Future.delayed(const Duration(milliseconds: 150));
      _flipTurnAndMaybeEnd();
    }
  }

  // Find all capture sequences for a piece in a snapshot of pieces (returns list of steps)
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
        // compute mid node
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

  // UI & helpers
  void _openSettings() async {
    await showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setModal) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SwitchListTile(
                title: const Text('Force capture'),
                value: forceCapture,
                onChanged: (v) => setModal(() => setState(() => forceCapture = v)),
              ),
              SwitchListTile(
                title: const Text('Enable timer'),
                value: timerEnabled,
                onChanged: (v) => setModal(() => setState(() => timerEnabled = v)),
              ),
              if (timerEnabled) ListTile(title: const Text('Time limit'), subtitle: Text('$timeLimit s')),
              const SizedBox(height: 8),
              ElevatedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close'))
            ]),
          );
        });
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
      appBar: AppBar(actions: [
        IconButton(onPressed: _history.isEmpty ? null : _undo, icon: const Icon(Icons.undo)),
        IconButton(onPressed: _restart, icon: const Icon(Icons.restart_alt)),
        IconButton(onPressed: _openSettings, icon: const Icon(Icons.settings)),
      ], title: Text('Lau Kata Kati • ${currentTurn == PlayerType.red ? 'Red' : 'Blue'}\'s turn')),
      body: Row(children: [
        // Main board area
        Expanded(child: Stack(children: [
          // background painter and nodes
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                image: DecorationImage(image: AssetImage('assets/wood_texture.jpg'), fit: BoxFit.cover),
              ),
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
                Positioned(left: 16, right: 16, top: 8, child: _TopBanner(moveListLength: moveList.length, forceCapture: forceCapture, turnTimeLeft: timerEnabled ? turnTimeLeft : null, aiInfo: aiEnabled ? 'AI: ${aiColor == PlayerType.red ? 'Red' : 'Blue'}' : null)),

              ]),
            ),
          )
        ])),

        // Move list sidebar
        Container(width: 260, decoration: BoxDecoration(color: Colors.black.withOpacity(0.05), border: Border(left: BorderSide(color: Colors.grey.shade300))), child: Column(children: [
          Padding(padding: const EdgeInsets.all(12.0), child: Column(children: [
            Row(children: [const Text('Moves', style: TextStyle(fontWeight: FontWeight.bold)), const Spacer(), Text('Mode: ${forceCapture ? 'Forced' : 'Flexible'}')]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: ElevatedButton.icon(onPressed: () { setState(() { _history.clear(); moveList.clear(); }); }, icon: const Icon(Icons.clear), label: const Text('Clear'))),
            ])
          ])),
          const Divider(height: 1),
          Expanded(child: ListView.builder(reverse: false, itemCount: moveList.length, itemBuilder: (context, index) {
            final text = moveList[index];
            return ListTile(title: Text(text, style: const TextStyle(fontSize: 12)));
          })),
        ]))
      ]),
    );
  }
}

// small helper classes used by AI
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

  GameSnapshot({required this.pieces, required this.currentTurn, required this.inCaptureChain, required this.activeCapturingPieceId, required this.selectedNodeId, required this.legalDestinations, required this.moveList, required this.turnTimeLeft, required this.forceCapture, required this.aiEnabled, required this.aiColor, required this.timerEnabled, required this.timeLimit, required this.expireBehavior});
}

enum PlayerType { red, blue }

class BoardPainter extends CustomPainter {
  final List<Node> nodes;
  const BoardPainter(this.nodes);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withOpacity(0.6)..strokeWidth = 3.0..strokeCap = StrokeCap.round;
    final nodeMap = {for (var node in nodes) node.id: node};
    for (final node in nodes) {
      final p1 = Offset(node.x, node.y);
      for (final neighborId in node.neighbors) {
        final neighborNode = nodeMap[neighborId];
        if (neighborNode != null) {
          final p2 = Offset(neighborNode.x, neighborNode.y);
          if (node.id < neighborId) canvas.drawLine(p1, p2, paint);
        }
      }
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
    return Container(width: radius * 2, height: radius * 2, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: colors, center: const Alignment(0.3, -0.3), radius: 0.8), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 4, offset: const Offset(2, 2))]));
  }
}

class _SelectionIndicator extends StatelessWidget {
  final bool isSelected;
  final double radius;
  const _SelectionIndicator({this.isSelected = false, required this.radius});
  @override
  Widget build(BuildContext context) {
    return Container(width: radius * 2, height: radius * 2, decoration: isSelected ? BoxDecoration(shape: BoxShape.circle, color: Colors.transparent, border: Border.all(color: Colors.yellow.shade600, width: 3), boxShadow: [BoxShadow(color: Colors.yellow.shade400, blurRadius: 8, spreadRadius: 2)]) : null);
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
    return Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: Colors.black.withOpacity(0.35), borderRadius: BorderRadius.circular(12)), child: Row(children: [
      Row(children: [Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)), const SizedBox(width: 6), Text('Moves: $moveListLength', style: const TextStyle(color: Colors.white)),]),
      const Spacer(),
      Text(forceCapture ? 'Mode: Forced' : 'Mode: Flexible', style: const TextStyle(color: Colors.white)),
      if (turnTimeLeft != null) ...[const SizedBox(width: 12), Text('Time: ${turnTimeLeft}s', style: const TextStyle(color: Colors.white))],
      if (aiInfo != null) ...[const SizedBox(width: 12), Text(aiInfo!, style: const TextStyle(color: Colors.white))]
    ]));
  }
}




