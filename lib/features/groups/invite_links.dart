import 'package:cloud_functions/cloud_functions.dart';

/// Cloud Functions are deployed in this region (see functions/src/index.ts).
const String kFunctionsRegion = 'europe-west1';

/// HTTPS landing page (GitHub Pages, see docs/join.html) that bounces into the
/// app via the coupleplanner://join scheme (registered in the native manifests).
const String kInviteLinkBase = 'https://equirinya.github.io/together_planner/join.html';

String buildInviteLink(String groupId, String inviteId) => '$kInviteLinkBase?g=$groupId&i=$inviteId';

/// Extracts the group/invite ids from an incoming link, accepting both the
/// https landing URL and the coupleplanner://join scheme. Returns null if the
/// URI is not a (well-formed) invite link.
({String groupId, String inviteId})? parseInviteUri(Uri uri) {
  final g = uri.queryParameters['g'];
  final i = uri.queryParameters['i'];
  final looksLikeJoin = uri.host == 'join' || uri.pathSegments.contains('join') || uri.path.contains('join');
  if (looksLikeJoin && g != null && g.isNotEmpty && i != null && i.isNotEmpty) {
    return (groupId: g, inviteId: i);
  }
  return null;
}

/// HTTPS landing page (GitHub Pages, see docs/recipe.html) that bounces into the
/// app via the coupleplanner://recipe scheme, letting someone from another group
/// preview a single shared recipe and save it into their own recipes.
const String kRecipeLinkBase = 'https://equirinya.github.io/together_planner/recipe.html';

String buildRecipeShareLink(String groupId, String recipeId) => '$kRecipeLinkBase?g=$groupId&r=$recipeId';

/// Link to a single public recipe (`…?p=<publicId>`), letting anyone with the app
/// preview and save it into their own recipes.
String buildPublicRecipeShareLink(String publicId) => '$kRecipeLinkBase?p=$publicId';

/// Extracts the public-recipe id from a public-recipe share link, accepting both
/// the https landing URL and the coupleplanner://recipe scheme. Returns null if
/// the URI is not a (well-formed) public-recipe share link.
String? parsePublicRecipeShareUri(Uri uri) {
  final p = uri.queryParameters['p'];
  final looksLikeRecipe = uri.host == 'recipe' || uri.pathSegments.contains('recipe') || uri.path.contains('recipe');
  if (looksLikeRecipe && p != null && p.isNotEmpty) {
    return p;
  }
  return null;
}

/// Extracts the group/recipe ids from a single-recipe share link, accepting both
/// the https landing URL and the coupleplanner://recipe scheme. Returns null if
/// the URI is not a (well-formed) recipe share link.
({String groupId, String recipeId})? parseRecipeShareUri(Uri uri) {
  final g = uri.queryParameters['g'];
  final r = uri.queryParameters['r'];
  final looksLikeRecipe = uri.host == 'recipe' || uri.pathSegments.contains('recipe') || uri.path.contains('recipe');
  if (looksLikeRecipe && g != null && g.isNotEmpty && r != null && r.isNotEmpty) {
    return (groupId: g, recipeId: r);
  }
  return null;
}

FirebaseFunctions get _functions => FirebaseFunctions.instanceFor(region: kFunctionsRegion);

/// Returns {name, enabledFeatures, members:[{username, role}], alreadyMember}.
Future<Map<String, dynamic>> previewInvite(String groupId, String inviteId) async {
  final res = await _functions
      .httpsCallable('userManagement-previewInvite')
      .call(<String, dynamic>{'groupId': groupId, 'inviteId': inviteId});
  return Map<String, dynamic>.from(res.data as Map);
}

/// Creates a group with the caller as its first admin and returns the new
/// group's id.
///
/// Server-side because the group doc and the creator's member doc have to be
/// written together and neither may be client-controlled: the security rules
/// say `allow create: if false` for both. See createGroup in
/// firebase/functions/src/userManagement.ts for why.
Future<String> createGroup({
  required String name,
  required List<String> enabledFeatures,
  String? defaultPage,
}) async {
  final res = await _functions.httpsCallable('userManagement-createGroup').call(<String, dynamic>{
    'name': name,
    'enabledFeatures': enabledFeatures,
    if (defaultPage != null) 'defaultPage': defaultPage,
  });
  final data = res.data;
  final groupId = (data is Map) ? data['groupId'] : null;
  if (groupId is! String || groupId.isEmpty) {
    throw StateError('createGroup returned no group id');
  }
  return groupId;
}

Future<void> joinGroupViaInvite(String groupId, String inviteId) async {
  await _functions
      .httpsCallable('userManagement-joinGroup')
      .call(<String, dynamic>{'groupId': groupId, 'inviteId': inviteId});
}

Future<void> deleteGroup(String groupId) async {
  await _functions.httpsCallable('userManagement-deleteGroup').call(<String, dynamic>{'groupId': groupId});
}

/// Permanently deletes the signed-in user's account. When [deleteOwnedRecipes]
/// is true, recipes they created in groups that still have other members are
/// deleted too; otherwise those recipes are kept for the remaining members.
Future<void> deleteAccount({required bool deleteOwnedRecipes}) async {
  await _functions
      .httpsCallable('userManagement-deleteAccount')
      .call(<String, dynamic>{'deleteOwnedRecipes': deleteOwnedRecipes});
}

/// Promotes the (now email/password-linked) guest account to a permanent one:
/// clears the server-side `anonymous` flag and raises the AI tier to the
/// full-user default. Call after [User.linkWithCredential] succeeds. Returns the
/// resulting AI tier.
Future<int> upgradeAnonymousAccount() async {
  final res = await _functions.httpsCallable('userManagement-upgradeAnonymousAccount').call();
  final data = res.data;
  final tier = (data is Map) ? data['tier'] : null;
  return tier is num ? tier.toInt() : 0;
}
