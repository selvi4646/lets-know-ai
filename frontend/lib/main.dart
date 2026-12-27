import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'formatted_legal_text.dart';
import 'models/chat_models.dart';
import 'models/user_profile.dart';
import 'screens/auth_screen.dart';
import 'services/auth_service.dart';
import 'services/legal_api_service.dart';
import 'theme/app_theme.dart';
import 'widgets/brand_emblem.dart';

void main() {
  runApp(const LetsKnowAiApp());
}

class _QuickPromptItem {
  const _QuickPromptItem({
    required this.icon,
    required this.tag,
    required this.prompt,
  });

  final IconData icon;
  final String tag;
  final String prompt;
}

class _ArrestRightCardItem {
  const _ArrestRightCardItem({
    required this.section,
    required this.titleEn,
    required this.titleTa,
    required this.detailEn,
    required this.detailTa,
  });

  final String section;
  final String titleEn;
  final String titleTa;
  final String detailEn;
  final String detailTa;
}

class _SectionMappingItem {
  const _SectionMappingItem({
    required this.oldCode,
    required this.newCode,
    required this.offenceTitle,
    required this.punishment,
    required this.statusBadge,
    required this.isBailable,
  });

  final String oldCode;
  final String newCode;
  final String offenceTitle;
  final String punishment;
  final String statusBadge;
  final bool isBailable;
}

class _MilestoneItem {
  const _MilestoneItem({
    required this.stage,
    required this.dateLabel,
    required this.note,
  });

  final String stage;
  final String dateLabel;
  final String note;
}

class LetsKnowAiApp extends StatelessWidget {
  const LetsKnowAiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Let's Know AI — Indian Legal Assistant",
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildTheme(),
      home: const LegalHomeScreen(),
    );
  }
}

class LegalHomeScreen extends StatefulWidget {
  const LegalHomeScreen({super.key});

  @override
  State<LegalHomeScreen> createState() => _LegalHomeScreenState();
}

