import 'dart:io';
import 'dart:math';

void main() {
  print('Добро пожаловать в Морской бой!');
  
  bool playAgain = true;
  while (playAgain) {
    SeaBattleGame game = SeaBattleGame();
    game.startGame();
    
    stdout.write('\nХотите сыграть еще раз? (y/n): ');
    String? input = readInput();
    playAgain = input == 'y';
  }
  
  print('\nСпасибо за игру! До свидания!');
}

String readInput() {
  String? input = stdin.readLineSync();
  return input?.trim().toLowerCase() ?? '';
}

// Модель корабля
class Ship {
  final String name;
  final int size;
  final String symbol;
  List<Point<int>> positions;
  List<bool> hits;
  bool isSunk;

  Ship(this.name, this.size, this.symbol) 
      : positions = [],
        hits = List.filled(size, false),
        isSunk = false;

  void addPosition(Point<int> position) {
    positions.add(position);
  }

  void hit(Point<int> position) {
    int index = positions.indexOf(position);
    if (index != -1 && !hits[index]) {
      hits[index] = true;
      isSunk = hits.every((hit) => hit);
    }
  }

  bool contains(Point<int> position) {
    return positions.contains(position);
  }
}

// Игровое поле
class GameBoard {
  final int size;
  late List<List<String>> _board;
  List<Ship> ships;
  List<Point<int>> shots;

  GameBoard(this.size) 
      : ships = [],
        shots = [] {
    _board = List.generate(size, (_) => List.filled(size, '~'));
  }

  void printBoard({bool showShips = true}) {
    print('\n   ${List.generate(size, (i) => String.fromCharCode(65 + i)).join('  ')}');
    for (int i = 0; i < size; i++) {
      String row = '${(i + 1).toString().padLeft(2)} ';
      for (int j = 0; j < size; j++) {
        String cell = _board[i][j];
        if (!showShips && cell != 'X' && cell != 'O' && cell != '~') {
          cell = '~';
        }
        row += ' $cell ';
      }
      print(row);
    }
  }

  bool placeShip(Ship ship, Point<int> start, bool isHorizontal) {
    List<Point<int>> newPositions = [];
    
    for (int i = 0; i < ship.size; i++) {
      Point<int> pos;
      if (isHorizontal) {
        pos = Point(start.x, start.y + i);
    } else {
        pos = Point(start.x + i, start.y);
      }
      
      if (pos.x < 0 || pos.x >= size || pos.y < 0 || pos.y >= size) {
        return false;
      }
      
      if (_board[pos.x][pos.y] != '~') {
        return false;
      }
      
      newPositions.add(pos);
    }
    
    for (Point<int> pos in newPositions) {
      _board[pos.x][pos.y] = ship.symbol;
      ship.addPosition(pos);
    }
    
    ships.add(ship);
    return true;
  }

  String? shoot(Point<int> position) {
    if (position.x < 0 || position.x >= size || position.y < 0 || position.y >= size) {
      return null;
    }
    
    if (shots.contains(position)) {
      return 'already_shot';
    }
    
    shots.add(position);
    
    for (Ship ship in ships) {
      if (ship.contains(position)) {
        ship.hit(position);
        _board[position.x][position.y] = 'X';
        return ship.isSunk ? 'sunk' : 'hit';
      }
    }
    
    _board[position.x][position.y] = 'O';
    return 'miss';
  }

  bool allShipsSunk() {
    return ships.every((ship) => ship.isSunk);
  }

  List<Ship> getShips() {
    return List.from(ships);
  }
}

// Игрок
class Player {
  final String name;
  final GameBoard board;
  final bool isBot;

  Player(this.name, this.board, {this.isBot = false});

  void placeShips(List<Ship> ships) {
    if (isBot) {
      _placeShipsBot(ships);
    } else {
      _placeShipsHuman(ships);
    }
  }

  void _placeShipsBot(List<Ship> ships) {
    Random random = Random();
    
    for (Ship ship in ships) {
      bool placed = false;
      int attempts = 0;
      
      while (!placed && attempts < 100) {
        Point<int> start = Point(
          random.nextInt(board.size - ship.size + 1),
          random.nextInt(board.size - ship.size + 1)
        );
        bool isHorizontal = random.nextBool();
        
        if (board.placeShip(ship, start, isHorizontal)) {
          placed = true;
        }
        attempts++;
      }
    }
  }

