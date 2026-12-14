import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BadmintonClubApp());
}

class BadmintonClubApp extends StatelessWidget {
  const BadmintonClubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Badminton Club Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF059669),
        scaffoldBackgroundColor: const Color(0xFFF1F5F9),
      ),
      home: const BadmintonHomePage(),
    );
  }
}

class Player {
  String id;
  String name;

  Player({required this.id, required this.name});

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  factory Player.fromJson(Map<String, dynamic> json) => Player(
        id: json['id'] as String,
        name: json['name'] as String,
      );
}

class MatchRecord {
  String id;
  String date;
  int completedAt;
  List<String> teamA;
  List<String> teamB;
  int scoreA;
  int scoreB;
  String winnerTeam;
  String loserTeam;
  int penaltyPerLoser;
  bool isUnder10;

  MatchRecord({
    required this.id,
    required this.date,
    required this.completedAt,
    required this.teamA,
    required this.teamB,
    required this.scoreA,
    required this.scoreB,
    required this.winnerTeam,
    required this.loserTeam,
    required this.penaltyPerLoser,
    required this.isUnder10,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'completedAt': completedAt,
        'teamA': teamA,
        'teamB': teamB,
        'scoreA': scoreA,
        'scoreB': scoreB,
        'winnerTeam': winnerTeam,
        'loserTeam': loserTeam,
        'penaltyPerLoser': penaltyPerLoser,
        'isUnder10': isUnder10,
      };

  factory MatchRecord.fromJson(Map<String, dynamic> json) => MatchRecord(
        id: json['id'] as String,
        date: json['date'] as String,
        completedAt: json['completedAt'] as int,
        teamA: List<String>.from(json['teamA'] as List),
        teamB: List<String>.from(json['teamB'] as List),
        scoreA: json['scoreA'] as int,
        scoreB: json['scoreB'] as int,
        winnerTeam: json['winnerTeam'] as String,
        loserTeam: json['loserTeam'] as String,
        penaltyPerLoser: json['penaltyPerLoser'] as int,
        isUnder10: json['isUnder10'] as bool,
      );
}

class PaymentItem {
  String id;
  String date;
  String playerId;
  int amount;
  String note;

  PaymentItem({
    required this.id,
    required this.date,
    required this.playerId,
    required this.amount,
    required this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'playerId': playerId,
        'amount': amount,
        'note': note,
      };

  factory PaymentItem.fromJson(Map<String, dynamic> json) => PaymentItem(
        id: json['id'] as String,
        date: json['date'] as String,
        playerId: json['playerId'] as String,
        amount: json['amount'] as int,
        note: (json['note'] ?? '') as String,
      );
}

class AbsentFineItem {
  String id;
  String date;
  String playerId;
  int amount;

  AbsentFineItem({
    required this.id,
    required this.date,
    required this.playerId,
    required this.amount,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'playerId': playerId,
        'amount': amount,
      };

  factory AbsentFineItem.fromJson(Map<String, dynamic> json) => AbsentFineItem(
        id: json['id'] as String,
        date: json['date'] as String,
        playerId: json['playerId'] as String,
        amount: json['amount'] as int,
      );
}

class PlayerStats {
  final int played;
  final int won;
  final int lost;
  final int absentDays;
  final int totalPenalty;
  final int paid;
  final int pending;

  const PlayerStats({
    required this.played,
    required this.won,
    required this.lost,
    required this.absentDays,
    required this.totalPenalty,
    required this.paid,
    required this.pending,
  });
}

class BadmintonHomePage extends StatefulWidget {
  const BadmintonHomePage({super.key});

  @override
  State<BadmintonHomePage> createState() => _BadmintonHomePageState();
}

class _BadmintonHomePageState extends State<BadmintonHomePage> {
  static const String _storageKey = 'badminton_club_flutter_v2';
  static const String _ownerPin = 'AKKI123';
  static const int _fiveMinutesMs = 5 * 60 * 1000;

  int _tabIndex = 0;
  bool _isOwner = true;
  String _clubName = 'Badminton Club Manager';
  int _absentPenaltyRate = 10;
  bool _deuceWinByTwo = true;

