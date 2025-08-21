class Node {
  final int id;
  final double x;
  final double y;
  final List<int> neighbors;

  Node({required this.id, required this.x, required this.y, required this.neighbors});

  Map<String, dynamic> toMap() {
    return {"id": id, "x": x, "y": y, "neighbors": neighbors};
  }
}

List<Map<String, dynamic>> generateLauKataKatiGrid({required double spacing}) {
  final List<Node> nodes = [];
  final Map<String, int> pointIndex = {};
  int idCounter = 0;

  // Helper to create a node if it doesn't exist and return its ID
  int getOrCreatePoint(double x, double y) {
    final key = "${x.toStringAsFixed(2)}_${y.toStringAsFixed(2)}";
    if (pointIndex.containsKey(key)) {
      return pointIndex[key]!;
    }
    final node = Node(id: idCounter, x: x, y: y, neighbors: []);
    nodes.add(node);
    pointIndex[key] = idCounter;
    return idCounter++;
  }

  // Helper to create a bidirectional connection between two nodes
  void addConnection(int id1, int id2) {
    if (!nodes[id1].neighbors.contains(id2)) {
      nodes[id1].neighbors.add(id2);
    }
    if (!nodes[id2].neighbors.contains(id1)) {
      nodes[id2].neighbors.add(id1);
    }
  }

  // Step 1: Define all 37 node coordinates
  // The layout consists of a central 5x5 grid and two 6-node triangular extensions.
  final List<List<double>> coordinates = [
    // Top Extension (6 nodes)
    [2.0, 0.0], [1.5, 1.0], [2.5, 1.0], [1.0, 2.0], [2.0, 2.0], [3.0, 2.0],
    // Main 5x5 Grid (25 nodes)
    for (int r = 0; r < 5; r++)
      for (int c = 0; c < 5; c++) [c.toDouble(), (r + 3).toDouble()],
    // Bottom Extension (6 nodes)
    [1.0, 8.0], [2.0, 8.0], [3.0, 8.0], [1.5, 9.0], [2.5, 9.0], [2.0, 10.0],
  ];

  // Step 2: Create all nodes
  for (var p in coordinates) {
    getOrCreatePoint(p[0] * spacing, p[1] * spacing);
  }

  // Helper to get a node's ID from its logical (un-spaced) coordinates
  int getId(double x, double y) {
    final key = "${(x * spacing).toStringAsFixed(2)}_${(y * spacing).toStringAsFixed(2)}";
    return pointIndex[key]!;
  }

  // Helper to connect two nodes using their logical coordinates
  void connect(double x1, double y1, double x2, double y2) {
    addConnection(getId(x1, y1), getId(x2, y2));
  }

  // Step 3: Define all connections based on the image layout

  // --- Main 5x5 Grid Connections ---
  for (int r = 3; r <= 7; r++) {
    for (int c = 0; c <= 4; c++) {
      // Connect horizontally
      if (c < 4) connect(c.toDouble(), r.toDouble(), (c + 1).toDouble(), r.toDouble());
      // Connect vertically
      if (r < 7) connect(c.toDouble(), r.toDouble(), c.toDouble(), (r + 1).toDouble());
      // Connect diagonally (like an 'X' in each square)
      if (c < 4 && r < 7) {
        connect(c.toDouble(), r.toDouble(), (c + 1).toDouble(), (r + 1).toDouble());
        connect((c + 1).toDouble(), r.toDouble(), c.toDouble(), (r + 1).toDouble());
      }
    }
  }

  // --- Top Extension Connections ---
  // Internal connections
  connect(2.0, 0.0, 1.5, 1.0); connect(2.0, 0.0, 2.5, 1.0);
  connect(1.5, 1.0, 1.0, 2.0); connect(1.5, 1.0, 2.0, 2.0);
  connect(2.5, 1.0, 2.0, 2.0); connect(2.5, 1.0, 3.0, 2.0);
  connect(1.0, 2.0, 2.0, 2.0); connect(2.0, 2.0, 3.0, 2.0);
  // Connections to the main grid
  connect(1.0, 2.0, 1.0, 3.0);
  connect(2.0, 2.0, 1.0, 3.0); connect(2.0, 2.0, 2.0, 3.0); connect(2.0, 2.0, 3.0, 3.0);
  connect(3.0, 2.0, 3.0, 3.0);

  // --- Bottom Extension Connections ---
  // Internal connections
  connect(2.0, 10.0, 1.5, 9.0); connect(2.0, 10.0, 2.5, 9.0);
  connect(1.5, 9.0, 1.0, 8.0); connect(1.5, 9.0, 2.0, 8.0);
  connect(2.5, 9.0, 2.0, 8.0); connect(2.5, 9.0, 3.0, 8.0);
  connect(1.0, 8.0, 2.0, 8.0); connect(2.0, 8.0, 3.0, 8.0);
  // Connections to the main grid
  connect(1.0, 8.0, 1.0, 7.0);
  connect(2.0, 8.0, 1.0, 7.0); connect(2.0, 8.0, 2.0, 7.0); connect(2.0, 8.0, 3.0, 7.0);
  connect(3.0, 8.0, 3.0, 7.0);

  // Remove duplicates from neighbor lists and sort them
  for (var node in nodes) {
    node.neighbors.sort();
  }

  return nodes.map((n) => n.toMap()).toList();
}