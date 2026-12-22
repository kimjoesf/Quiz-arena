import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/errors/app_exception.dart';

import '../../domain/progression.dart';
import '../models/challenge.dart';
import '../models/leaderboard_entry.dart';
import '../models/match_record.dart';
import '../models/player_profile.dart';
import '../models/question.dart';
import '../models/question_pack.dart';
import 'cloud_data_source.dart';

// Cloud Firestore implementation.
// Collections: players, nicknames, matches, leaderboards/{period}/entries, challenges/{id}/results, questionPacks/{id}/questions.
class FirestoreDataSource implements CloudDataSource {
  FirestoreDataSource([FirebaseFirestore? firestore])
    : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  String _key(String nickname) => nickname.trim().toLowerCase();

  // ---- players ----

  @override
  Future<bool> isNicknameFree(String nickname) async =>
      !(await _db.doc('nicknames/${_key(nickname)}').get()).exists;

  @override
  Future<void> createProfile(PlayerProfile profile) =>
      _db.runTransaction((tx) async {
        final nameRef = _db.doc('nicknames/${_key(profile.nickname)}');
        if ((await tx.get(nameRef)).exists) {
          throw const AuthException('This nickname is already taken.');
        }
        tx.set(nameRef, {'uid': profile.id});
        tx.set(_db.doc('players/${profile.id}'), profile.toJson());
      });

  @override
  Future<PlayerProfile?> getProfile(String uid) async {
    final doc = await _db.doc('players/$uid').get();
    return doc.exists ? PlayerProfile.fromJson(uid, doc.data()!) : null;
  }

  // why not to use the old profile already in memory and update only the changed fields to avoid unnecessary firebase writes ?
  @override
  Future<void> updateProfile(PlayerProfile p) =>
      _db.doc('players/${p.id}').set({
        'xp': p.xp,
        'level': p.level,
        'currentStreak': p.currentStreak,
        'longestStreak': p.longestStreak,
      }, SetOptions(merge: true));

  @override
  Future<String?> uidForNickname(String nickname) async {
    final doc = await _db.doc('nicknames/${_key(nickname)}').get();
    return doc.data()?['uid'] as String?;
  }

  // ---- scores ----
  @override
  Future<bool> uploadMatch(MatchUpload upload) {
    final uid = upload.playerId;
    final total = upload.totalScore;
    final entry = {'nickname': upload.nickname, 'level': upload.level};
    final globalRef = _db.doc('leaderboards/global/entries/$uid');
    final weeklyRef = _db.doc(
      'leaderboards/${Progression.weekId(upload.createdAt)}/entries/$uid',
    );

    return _db.runTransaction((tx) async {
      final matchRef = _db.doc('matches/${upload.matchId}');
      if ((await tx.get(matchRef)).exists) return false;

      final globalDoc = await tx.get(globalRef);
      final weeklyDoc = await tx.get(weeklyRef);
      final globalData = globalDoc.data() ?? const <String, dynamic>{};
      final weeklyData = weeklyDoc.data() ?? const <String, dynamic>{};

      final globalScore = (globalData['score'] as num?)?.toInt() ?? 0;
      final globalGames = (globalData['gamesPlayed'] as num?)?.toInt() ?? 0;
      final globalCorrect = (globalData['totalCorrect'] as num?)?.toInt() ?? 0;
      final globalQuestions =
          (globalData['totalQuestions'] as num?)?.toInt() ?? 0;
      final nextGlobalCorrect = globalCorrect + upload.correctCount;
      final nextGlobalQuestions = globalQuestions + upload.questionCount;
      final globalAccuracy = nextGlobalQuestions == 0
          ? 0
          : (nextGlobalCorrect * 100 ~/ nextGlobalQuestions);

      final weeklyBest = (weeklyData['score'] as num?)?.toInt() ?? 0;
      final weeklyGames = (weeklyData['gamesPlayed'] as num?)?.toInt() ?? 0;
      final weeklyCorrect = (weeklyData['totalCorrect'] as num?)?.toInt() ?? 0;
      final weeklyQuestions =
          (weeklyData['totalQuestions'] as num?)?.toInt() ?? 0;
      final nextWeeklyCorrect = weeklyCorrect + upload.correctCount;
      final nextWeeklyQuestions = weeklyQuestions + upload.questionCount;
      final weeklyAccuracy = nextWeeklyQuestions == 0
          ? 0
          : (nextWeeklyCorrect * 100 ~/ nextWeeklyQuestions);

      tx.set(matchRef, upload.toJson());
      tx.set(globalRef, {
        ...entry,
        'score': globalScore + total,
        'gamesPlayed': globalGames + 1,
        'totalCorrect': nextGlobalCorrect,
        'totalQuestions': nextGlobalQuestions,
        'accuracy': globalAccuracy,
      });
      tx.set(weeklyRef, {
        ...entry,
        'score': max(weeklyBest, total),
        'gamesPlayed': weeklyGames + 1,
        'totalCorrect': nextWeeklyCorrect,
        'totalQuestions': nextWeeklyQuestions,
        'accuracy': weeklyAccuracy,
      });
      return true;
    });
  }