class _LegalHomeScreenState extends State<LegalHomeScreen>
    with SingleTickerProviderStateMixin {
  final AuthService _authService = AuthService();
  UserProfile? _currentUser;

  late final TabController _tabController;
  final ScrollController _chatScrollController = ScrollController();
  final ScrollController _draftScrollController = ScrollController();

  final TextEditingController _baseUrlController =
      TextEditingController(text: 'http://192.168.47.137:8000');

  bool _backendHealthy = false;
  int _indexedChunks = 0;
  String? _lastError;
  String? _lastFailedQuery;

  List<ChatSession> _sessions = [];
  ChatSession? _activeSession;

  final TextEditingController _queryController = TextEditingController();
  String _qaLanguage = 'auto';
  String? _actFilter;
  bool _qaLoading = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _respondentController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _incidentController = TextEditingController();
  String _draftLanguage = 'en';
  String _limitationCategory = 'general_fir';
  bool _draftLoading = false;
  String? _draftError;
  String? _draftText;
  String? _draftDisclaimer;
  List<dynamic> _draftSections = [];

  static const List<_QuickPromptItem> _quickPromptItems = [
    _QuickPromptItem(
      icon: Icons.phonelink_lock_outlined,
      tag: 'Cyber & UPI',
      prompt:
          'Scenario: Someone took my phone and transferred money via UPI without permission',
    ),
    _QuickPromptItem(
      icon: Icons.home_work_outlined,
      tag: 'Tenancy & Threats',
      prompt:
          'My cheque bounced in Chennai and my landlord is threatening to lock me out. What are my legal remedies?',
    ),
    _QuickPromptItem(
      icon: Icons.gavel_outlined,
      tag: 'BNS 2023',
      prompt: 'What is theft under BNS 2023?',
    ),
    _QuickPromptItem(
      icon: Icons.verified_user_outlined,
      tag: 'BSA 2023',
      prompt: 'Electronic evidence rules under BSA 2023',
    ),
  ];

  static const List<_ArrestRightCardItem> _arrestRights = [
    _ArrestRightCardItem(
      section: 'Section 36, BNSS 2023',
      titleEn: 'Mandatory Arrest Memo',
      titleTa: 'கைது குறிப்பாணை (Arrest Memo) கட்டாயம்',
      detailEn:
          'Police must prepare an Arrest Memo at the time of arrest, attested by a family member or respectable local witness, and countersigned by you.',
      detailTa:
          'கைது செய்யும்போது குடும்ப உறுப்பினர் அல்லது உள்ளூர் சாட்சி கையொப்பத்துடன் Arrest Memo தயாரிக்கப்பட வேண்டும்.',
    ),
    _ArrestRightCardItem(
      section: 'Section 47, BNSS 2023',
      titleEn: 'Right to Know Grounds & Bail',
      titleTa: 'கைது காரணத்தை அறியும் உரிமை',
      detailEn:
          'Police must immediately communicate the full grounds of arrest and inform you if the offence is bailable.',
      detailTa:
          'எதற்காக கைது செய்யப்படுகிறீர்கள் என்ற முழு காரணத்தையும், பிணை (Bail) உரிமையையும் போலீசார் தெரிவிக்க வேண்டும்.',
    ),
    _ArrestRightCardItem(
      section: 'Section 48, BNSS 2023',
      titleEn: 'Right to Inform Family / Friend',
      titleTa: 'குடும்பத்தினர் / நண்பருக்கு தகவல் தெரிவிக்கும் உரிமை',
      detailEn:
          'Police must promptly inform your nominated relative or friend about your arrest and the place where you are held.',
      detailTa:
          'நீங்கள் குறிப்பிடும் உறவினர் அல்லது நண்பருக்கு உங்கள் கைது மற்றும் இருப்பிடம் குறித்து போலீசார் உடனடியாக தகவல் தெரிவிக்க வேண்டும்.',
    ),
    _ArrestRightCardItem(
      section: 'Section 58, BNSS 2023',
      titleEn: '24-Hour Magistrate Rule',
      titleTa: '24 மணி நேரத்திற்குள் நீதிபதி முன் ஆஜர்',
      detailEn:
          'No person arrested without warrant can be detained in police custody beyond 24 hours (excluding travel time) without a Magistrate order.',
      detailTa:
          'பயண நேரம் தவிர்த்து 24 மணி நேரத்திற்கு மேல் போலீஸ் காவலில் வைக்க முடியாது; நீதிபதி முன் ஆஜர்படுத்த வேண்டும்.',
    ),
    _ArrestRightCardItem(
      section: 'Section 38, BNSS 2023',
      titleEn: 'Right to Meet an Advocate',
      titleTa: 'வழக்கறிஞரை சந்திக்கும் உரிமை',
      detailEn:
          'You have the right to meet an advocate of your choice during interrogation, though not throughout the entire interrogation.',
      detailTa:
          'விசாரணையின் போது உங்கள் விருப்பப்படி வழக்கறிஞரை சந்தித்து ஆலோசனை பெறும் உரிமை உண்டு.',
    ),
  ];

  static const List<_SectionMappingItem> _sectionMappings = [
    _SectionMappingItem(
      oldCode: 'IPC Section 420',
      newCode: 'Section 318(4), BNS 2023',
      offenceTitle: 'Cheating & Dishonestly Inducing Delivery of Property',
      punishment: 'Imprisonment up to 7 years + fine',
      statusBadge: 'Cognizable • Non-Bailable',
      isBailable: false,
    ),
    _SectionMappingItem(
      oldCode: 'IPC Section 379',
      newCode: 'Section 303(2), BNS 2023',
      offenceTitle: 'Punishment for Theft',
      punishment: 'Imprisonment up to 3 years, or fine, or both',
      statusBadge: 'Cognizable • Non-Bailable',
      isBailable: false,
    ),
    _SectionMappingItem(
      oldCode: 'IPC Section 302',
      newCode: 'Section 103(1), BNS 2023',
      offenceTitle: 'Punishment for Murder',
      punishment: 'Death or imprisonment for life + fine',
      statusBadge: 'Cognizable • Non-Bailable',
      isBailable: false,
    ),
    _SectionMappingItem(
      oldCode: 'IPC Section 304A',
      newCode: 'Sections 106(1) & 106(2), BNS 2023',
      offenceTitle: 'Causing Death by Negligence / Hit-and-Run',
      punishment: 'Up to 5 years (106(1)) / Up to 10 years if fleeing (106(2))',
      statusBadge: 'Cognizable • Bailable (106(1))',
      isBailable: true,
    ),
    _SectionMappingItem(
      oldCode: 'IPC Section 279',
      newCode: 'Section 281, BNS 2023',
      offenceTitle: 'Rash Driving or Riding on a Public Way',
      punishment: 'Imprisonment up to 6 months, or fine up to ₹1,000, or both',
      statusBadge: 'Cognizable • Bailable',
      isBailable: true,
    ),
    _SectionMappingItem(
      oldCode: 'IPC Section 323',
      newCode: 'Section 115(2), BNS 2023',
      offenceTitle: 'Voluntarily Causing Hurt',
      punishment: 'Imprisonment up to 1 year, or fine up to ₹10,000, or both',
      statusBadge: 'Non-Cognizable • Bailable',
      isBailable: true,
    ),
    _SectionMappingItem(
      oldCode: 'IPC Sections 341 & 342',
      newCode: 'Sections 126 & 127, BNS 2023',
      offenceTitle: 'Wrongful Restraint & Wrongful Confinement',
      punishment: 'Up to 1 month (126) / Up to 1 year or more (127)',
      statusBadge: 'Cognizable • Bailable',
      isBailable: true,
    ),
    _SectionMappingItem(
      oldCode: 'IPC Section 354',
      newCode: 'Section 74, BNS 2023',
      offenceTitle: 'Assault or Criminal Force to Woman to Outrage Modesty',
      punishment: 'Imprisonment 1 to 5 years + fine',
      statusBadge: 'Cognizable • Non-Bailable',
      isBailable: false,
    ),
    _SectionMappingItem(
      oldCode: 'IPC Section 498A',
      newCode: 'Section 85, BNS 2023',
      offenceTitle: 'Cruelty by Husband or Relatives of Husband',
      punishment: 'Imprisonment up to 3 years + fine',
      statusBadge: 'Cognizable • Non-Bailable',
      isBailable: false,
    ),
    _SectionMappingItem(
      oldCode: 'IPC Section 506',
      newCode: 'Section 351, BNS 2023',
      offenceTitle: 'Criminal Intimidation',
      punishment: 'Up to 2 years (or up to 7 years for grave threats)',
      statusBadge: 'Non-Cognizable • Bailable',
      isBailable: true,
    ),
    _SectionMappingItem(
      oldCode: 'CrPC Section 154',
      newCode: 'Section 173, BNSS 2023',
      offenceTitle: 'First Information Report (FIR), Zero FIR & e-FIR',
      punishment: 'Mandatory registration regardless of jurisdiction',
      statusBadge: 'Procedure • Citizen Right',
      isBailable: true,
    ),
    _SectionMappingItem(
      oldCode: 'CrPC Section 41A',
      newCode: 'Section 35(3), BNSS 2023',
      offenceTitle: 'Notice of Appearance Before Police Officer',
      punishment: 'Mandatory notice before arrest in offences up to 7 years',
      statusBadge: 'Procedure • Arrest Safeguard',
      isBailable: true,
    ),
    _SectionMappingItem(
      oldCode: 'CrPC Section 437',
      newCode: 'Section 480, BNSS 2023',
      offenceTitle: 'Bail in Case of Non-Bailable Offence',
      punishment: 'Regular bail consideration by Magistrate / Court',
      statusBadge: 'Procedure • Bail Provision',
      isBailable: true,
    ),
    _SectionMappingItem(
      oldCode: 'CrPC Section 438',
      newCode: 'Section 482, BNSS 2023',
      offenceTitle: 'Direction for Grant of Bail to Person Apprehending Arrest',
      punishment: 'Anticipatory Bail from High Court or Sessions Court',
      statusBadge: 'Procedure • Anticipatory Bail',
      isBailable: true,
    ),
    _SectionMappingItem(
      oldCode: 'Indian Evidence Act Sec 65B',
      newCode: 'Section 63, BSA 2023',
      offenceTitle: 'Admissibility of Electronic Records & Certificate',
      punishment: 'Governs chats, CCTV, UPI logs, emails & digital proof',
      statusBadge: 'Evidence • Digital Proof',
      isBailable: true,
    ),
  ];

  LegalApiService get _api => LegalApiService(_baseUrlController.text);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _currentUser = _authService.getCurrentUser();
    if (_currentUser != null) {
      _qaLanguage = _currentUser!.preferredLanguage;
      _loadSessions();
    } else {
      _ensureSessionState();
    }
    _checkHealth();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _chatScrollController.dispose();
    _draftScrollController.dispose();
    _baseUrlController.dispose();
    _queryController.dispose();
    _nameController.dispose();
    _addressController.dispose();
    _respondentController.dispose();
    _dateController.dispose();
    _locationController.dispose();
    _incidentController.dispose();
    super.dispose();
  }

  String _nowLabel() {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    return '${now.day}/${now.month}/${now.year} $hh:$mm';
  }

  String _formatDate(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd-$mm-${d.year}';
  }

  DateTime _parseBaseDate() {
    final raw = _dateController.text.trim();
    if (raw.isNotEmpty) {
      final parts = raw.split(RegExp(r'[-/]'));
      if (parts.length == 3) {
        final d = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final y = int.tryParse(parts[2]);
        if (d != null && m != null && y != null && y >= 1900 && y <= 2100) {
          try {
            return DateTime(y, m, d);
          } catch (_) {}
        }
      }
      final iso = DateTime.tryParse(raw);
      if (iso != null) return DateTime(iso.year, iso.month, iso.day);
    }
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  String _sanitizeComplainantName(String rawInput) {
    final cleaned = rawInput.trim();
    if (cleaned.isEmpty) {
      return '[YOUR FULL NAME]';
    }
    final lower = cleaned.toLowerCase();
    const problemIndicators = [
      'stolen',
      'theft',
      'cheque',
      'bounce',
      'salary',
      'unpaid',
      'wages',
      'fraud',
      'upi',
      'transferred',
      'police',
      'complaint',
      'incident',
      'harassment',
      'threat',
      'landlord',
      'money',
      'phone',
      'without permission',
      'lets_know_ai',
      "let's know ai",
      'complainant name',
      'my ',
      'someone ',
    ];
    final looksLikeProblemText = cleaned.length > 45 ||
        cleaned.contains('\n') ||
        cleaned.contains('.') ||
        problemIndicators.any((kw) => lower.contains(kw));

    if (looksLikeProblemText) {
      return '[YOUR FULL NAME]';
    }
    return cleaned;
  }

  String _recipientHeaderForTrack() {
    final loc = _locationController.text.trim().isEmpty
        ? '[Jurisdiction / District]'
        : _locationController.text.trim();

    if (_draftLanguage == 'ta') {
      switch (_limitationCategory) {
        case 'labour_salary':
          return 'அனுப்புநர் / பெறுநர்:\nபெறுநர்:\nதொழிலாளர் ஆணையர் (Labour Commissioner),\n$loc.';
        case 'cyber_fraud':
          return 'பெறுநர்:\nகாவல் ஆய்வாளர் (Inspector of Police),\nசைபர் கிரைம் காவல் நிலையம் (Cyber Crime Police Station),\n$loc.';
        case 'cheque_bounce':
          return 'பெறுநர்:\nமாண்புமிகு நீதித்துறை நடுவர் (Hon\'ble Judicial Magistrate),\n$loc.';
        case 'consumer_dispute':
          return 'பெறுநர்:\nதலைவர், மாவட்ட நுகர்வோர் குறைதீர் ஆணையம்,\n$loc.';
        default:
          return 'பெறுநர்:\nகாவல் ஆய்வாளர் (Inspector of Police),\n[காவல் நிலையத்தின் பெயர்],\n$loc.';
      }
    }

    switch (_limitationCategory) {
      case 'labour_salary':
        return 'To:\nThe Labour Commissioner,\nOffice of the Labour Department,\n$loc.';
      case 'cyber_fraud':
        return 'To:\nThe Inspector of Police,\nCyber Crime Police Station,\n$loc.';
      case 'cheque_bounce':
        return 'To:\nThe Hon\'ble Judicial Magistrate,\nCourt of the Judicial Magistrate,\n$loc.';
      case 'consumer_dispute':
        return 'To:\nThe Hon\'ble President,\nDistrict Consumer Disputes Redressal Commission,\n$loc.';
      default:
        return 'To:\nThe Inspector of Police,\n[Name of Police Station],\n$loc.';
    }
  }

  String _postProcessComplaintDraft(String rawDraft, String safeName) {
    var text = rawDraft.trim();

    text = text.replaceAll(
      RegExp(r"lets_know_ai|let's know ai", caseSensitive: false),
      '[YOUR FULL NAME]',
    );

    final hasToBlock = RegExp(
      r'^\s*(To\s*:|பெறுநர்\s*:)',
      caseSensitive: false,
      multiLine: true,
    ).hasMatch(text);

    if (!hasToBlock) {
      text = '${_recipientHeaderForTrack()}\n\n$text';
    }

    final hasSignOff = RegExp(
      r'(Yours\s+faithfully|Yours\s+sincerely|இப்படிக்கு)',
      caseSensitive: false,
    ).hasMatch(text);

    if (!hasSignOff) {
      final signLabel =
          _draftLanguage == 'ta' ? 'இப்படிக்கு,' : 'Yours faithfully,';
      final sigName =
          safeName == '[YOUR FULL NAME]' ? '[YOUR FULL NAME]' : safeName;
      text = '$text\n\n$signLabel\n$sigName';
    }

    return text;
  }

  List<_MilestoneItem> _computeMilestones() {
    final base = _parseBaseDate();
    switch (_limitationCategory) {
      case 'labour_salary':
        final demandDue = base.add(const Duration(days: 15));
        final authorityFiling = base.add(const Duration(days: 30));
        return [
          _MilestoneItem(
            stage: '1. Formal Salary Demand Notice (15 Days)',
            dateLabel: 'By ${_formatDate(demandDue)}',
            note:
                'Send written demand to employer/HR with appointment letter, payslips, and attendance logs.',
          ),
          _MilestoneItem(
            stage: '2. Labour Commissioner Representation (30 Days)',
            dateLabel: 'By ${_formatDate(authorityFiling)}',
            note:
                'File unpaid wages claim before the Labour Commissioner / Payment of Wages Authority (general statutory window up to 1 year).',
          ),
        ];
      case 'cheque_bounce':
        final noticeDue = base.add(const Duration(days: 30));
        final payWindowEnd = noticeDue.add(const Duration(days: 15));
        final filingDeadline = payWindowEnd.add(const Duration(days: 30));
        return [
          _MilestoneItem(
            stage: '1. Send Demand Notice (30 Days)',
            dateLabel: 'By ${_formatDate(noticeDue)}',
            note:
                'Written demand notice to drawer within 30 days of bank dishonour intimation (NI Act Sec 138).',
          ),
          _MilestoneItem(
            stage: '2. Drawer Payment Window (15 Days)',
            dateLabel: 'Until ${_formatDate(payWindowEnd)}',
            note:
                'Drawer gets 15 days after receiving notice to clear cheque payment.',
          ),
          _MilestoneItem(
            stage: '3. File Court Complaint (30 Days)',
            dateLabel: 'By ${_formatDate(filingDeadline)}',
            note:
                'File complaint before jurisdictional Magistrate within 30 days after the 15-day window expires.',
          ),
        ];
      case 'cyber_fraud':
        final goldenHour = base.add(const Duration(hours: 24));
        final bankFollowUp = base.add(const Duration(days: 7));
        return [
          _MilestoneItem(
            stage: '1. Golden Hour Freeze (First 24 Hours)',
            dateLabel: 'By ${_formatDate(goldenHour)}',
            note:
                'Call 1930 and report on cybercrime.gov.in immediately to trace & hold disputed funds.',
          ),
          _MilestoneItem(
            stage: '2. Bank & Evidence Log (Within 7 Days)',
            dateLabel: 'By ${_formatDate(bankFollowUp)}',
            note:
                'Submit acknowledgement copy, bank statement, UPI/SMS logs, and preserve digital proof.',
          ),
        ];
      case 'consumer_dispute':
        final twoYears = DateTime(base.year + 2, base.month, base.day);
        return [
          _MilestoneItem(
            stage: '1. Legal Notice / Grievance Record',
            dateLabel: 'From ${_formatDate(base)}',
            note:
                'Send formal written notice/grievance with bills, receipts, warranty, and chat records.',
          ),
          _MilestoneItem(
            stage: '2. Consumer Filing Limitation (2 Years)',
            dateLabel: 'By ${_formatDate(twoYears)}',
            note:
                'General limitation period to file a consumer complaint is 2 years from cause of action.',
          ),
        ];
      default:
        final spEscalation = base.add(const Duration(days: 14));
        return [
          _MilestoneItem(
            stage: '1. Immediate FIR / e-FIR / Station Complaint',
            dateLabel: 'From ${_formatDate(base)}',
            note:
                'Report cognizable offences promptly and collect CSR / FIR receipt & diary number.',
          ),
          _MilestoneItem(
            stage: '2. Higher Police / Remedy Follow-Up (14 Days)',
            dateLabel: 'Target ${_formatDate(spEscalation)}',
            note:
                'If no action is taken at station level, escalate with receipt copy or seek legal advice.',
          ),
        ];
    }
  }

  String _milestonesSummaryText() {
    final baseLabel = _formatDate(_parseBaseDate());
    final rows = _computeMilestones()
        .map((m) => '${m.stage}: ${m.dateLabel} — ${m.note}')
        .join('\n');
    return 'Case Timeline & Limitation Tracker (Reference Date: $baseLabel)\n$rows';
  }

  ChatSession _emptySession() => ChatSession(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: 'New Legal Chat',
        updatedAt: _nowLabel(),
        messages: [],
      );

  ChatSession _ensureSessionState() {
    try {
      if (_sessions.isEmpty) {
        final first = _emptySession();
        _sessions = [first];
        _activeSession = first;
        return first;
      }
      final current = _activeSession;
      if (current == null || !_sessions.any((s) => s.id == current.id)) {
        _activeSession = _sessions.first;
      }
      return _activeSession!;
    } catch (_) {
      final first = _emptySession();
      _sessions = [first];
      _activeSession = first;
      return first;
    }
  }

  void _loadSessions() {
    _sessions = [];
    _activeSession = null;
    _ensureSessionState();
  }

  void _saveSessions() {
    // Session history is kept in memory for mobile builds without web localStorage.
  }

  void _onAuthenticated(UserProfile user) {
    setState(() {
      _currentUser = user;
      _qaLanguage = user.preferredLanguage;
      _loadSessions();
    });
  }

  void _logout() {
    _authService.logout();
    setState(() {
      _currentUser = null;
      _sessions = [];
      _activeSession = null;
      _queryController.clear();
    });
    _showSnack('Logged out successfully.');
  }

  Future<void> _copyText(String text, {String label = 'Text'}) async {
    if (text.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    _showSnack('$label copied to clipboard!');
  }

  void _useScenarioForComplaint(String scenarioOrAnswer) {
    final cleanIncident = scenarioOrAnswer
        .replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '')
        .replaceAll('**', '')
        .trim();
    setState(() {
      if (_incidentController.text.trim().isEmpty) {
        _incidentController.text = cleanIncident.length > 600
            ? cleanIncident.substring(0, 600)
            : cleanIncident;
      }
      _draftError = null;
      _tabController.animateTo(1);
    });
    _showSnack('Switched to Complaint Draft tab!');
  }

  void _fillSampleIncident() {
    setState(() {
      _draftError = null;
      _nameController.text = '';
      _locationController.text = 'Chennai, Tamil Nadu';
      _limitationCategory = 'cyber_fraud';
      if (_dateController.text.trim().isEmpty) {
        _dateController.text = _formatDate(DateTime.now());
      }
      _incidentController.text =
          'My mobile phone was taken without my permission and money was transferred via UPI without my consent.';
    });
    _showSnack('Sample incident filled!');
  }

  Future<void> _openSectionConverterSheet() async {
    final searchCtrl = TextEditingController();
    String queryText = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final q = queryText.trim().toLowerCase();
          final filtered = q.isEmpty
              ? _sectionMappings
              : _sectionMappings.where((item) {
                  return item.oldCode.toLowerCase().contains(q) ||
                      item.newCode.toLowerCase().contains(q) ||
                      item.offenceTitle.toLowerCase().contains(q) ||
                      item.statusBadge.toLowerCase().contains(q);
                }).toList();

          return DraggableScrollableSheet(
            initialChildSize: 0.86,
            minChildSize: 0.55,
            maxChildSize: 0.95,
            builder: (_, scrollCtrl) => Container(
              decoration: const BoxDecoration(
                color: AppTheme.surfaceBg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 14, 14, 16),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppTheme.navyDark, AppTheme.navyPrimary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white38,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color:
                                    AppTheme.goldAccent.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.swap_horiz,
                                color: AppTheme.goldAccent,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'IPC / CrPC ↔ BNS / BNSS / BSA Converter',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    'Instant Section Lookup, Punishment & Bail Status',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(ctx),
                              icon:
                                  const Icon(Icons.close, color: Colors.white),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: TextField(
                      controller: searchCtrl,
                      onChanged: (val) =>
                          setSheetState(() => queryText = val),
                      decoration: InputDecoration(
                        hintText:
                            'Search IPC 420, 302, CrPC 154, 438, BNS 318, FIR, Bail...',
                        prefixIcon: const Icon(Icons.search,
                            color: AppTheme.navyPrimary),
                        suffixIcon: queryText.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  searchCtrl.clear();
                                  setSheetState(() => queryText = '');
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'No local quick-card matched your search.',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  FilledButton.icon(
                                    onPressed: () {
                                      final raw = searchCtrl.text.trim();
                                      Navigator.pop(ctx);
                                      if (raw.isNotEmpty) {
                                        _queryController.text =
                                            'What is the equivalent BNS / BNSS / BSA section for "$raw"?';
                                        _tabController.animateTo(0);
                                        _askQuestion();
                                      }
                                    },
                                    icon: const Icon(Icons.gavel, size: 18),
                                    label: const Text('Ask Legal AI Instead'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: scrollCtrl,
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                            itemCount: filtered.length,
                            itemBuilder: (_, idx) {
                              final item = filtered[idx];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 9, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.grey.shade200,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              item.oldCode,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.textPrimary,
                                              ),
                                            ),
                                          ),
                                          const Icon(Icons.arrow_forward,
                                              size: 16,
                                              color: AppTheme.navyPrimary),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: AppTheme.goldSoft,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: AppTheme.goldAccent
                                                    .withValues(alpha: 0.6),
                                              ),
                                            ),
                                            child: Text(
                                              item.newCode,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: AppTheme.navyDark,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        item.offenceTitle,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: AppTheme.navyPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Punishment / Scope: ${item.punishment}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: item.isBailable
                                                  ? Colors.green.shade50
                                                  : Colors.orange.shade50,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: item.isBailable
                                                    ? Colors.green.shade200
                                                    : Colors.orange.shade200,
                                              ),
                                            ),
                                            child: Text(
                                              item.statusBadge,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: item.isBailable
                                                    ? Colors.green.shade800
                                                    : Colors.orange.shade900,
                                              ),
                                            ),
                                          ),
                                          TextButton.icon(
                                            onPressed: () {
                                              Navigator.pop(ctx);
                                              _queryController.text =
                                                  'Explain ${item.newCode} (formerly ${item.oldCode}) — ${item.offenceTitle} in detail.';
                                              _tabController.animateTo(0);
                                              _askQuestion();
                                            },
                                            icon: const Icon(Icons.chat_outlined,
                                                size: 16),
                                            label: const Text('Ask AI'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    searchCtrl.dispose();
  }

  Widget _buildEmergencyNumberCard({
    required String title,
    required String number,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _copyText(number, label: '$title helpline ($number)'),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accentColor.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: accentColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: AppTheme.navyDark,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.call, color: Colors.white, size: 14),
                  const SizedBox(width: 5),
                  Text(
                    number,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openEmergencyRightsSheet() async {
    bool showTamil = _qaLanguage == 'ta';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.55,
          maxChildSize: 0.95,
          builder: (_, scrollCtrl) => Container(
            decoration: const BoxDecoration(
              color: AppTheme.surfaceBg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 14, 14, 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.red.shade900, Colors.red.shade700],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white38,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.emergency_share,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Emergency SOS & Arrest Rights',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 17,
                                  ),
                                ),
                                Text(
                                  'Instant Indian Helplines & BNSS 2023 Safeguards',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close, color: Colors.white),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.all(16),
                    children: [
                      const Text(
                        'National Emergency Helplines (Tap to Copy Number)',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: AppTheme.navyDark,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildEmergencyNumberCard(
                        title: 'National Emergency / Police',
                        number: '112',
                        subtitle: 'Immediate police, fire, or medical rescue',
                        icon: Icons.local_police_outlined,
                        accentColor: Colors.red.shade700,
                      ),
                      const SizedBox(height: 8),
                      _buildEmergencyNumberCard(
                        title: 'National Cyber Crime Helpline',
                        number: '1930',
                        subtitle:
                            'Report UPI / online financial fraud within Golden Hour',
                        icon: Icons.security_outlined,
                        accentColor: AppTheme.navyPrimary,
                      ),
                      const SizedBox(height: 8),
                      _buildEmergencyNumberCard(
                        title: 'Women Helpline',
                        number: '181',
                        subtitle: '24x7 emergency & domestic safety support',
                        icon: Icons.shield_outlined,
                        accentColor: Colors.purple.shade700,
                      ),
                      const SizedBox(height: 8),
                      _buildEmergencyNumberCard(
                        title: 'Childline India',
                        number: '1098',
                        subtitle: 'Emergency care & protection for children',
                        icon: Icons.child_care_outlined,
                        accentColor: Colors.teal.shade700,
                      ),
                      const SizedBox(height: 8),
                      _buildEmergencyNumberCard(
                        title: 'NALSA Free Legal Aid',
                        number: '15100',
                        subtitle: 'Free legal advice & representation services',
                        icon: Icons.balance_outlined,
                        accentColor: Colors.amber.shade800,
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Know Your Arrest Rights (BNSS 2023)',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: AppTheme.navyDark,
                              ),
                            ),
                          ),
                          SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment<bool>(
                                value: false,
                                label: Text('English',
                                    style: TextStyle(fontSize: 12)),
                              ),
                              ButtonSegment<bool>(
                                value: true,
                                label: Text('தமிழ்',
                                    style: TextStyle(fontSize: 12)),
                              ),
                            ],
                            selected: {showTamil},
                            onSelectionChanged: (val) =>
                                setSheetState(() => showTamil = val.first),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ..._arrestRights.map((right) {
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 9, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppTheme.goldSoft,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: AppTheme.goldAccent
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: Text(
                                    right.section,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.navyDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  showTamil ? right.titleTa : right.titleEn,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: AppTheme.navyPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  showTamil ? right.detailTa : right.detailEn,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.45,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 6),
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _queryController.text =
                              'What are my legal rights during police arrest and detention under BNSS 2023?';
                          _tabController.animateTo(0);
                          _askQuestion();
                        },
                        icon: const Icon(Icons.gavel, size: 18),
                        label: const Text(
                            'Ask Full BNSS Arrest & Bail Guidance in Chat'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openConnectionDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.dns_outlined, color: AppTheme.navyPrimary),
            SizedBox(width: 8),
            Text('Backend API Connection'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _backendHealthy
                    ? Colors.green.shade50
                    : Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _backendHealthy
                      ? Colors.green.shade200
                      : Colors.red.shade200,
                ),
              ),
              child: Text(
                _backendHealthy
                    ? 'Connected • $_indexedChunks legal chunks indexed'
                    : 'Offline / Unreachable',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: _backendHealthy
                      ? Colors.green.shade800
                      : Colors.red.shade800,
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _baseUrlController,
              decoration: const InputDecoration(
                labelText: 'FastAPI Server URL',
                hintText: 'http://192.168.47.137:8000',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              await _checkHealth();
            },
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Test & Refresh'),
          ),
        ],
      ),
    );
  }

  Future<void> _openProfileDialog() async {
    final user = _currentUser;
    if (user == null) return;

    final nameCtrl = TextEditingController(text: user.fullName);
    final dobCtrl = TextEditingController(text: user.dateOfBirth);
    final emailCtrl = TextEditingController(text: user.email);
    String selectedLang = user.preferredLanguage;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              LetsKnowAiIcon(size: 28),
              SizedBox(width: 10),
              Text('User Profile'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'User ID / Mobile: ${user.mobileNumber}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Joined: ${user.createdAt}',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: dobCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Date of Birth (DD-MM-YYYY)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email ID'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selectedLang,
                  isExpanded: true,
                  isDense: true,
                  decoration:
                      const InputDecoration(labelText: 'Preferred Language'),
                  items: const [
                    DropdownMenuItem(
                      value: 'auto',
                      child: Text('Auto', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'ta',
                      child: Text('Tamil', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'en',
                      child: Text('English', overflow: TextOverflow.ellipsis),
                    ),
                  ],
                  onChanged: (v) =>
                      setDialogState(() => selectedLang = v ?? 'auto'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                _logout();
              },
              icon: const Icon(Icons.logout, color: Colors.red),
              label: const Text('Logout', style: TextStyle(color: Colors.red)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final updated = _authService.updateProfile(
                  user.copyWith(
                    fullName: nameCtrl.text.trim().isEmpty
                        ? user.fullName
                        : nameCtrl.text.trim(),
                    dateOfBirth: dobCtrl.text.trim(),
                    email: emailCtrl.text.trim(),
                    preferredLanguage: selectedLang,
                  ),
                );
                setState(() {
                  _currentUser = updated;
                  _qaLanguage = updated.preferredLanguage;
                });
                Navigator.pop(ctx);
                _showSnack('Profile updated!');
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    dobCtrl.dispose();
    emailCtrl.dispose();
  }

  void _startNewChat() {
    final current = _ensureSessionState();
    if (current.messages.isEmpty) {
      _showSnack('Already in a new chat.');
      return;
    }
    setState(() {
      final fresh = _emptySession();
      _sessions.insert(0, fresh);
      _activeSession = fresh;
      _queryController.clear();
      _lastError = null;
    });
    _saveSessions();
  }

  void _deleteSession(ChatSession s) {
    setState(() {
      _sessions.removeWhere((item) => item.id == s.id);
      if (_sessions.isEmpty) {
        final fresh = _emptySession();
        _sessions = [fresh];
        _activeSession = fresh;
      } else if (_activeSession?.id == s.id) {
        _activeSession = _sessions.first;
      }
    });
    _saveSessions();
  }

  void _clearHistory() {
    setState(() {
      final fresh = _emptySession();
      _sessions = [fresh];
      _activeSession = fresh;
      _lastError = null;
    });
    _saveSessions();
    _showSnack('Chat history cleared.');
  }

  void _scrollBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollController.hasClients) {
        _chatScrollController.animateTo(
          _chatScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _checkHealth() async {
    try {
      final chunks = await _api
          .checkHealth()
          .timeout(const Duration(seconds: 6));
      if (!mounted) return;
      setState(() {
        _backendHealthy = chunks != null;
        _indexedChunks = chunks ?? 0;
        if (_backendHealthy) _lastError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _backendHealthy = false);
    }
  }

  Future<void> _askQuestion() async {
    final session = _ensureSessionState();
    final query = _queryController.text.trim();
    if (query.isEmpty || _qaLoading) return;

    final history = session.messages
        .map((m) => {'role': m.role, 'content': m.text})
        .toList();

    setState(() {
      _lastError = null;
      _lastFailedQuery = query;
      if (session.messages.isEmpty) {
        session.title =
            query.length > 42 ? '${query.substring(0, 42)}...' : query;
      }
      session.updatedAt = _nowLabel();
      session.messages.add(
        ChatMessageItem(role: 'user', text: query, timestamp: _nowLabel()),
      );
      _queryController.clear();
      _qaLoading = true;
    });
    _saveSessions();
    _scrollBottom();

    try {
      final data = await _api
          .askQuestion(
            query: query,
            language: _qaLanguage,
            actFilter: _actFilter,
            history: history,
          )
          .timeout(const Duration(seconds: 35));

      if (!mounted) return;
      setState(() {
        session.updatedAt = _nowLabel();
        session.messages.add(
          ChatMessageItem(
            role: 'assistant',
            text: data['answer']?.toString() ?? '',
            citations: (data['citations'] as List<dynamic>?) ?? [],
            disclaimer: data['disclaimer']?.toString() ?? '',
            timestamp: _nowLabel(),
          ),
        );
        _backendHealthy = true;
        _lastError = null;
      });
      _saveSessions();
      _scrollBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _lastError = 'Request timed out or failed: $e';
      });
      _showSnack('Request timed out or failed: $e');
    } finally {
      if (mounted) {
        setState(() => _qaLoading = false);
      }
    }
  }

  Future<void> _generateDraft() async {
    final incident = _incidentController.text.trim();
    if (incident.length < 10) {
      setState(() {
        _draftError =
            'Please enter at least 10 characters in Incident Details before generating.';
      });
      _showSnack('Please describe the incident in at least 10 characters.');
      return;
    }

    final safeComplainantName = _sanitizeComplainantName(_nameController.text);

    setState(() {
      _draftError = null;
      _draftLoading = true;
      _draftText = null;
      _draftSections = [];
      _draftDisclaimer = null;
    });

    try {
      final data = await _api
          .draftComplaint(
            incidentDetails: incident,
            complainantName: safeComplainantName,
            complainantAddress: _addressController.text.trim(),
            respondentDetails: _respondentController.text.trim(),
            incidentDate: _dateController.text.trim(),
            incidentLocation: _locationController.text.trim(),
            language: _draftLanguage,
          )
          .timeout(const Duration(seconds: 40));

      if (!mounted) return;
      final generated =
          (data['draft_text'] ?? data['draft'] ?? data['answer'] ?? '')
              .toString()
              .trim();

      final formattedDraft = generated.isEmpty
          ? 'No complaint text returned by server. Check backend /draft-complaint response.'
          : _postProcessComplaintDraft(generated, safeComplainantName);

      setState(() {
        _draftText = formattedDraft;
        _draftSections =
            (data['applicable_sections'] as List<dynamic>?) ?? [];
        _draftDisclaimer = data['disclaimer']?.toString() ?? '';
        _backendHealthy = true;
        _draftError = null;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_draftScrollController.hasClients) {
          _draftScrollController.animateTo(
            _draftScrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _draftError = 'Drafting failed: $e';
      });
      _showSnack('Drafting failed: $e');
    } finally {
      if (mounted) {
        setState(() => _draftLoading = false);
      }
    }
  }

  Future<void> _exportPdf({required String title, required String content}) async {
    if (content.trim().isEmpty) return;
    try {
      final msg = await _api
          .exportPdf(
            title: title,
            content: content,
          )
          .timeout(const Duration(seconds: 20));
      _showSnack(msg);
    } catch (e) {
      _showSnack('$e');
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Widget _buildLimitationTrackerCard() {
    final milestones = _computeMilestones();
    final refDateStr = _formatDate(_parseBaseDate());

    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(Icons.schedule, size: 18, color: AppTheme.navyPrimary),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Case Timeline & Limitation Tracker',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: AppTheme.navyDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => _copyText(
                  _milestonesSummaryText(),
                  label: 'Case limitation timeline',
                ),
                icon: const Icon(Icons.copy, size: 15),
                label: const Text('Copy', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Reference Date: $refDateStr (sets To: authority header & limitation deadlines).',
            style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _limitationCategory,
            isExpanded: true,
            isDense: true,
            decoration: const InputDecoration(
              labelText: 'Limitation / Procedure Track (Sets To: Authority)',
              fillColor: Colors.white,
            ),
            items: const [
              DropdownMenuItem(
                value: 'general_fir',
                child: Text(
                  'General Criminal / Police FIR',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'labour_salary',
                child: Text(
                  'Salary / Wage Dispute',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'cyber_fraud',
                child: Text(
                  'Cyber / UPI Fraud',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'cheque_bounce',
                child: Text(
                  'Cheque Bounce (NI Sec 138)',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'consumer_dispute',
                child: Text(
                  'Consumer Dispute',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            onChanged: (v) =>
                setState(() => _limitationCategory = v ?? 'general_fir'),
          ),
          const SizedBox(height: 12),
          ...milestones.map((m) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: AppTheme.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          m.stage,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                            color: AppTheme.navyPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.goldSoft,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppTheme.goldAccent.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          m.dateLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.navyDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    m.note,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildEFilingGuideCard() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F9FE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.account_balance_outlined,
                  size: 16, color: AppTheme.navyPrimary),
              SizedBox(width: 6),
              Text(
                'Where & How to Submit / e-File',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                  color: AppTheme.navyDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildPortalRow(
            portal: 'TN Police Citizen Portal (eservices.tnpolice.gov.in)',
            detail:
                'Online citizen services, petition/CSR guidance, and station assistance in Tamil Nadu.',
          ),
          _buildPortalRow(
            portal: 'National Cyber Crime Portal (cybercrime.gov.in / 1930)',
            detail:
                'Online financial, UPI, social media, and digital fraud reporting.',
          ),
          _buildPortalRow(
            portal: 'e-Daakhil (edaakhil.nic.in)',
            detail:
                'Online filing for consumer disputes and service deficiencies.',
          ),
          _buildPortalRow(
            portal:
                'Labour Commissioner / Jurisdictional Magistrate / Legal Aid (15100)',
            detail:
                'Verify facts, replace [YOUR FULL NAME] with your name & signature, attach proof/ID, and consult an advocate before filing.',
          ),
        ],
      ),
    );
  }

  Widget _buildPortalRow({required String portal, required String detail}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.chevron_right, size: 16, color: AppTheme.navyPrimary),
          const SizedBox(width: 4),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: AppTheme.textPrimary,
                ),
                children: [
                  TextSpan(
                    text: '$portal: ',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navyDark,
                    ),
                  ),
                  TextSpan(text: detail),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHelplinePill(String label, String number, IconData icon) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => _copyText(number, label: '$label helpline ($number)'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.cardBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: AppTheme.navyPrimary),
            const SizedBox(width: 5),
            Text(
              '$label: ',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.textMuted,
              ),
            ),
            Text(
              number,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppTheme.navyDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHelplineCard() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.goldSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.goldAccent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.support_agent, size: 16, color: AppTheme.navyDark),
                  SizedBox(width: 6),
                  Text(
                    'Emergency & Legal Aid Helplines (Tap to Copy)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navyDark,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: _openEmergencyRightsSheet,
                child: Text(
                  'Arrest Rights →',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.red.shade800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _buildHelplinePill('Police', '112', Icons.local_police_outlined),
              _buildHelplinePill('Cyber Fraud', '1930', Icons.security_outlined),
              _buildHelplinePill('Women', '181', Icons.shield_outlined),
              _buildHelplinePill('Legal Aid', '15100', Icons.balance_outlined),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner({
    required String message,
    required VoidCallback onRetry,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 12.5, color: Colors.red.shade900),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(
            onPressed: onRetry,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildCitationsBox(List<dynamic> citations) {
    if (citations.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.menu_book_outlined,
                  size: 15, color: AppTheme.navyPrimary),
              SizedBox(width: 6),
              Text(
                'Indexed Provisions Referenced',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                  color: AppTheme.navyPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: citations.map((c) {
              final map = Map<String, dynamic>.from(c as Map);
              final label = map['source_label']?.toString() ??
                  '${map['act'] ?? ''} Sec ${map['section_number'] ?? ''}';
              final title = map['section_title']?.toString() ?? '';
              return Chip(
                label: Text(
                  title.isEmpty ? label : '$label — $title',
                  style: const TextStyle(fontSize: 11.5),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryDrawer() {
    final active = _ensureSessionState();
    final sessions = _sessions;

    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            if (_currentUser != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.navyPrimary, AppTheme.navyDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const LetsKnowAiIcon(size: 44),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _currentUser!.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'ID: ${_currentUser!.mobileNumber}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Chat History',
                    style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
                  ),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _startNewChat();
                    },
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('New Chat'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: sessions.length,
                itemBuilder: (context, index) {
                  final s = sessions[index];
                  final isSelected = s.id == active.id;
                  return ListTile(
                    selected: isSelected,
                    selectedTileColor:
                        AppTheme.navyPrimary.withValues(alpha: 0.08),
                    leading: Icon(
                      Icons.chat_bubble_outline,
                      size: 20,
                      color: isSelected
                          ? AppTheme.navyPrimary
                          : Colors.grey.shade600,
                    ),
                    title: Text(
                      s.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(
                      '${s.messages.length} msgs • ${s.updatedAt}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    trailing: IconButton(
                      tooltip: 'Delete Chat',
                      icon: const Icon(Icons.delete_outline, size: 19),
                      onPressed: () => _deleteSession(s),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _activeSession = s);
                      _scrollBottom();
                    },
                  );
                },
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.swap_horiz, color: AppTheme.navyPrimary),
              title: const Text(
                'IPC / CrPC ↔ BNS / BNSS Converter',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.pop(context);
                _openSectionConverterSheet();
              },
            ),
            ListTile(
              leading: Icon(Icons.emergency_share, color: Colors.red.shade700),
              title: Text(
                'Emergency SOS & Arrest Rights',
                style: TextStyle(
                  color: Colors.red.shade800,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                _openEmergencyRightsSheet();
              },
            ),
            ListTile(
              leading: const Icon(Icons.account_circle_outlined,
                  color: AppTheme.navyPrimary),
              title: const Text('User Profile & Settings'),
              onTap: () {
                Navigator.pop(context);
                _openProfileDialog();
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.delete_sweep_outlined, color: Colors.red),
              title: const Text('Clear All History',
                  style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _clearHistory();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeCard() {
    final userName = _currentUser?.fullName.trim().isNotEmpty == true
        ? _currentUser!.fullName.trim()
        : 'User';

    return Container(
      constraints: const BoxConstraints(maxWidth: 700),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.cardBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navyDark.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.navyDark, AppTheme.navyPrimary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(19)),
            ),
            child: Column(
              children: [
                LetsKnowAiBrandLockup(
                  darkBackground: true,
                  iconSize: 48,
                  subtitle: 'Welcome, $userName • BNS • BNSS • BSA • Special Acts',
                ),
                const SizedBox(height: 10),
                const Text(
                  'Ask in English, Tamil, or Tanglish — get exact statutory sections, special act cross-references, and instant complaint drafts.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Try a Sample Legal Scenario or Query',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navyDark,
                  ),
                ),
                const SizedBox(height: 12),
                ..._quickPromptItems.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        _queryController.text = item.prompt;
                        _askQuestion();
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.cardBorder),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.cardBorder),
                              ),
                              child: Icon(item.icon,
                                  size: 18, color: AppTheme.navyPrimary),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.tag,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.navyPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.prompt,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_ios,
                                size: 14, color: AppTheme.textMuted),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQaTab() {
    final session = _ensureSessionState();
    final messages = session.messages;

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: AppTheme.navyDark.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: DropdownButtonFormField<String>(
                      initialValue: _qaLanguage,
                      isExpanded: true,
                      isDense: true,
                      decoration: const InputDecoration(
                        labelText: 'Language',
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'auto',
                          child: Text(
                            'Auto',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'ta',
                          child: Text(
                            'Tamil',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'en',
                          child: Text(
                            'English',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      onChanged: (v) =>
                          setState(() => _qaLanguage = v ?? 'auto'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 5,
                    child: DropdownButtonFormField<String?>(
                      initialValue: _actFilter,
                      isExpanded: true,
                      isDense: true,
                      decoration: const InputDecoration(
                        labelText: 'Act Filter',
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: null,
                          child: Text(
                            'All Acts',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'BNS',
                          child: Text(
                            'BNS 2023',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'BNSS',
                          child: Text(
                            'BNSS 2023',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'BSA',
                          child: Text(
                            'BSA 2023',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _actFilter = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _startNewChat,
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text(
                      'New',
                      maxLines: 1,
                      softWrap: false,
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 11),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Divider(height: 1, color: AppTheme.cardBorder),
        if (_lastError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: _buildErrorBanner(
                message: _lastError!,
                onRetry: () {
                  final retryText = _lastFailedQuery ?? '';
                  if (retryText.isNotEmpty) {
                    _queryController.text = retryText;
                    _askQuestion();
                  } else {
                    _checkHealth();
                  }
                },
              ),
            ),
          ),
        Expanded(
          child: messages.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: _buildWelcomeCard(),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 860),
                    child: ListView.builder(
                      controller: _chatScrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: messages.length + (_qaLoading ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (_qaLoading && index == messages.length) {
                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppTheme.cardBorder),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'Analyzing statutes & cross-referencing sections...',
                                  style: TextStyle(fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          );
                        }

                        final msg = messages[index];
                        if (msg.role == 'user') {
                          return Align(
                            alignment: Alignment.centerRight,
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 640),
                              margin: const EdgeInsets.only(bottom: 14, left: 48),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 13),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppTheme.navyPrimary,
                                    AppTheme.navyDark
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
                                  bottomLeft: Radius.circular(16),
                                  bottomRight: Radius.circular(4),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.navyDark
                                        .withValues(alpha: 0.12),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  SelectableText(
                                    msg.text,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      height: 1.4,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    msg.timestamp,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        return Align(
                          alignment: Alignment.centerLeft,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 780),
                            child: Card(
                              margin:
                                  const EdgeInsets.only(bottom: 16, right: 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 10, 10, 10),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFF6F9FE),
                                      borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(15),
                                      ),
                                      border: Border(
                                        bottom: BorderSide(
                                            color: AppTheme.cardBorder),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            const LetsKnowAiIcon(size: 24),
                                            const SizedBox(width: 8),
                                            const Text(
                                              "Let's Know AI",
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14,
                                                color: AppTheme.navyDark,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppTheme.goldSoft,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                border: Border.all(
                                                  color: AppTheme.goldAccent
                                                      .withValues(alpha: 0.5),
                                                ),
                                              ),
                                              child: const Text(
                                                'Legal Brief',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppTheme.navyDark,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              tooltip: 'Copy Response',
                                              onPressed: () => _copyText(
                                                msg.text,
                                                label: 'Legal response',
                                              ),
                                              icon: const Icon(
                                                Icons.copy_all_outlined,
                                                size: 19,
                                                color: AppTheme.navyPrimary,
                                              ),
                                            ),
                                            IconButton(
                                              tooltip:
                                                  'Draft Complaint from This',
                                              onPressed: () =>
                                                  _useScenarioForComplaint(
                                                      msg.text),
                                              icon: const Icon(
                                                Icons.edit_note_outlined,
                                                size: 21,
                                                color: AppTheme.navyPrimary,
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'Download Response PDF',
                                              onPressed: () => _exportPdf(
                                                title:
                                                    'Legal_Answer_Brief',
                                                content:
                                                    '${msg.text}\n\n${msg.disclaimer}',
                                              ),
                                              icon: const Icon(
                                                Icons.picture_as_pdf,
                                                size: 20,
                                                color: AppTheme.navyPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        FormattedLegalText(
                                          text: msg.text,
                                          baseStyle: const TextStyle(
                                            fontSize: 14.5,
                                            height: 1.5,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                        _buildCitationsBox(msg.citations),
                                        _buildHelplineCard(),
                                        if (msg.disclaimer.isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          Text(
                                            msg.disclaimer,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: AppTheme.textMuted,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: const Border(top: BorderSide(color: AppTheme.cardBorder)),
            boxShadow: [
              BoxShadow(
                color: AppTheme.navyDark.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _queryController,
                      minLines: 1,
                      maxLines: 3,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _askQuestion(),
                      decoration: const InputDecoration(
                        hintText:
                            'Ask a legal question or describe your scenario (English, Tamil, or Tanglish)...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: _qaLoading ? null : _askQuestion,
                    icon: const Icon(Icons.send, size: 18),
                    label: const Text('Send'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 15),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildComplaintTab() {
    return SingleChildScrollView(
      controller: _draftScrollController,
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF6F9FE),
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(15),
                        ),
                        border: Border(
                          bottom: BorderSide(color: AppTheme.cardBorder),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Complaint Draft Generator',
                                  style: TextStyle(
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.navyDark,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Generate a structured complaint with statutory citations and export as PDF.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _fillSampleIncident,
                            icon: const Icon(Icons.auto_fix_high, size: 16),
                            label: const Text('Sample'),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DropdownButtonFormField<String>(
                            initialValue: _draftLanguage,
                            isExpanded: true,
                            decoration: const InputDecoration(
                                labelText: 'Complaint Draft Language'),
                            items: const [
                              DropdownMenuItem(
                                value: 'en',
                                child: Text(
                                  'English',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'ta',
                                child: Text(
                                  'Tamil',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            onChanged: (v) =>
                                setState(() => _draftLanguage = v ?? 'en'),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Complainant Name',
                              hintText: 'Leave blank for [YOUR FULL NAME]',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _addressController,
                            decoration: const InputDecoration(
                                labelText: 'Complainant Address'),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _dateController,
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                    labelText: 'Incident Date',
                                    hintText: 'DD-MM-YYYY',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: _locationController,
                                  decoration: const InputDecoration(
                                      labelText: 'Incident Location'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _respondentController,
                            decoration: const InputDecoration(
                                labelText: 'Respondent / Accused Details'),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _incidentController,
                            maxLines: 4,
                            decoration: const InputDecoration(
                                labelText: 'Incident Details (What happened?)'),
                          ),
                          _buildLimitationTrackerCard(),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _draftLoading ? null : _generateDraft,
                            icon: _draftLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.description),
                            label: Text(
                              _draftLoading
                                  ? 'Drafting Complaint...'
                                  : 'Generate Complaint Draft',
                            ),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 15),
                            ),
                          ),
                          if (_draftError != null) ...[
                            const SizedBox(height: 12),
                            _buildErrorBanner(
                              message: _draftError!,
                              onRetry: _generateDraft,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_draftText != null) ...[
                const SizedBox(height: 18),
                Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(18, 10, 12, 10),
                        decoration: const BoxDecoration(
                          color: Color(0xFFF6F9FE),
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(15),
                          ),
                          border: Border(
                            bottom: BorderSide(color: AppTheme.cardBorder),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Generated Complaint Draft',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: AppTheme.navyDark,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Copy Draft',
                                  onPressed: () => _copyText(
                                    _draftText!,
                                    label: 'Complaint draft',
                                  ),
                                  icon: const Icon(
                                    Icons.copy_all_outlined,
                                    size: 19,
                                    color: AppTheme.navyPrimary,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Download Draft PDF',
                                  onPressed: () => _exportPdf(
                                    title: 'Formal_Complaint_Draft',
                                    content:
                                        '${_draftText!}\n\n${_milestonesSummaryText()}\n\n${_draftDisclaimer ?? ''}',
                                  ),
                                  icon: const Icon(
                                    Icons.picture_as_pdf,
                                    color: AppTheme.navyPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FormattedLegalText(
                              text: _draftText!,
                              baseStyle: const TextStyle(
                                fontSize: 14.5,
                                height: 1.5,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            _buildCitationsBox(_draftSections),
                            _buildEFilingGuideCard(),
                            _buildHelplineCard(),
                            if (_draftDisclaimer != null &&
                                _draftDisclaimer!.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                _draftDisclaimer!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return AuthScreen(
        authService: _authService,
        onAuthenticated: _onAuthenticated,
      );
    }

    final active = _ensureSessionState();

    return Scaffold(
      drawer: _buildHistoryDrawer(),
      appBar: AppBar(
        titleSpacing: 4,
        title: Row(
          children: [
            const LetsKnowAiIcon(size: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                active.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'IPC / CrPC ↔ BNS Converter',
            onPressed: _openSectionConverterSheet,
            icon: const Icon(Icons.swap_horiz, color: AppTheme.goldAccent),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
            child: FilledButton.icon(
              onPressed: _openEmergencyRightsSheet,
              icon: const Icon(Icons.emergency_outlined, size: 15),
              label: const Text(
                'SOS',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                foregroundColor: Colors.white,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              ),
            ),
          ),
          IconButton(
            tooltip: 'User Profile',
            onPressed: _openProfileDialog,
            icon: const Icon(Icons.account_circle_outlined, size: 22),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6, left: 2),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: _openConnectionDialog,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 8,
                      color: _backendHealthy
                          ? Colors.greenAccent
                          : Colors.redAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _backendHealthy ? '$_indexedChunks' : 'Off',
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
          indicatorColor: AppTheme.goldAccent,
          indicatorWeight: 3,
          tabs: const [
            Tab(icon: Icon(Icons.gavel), text: 'Legal Q&A'),
            Tab(icon: Icon(Icons.edit_document), text: 'Complaint Draft'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildQaTab(),
          _buildComplaintTab(),
        ],
      ),
    );
  }
}