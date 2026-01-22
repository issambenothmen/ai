/// Small helper to translate raw errors into friendly "AI" messages.
/// (No UI changes needed.)
class AiMessages {
  static String requiredField(String name) => '7ot $name w jarreb.';

  static String passwordTooShort() => 'El mot de passe لازمو 8 7orouf w akther.';
  static String passwordWeak() => 'Mot de passe ضعيف. zid رقم w 7arf kbire باش يكون a7سن.';

  static String friendlyError(Object e) {
    final s = e.toString().toLowerCase();

    // Network
    if (s.contains('socketexception') || s.contains('failed host lookup')) {
      return 'Connexion mouch mawjouda. thabet fel Wi‑Fi w el API URL.';
    }
    if (s.contains('timeout')) {
      return 'El server t2akhher. 3awed jarreb ba3d chwaya.';
    }

    // Auth
    if (s.contains('401') || s.contains('unauthorized')) {
      return 'Session انتهت. 3awed login.';
    }
    if (s.contains('invalid credentials') || s.contains('login failed')) {
      return 'Username/password ghalet.';
    }

    if (s.contains('register failed') || s.contains('already exists')) {
      return 'El username déjà mawjoud. jarreb wahd okhra.';
    }

    if (s.contains('connection refused') || s.contains('handshake')) {
      return 'Mafamech اتصال b backend. thabet fel API URL w server.';
    }

    // Fallback
    return 'Sar mochkel: ${e.toString()}';
  }

  static String loginOk(String username) => 'Marhbe $username ✅';

  static String registerOk(String username) => 'Compte mriguel, marhbe $username ✅';

  static String taskAdded() => 'Task tzadet ✅';
  static String taskUpdated() => 'Tbadlet ✅';
  static String taskDeleted() => 'Tna7at ✅';
  static String taskDone() => 'Bravo! kamelt-ha ✅';
  static String taskUndone() => 'Raja3neha "incomplete" ⏳';

  static String aiDone(String verb) => 'AI: $verb ✅';

  // Backward compatible helpers used by AI Decisions UI
  static String aiApproved() => aiDone('Approved');
  static String aiRejected() => aiDone('Rejected');
  static String aiExecuted() => aiDone('Executed');
  static String aiRolledBack() => aiDone('Rolled back');
}