  List<Player> _players = [];
  List<MatchRecord> _matches = [];
  List<PaymentItem> _payments = [];
  List<AbsentFineItem> _absentFines = [];
  Map<String, Map<String, String>> _attendance = {};

  List<String>? _teamA;
  List<String>? _teamB;
  int _scoreA = 0;
  int _scoreB = 0;
  bool _matchStarted = false;

  final List<String> _selectedFour = [];
  String _attendanceDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
  String? _paymentPlayerId;
  final TextEditingController _paymentAmountCtrl = TextEditingController();
  final TextEditingController _paymentNoteCtrl = TextEditingController();
  final TextEditingController _newPlayerCtrl = TextEditingController();

  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _loadDefaultPlayers();
    _loadFromPrefs();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _tabIndex == 0 && _matches.isNotEmpty) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _paymentAmountCtrl.dispose();
    _paymentNoteCtrl.dispose();
    _newPlayerCtrl.dispose();
    super.dispose();
  }

  void _loadDefaultPlayers() {
    _players = List.generate(
      12,
      (i) => Player(id: 'p_${i + 1}', name: 'Player ${i + 1}'),
    );
    _paymentPlayerId = _players.first.id;
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return;

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      setState(() {
        _clubName = (map['clubName'] ?? 'Badminton Club Manager') as String;
        _absentPenaltyRate = (map['absentPenaltyRate'] ?? 10) as int;
        _isOwner = (map['isOwner'] ?? true) as bool;

        if (map['players'] != null) {
          _players = (map['players'] as List)
              .map((e) => Player.fromJson(e as Map<String, dynamic>))
              .toList();
        }
        if (map['matches'] != null) {
          _matches = (map['matches'] as List)
              .map((e) => MatchRecord.fromJson(e as Map<String, dynamic>))
              .toList();
        }
        if (map['payments'] != null) {
          _payments = (map['payments'] as List)
              .map((e) => PaymentItem.fromJson(e as Map<String, dynamic>))
              .toList();
        }
        if (map['absentFines'] != null) {
          _absentFines = (map['absentFines'] as List)
              .map((e) => AbsentFineItem.fromJson(e as Map<String, dynamic>))
              .toList();
        }
        if (map['attendance'] != null) {
          final rawAtt = map['attendance'] as Map<String, dynamic>;
          _attendance = rawAtt.map(
            (k, v) => MapEntry(k, Map<String, String>.from(v as Map)),
          );
        }
        if (_players.isNotEmpty &&
            !_players.any((p) => p.id == _paymentPlayerId)) {
          _paymentPlayerId = _players.first.id;
        }
      });
    } catch (_) {}
  }

