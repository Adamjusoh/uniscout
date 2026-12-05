import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Manages live HTTP/JSON communication and state synchronization between the
/// UniScout Flutter app and the PHP/MySQL backend (`database/api.php`).
class UniScoutController extends ChangeNotifier {
  UniScoutController({http.Client? httpClient})
      : _client = httpClient ?? http.Client();

  final http.Client _client;

  // Backend & MySQL connection settings (editable in Server Connection settings)
  String apiUrl = _defaultApiUrl();
  String dbHost = '127.0.0.1';
  String dbPort = '3306';
  String dbUser = 'root';
  String dbPassword = '';
  String dbName = 'uniscout_db';

  bool isConnected = false;
  bool isLoading = false;
  String? lastError;

  // Active authenticated user (null shows AuthScreen)
  Map<String, dynamic>? currentUser;

  // Live data synchronized from MySQL `uniscout_db`
  List<Map<String, dynamic>> accounts = [];
  List<Map<String, dynamic>> participants = [];
  List<Map<String, dynamic>> organizations = [];
  List<Map<String, dynamic>> organizers = [];
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> events = [];
  List<Map<String, dynamic>> registrations = [];
  List<Map<String, dynamic>> bookmarks = [];
  List<Map<String, dynamic>> interests = [];
  List<Map<String, dynamic>> skills = [];
  List<Map<String, dynamic>> notifications = [];

