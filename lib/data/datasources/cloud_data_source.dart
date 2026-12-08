import '../models/challenge.dart';
import '../models/leaderboard_entry.dart';
import '../models/match_record.dart';
import '../models/player_profile.dart';
import '../models/question_pack.dart';

// Cloud database operations used by the repositories. Tests can replace
// Firestore with a fake implementation.
abstract class CloudDataSource {
  // Players

  Future<bool> isNicknameFree(String nickname);
  // Creates the profile and reserves the nickname in one transaction.
  Future<void> createProfile(PlayerProfile profile);
  Future<PlayerProfile?> getProfile(String uid);
  Future<void> updateProfile(PlayerProfile profile);
  Future<String?> uidForNickname(String nickname);

  // Scores

  // Uploads a finished match once and updates the leaderboards.
  // Returns false when the match was already uploaded.
  Future<bool> uploadMatch(MatchUpload upload);
  Future<List<LeaderboardEntry>> leaderboard(String periodId, {int limit = 50});

  // Challenges
  Future<void> createChallenge(Challenge challenge);
  Stream<List<Challenge>> watchChallenges(String uid);
  Future<Challenge?> getChallenge(String id);
  Future<Map<String, ChallengeResult>> getChallengeResults(String challengeId);

  // Stores the result only if this player has no result yet.
  // Returns false when a completed attempt already exists.
  Future<bool> submitChallengeResult(
    String challengeId,
    ChallengeResult result,
  );

  // Question packs
  Future<void> publishPack(QuestionPack pack);
  Future<List<QuestionPack>> publishedPacks();
  Future<QuestionPack?> fetchPack(String id);
}