  void _placeShipsHuman(List<Ship> ships) {
    print('\n$name, разместите ваши корабли:');
    
    for (Ship ship in ships) {
      bool placed = false;
      
      while (!placed) {
        board.printBoard(showShips: true);
        print('\nРазмещение корабля: ${ship.name} (размер: ${ship.size})');
        print('Введите координаты (например: A1) и направление (H - горизонтально, V - вертикально)');
        print('Формат: A1 H');
        
        stdout.write('Ваш выбор: ');
        String input = readInput().toUpperCase();
        
        // Разбираем ввод пользователя
        List<String> parts = input.split(' ');
        String coords = parts[0];
        String direction = parts.length > 1 ? parts[1] : 'H';
        
        if (coords.length >= 2) {
          try {
            // Извлекаем букву столбца
            int col = coords[0].codeUnitAt(0) - 65;
            
            // Извлекаем номер строки (может быть многозначным)
            String rowStr = coords.substring(1);
            int row = int.parse(rowStr) - 1;
            
            Point<int> start = Point(row, col);
            bool isHorizontal = direction == 'H';
            
            if (board.placeShip(ship, start, isHorizontal)) {
              placed = true;
              print('Корабль размещен!');
            } else {
              print('Нельзя разместить корабль в этом месте!');
            }
          } catch (e) {
            print('Неверный формат ввода! Используйте формат: A1 H');
          }
        } else {
          print('Неверный формат ввода! Используйте формат: A1 H');
        }
      }
    }
  }

  Point<int>? makeMove() {
    if (isBot) {
      return _makeMoveBot();
    } else {
      return _makeMoveHuman();
    }
  }

  Point<int>? _makeMoveBot() {
    Random random = Random();
    List<Point<int>> availableShots = [];
    
    for (int i = 0; i < board.size; i++) {
      for (int j = 0; j < board.size; j++) {
        Point<int> pos = Point(i, j);
        if (!board.shots.contains(pos)) {
          availableShots.add(pos);
        }
      }
    }
    
    if (availableShots.isNotEmpty) {
      return availableShots[random.nextInt(availableShots.length)];
    }
    
    return null;
  }

  Point<int>? _makeMoveHuman() {
    while (true) {
      stdout.write('$name, введите координаты для выстрела (например: A1): ');
      String input = readInput().toUpperCase();
      
      if (input.length >= 2) {
        try {
          int col = input[0].codeUnitAt(0) - 65;
          String rowStr = input.substring(1);
          int row = int.parse(rowStr) - 1;
          
          if (row >= 0 && row < board.size && col >= 0 && col < board.size) {
            return Point(row, col);
          } else {
            print('Координаты вне поля!');
          }
        } catch (e) {
          print('Неверный формат ввода! Используйте формат: A1');
        }
      } else {
        print('Неверный формат ввода! Используйте формат: A1');
      }
    }
  }
}

// Основная игра
class SeaBattleGame {
  late int size;
  late List<Ship> ships;
  late Player player1;
  late Player player2;
  late GameBoard board1;
  late GameBoard board2;
  bool isPlayer1Turn = true;
  bool _gameMode = false;

  void startGame() {
    _selectGameMode();
    _selectBoardSize();
    _createShips();
    _setupPlayers();
    _placeShips();
    _playGame();
  }

  void _selectGameMode() {
    print('\n' + '=' * 50);
    print('Выберите режим игры:');
    print('1 - Игра против друга');
    print('2 - Игра против бота');
    stdout.write('Ваш выбор (1/2): ');
    
    int gameMode;
    try {
      String input = readInput();
      gameMode = int.parse(input.isEmpty ? '1' : input);
      if (gameMode < 1 || gameMode > 2) gameMode = 1;
    } catch (e) {
      gameMode = 1;
    }
    
    _gameMode = gameMode == 2;
  }

  void _selectBoardSize() {
    print('\n' + '=' * 50);
    print('Выберите размер поля:');
    print('1 - 10x10 (стандартное)');
    print('2 - 14x14 (большое)');
    print('3 - 16x16 (очень большое)');
    stdout.write('Ваш выбор (1/2/3): ');
    
    int sizeChoice;
    try {
      String input = readInput();
      sizeChoice = int.parse(input.isEmpty ? '1' : input);
      if (sizeChoice < 1 || sizeChoice > 3) sizeChoice = 1;
    } catch (e) {
      sizeChoice = 1;
    }
    
    switch (sizeChoice) {
      case 1:
        size = 10;
        break;
      case 2:
        size = 14;
        break;
      case 3:
        size = 16;
          break;
      default:
        size = 10;
    }
  }