  static String _defaultApiUrl() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080/api.php';
    }
    return 'http://127.0.0.1:8080/api.php';
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'X-DB-Host': dbHost,
        'X-DB-Port': dbPort,
        'X-DB-User': dbUser,
        'X-DB-Password': dbPassword,
        'X-DB-Name': dbName,
      };

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  static int? _asInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  Map<String, dynamic> _decodeResponse(http.Response res) {
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // Fall through to generic server error below.
    }
    throw Exception(
      'Invalid response from server (HTTP ${res.statusCode}). Verify the PHP API server is running.',
    );
  }

  /// Checks whether the PHP REST API and MySQL database are reachable.
  Future<bool> checkServerHealth() async {
    isLoading = true;
    lastError = null;
    notifyListeners();
    try {
      final res = await _client
          .get(Uri.parse('$apiUrl?action=health'), headers: _headers)
          .timeout(const Duration(seconds: 5));
      final body = _decodeResponse(res);
      if (res.statusCode == 200 && body['ok'] == true) {
        isConnected = true;
        lastError = null;
        isLoading = false;
        notifyListeners();
        return true;
      }
      isConnected = false;
      lastError =
          (body['message'] as String?) ?? 'Database connection failed.';
    } catch (e) {
      isConnected = false;
      lastError = _friendlyNetworkError(e);
    }
    isLoading = false;
    notifyListeners();
    return false;
  }

  /// Fetches fresh data across all 11 tables from the live MySQL backend.
  Future<bool> refreshFromServer() async {
    isLoading = true;
    lastError = null;
    notifyListeners();
    try {
      final res = await _client
          .get(Uri.parse('$apiUrl?action=bootstrap'), headers: _headers)
          .timeout(const Duration(seconds: 6));
      final body = _decodeResponse(res);
      if (res.statusCode == 200 && body['ok'] == true) {
        _applyBootstrap(body);
        isConnected = true;
        lastError = null;
        isLoading = false;
        notifyListeners();
        return true;
      }
      isConnected = false;
      lastError =
          (body['message'] as String?) ?? 'Failed to load data from server.';
    } catch (e) {
      isConnected = false;
      lastError = _friendlyNetworkError(e);
    }
    isLoading = false;
    notifyListeners();
    return false;
  }

  /// Initializes the MySQL database schema and seed data on the server.
  Future<String> initializeMySqlDatabase() async {
    isLoading = true;
    lastError = null;
    notifyListeners();
    try {
      final res = await _client
          .post(Uri.parse('$apiUrl?action=init_db'), headers: _headers)
          .timeout(const Duration(seconds: 12));
      final body = _decodeResponse(res);
      if (res.statusCode == 200 && body['ok'] == true) {
        isConnected = true;
        lastError = null;
        if (currentUser != null) {
          _applyBootstrap(body);
        }
        isLoading = false;
        notifyListeners();
        return (body['message'] as String?) ?? 'Database initialized.';
      }
      isLoading = false;
      notifyListeners();
      throw Exception((body['message'] as String?) ?? 'Initialization failed.');
    } catch (e) {
      isLoading = false;
      notifyListeners();
      if (e is Exception) rethrow;
      throw Exception(_friendlyNetworkError(e));
    }
  }

  void updateDbConfig({
    required String url,
    required String host,
    required String port,
    required String user,
    required String password,
    required String database,
  }) {
    apiUrl = url.trim();
    dbHost = host.trim();
    dbPort = port.trim();
    dbUser = user.trim();
    dbPassword = password;
    dbName = database.trim();
    notifyListeners();
  }

  String _friendlyNetworkError(Object e) {
    final raw = e.toString().replaceFirst('Exception: ', '');
    if (raw.contains('Connection refused') ||
        raw.contains('Failed host lookup') ||
        raw.contains('ClientException') ||
        raw.contains('SocketException') ||
        raw.contains('TimeoutException')) {
      return 'Cannot reach UniScout server at $apiUrl. Ensure ./start_backend.sh and MySQL are running, then check Server Settings.';
    }
    return raw;
  }

  Future<Map<String, dynamic>> _callAction(
    String action,
    Map<String, dynamic> payload, {
    bool refreshAfter = true,
  }) async {
    try {
      final res = await _client
          .post(
            Uri.parse('$apiUrl?action=$action'),
            headers: _headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 8));
      final body = _decodeResponse(res);
      if (res.statusCode >= 400 || body['ok'] != true) {
        throw Exception((body['message'] as String?) ?? 'Request failed.');
      }
      isConnected = true;
      lastError = null;
      if (refreshAfter) {
        await refreshFromServer();
      }
      return body;
    } catch (e) {
      final msg = _friendlyNetworkError(e);
      if (msg.startsWith('Cannot reach UniScout server')) {
        isConnected = false;
        lastError = msg;
        notifyListeners();
      }
      throw Exception(msg);
    }
  }

  void _applyBootstrap(Map<String, dynamic> data) {
    List<Map<String, dynamic>> castList(String key) =>
        ((data[key] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();

    accounts = castList('accounts');
    participants = castList('participants');
    organizations = castList('organizations');
    organizers = castList('organizers');
    categories = castList('categories');
    events = castList('events');
    registrations = castList('registrations');
    bookmarks = castList('bookmarks');
    interests = castList('interests');
    skills = castList('skills');
    notifications = castList('notifications');

    for (final a in accounts) {
      if (a['academic_year'] != null) {
        a['academic_year'] = _asInt(a['academic_year']);
      }
    }
    for (final p in participants) {
      if (p['academic_year'] != null) {
        p['academic_year'] = _asInt(p['academic_year']);
      }
    }
    for (final e in events) {
      e['capacity'] = _asInt(e['capacity']) ?? 0;
      e['registered_count'] = _asInt(e['registered_count']) ?? 0;
    }

    if (currentUser != null) {
      final accId = currentUser!['account_id'];
      final refreshed = accounts.where((a) => a['account_id'] == accId);
      if (refreshed.isNotEmpty) {
        currentUser = refreshed.first;
      }
    }
  }

  void _clearData() {
    accounts = [];
    participants = [];
    organizations = [];
    organizers = [];
    categories = [];
    events = [];
    registrations = [];
    bookmarks = [];
    interests = [];
    skills = [];
    notifications = [];
  }

  // ---------------------------------------------------------------------------
  // Authenticated User & Role Helpers
  // ---------------------------------------------------------------------------
  String get currentRole => (currentUser?['role'] as String?) ?? 'participant';
  String get currentAccountId => (currentUser?['account_id'] as String?) ?? '';
  String get currentParticipantId =>
      (currentUser?['participant_id'] as String?) ?? '';
  String get currentOrganizerId =>
      (currentUser?['organizer_id'] as String?) ?? '';

  Map<String, dynamic>? get activeParticipant {
    final pid = currentParticipantId;
    if (pid.isEmpty) return null;
    final list = participants.where((p) => p['participant_id'] == pid);
    return list.isEmpty ? null : list.first;
  }

  int get unreadNotificationCount => notifications
      .where((n) => n['account_id'] == currentAccountId && n['is_read'] == 'N')
      .length;

  // ---------------------------------------------------------------------------
  // PROCESS 1.0: Authentication (Sign In, Register, Reset Password, Sign Out)
  // ---------------------------------------------------------------------------
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    isLoading = true;
    notifyListeners();
    try {
      final body = await _callAction(
        'login',
        {'email': email.trim(), 'password': password},
        refreshAfter: false,
      );
      final user = body['user'];
      if (user is! Map) {
        throw Exception('Unexpected authentication response from server.');
      }
      currentUser = Map<String, dynamic>.from(user);
      final synced = await refreshFromServer();
      if (!synced) {
        currentUser = null;
        throw Exception(
          lastError ?? 'Signed in, but failed to load campus data.',
        );
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> registerAccount({
    required String email,
    required String password,
    required String fullName,
    required String participantCode,
    String faculty = 'Faculty of Informatics and Computing',
    String program = 'Bachelor of Computer Science (Software Development)',
    int academicYear = 1,
    String phoneNo = '',
  }) async {
    isLoading = true;
    notifyListeners();
    try {
      final res = await _callAction(
        'register_account',
        {
          'email': email.trim(),
          'password': password,
          'full_name': fullName.trim(),
          'participant_code': participantCode.trim(),
          'faculty': faculty.trim(),
          'program': program.trim(),
          'academic_year': academicYear,
          'phone_no': phoneNo.trim(),
        },
        refreshAfter: false,
      );
      if (res['user'] is Map) {
        currentUser = Map<String, dynamic>.from(res['user'] as Map);
      }
      await refreshFromServer();
      return res;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String newPassword,
  }) async {
    isLoading = true;
    notifyListeners();
    try {
      return await _callAction(
        'reset_password',
        {'email': email.trim(), 'new_password': newPassword},
        refreshAfter: false,
      );
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void signOut() {
    currentUser = null;
    _clearData();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // PROCESS 2.0: Profile, Interests & Skills
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>> updateProfile({
    required String participantId,
    required String fullName,
    required String participantCode,
    required String faculty,
    required String program,
    required int academicYear,
    required String phoneNo,
  }) {
    return _callAction('update_profile', {
      'participant_id': participantId,
      'full_name': fullName,
      'participant_code': participantCode,
      'faculty': faculty,
      'program': program,
      'academic_year': academicYear,
      'phone_no': phoneNo,
    });
  }

  Future<Map<String, dynamic>> addInterest({
    required String participantId,
    required String categoryId,
    required String interestTag,
  }) {
    return _callAction('add_interest', {
      'participant_id': participantId,
      'category_id': categoryId,
      'interest_tag': interestTag,
    });
  }

  Future<Map<String, dynamic>> deleteInterest({
    required String participantId,
    required String categoryId,
    required String interestTag,
  }) {
    return _callAction('delete_interest', {
      'participant_id': participantId,
      'category_id': categoryId,
      'interest_tag': interestTag,
    });
  }

  Future<Map<String, dynamic>> addSkill({
    required String participantId,
    required String skillName,
    required String proficiencyLevel,
  }) {
    return _callAction('add_skill', {
      'participant_id': participantId,
      'skill_name': skillName,
      'proficiency_level': proficiencyLevel,
    });
  }

  Future<Map<String, dynamic>> updateSkill({
    required String participantId,
    required String skillName,
    required String proficiencyLevel,
  }) {
    return _callAction('update_skill', {
      'participant_id': participantId,
      'skill_name': skillName,
      'proficiency_level': proficiencyLevel,
    });
  }

  Future<Map<String, dynamic>> deleteSkill({
    required String participantId,
    required String skillName,
  }) {
    return _callAction('delete_skill', {
      'participant_id': participantId,
      'skill_name': skillName,
    });
  }

  // ---------------------------------------------------------------------------
  // PROCESS 3.0: Organizer Events
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>> createEvent({
    required String organizerId,
    required String categoryId,
    required String title,
    required String description,
    required String eventMode,
    required String location,
    required String startDatetime,
    required String endDatetime,
    required String regDeadline,
    required int capacity,
    required String eligibilityCriteria,
    required String eventStatus,
  }) {
    return _callAction('create_event', {
      'organizer_id': organizerId,
      'category_id': categoryId,
      'title': title,
      'description': description,
      'event_mode': eventMode,
      'location': location,
      'start_datetime': startDatetime,
      'end_datetime': endDatetime,
      'reg_deadline': regDeadline,
      'capacity': capacity,
      'eligibility_criteria': eligibilityCriteria,
      'event_status': eventStatus,
    });
  }

  Future<Map<String, dynamic>> updateEvent({
    required String eventId,
    required String categoryId,
    required String title,
    required String description,
    required String eventMode,
    required String location,
    required String startDatetime,
    required String endDatetime,
    required String regDeadline,
    required int capacity,
    required String eligibilityCriteria,
    required String eventStatus,
  }) {
    return _callAction('update_event', {
      'event_id': eventId,
      'category_id': categoryId,
      'title': title,
      'description': description,
      'event_mode': eventMode,
      'location': location,
      'start_datetime': startDatetime,
      'end_datetime': endDatetime,
      'reg_deadline': regDeadline,
      'capacity': capacity,
      'eligibility_criteria': eligibilityCriteria,
      'event_status': eventStatus,
    });
  }

  Future<Map<String, dynamic>> cancelEvent({
    required String eventId,
    required String reason,
  }) {
    return _callAction('cancel_event', {
      'event_id': eventId,
      'review_remarks': reason,
    });
  }

  Future<Map<String, dynamic>> deleteEvent(String eventId) {
    return _callAction('delete_event', {'event_id': eventId});
  }

  // ---------------------------------------------------------------------------
  // PROCESS 4.0, 6.0, 7.0: Registration, Attendance, Bookmarks, Notifications
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>> registerForEvent({
    required String participantId,
    required String eventId,
  }) {
    return _callAction('register_event', {
      'participant_id': participantId,
      'event_id': eventId,
    });
  }

  Future<Map<String, dynamic>> updateRegistrationStatus({
    required String participantId,
    required String eventId,
    required String regStatus,
  }) {
    return _callAction('update_registration_status', {
      'participant_id': participantId,
      'event_id': eventId,
      'reg_status': regStatus,
    });
  }

  Future<Map<String, dynamic>> cancelRegistration({
    required String participantId,
    required String eventId,
    bool hardDelete = false,
  }) {
    return _callAction(
      hardDelete ? 'delete_registration' : 'cancel_registration',
      {'participant_id': participantId, 'event_id': eventId},
    );
  }

  Future<Map<String, dynamic>> toggleBookmark({
    required String participantId,
    required String eventId,
  }) {
    final exists = bookmarks.any(
      (b) => b['participant_id'] == participantId && b['event_id'] == eventId,
    );
    return _callAction(
      exists ? 'delete_bookmark' : 'add_bookmark',
      {'participant_id': participantId, 'event_id': eventId},
    );
  }

  Future<Map<String, dynamic>> markNotificationRead(String notificationId) {
    return _callAction('mark_notification_read', {
      'notification_id': notificationId,
      'is_read': 'Y',
    });
  }

  Future<Map<String, dynamic>> deleteNotification(String notificationId) {
    return _callAction('delete_notification', {
      'notification_id': notificationId,
    });
  }

  // ---------------------------------------------------------------------------
  // PROCESS 5.0 & 8.0: Admin Approvals, Users, Organizations
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>> reviewEvent({
    required String eventId,
    required String status,
    required String remarks,
  }) {
    return _callAction('review_event', {
      'event_id': eventId,
      'event_status': status,
      'review_remarks': remarks,
    });
  }

  Future<Map<String, dynamic>> createUser({
    required String email,
    required String fullName,
    required String role,
    String? password,
    String? participantCode,
    String? organizationId,
  }) {
    return _callAction('create_user', {
      'email': email,
      'full_name': fullName,
      'role': role,
      if (password != null && password.isNotEmpty) 'password': password,
      if (participantCode != null && participantCode.isNotEmpty)
        'participant_code': participantCode,
      if (organizationId != null && organizationId.isNotEmpty)
        'organization_id': organizationId,
    });
  }

  Future<Map<String, dynamic>> updateUser({
    required String accountId,
    required String role,
    required String accountStatus,
    String? organizationId,
  }) {
    return _callAction('update_user', {
      'account_id': accountId,
      'role': role,
      'account_status': accountStatus,
      if (organizationId != null && organizationId.isNotEmpty)
        'organization_id': organizationId,
    });
  }

  Future<Map<String, dynamic>> deleteUser(String accountId) {
    return _callAction('delete_user', {'account_id': accountId});
  }

  Future<Map<String, dynamic>> createOrganization({
    required String orgName,
    required String orgType,
    required String description,
    required String contactEmail,
    required String verificationStatus,
  }) {
    return _callAction('create_organization', {
      'org_name': orgName,
      'org_type': orgType,
      'description': description,
      'contact_email': contactEmail,
      'verification_status': verificationStatus,
    });
  }

  Future<Map<String, dynamic>> updateOrganization({
    required String organizationId,
    required String orgName,
    required String orgType,
    required String description,
    required String contactEmail,
    required String verificationStatus,
  }) {
    return _callAction('update_organization', {
      'organization_id': organizationId,
      'org_name': orgName,
      'org_type': orgType,
      'description': description,
      'contact_email': contactEmail,
      'verification_status': verificationStatus,
    });
  }

  Future<Map<String, dynamic>> deleteOrganization(String organizationId) {
    return _callAction('delete_organization', {
      'organization_id': organizationId,
    });
  }
}
