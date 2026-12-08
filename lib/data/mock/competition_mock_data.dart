import '../models/challenge.dart';
import '../models/leaderboard_entry.dart';

/// Sample competition data for the Milestone 1 screens.
/// Milestone 2 replaces these lists with Firestore reads and writes.
class MockCompetitionData {
  MockCompetitionData._();

  /// The current player (matches the id used by SettingsRepository for now).
  static const String currentPlayerId = 'guest';

  static const List<LeaderboardEntry> globalEntries = [
    LeaderboardEntry(
      playerId: 'p01',
      nickname: 'Nour',
      points: 4820,
      accuracy: 91,
      gamesPlayed: 64,
    ),
    LeaderboardEntry(
      playerId: 'p02',
      nickname: 'Karim',
      points: 4415,
      accuracy: 88,
      gamesPlayed: 59,
    ),
    LeaderboardEntry(
      playerId: 'p03',
      nickname: 'Habiba',
      points: 4190,
      accuracy: 86,
      gamesPlayed: 61,
    ),
    LeaderboardEntry(
      playerId: 'p04',
      nickname: 'Omar',
      points: 3760,
      accuracy: 82,
      gamesPlayed: 52,
    ),
    LeaderboardEntry(
      playerId: 'p05',
      nickname: 'Lina',
      points: 3340,
      accuracy: 79,
      gamesPlayed: 47,
    ),
    LeaderboardEntry(
      playerId: 'p06',
      nickname: 'Youssef',
      points: 2985,
      accuracy: 77,
      gamesPlayed: 43,
    ),
    LeaderboardEntry(
      playerId: 'p07',
      nickname: 'Mariam',
      points: 2610,
      accuracy: 74,
      gamesPlayed: 38,
    ),
    LeaderboardEntry(
      playerId: currentPlayerId,
      nickname: 'You',
      points: 2240,
      accuracy: 70,
      gamesPlayed: 31,
    ),
    LeaderboardEntry(
      playerId: 'p08',
      nickname: 'Ali',
      points: 1900,
      accuracy: 68,
      gamesPlayed: 29,
    ),
    LeaderboardEntry(
      playerId: 'p09',
      nickname: 'Salma',
      points: 1475,
      accuracy: 63,
      gamesPlayed: 22,
    ),
  ];

  static const List<LeaderboardEntry> weeklyEntries = [
    LeaderboardEntry(
      playerId: 'p05',
      nickname: 'Lina',
      points: 980,
      accuracy: 85,
      gamesPlayed: 9,
    ),
    LeaderboardEntry(
      playerId: currentPlayerId,
      nickname: 'You',
      points: 915,
      accuracy: 80,
      gamesPlayed: 8,
    ),
    LeaderboardEntry(
      playerId: 'p01',
      nickname: 'Nour',
      points: 860,
      accuracy: 83,
      gamesPlayed: 7,
    ),
    LeaderboardEntry(
      playerId: 'p07',
      nickname: 'Mariam',
      points: 540,
      accuracy: 72,
      gamesPlayed: 5,
    ),
    LeaderboardEntry(
      playerId: 'p09',
      nickname: 'Salma',
      points: 310,
      accuracy: 66,
      gamesPlayed: 4,
    ),
  ];

  static const List<ChallengeQuestion> _historyQuestions = [
    ChallengeQuestion(
      text: 'In which year did World War II end?',
      correctAnswer: '1945',
      myCorrect: true,
      opponentCorrect: true,
      myTimeMs: 4200,
      opponentTimeMs: 3100,
    ),
    ChallengeQuestion(
      text: 'Who was the first emperor of Rome?',
      correctAnswer: 'Augustus',
      myCorrect: true,
      opponentCorrect: false,
      myTimeMs: 3900,
      opponentTimeMs: 5200,
    ),
    ChallengeQuestion(
      text: 'Which ancient wonder stood in Alexandria?',
      correctAnswer: 'The Lighthouse',
      myCorrect: true,
      opponentCorrect: true,
      myTimeMs: 4600,
      opponentTimeMs: 3300,
    ),
    ChallengeQuestion(
      text: 'In which year was the Magna Carta signed?',
      correctAnswer: '1215',
      myCorrect: false,
      opponentCorrect: true,
      myTimeMs: 6000,
      opponentTimeMs: 2900,
    ),
    ChallengeQuestion(
      text: 'Which empire built Machu Picchu?',
      correctAnswer: 'Inca',
      myCorrect: true,
      opponentCorrect: false,
      myTimeMs: 2700,
      opponentTimeMs: 4400,
    ),
  ];

  static const List<ChallengeQuestion> _geographyQuestions = [
    ChallengeQuestion(
      text: 'What is the capital of Australia?',
      correctAnswer: 'Canberra',
      myCorrect: true,
      opponentCorrect: false,
      myTimeMs: 4100,
      opponentTimeMs: 6100,
    ),
    ChallengeQuestion(
      text: 'Which river is the longest in Africa?',
      correctAnswer: 'Nile',
      myCorrect: true,
      opponentCorrect: true,
      myTimeMs: 5200,
      opponentTimeMs: 4800,
    ),
    ChallengeQuestion(
      text: 'Mount Everest is part of which mountain range?',
      correctAnswer: 'Himalayas',
      myCorrect: true,
      opponentCorrect: true,
      myTimeMs: 3900,
      opponentTimeMs: 5500,
    ),
    ChallengeQuestion(
      text: 'Which country has the most natural lakes?',
      correctAnswer: 'Canada',
      myCorrect: false,
      opponentCorrect: true,
      myTimeMs: 7000,
      opponentTimeMs: 6200,
    ),
    ChallengeQuestion(
      text: 'Which is the deepest ocean?',
      correctAnswer: 'Pacific',
      myCorrect: true,
      opponentCorrect: false,
      myTimeMs: 4900,
      opponentTimeMs: 4700,
    ),
  ];

  static const List<Challenge> challenges = [
    // Received, not played yet.
    Challenge(
      id: 'c1',
      direction: ChallengeDirection.received,
      opponentName: 'Sara',
      category: 'Science',
      difficulty: 'medium',
      questionCount: 10,
      status: ChallengeStatus.pending,
    ),
    // Received and finished: I win on points (820 vs 640).
    Challenge(
      id: 'c2',
      direction: ChallengeDirection.received,
      opponentName: 'Omar',
      category: 'History',
      difficulty: 'easy',
      questionCount: 5,
      status: ChallengeStatus.completed,
      myScore: 820,
      opponentScore: 640,
      myTimeMs: 21400,
      opponentTimeMs: 18900,
      questions: _historyQuestions,
    ),
    // Sent, waiting for the friend to play.
    Challenge(
      id: 'c3',
      direction: ChallengeDirection.sent,
      opponentName: 'Youssef',
      category: 'Sports',
      difficulty: 'hard',
      questionCount: 10,
      status: ChallengeStatus.pending,
    ),
    // Sent and finished: equal points (780 each), so the faster time wins.
    Challenge(
      id: 'c4',
      direction: ChallengeDirection.sent,
      opponentName: 'Lina',
      category: 'Geography',
      difficulty: 'easy',
      questionCount: 5,
      status: ChallengeStatus.completed,
      myScore: 780,
      opponentScore: 780,
      myTimeMs: 25100,
      opponentTimeMs: 27300,
      questions: _geographyQuestions,
    ),
  ];
}