  @override
  Future<List<LeaderboardEntry>> leaderboard(
    String periodId, {
    int limit = 50,
  }) async {
    final snap = await _db
        .collection('leaderboards/$periodId/entries')
        .orderBy('score', descending: true)
        .limit(limit)
        .get();
    final entries = <LeaderboardEntry>[];

    for (final d in snap.docs) {
      entries.add(LeaderboardEntry.fromJson(d.id, d.data()));
    }
    return entries;
  }

  // ---- challenges ----

  @override
  Future<void> createChallenge(Challenge c) =>
      _db.doc('challenges/${c.id}').set(c.toJson());

  // the difference between Stream and Future is that Stream for multiple results and Future for single result .
  @override
  Stream<List<Challenge>> watchChallenges(String uid) => _db
      .collection('challenges')
      .where('participants', arrayContains: uid)
      .snapshots() // snapshots lets firebase send the updates automatically .
      .map((s) {
        final challenges = <Challenge>[];

        for (final d in s.docs) {
          challenges.add(Challenge.fromJson(d.id, d.data()));
        }

        final fallbackDate = DateTime(2000);
        challenges.sort(
          (a, b) => (b.createdAt ?? fallbackDate).compareTo(
            a.createdAt ?? fallbackDate,
          ),
        );

        return challenges;
      });

  @override
  Future<Challenge?> getChallenge(String id) async {
    final doc = await _db.doc('challenges/$id').get();
    return doc.exists ? Challenge.fromJson(id, doc.data()!) : null;
  }

  @override
  Future<void> updateChallengeStatus(
    String challengeId,
    ChallengeStatus status,
  ) => _db.doc('challenges/$challengeId').update({'status': status.name});

  // The result document id is the player id: one result per participant.
  @override
  Future<bool> submitChallengeResult(
    String challengeId,
    ChallengeResult result,
  ) => _db.runTransaction((tx) async {
    final challengeRef = _db.doc('challenges/$challengeId');
    final challengeSnap = await tx.get(challengeRef);
    if (!challengeSnap.exists) {
      throw const AppException('This challenge no longer exists.');
    }
    final ref = challengeRef.collection('results').doc(result.playerId);
    if ((await tx.get(ref)).exists) return false;
    tx.set(ref, result.toJson());
    tx.update(challengeRef, {
      'completedBy': FieldValue.arrayUnion([result.playerId]),
    });
    return true;
  });

  // since each player has a unique result document inside the challenge's results subcollection, here both is fetched .
  @override
  Future<Map<String, ChallengeResult>> getChallengeResults(
    String challengeId,
  ) async {
    final snap = await _db.collection('challenges/$challengeId/results').get();
    final results = <String, ChallengeResult>{};

    for (final d in snap.docs) {
      results[d.id] = ChallengeResult.fromJson(d.data());
    }
    return results;
  }

  // ---- question packs ----

  @override
  Future<void> publishPack(QuestionPack pack) async {
    final packRef = _db.doc('questionPacks/${pack.id}');
    final old = await packRef.collection('questions').get();
    final batch = _db.batch();
    for (final d in old.docs) {
      batch.delete(d.reference);
    }
    batch.set(packRef, pack.copyWith(status: 'published').toJson());
    for (var i = 0; i < pack.questions.length; i++) {
      final q = pack.questions[i];
      final data = q.toJson();
      data['orderIndex'] = i;
      batch.set(packRef.collection('questions').doc(q.id), data);
    }
    await batch.commit();
  }

  @override
  Future<List<QuestionPack>> publishedPacks() async {
    final snap = await _db
        .collection('questionPacks')
        .where('status', isEqualTo: 'published')
        .orderBy('updatedAt', descending: true)
        .limit(30)
        .get();
    List<QuestionPack> packs = [];

    for (final d in snap.docs) {
      QuestionPack pack = QuestionPack.fromJson(d.id, d.data());

      packs.add(pack);
    }

    return packs;
  }

  @override
  Future<QuestionPack?> fetchPack(String id) async {
    final doc = await _db
        .doc('questionPacks/$id')
        .get(); // retrive the parent document itself (the pack)
    if (!doc.exists) return null;
    var questions = await doc.reference
        .collection('questions')
        .orderBy('orderIndex')
        .get(); // retrive all the subcollection documents (the questions)
    final questionList = <Question>[];

    for (final q in questions.docs) {
      questionList.add(Question.fromJson(q.data()));
    }

    final pack = QuestionPack.fromJson(
      id,
      doc.data()!, // the parent document containing the pack data
      questions: questionList,
    );
    return pack;
  }
}