  void _createShips() {
    ships = [];
    
    if (size == 10) {
      ships.addAll([
        Ship('Авианосец', 4, 'A'),
        Ship('Линкор', 3, 'L'),
        Ship('Крейсер', 2, 'C'),
        Ship('Эсминец', 1, 'E'),
      ]);
    } else if (size == 14) {
      ships.addAll([
        Ship('Авианосец', 5, 'A'),
        Ship('Линкор', 4, 'L'),
        Ship('Крейсер', 3, 'C'),
        Ship('Эсминец', 2, 'E'),
        Ship('Катер', 1, 'K'),
      ]);
    } else if (size == 16) {
      ships.addAll([
        Ship('Авианосец', 6, 'A'),
        Ship('Линкор', 5, 'L'),
        Ship('Крейсер', 4, 'C'),
        Ship('Эсминец', 3, 'E'),
        Ship('Катер', 2, 'K'),
        Ship('Шлюпка', 1, 'S'),
      ]);
    }
  }

  void _setupPlayers() {
    board1 = GameBoard(size);
    board2 = GameBoard(size);
    
    if (_gameMode) {
      stdout.write('\nВведите ваше имя: ');
      String playerName = readInput();
      if (playerName.isEmpty) playerName = 'Игрок';
      
      player1 = Player(playerName, board1);
      player2 = Player('Бот', board2, isBot: true);
    } else {
      stdout.write('\nВведите имя первого игрока: ');
      String player1Name = readInput();
      if (player1Name.isEmpty) player1Name = 'Игрок 1';
      
      stdout.write('Введите имя второго игрока: ');
      String player2Name = readInput();
      if (player2Name.isEmpty) player2Name = 'Игрок 2';
      
      player1 = Player(player1Name, board1);
      player2 = Player(player2Name, board2);
    }
  }

  void _placeShips() {
    print('\n' + '=' * 50);
    print('РАЗМЕЩЕНИЕ КОРАБЛЕЙ');
    
    player1.placeShips(List.from(ships));
    
    if (!_gameMode) {
      clearScreen();
      print('Теперь ходит ${player2.name}');
      sleep(Duration(seconds: 2));
    }
    
    player2.placeShips(List.from(ships));
    
    if (!_gameMode) {
      clearScreen();
      print('Все корабли размещены! Игра начинается!');
      sleep(Duration(seconds: 2));
    }
  }

  void _playGame() {
    print('\n' + '=' * 50);
    print('ИГРА НАЧИНАЕТСЯ!');
    
    while (!board1.allShipsSunk() && !board2.allShipsSunk()) {
      if (isPlayer1Turn) {
        _playerTurn(player1, player2, board1, board2);
      } else {
        _playerTurn(player2, player1, board2, board1);
      }
      
      isPlayer1Turn = !isPlayer1Turn;
    }
    
    _endGame();
  }

  void _playerTurn(Player currentPlayer, Player opponent, GameBoard currentBoard, GameBoard opponentBoard) {
    clearScreen();
    
    if (!currentPlayer.isBot) {
      print('\nХод игрока: ${currentPlayer.name}');
      print('\nВаше поле:');
      currentBoard.printBoard(showShips: true);
      print('\nПоле противника:');
      opponentBoard.printBoard(showShips: false);
    } else {
      print('\nХод бота: ${currentPlayer.name}');
      sleep(Duration(seconds: 1));
    }
    
    Point<int>? shot = currentPlayer.makeMove();
    if (shot != null) {
      String? result = opponentBoard.shoot(shot);
      
      if (!currentPlayer.isBot) {
        print('\nРезультат выстрела:');
        switch (result) {
          case 'hit':
            print('Попадание!');
            break;
          case 'sunk':
            print('Корабль потоплен!');
            break;
          case 'miss':
            print('Промах!');
            break;
          case 'already_shot':
            print('Вы уже стреляли в эту клетку!');
            break;
        }
        
        print('\nНажмите Enter для продолжения...');
        readInput();
      }
    }
  }

  void _endGame() {
    clearScreen();
    
    if (board1.allShipsSunk()) {
      print('\n🎉 ${player2.name} победил! 🎉');
    } else {
      print('\n🎉 ${player1.name} победил! 🎉');
    }
    
    print('\nФинальное состояние полей:');
    print('\nПоле ${player1.name}:');
    board1.printBoard(showShips: true);
    print('\nПоле ${player2.name}:');
    board2.printBoard(showShips: true);
  }

  void clearScreen() {
    print('\x1B[2J\x1B[0;0H');
  }
}