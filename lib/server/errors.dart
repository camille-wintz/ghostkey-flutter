import '../core/dates.dart';
import 'dto/billing.dart';
import 'dto/media.dart';

/// Extra fields a 403 `plan_insufficient` carries, so the message can name the
/// feature and the plan that unlocks it rather than saying "went wrong".
class PlanDenial {
  const PlanDenial({this.label, this.requiredPlan, this.currentPlan, this.capability, this.feature});

  final String? label;
  final String? requiredPlan;
  final String? currentPlan;
  final String? capability;
  final String? feature;

  static PlanDenial fromJson(Map<String, dynamic> json) => PlanDenial(
    label: json['label'] as String?,
    requiredPlan: json['required_plan'] as String?,
    currentPlan: json['current_plan'] as String?,
    capability: json['capability'] as String?,
    feature: json['feature'] as String?,
  );
}

/// A refusal from the server, with its wire code lifted out of the body.
///
/// `code` is the server's own vocabulary and may grow values this client has
/// never heard of; `messageFor` falls back to a generic line for those rather
/// than crashing on a switch.
class ServerError implements Exception {
  ServerError(
    this.code,
    this.status, [
    String? message,
    this.denial,
    this.retryAfter,
    this.quota,
    this.chatHandoff,
    this.wallRecorded = false,
  ]) : message = message ?? code;

  final String code;
  final int status;
  final String message;
  final PlanDenial? denial;

  /// Seconds to wait, off a 429. The server's number, never a local copy.
  final int? retryAfter;

  /// The 402 body, so the notice can name the counter and its reset day.
  final QuotaExceeded? quota;

  /// An import that could not read its file, but the library could: where
  /// the file went, so the book's chat can bring it in instead.
  final ChatHandoff? chatHandoff;

  /// On a 402/403: the server already counted this refusal as a wall the
  /// author hit, so the notice shown over it reports nothing
  /// (`server/analytics/gate.dart`).
  final bool wallRecorded;

  @override
  String toString() => 'ServerError($code, $status): $message';
}

const Map<String, String> _messages = {
  'invalid_json': 'The server could not parse the request.',
  'invalid_body': 'Please check the form and try again.',
  'unauthorized': 'You need to sign in to continue.',
  'invalid_credentials': 'Wrong email or password.',
  'invalid_refresh_token': 'Your session expired. Please sign in again.',
  'email_taken': 'An account with this email already exists.',
  // Signup only: a reset link sent to an inbox anyone can open hands over the
  // account.
  'throwaway_email':
      "That's a throwaway inbox, and a password reset would go straight to it. "
      "Please use an address you'll keep.",
  'signup_refused': "We can't open a new account from this connection. If you think that's a mistake, write to support@ghost-key.app.",
  'account_deleting': 'This account is about to be deleted. Sign in and choose to keep it if you want it back.',
  'account_suspended': 'This account is suspended, so its AI features are off. Your account page says why.',
  'content_blocked': 'The model declined to answer that one.',
  'invalid_google_token': "Google sign-in didn't go through. Please try again.",
  'google_failed': "Google sign-in didn't go through. Please try again.",
  'google_email_unverified':
      "Google hasn't verified that address yet. Verify it with Google, or sign up with a password.",
  'conflict': 'This item was changed elsewhere. Refresh and try again.',
  'version_conflict': 'The chapter list changed elsewhere and has been refreshed. Try the move again.',
  'invalid_chapters': 'The server could not read that chapter order.',
  'plan_insufficient': 'This feature is not part of your plan.',
  'rate_limited': 'Too many attempts. Wait a moment and try again.',
  'manuscript_too_short': 'This reads the whole book, so it opens at 500 words.',
  'invalid_story_start': "That start date couldn't be read. Try 14 March 1998, March 1998 or year 312.",
  'job_running': 'Something else is already running on this book. Try again in a moment.',
  'already_verified': 'This address is already verified.',
  'email_not_configured': "This Ghostkey server can't send email. Get in touch and we'll verify you by hand.",
  'email_send_failed': "The mail didn't go out. Try again in a moment.",
  'network_error': 'Could not reach the server. Check your connection.',
  'upstream_error': 'The transcription service is unavailable right now.',
  'server_error': 'The server hit a problem. Try again in a moment.',
  'content_too_large': 'That capture is too large.',
  'quota_exceeded': "You've used up this week's credits.",
  'chat_empty': 'Write something first.',
  'chat_not_user_turn': 'The last message has to be yours.',
  'invalid_model': 'That model is not available.',
  'refusal': 'The model declined to answer that one.',
  'empty_response': 'The model returned nothing. Try again.',
  'name_taken': 'Something else already goes by that name.',
  'unsupported_format': 'That is not a manuscript this can read. Import a .docx, an .epub, a .pdf or a .txt.',
  'scrivener_index': "That is Scrivener's .scrivx file, which only lists the project's documents. Import a .docx, an .epub, a .pdf or a .txt exported from Scrivener instead.",
  'invalid_manuscript':
      'That manuscript could not be read. Saving a fresh copy from the program you wrote it in usually fixes it.',
  'no_text':
      'There is no text in that file to import. A scanned PDF is pictures of pages — '
      'export the manuscript from the program you wrote it in and import that.',
  'turn_running': 'PhantomMemory is still answering your last message here. Reopen this conversation in a minute to read the answer, then send again.',
  'unknown': 'Something went wrong. Please try again.',
};

/// What to tell the author about an error.
String messageFor(Object? err) {
  if (err is ServerError) {
    if (err.code == 'plan_insufficient') return _planMessage(err.denial);
    // Most features are paid out of the weekly credits since 2026-09-30, and
    // their 402 names `credits`; a counter of its own names itself.
    final quota = err.quota;
    if (err.code == 'quota_exceeded' && quota != null && quota.unit == QuotaUnit.credits) {
      final amount = quota.allowance == null ? '' : '${quota.allowance} ';
      final back = formatBillingDate(quota.periodEnd);
      return back.isEmpty
          ? "You've used this week's ${amount}credits."
          : "You've used this week's ${amount}credits. They come back on $back.";
    }
    if (err.code == 'quota_exceeded' && quota != null && quota.unit == QuotaUnit.seconds) {
      // Only free's dictation counts seconds, and since 2026-10-14 it never
      // refills — so no date to promise.
      final amount = quota.allowance == null ? '' : '${formatQuantity(quota.allowance!, quota.unit)} of ';
      return "You've used your $amount${quota.label.toLowerCase()}.";
    }
    if (err.code == 'quota_exceeded' &&
        quota != null &&
        quota.feature != 'phantom_chat' &&
        quota.feature != 'credits') {
      return "${quota.label}: this period's allowance is used up.";
    }
    return _messages[err.code] ?? _messages['unknown']!;
  }
  if (err is StateError) return err.message;
  if (err is Exception) return err.toString();
  return _messages['unknown']!;
}

/// The server owns the feature's name and the plan that opens it, so a feature
/// added after this build shipped still explains itself.
String _planMessage(PlanDenial? denial) {
  final what = denial?.label ?? 'This feature';
  final plan = denial?.requiredPlan;
  return plan != null ? '$what is part of ${_titleCase(plan)}.' : '$what is not part of your plan.';
}

String _titleCase(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