  Future<void> _saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'clubName': _clubName,
      'absentPenaltyRate': _absentPenaltyRate,
      'isOwner': _isOwner,
      'players': _players.map((e) => e.toJson()).toList(),
      'matches': _matches.map((e) => e.toJson()).toList(),
      'payments': _payments.map((e) => e.toJson()).toList(),
      'absentFines': _absentFines.map((e) => e.toJson()).toList(),
      'attendance': _attendance,
    };
    await prefs.setString(_storageKey, jsonEncode(payload));
  }

  String _playerName(String id) {
    return _players
        .firstWhere((p) => p.id == id, orElse: () => Player(id: id, name: 'Unknown'))
        .name;
  }

  PlayerStats _statsFor(String playerId) {
    int played = 0;
    int won = 0;
    int lost = 0;
    int matchFine = 0;

    for (final m in _matches) {
      final inA = m.teamA.contains(playerId);
      final inB = m.teamB.contains(playerId);
      if (!inA && !inB) continue;
      played++;
      final side = inA ? 'A' : 'B';
      if (m.winnerTeam == side) {
        won++;
      } else {
        lost++;
        matchFine += m.penaltyPerLoser;
      }
    }

    int absentDays = 0;
    _attendance.forEach((_, dayMap) {
      if (dayMap[playerId] == 'absent') absentDays++;
    });

    int absentFine = _absentFines
        .where((f) => f.playerId == playerId)
        .fold(0, (s, f) => s + f.amount);

    int paid = _payments
        .where((p) => p.playerId == playerId)
        .fold(0, (s, p) => s + p.amount);

    final totalPenalty = matchFine + absentFine;
    final pending = max(0, totalPenalty - paid);

    return PlayerStats(
      played: played,
      won: won,
      lost: lost,
      absentDays: absentDays,
      totalPenalty: totalPenalty,
      paid: paid,
      pending: pending,
    );
  }

  int get _totalDue =>
      _players.fold(0, (sum, p) => sum + _statsFor(p.id).pending);

  void _toast(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: error ? Colors.red.shade700 : const Color(0xFF0F172A),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _toggleFourPlayer(String id) {
    setState(() {
      if (_selectedFour.contains(id)) {
        _selectedFour.remove(id);
      } else {
        if (_selectedFour.length >= 4) {
          _toast('4 खिलाड़ी पहले से चुने गए हैं।', error: true);
          return;
        }
        _selectedFour.add(id);
      }
    });
  }

  void _autoPickFour() {
    if (_players.length < 4) return;
    final list = List<Player>.from(_players)..shuffle(Random());
    setState(() {
      _selectedFour
        ..clear()
        ..addAll(list.take(4).map((p) => p.id));
    });
    _toast('4 खिलाड़ी रैंडम चुने गए!');
  }

  void _shuffleTeams() {
    if (_selectedFour.length != 4) return;
    final ids = List<String>.from(_selectedFour)..shuffle(Random());
    setState(() {
      _teamA = [ids[0], ids[1]];
      _teamB = [ids[2], ids[3]];
      _scoreA = 0;
      _scoreB = 0;
      _matchStarted = false;
    });
    _toast('टीम शफल हो गई! मैच शुरू करें।');
  }

  void _reshuffleTeams() {
    if (_teamA == null || _teamB == null) return;
    final ids = [..._teamA!, ..._teamB!]..shuffle(Random());
    setState(() {
      _teamA = [ids[0], ids[1]];
      _teamB = [ids[2], ids[3]];
      _scoreA = 0;
      _scoreB = 0;
    });
    _toast('टीम दोबारा शफल की गई!');
  }

  void _completeMatch() {
    if (_teamA == null || _teamB == null) return;
    if (_scoreA == _scoreB) {
      _toast('स्कोर बराबर नहीं हो सकता।', error: true);
      return;
    }
    final high = max(_scoreA, _scoreB);
    final low = min(_scoreA, _scoreB);

    if (high < 21) {
      _toast('मैच पूरा करने के लिए कम से कम 21 पॉइंट ज़रूरी हैं।', error: true);
      return;
    }
    if (_deuceWinByTwo && high < 30 && (high - low) < 2) {
      _toast('Deuce (20-20) में 2 पॉइंट का अंतर ज़रूरी है।', error: true);
      return;
    }

    final winner = _scoreA > _scoreB ? 'A' : 'B';
    final loser = winner == 'A' ? 'B' : 'A';
    final under10 = low < 10;
    final penalty = under10 ? 20 : 10;

    final record = MatchRecord(
      id: 'm_${DateTime.now().millisecondsSinceEpoch}',
      date: DateFormat('yyyy-MM-dd').format(DateTime.now()),
      completedAt: DateTime.now().millisecondsSinceEpoch,
      teamA: List.from(_teamA!),
      teamB: List.from(_teamB!),
      scoreA: _scoreA,
      scoreB: _scoreB,
      winnerTeam: winner,
      loserTeam: loser,
      penaltyPerLoser: penalty,
      isUnder10: under10,
    );

    setState(() {
      _matches.insert(0, record);
      _teamA = null;
      _teamB = null;
      _scoreA = 0;
      _scoreB = 0;
      _matchStarted = false;
    });
    _saveToPrefs();
    _toast(
      under10
          ? 'Under-10 हार! हारने वाले प्रत्येक खिलाड़ी पर ₹20 पेनल्टी।'
          : 'मैच सेव! हारने वाले प्रत्येक खिलाड़ी पर ₹10 पेनल्टी।',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _matchTab(),
      _attendanceTab(),
      _paymentsTab(),
      _analyticsTab(),
      _playersTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF047857),
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const Text('🏸 ', style: TextStyle(fontSize: 22)),
            Expanded(
              child: Text(
                _clubName,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade300),
            ),
            child: Text(
              'Due: ₹$_totalDue',
              style: const TextStyle(
                color: Colors.amberAccent,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
      body: tabs[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.sports_tennis), label: 'Match'),
          NavigationDestination(icon: Icon(Icons.fact_check), label: 'Attend'),
          NavigationDestination(icon: Icon(Icons.currency_rupee), label: 'Pay Fine'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Analytics'),
          NavigationDestination(icon: Icon(Icons.people), label: 'Players'),
        ],
      ),
    );
  }

  Widget _matchTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (_teamA != null && _teamB != null) _liveScoreCard(),
        Card(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.grey.shade300),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Select 4 Players (${_selectedFour.length}/4)',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: _autoPickFour,
                          icon: const Icon(Icons.casino, size: 18),
                          label: const Text('Auto-Pick'),
                        ),
                        if (_selectedFour.isNotEmpty)
                          TextButton(
                            onPressed: () => setState(() => _selectedFour.clear()),
                            child: const Text('Clear'),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 2.5,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: _players.length,
                  itemBuilder: (_, i) {
                    final p = _players[i];
                    final picked = _selectedFour.contains(p.id);
                    final st = _statsFor(p.id);
                    return InkWell(
                      onTap: () => _toggleFourPlayer(p.id),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: picked ? const Color(0xFF059669) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: picked ? const Color(0xFF047857) : Colors.grey.shade300,
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: picked ? Colors.white : Colors.black87,
                              ),
                            ),
                            Text(
                              'Due: ₹${st.pending} • L: ${st.lost}',
                              style: TextStyle(
                                fontSize: 11,
                                color: picked ? Colors.white70 : Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _selectedFour.length == 4 ? _shuffleTeams : null,
                    icon: const Icon(Icons.shuffle),
                    label: Text(
                      _selectedFour.length == 4
                          ? 'Shuffle 4 Players into 2v2 Teams'
                          : 'Select ${4 - _selectedFour.length} More Player(s)',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Recent Matches (${_matches.length})',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const SizedBox(height: 8),
        if (_matches.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('अभी तक कोई मैच नहीं खेला गया है।')),
            ),
          )
        else
          ..._matches.map(_recentMatchCard),
      ],
    );
  }

  Widget _liveScoreCard() {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFF10B981), width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'LIVE DOUBLES (21 PTS)',
                  style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF047857)),
                ),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: _reshuffleTeams,
                      icon: const Icon(Icons.shuffle, size: 16),
                      label: const Text('Re-Shuffle'),
                    ),
                    IconButton(
                      onPressed: () => setState(() {
                        _teamA = null;
                        _teamB = null;
                      }),
                      icon: const Icon(Icons.close, color: Colors.red),
                    ),
                  ],
                ),
              ],
            ),
            if (!_matchStarted)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'टीम तैयार है! मैच शुरू करें:',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => setState(() => _matchStarted = true),
                      child: const Text('▶️ Start'),
                    ),
                  ],
                ),
              ),
            _teamBox(
              label: 'TEAM A',
              names: _teamA!.map(_playerName).join(' & '),
              score: _scoreA,
              color: Colors.blue.shade700,
              onDec: () => setState(() => _scoreA = max(0, _scoreA - 1)),
              onInc: () => setState(() {
                _matchStarted = true;
                _scoreA = min(30, _scoreA + 1);
              }),
              onWin21: () => setState(() {
                _matchStarted = true;
                _scoreA = 21;
                if (_scoreB >= 20) _scoreB = 19;
              }),
            ),
            const SizedBox(height: 10),
            _teamBox(
              label: 'TEAM B',
              names: _teamB!.map(_playerName).join(' & '),
              score: _scoreB,
              color: Colors.purple.shade700,
              onDec: () => setState(() => _scoreB = max(0, _scoreB - 1)),
              onInc: () => setState(() {
                _matchStarted = true;
                _scoreB = min(30, _scoreB + 1);
              }),
              onWin21: () => setState(() {
                _matchStarted = true;
                _scoreB = 21;
                if (_scoreA >= 20) _scoreA = 19;
              }),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Win-by-2 at Deuce (20-20, Max 30)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              value: _deuceWinByTwo,
              onChanged: (v) => setState(() => _deuceWinByTwo = v),
            ),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _completeMatch,
                child: const Text(
                  '✅ Complete Match & Apply Penalty',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _teamBox({
    required String label,
    required String names,
    required int score,
    required Color color,
    required VoidCallback onDec,
    required VoidCallback onInc,
    required VoidCallback onWin21,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: color)),
              InkWell(
                onTap: onWin21,
                child: Text('🏆 Set 21 Winner', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
              ),
            ],
          ),
          Text(names, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton.filledTonal(onPressed: onDec, icon: const Icon(Icons.remove)),
              Text('$score', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: color)),
              IconButton.filled(onPressed: onInc, icon: const Icon(Icons.add)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _recentMatchCard(MatchRecord m) {
    final rem = max(0, _fiveMinutesMs - (DateTime.now().millisecondsSinceEpoch - m.completedAt));
    final editable = rem > 0;
    final mm = (rem ~/ 60000).toString().padLeft(2, '0');
    final ss = ((rem % 60000) ~/ 1000).toString().padLeft(2, '0');

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(m.date, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: m.isUnder10 ? Colors.red.shade100 : Colors.amber.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        m.isUnder10 ? 'Under-10: ₹20/player' : 'Loss: ₹10/player',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: m.isUnder10 ? Colors.red.shade900 : Colors.amber.shade900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      editable ? '⏱ $mm:$ss' : '🔒 Locked',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: editable ? Colors.green.shade700 : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${m.winnerTeam == 'A' ? '🏆 ' : ''}${m.teamA.map(_playerName).join(' & ')}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '${m.winnerTeam == 'B' ? '🏆 ' : ''}${m.teamB.map(_playerName).join(' & ')}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${m.scoreA} – ${m.scoreB}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
              ],
            ),
            if (editable)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    setState(() => _matches.removeWhere((x) => x.id == m.id));
                    _saveToPrefs();
                    _toast('मैच हटाया गया।');
                  },
                  icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                  label: const Text('Delete', style: TextStyle(color: Colors.red)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _attendanceTab() {
    final dayMap = _attendance[_attendanceDate] ?? {};

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Daily Attendance', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.parse(_attendanceDate),
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setState(() => _attendanceDate = DateFormat('yyyy-MM-dd').format(picked));
                        }
                      },
                      icon: const Icon(Icons.calendar_today, size: 16),
                      label: Text(_attendanceDate),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Absent Fine: ₹$_absentPenaltyRate'),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _attendance[_attendanceDate] = {for (final p in _players) p.id: 'present'};
                            });
                            _saveToPrefs();
                          },
                          child: const Text('All Present'),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _attendance[_attendanceDate] = {for (final p in _players) p.id: 'absent'};
                            });
                            _saveToPrefs();
                          },
                          child: const Text('All Absent'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        ..._players.map((p) {
          final st = dayMap[p.id];
          final fined = _absentFines.any((f) => f.date == _attendanceDate && f.playerId == p.id);
          return Card(
            color: Colors.white,
            child: ListTile(
              title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: fined ? const Text('Absent Fine Applied', style: TextStyle(color: Colors.red, fontSize: 11)) : null,
              trailing: Wrap(
                spacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('Present'),
                    selected: st == 'present',
                    selectedColor: Colors.green.shade200,
                    onSelected: (_) {
                      setState(() {
                        _attendance.putIfAbsent(_attendanceDate, () => {});
                        _attendance[_attendanceDate]![p.id] = 'present';
                      });
                      _saveToPrefs();
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Absent'),
                    selected: st == 'absent',
                    selectedColor: Colors.red.shade200,
                    onSelected: (_) {
                      setState(() {
                        _attendance.putIfAbsent(_attendanceDate, () => {});
                        _attendance[_attendanceDate]![p.id] = 'absent';
                      });
                      _saveToPrefs();
                    },
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 12),
        SizedBox(
          height: 48,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () {
              final absentees = _players.where((p) => dayMap[p.id] == 'absent').map((p) => p.id);
              int added = 0;
              for (final pid in absentees) {
                final exists = _absentFines.any((f) => f.date == _attendanceDate && f.playerId == pid);
                if (!exists && _absentPenaltyRate > 0) {
                  _absentFines.add(
                    AbsentFineItem(
                      id: 'af_${DateTime.now().millisecondsSinceEpoch}_$pid',
                      date: _attendanceDate,
                      playerId: pid,
                      amount: _absentPenaltyRate,
                    ),
                  );
                  added++;
                }
              }
              setState(() {});
              _saveToPrefs();
              _toast(
                added > 0
                    ? '$added अनुपस्थित खिलाड़ियों पर ₹$_absentPenaltyRate फ़ाइन लगाया गया।'
                    : 'कोई नया एब्सेंट फ़ाइन नहीं जोड़ा गया।',
              );
            },
            icon: const Icon(Icons.warning_amber_rounded),
            label: const Text('Apply Absent Fines'),
          ),
        ),
      ],
    );
  }

  Widget _paymentsTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Record Penalty Payment (₹)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey(_paymentPlayerId),
                  initialValue: _paymentPlayerId,
                  decoration: const InputDecoration(labelText: 'Select Player', border: OutlineInputBorder()),
                  items: _players.map((p) {
                    final st = _statsFor(p.id);
                    return DropdownMenuItem(value: p.id, child: Text('${p.name} (Pending: ₹${st.pending})'));
                  }).toList(),
                  onChanged: (v) => setState(() => _paymentPlayerId = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _paymentAmountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Amount Paid (₹)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _paymentNoteCtrl,
                  decoration: const InputDecoration(labelText: 'Note (UPI / Cash)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    onPressed: () {
                      final amt = int.tryParse(_paymentAmountCtrl.text.trim()) ?? 0;
                      if (_paymentPlayerId == null || amt <= 0) {
                        _toast('सही राशि दर्ज करें।', error: true);
                        return;
                      }
                      setState(() {
                        _payments.insert(
                          0,
                          PaymentItem(
                            id: 'pay_${DateTime.now().millisecondsSinceEpoch}',
                            date: DateFormat('yyyy-MM-dd').format(DateTime.now()),
                            playerId: _paymentPlayerId!,
                            amount: amt,
                            note: _paymentNoteCtrl.text.trim(),
                          ),
                        );
                        _paymentAmountCtrl.clear();
                        _paymentNoteCtrl.clear();
                      });
                      _saveToPrefs();
                      _toast('₹$amt पेमेंट सेव हो गया!');
                    },
                    child: const Text('✅ Save Payment'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text('Payment History', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        ..._payments.map(
          (pay) => Card(
            color: Colors.white,
            child: ListTile(
              title: Text(_playerName(pay.playerId), style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${pay.date}${pay.note.isNotEmpty ? ' • ${pay.note}' : ''}'),
              trailing: Text(
                '+ ₹${pay.amount}',
                style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.green, fontSize: 15),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _analyticsTab() {
    final entries = _players.map((p) => MapEntry(p, _statsFor(p.id))).toList()
      ..sort((a, b) => b.value.pending.compareTo(a.value.pending));

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Penalty Leaderboard', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            FilledButton.icon(
              onPressed: () {
                final lines = [
                  '🏸 *$_clubName - Penalty Report*',
                  '📅 Date: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
                  'Total Matches: ${_matches.length}',
                  '--------------------------',
                ];
                for (int i = 0; i < _players.length; i++) {
                  final p = _players[i];
                  final st = _statsFor(p.id);
                  lines.add(
                    '${i + 1}. *${p.name}*: Lost ${st.lost} | Absent ${st.absentDays}d | Fine ₹${st.totalPenalty} | Paid ₹${st.paid} | *Pending ₹${st.pending}*',
                  );
                }
                Share.share(lines.join('\n'));
              },
              icon: const Icon(Icons.share, size: 16),
              label: const Text('WhatsApp Share'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Card(
          color: Colors.white,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Player')),
                DataColumn(label: Text('Played')),
                DataColumn(label: Text('Lost')),
                DataColumn(label: Text('Absent')),
                DataColumn(label: Text('Fine (₹)')),
                DataColumn(label: Text('Paid (₹)')),
                DataColumn(label: Text('Pending (₹)')),
              ],
              rows: entries.map((e) {
                final p = e.key;
                final st = e.value;
                return DataRow(
                  cells: [
                    DataCell(Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text('${st.played}')),
                    DataCell(Text('${st.lost}', style: const TextStyle(color: Colors.red))),
                    DataCell(Text('${st.absentDays}')),
                    DataCell(Text('₹${st.totalPenalty}')),
                    DataCell(Text('₹${st.paid}', style: const TextStyle(color: Colors.green))),
                    DataCell(
                      Text(
                        '₹${st.pending}',
                        style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.deepOrange),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _playersTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _newPlayerCtrl,
                    decoration: const InputDecoration(
                      hintText: 'नया खिलाड़ी जोड़ें...',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    final name = _newPlayerCtrl.text.trim();
                    if (name.isEmpty) return;
                    setState(() {
                      _players.add(Player(id: 'p_${DateTime.now().millisecondsSinceEpoch}', name: name));
                      _newPlayerCtrl.clear();
                    });
                    _saveToPrefs();
                    _toast('$name जोड़ा गया!');
                  },
                  child: const Text('+ Add'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        ..._players.asMap().entries.map((entry) {
          final idx = entry.key;
          final p = entry.value;
          return Card(
            color: Colors.white,
            child: ListTile(
              leading: CircleAvatar(child: Text('${idx + 1}')),
              title: TextFormField(
                initialValue: p.name,
                decoration: const InputDecoration(border: InputBorder.none),
                style: const TextStyle(fontWeight: FontWeight.bold),
                onFieldSubmitted: (v) {
                  if (v.trim().isNotEmpty) {
                    setState(() => p.name = v.trim());
                    _saveToPrefs();
                    _toast('नाम अपडेट हुआ।');
                  }
                },
              ),
              trailing: _players.length > 4
                  ? IconButton(
                      icon: const Icon(Icons.close, color: Colors.red),
                      onPressed: () {
                        setState(() {
                          _selectedFour.remove(p.id);
                          _players.removeAt(idx);
                        });
                        _saveToPrefs();
                      },
                    )
                  : null,
            ),
          );
        }),
        const SizedBox(height: 16),
        if (_isOwner)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () {
              setState(() {
                _loadDefaultPlayers();
                _matches.clear();
                _payments.clear();
                _absentFines.clear();
                _attendance.clear();
                _selectedFour.clear();
                _teamA = null;
                _teamB = null;
              });
              _saveToPrefs();
              _toast('सारा डेटा रीसेट हो गया।');
            },
            icon: const Icon(Icons.delete_forever),
            label: const Text('Reset All Club Data (Owner Only)'),
          ),
        Center(
          child: TextButton(
            onPressed: () {
              if (_isOwner) {
                _toast('👑 Owner Mode पहले से सक्रिय है।');
                return;
              }
              final ctrl = TextEditingController();
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Owner PIN (AKKI123)'),
                  content: TextField(controller: ctrl, obscureText: true),
                  actions: [
                    TextButton(
                      onPressed: () {
                        if (ctrl.text.trim().toUpperCase() == _ownerPin) {
                          setState(() => _isOwner = true);
                          _saveToPrefs();
                          Navigator.pop(context);
                          _toast('👑 Owner Mode अनलॉक हो गया!');
                        } else {
                          _toast('गलत PIN', error: true);
                        }
                      },
                      child: const Text('Unlock'),
                    ),
                  ],
                ),
              );
            },
            child: Text(_isOwner ? '👑 Owner Mode Active' : '👥 Member Mode (Tap for Owner PIN)'),
          ),
        ),
      ],
    );
  }
}
