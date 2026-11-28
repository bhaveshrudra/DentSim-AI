import 'dart:async';
import 'dart:convert';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/session.dart';
import 'screens/virtual_lab_screen.dart';
import 'services/api_config.dart';

export 'models/session.dart';
export 'screens/virtual_lab_screen.dart';
export 'scoring.dart';

const navy = Color(0xFF071426);
const panel = Color(0xFF10233D);
const panel2 = Color(0xFF142C4A);
const cyan = Color(0xFF52E0D0);
const blue = Color(0xFF65A8FF);
const muted = Color(0xFF91A7C1);

String _sessionsStorageKey(String email) =>
    'dentsim_sessions_v2_${email.trim().toLowerCase()}';
const _studentNameKey = 'dentsim_student_name';
const _studentEmailKey = 'dentsim_student_email';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(DentSimApp(prefs: prefs));
}

class DentSimApp extends StatelessWidget {
  final SharedPreferences prefs;
  const DentSimApp({super.key, required this.prefs});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'DentSim AI',
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: navy,
          colorScheme: ColorScheme.fromSeed(
            seedColor: cyan,
            brightness: Brightness.dark,
          ),
          textTheme: GoogleFonts.plusJakartaSansTextTheme(
            ThemeData.dark().textTheme,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: panel,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            hintStyle: const TextStyle(color: muted),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        ),
        home: AuthScreen(prefs: prefs),
      );
}

class AuthScreen extends StatefulWidget {
  final SharedPreferences prefs;
  const AuthScreen({super.key, required this.prefs});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool register = false, loading = false;
  final name = TextEditingController();
  final email = TextEditingController(text: 'student@dentsim.ai');
  final pass = TextEditingController(text: 'demo1234');

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  String _nameFromEmail(String value) {
    final raw = value.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ');
    if (raw.trim().isEmpty || raw.toLowerCase() == 'student') return 'Student';
    return raw
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }

  Future<void> _continue() async {
    final enteredEmail = email.text.trim();
    final enteredPassword = pass.text;
    if (!enteredEmail.contains('@') || !enteredEmail.contains('.')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid student email address.')),
      );
      return;
    }
    if (enteredPassword.trim().length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password must contain at least 6 characters.')),
      );
      return;
    }
    final savedEmail = widget.prefs.getString(_studentEmailKey);
    final savedName = widget.prefs.getString(_studentNameKey);
    final displayName = register
        ? name.text.trim()
        : (savedEmail == enteredEmail && savedName != null
            ? savedName
            : _nameFromEmail(enteredEmail));
    if (register && displayName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your full name to create a profile.')),
      );
      return;
    }

    setState(() => loading = true);
    // Offline prototype authentication: store a local learner profile only.
    await widget.prefs.setString(_studentNameKey, displayName);
    await widget.prefs.setString(_studentEmailKey, enteredEmail);
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => HomeShell(
          prefs: widget.prefs,
          studentName: displayName,
          studentEmail: enteredEmail,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 30),
                    const _Logo(large: true),
                    const SizedBox(height: 44),
                    Text(
                      register ? 'Create your learner profile' : 'Welcome back',
                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      register
                          ? 'Build confidence through deliberate practice.'
                          : 'Continue your simulation journey.',
                      style: const TextStyle(color: muted, fontSize: 15),
                    ),
                    const SizedBox(height: 28),
                    if (register) ...[
                      TextField(
                        controller: name,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText: 'Full name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        hintText: 'Student email',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: pass,
                      obscureText: true,
                      decoration: const InputDecoration(
                        hintText: 'Password',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton(
                        onPressed: loading ? null : _continue,
                        child: loading
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(
                                register ? 'Create account' : 'Enter DentSim AI',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: TextButton(
                        onPressed: () => setState(() => register = !register),
                        child: Text(
                          register
                              ? 'Already registered? Sign in'
                              : 'New here? Create a profile',
                          style: const TextStyle(color: cyan),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    const Center(
                      child: Text(
                        'Offline demo authentication • No real account is created',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class HomeShell extends StatefulWidget {
  final SharedPreferences prefs;
  final String studentName;
  final String studentEmail;
  const HomeShell({
    super.key,
    required this.prefs,
    required this.studentName,
    required this.studentEmail,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  final List<Session> sessions = [];

  @override
  void initState() {
    super.initState();
    final raw = widget.prefs.getString(_sessionsStorageKey(widget.studentEmail));
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      sessions.addAll(decoded.map(
        (item) => Session.fromJson(Map<String, dynamic>.from(item as Map)),
      ));
    } catch (_) {
      // Ignore a malformed local cache rather than preventing the app from opening.
      sessions.clear();
    }
  }

  Future<void> _saveSessions() async {
    await widget.prefs.setString(
      _sessionsStorageKey(widget.studentEmail),
      jsonEncode(sessions.map((session) => session.toJson()).toList()),
    );
  }

  void openScenario(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScenarioDetail(
          onStart: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => Simulation(
                  onComplete: (session) async {
                    sessions.insert(0, session);
                    await _saveSessions();
                    if (!mounted) return;
                    setState(() {});
                    if (!context.mounted) return;
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EvaluationScreen(
                          session: session,
                          onDone: () => Navigator.popUntil(
                            context,
                            (route) => route.isFirst,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _logout() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => AuthScreen(prefs: widget.prefs)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      Dashboard(
        studentName: widget.studentName,
        studentEmail: widget.studentEmail,
        sessions: sessions,
        onStart: () => setState(() => tab = 1),
      ),
      Scenarios(onStart: () => openScenario(context)),
      Mentor(
        studentName: widget.studentName,
        lastSession: sessions.isEmpty ? null : sessions.first,
      ),
      Progress(sessions: sessions),
      Profile(
        studentName: widget.studentName,
        studentEmail: widget.studentEmail,
        onLogout: _logout,
      ),
    ];

    return Scaffold(
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (index) => setState(() => tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.space_dashboard_outlined),
            selectedIcon: Icon(Icons.space_dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.science_outlined),
            selectedIcon: Icon(Icons.science),
            label: 'Practice',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'AI Mentor',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Progress',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class Dashboard extends StatelessWidget {
  final String studentName, studentEmail;
  final List<Session> sessions;
  final VoidCallback onStart;
  const Dashboard({
    super.key,
    required this.studentName,
    required this.studentEmail,
    required this.sessions,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    final average = sessions.isEmpty
        ? null
        : (sessions.fold<int>(0, (sum, item) => sum + item.score) / sessions.length)
            .round();
    final precision = sessions.isEmpty
        ? null
        : (sessions.fold<int>(0, (sum, item) => sum + item.precisionScore) /
                sessions.length)
            .round();
    final firstName = studentName.split(' ').first;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const _Logo(),
                CircleAvatar(
                  backgroundColor: panel,
                  child: Text(
                    firstName.isEmpty ? 'S' : firstName[0].toUpperCase(),
                    style: const TextStyle(color: cyan, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Text(
              'Welcome, $firstName',
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              studentEmail,
              style: const TextStyle(color: muted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 24),
            _HeroButton(onTap: onStart),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(child: _Metric('${sessions.length}', 'Sessions', Icons.repeat)),
                const SizedBox(width: 10),
                Expanded(child: _Metric(average == null ? '—' : '$average%', 'Avg. score', Icons.insights)),
                const SizedBox(width: 10),
                Expanded(child: _Metric(precision == null ? '—' : '$precision%', 'Precision', Icons.track_changes)),
              ],
            ),
            const SizedBox(height: 28),
            const Text(
              'Recent activity',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            if (sessions.isEmpty)
              const _EmptyState(
                icon: Icons.history,
                title: 'No practice sessions yet',
                message: 'Complete your first simulation to see your results here.',
              )
            else
              ...sessions.take(3).map((session) => _Activity(session)),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield_outlined, color: cyan),
                  SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'DentSim AI is an educational simulator. Scores are illustrative and never replace clinical supervision.',
                      style: TextStyle(color: muted, fontSize: 12, height: 1.45),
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
}

class Scenarios extends StatelessWidget {
  final VoidCallback onStart;
  const Scenarios({super.key, required this.onStart});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Practice library', style: TextStyle(fontWeight: FontWeight.w800)),
          backgroundColor: Colors.transparent,
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Choose a scenario', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('Short, focused drills that build clinical confidence.', style: TextStyle(color: muted)),
            const SizedBox(height: 22),
            _ScenarioCard(
              title: 'Class I Cavity Preparation',
              subtitle: 'Posterior tooth • depth and pressure control',
              tag: 'CORE SCENARIO',
              icon: Icons.health_and_safety,
              onTap: onStart,
            ),
            const _ScenarioCard(
              title: 'Dental Caries Assessment',
              subtitle: 'Visual examination • decision pathway',
              tag: 'COMING NEXT',
              icon: Icons.search,
              disabled: true,
            ),
            const _ScenarioCard(
              title: 'Instrument Selection',
              subtitle: 'Match instruments to intended use',
              tag: 'COMING NEXT',
              icon: Icons.handyman,
              disabled: true,
            ),
          ],
        ),
      );
}

class ScenarioDetail extends StatelessWidget {
  final VoidCallback onStart;
  const ScenarioDetail({super.key, required this.onStart});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Scenario brief')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              height: 170,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF174B62), Color(0xFF0D253E)]),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Center(child: Icon(Icons.blur_on, color: cyan, size: 92)),
            ),
            const SizedBox(height: 24),
            const Text('Class I Cavity Preparation', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('Posterior tooth • Foundational simulation', style: TextStyle(color: cyan)),
            const SizedBox(height: 24),
            const Text('Fictional patient case', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
              'A fictional 22-year-old patient presents with an occlusal lesion on tooth 36. Your learning task is to explore controlled adjustments while observing the simulated pressure and depth indicators.',
              style: TextStyle(color: muted, height: 1.55),
            ),
            const SizedBox(height: 22),
            const Wrap(spacing: 10, runSpacing: 10, children: [_Pill('Beginner'), _Pill('8–10 min'), _Pill('Tooth 36')]),
            const SizedBox(height: 26),
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18)),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Learning objective', style: TextStyle(fontWeight: FontWeight.w700)),
                  SizedBox(height: 7),
                  Text(
                    'Practise instrument choice, visualized depth control, and a steady simulated preparation pattern.',
                    style: TextStyle(color: muted, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 54,
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onStart,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start practice', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Fictional educational exercise only. This scenario does not teach or validate a real clinical procedure.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 11),
            ),
          ],
        ),
      );
}

/// 3D Virtual Dental Simulation Screen wrapper.
class Simulation extends StatelessWidget {
  final Future<void> Function(Session) onComplete;
  const Simulation({super.key, required this.onComplete});

  @override
  Widget build(BuildContext context) => VirtualLabScreen(onComplete: onComplete);
}

class EvaluationScreen extends StatelessWidget {
  final Session session;
  final VoidCallback onDone;
  const EvaluationScreen({super.key, required this.session, required this.onDone});

  String _duration(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Practice evaluation')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF126275), Color(0xFF173A68)]),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  const Text('ILLUSTRATIVE SESSION SCORE', style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 1.2)),
                  const SizedBox(height: 8),
                  Text('${session.score}', style: const TextStyle(fontSize: 58, fontWeight: FontWeight.w900)),
                  const Text('out of 100', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 8),
                  Text(session.title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text('Performance breakdown', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            _ResultBar(label: 'Precision', score: session.precisionScore),
            _ResultBar(label: 'Pressure control', score: session.pressureScore),
            _ResultBar(label: 'Depth control', score: session.depthScore),
            _ResultBar(label: 'Instrument selection', score: session.instrumentScore),
            _ResultBar(label: 'Speed control', score: session.speedScore),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _Metric(_duration(session.seconds), 'Time taken', Icons.timer_outlined)),
                const SizedBox(width: 12),
                Expanded(child: _Metric('${session.mistakes}', 'Practice flags', Icons.flag_outlined)),
              ],
            ),
            const SizedBox(height: 22),
            _FeedbackCard(
              title: 'What went well',
              icon: Icons.check_circle_outline,
              lines: session.strengths,
            ),
            const SizedBox(height: 12),
            _FeedbackCard(
              title: 'Improve next time',
              icon: Icons.track_changes,
              lines: session.improvements,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Recommended next practice', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(session.nextPractice, style: const TextStyle(color: muted, height: 1.45)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(height: 52, child: FilledButton(onPressed: onDone, child: const Text('Back to dashboard'))),
            const SizedBox(height: 12),
            const Text(
              'Educational feedback only. These scores are generated from configurable mock rules; they are not clinically validated and must not guide care for real patients.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 11, height: 1.4),
            ),
          ],
        ),
      );
}

class Mentor extends StatefulWidget {
  final String studentName;
  final Session? lastSession;
  const Mentor({super.key, required this.studentName, required this.lastSession});

  @override
  State<Mentor> createState() => _MentorState();
}

class _MentorState extends State<Mentor> {
  final input = TextEditingController();
  final messages = <List<String>>[];

  @override
  void initState() {
    super.initState();
    messages.addAll([
      ['mentor', 'Hi ${widget.studentName.split(' ').first}. I’m the offline DentSim educational mentor. I can explain the mock scoring rubric and help you plan another practice session.'],
      ['mentor', 'Try asking about pressure, depth, instrument choice, speed, or your latest result.'],
    ]);
  }

  String _response(String question) {
    final q = question.toLowerCase();
    final result = widget.lastSession;
    if (q.contains('pressure')) {
      return result == null
          ? 'In this prototype, pressure is a simulated slider rather than a sensor measurement. Move it gradually and watch how the illustrative pressure score changes.'
          : 'Your latest simulated pressure-control score was ${result.pressureScore}/100. The exercise rewards staying near its configurable target band. Try making smaller adjustments and compare the next result.';
    }
    if (q.contains('depth')) {
      return result == null
          ? 'Depth is represented by an on-screen slider in this mock lab. It does not measure a real bur or tooth. Practise moving the slider incrementally and observe the depth indicator.'
          : 'Your latest simulated depth-control score was ${result.depthScore}/100. For the next exercise, make smaller slider adjustments and review the change in the result breakdown.';
    }
    if (q.contains('instrument') || q.contains('bur') || q.contains('explorer')) {
      return 'Instrument study guide: a round bur has a spherical head and is commonly described in introductory teaching for initial entry or localized removal of carious dentin. A fissure bur has an elongated, cylindrical head and is described for forming cavity outline and walls. An explorer is a hand instrument used for examination of pits, fissures, and restoration margins; it is not a rotary cutting bur. The scores assigned by this app are arbitrary demo values, not clinical advice. Your faculty and approved course references should guide actual instrument selection.';
    }
    if (q.contains('speed')) {
      return result == null
          ? 'Handpiece speed is simulated. Keep changes gradual and use the live score as feedback about consistency inside this prototype.'
          : 'Your latest simulated speed-control score was ${result.speedScore}/100. Repeat the scenario while changing only the speed slider to see how that input affects the result.';
    }
    if (q.contains('score') || q.contains('result') || q.contains('mistake') || q.contains('feedback')) {
      if (result == null) return 'You have not completed a simulation yet. Complete the Class I practice scenario and I can summarize the saved illustrative result.';
      return 'Your latest overall score was ${result.score}/100, precision was ${result.precisionScore}/100, and ${result.mistakes} practice flag(s) were recorded. ${result.nextPractice}';
    }
    if (q.contains('next') || q.contains('practice') || q.contains('improve')) {
      if (result == null) return 'Start with the Class I Cavity Preparation mock scenario. Complete one session to create a baseline before comparing future practice.';
      return result.nextPractice;
    }
    return 'I can help with the pressure, depth, speed, instrument-choice and scoring rules used in this offline prototype. Ask about one of those areas for a more specific explanation.';
  }

  void send() {
    final question = input.text.trim();
    if (question.isEmpty) return;
    setState(() {
      messages.add(['you', question]);
      messages.add(['mentor', _response(question)]);
    });
    input.clear();
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('AI Mentor', style: TextStyle(fontWeight: FontWeight.w800)),
          actions: const [Padding(padding: EdgeInsets.only(right: 16), child: Chip(label: Text('OFFLINE MOCK', style: TextStyle(fontSize: 10))))],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
              child: const Text(
                'Educational assistant • Not clinical supervision',
                style: TextStyle(color: muted, fontSize: 11),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: messages.map((message) => Align(
                  alignment: message[0] == 'you' ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(15),
                    constraints: const BoxConstraints(maxWidth: 330),
                    decoration: BoxDecoration(
                      color: message[0] == 'you' ? const Color(0xFF155B68) : panel,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(message[1], style: const TextStyle(height: 1.45)),
                  ),
                )).toList(),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              color: navy,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: input,
                      decoration: const InputDecoration(hintText: 'Ask your mentor...'),
                      onSubmitted: (_) => send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(onPressed: send, icon: const Icon(Icons.send, color: cyan)),
                ],
              ),
            ),
          ],
        ),
      );
}

class Progress extends StatelessWidget {
  final List<Session> sessions;
  const Progress({super.key, required this.sessions});

  @override
  Widget build(BuildContext context) {
    final chronological = sessions.reversed.toList();
    final spots = List.generate(
      chronological.length,
      (index) => FlSpot(index.toDouble(), chronological[index].score.toDouble()),
    );
    final average = sessions.isEmpty
        ? null
        : (sessions.fold<int>(0, (sum, item) => sum + item.score) / sessions.length).round();

    return Scaffold(
      appBar: AppBar(title: const Text('Progress tracker', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(child: _Metric('${sessions.length}', 'Completed', Icons.task_alt)),
              const SizedBox(width: 12),
              Expanded(child: _Metric(average == null ? '—' : '$average%', 'Average score', Icons.insights)),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            height: 220,
            padding: const EdgeInsets.fromLTRB(12, 20, 18, 12),
            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(22)),
            child: sessions.isEmpty
                ? const _EmptyState(
                    icon: Icons.show_chart,
                    title: 'Your score trend will appear here',
                    message: 'Complete a simulation to create your first progress point.',
                  )
                : LineChart(LineChartData(
                    minY: 0,
                    maxY: 100,
                    minX: 0,
                    maxX: spots.length < 2 ? 1.0 : (spots.length - 1).toDouble(),
                    gridData: const FlGridData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 1,
                          getTitlesWidget: (value, meta) => Text('${value.toInt() + 1}', style: const TextStyle(color: muted, fontSize: 10)),
                        ),
                      ),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(show: false),
                    lineBarsData: [
                      LineChartBarData(
                        isCurved: true,
                        color: cyan,
                        barWidth: 3,
                        dotData: const FlDotData(show: true),
                        spots: spots,
                      ),
                    ],
                  )),
          ),
          const SizedBox(height: 24),
          const Text('Session history', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          if (sessions.isEmpty)
            const _EmptyState(
              icon: Icons.history,
              title: 'No saved sessions',
              message: 'Your completed practice sessions will be stored on this device.',
            )
          else
            ...sessions.map((session) => _Activity(session)),
        ],
      ),
    );
  }
}

class Profile extends StatefulWidget {
  final String studentName, studentEmail;
  final VoidCallback onLogout;
  const Profile({
    super.key,
    required this.studentName,
    required this.studentEmail,
    required this.onLogout,
  });

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  bool notificationsEnabled = true;

  void _showAbout() {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('About DentSim AI'),
        content: SingleChildScrollView(
          child: Text(
            'DentSim AI is a DATANYX educational prototype for scenario-based practice. It uses fictional cases, simulated controls and illustrative scores. It is not a clinical training device and does not replace qualified supervision.\n\n'
            '3D Asset Credits:\n'
            '• "Mandibular First Molar" by University of Dundee, School of Dentistry (https://sketchfab.com/DundeeDental), licensed under CC BY 4.0 (http://creativecommons.org/licenses/by/4.0/).\n\n'
            'Backend configuration: ${ApiConfig.isConfigured ? ApiConfig.baseUrl : "Not configured — running in offline mode"}. The client services are not connected yet.',
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ),
    );
  }

  void _showPreferences() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Preferences'),
          content: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Practice reminders'),
            subtitle: const Text('Demo preference only; notifications are not scheduled.'),
            value: notificationsEnabled,
            onChanged: (value) {
              setState(() => notificationsEnabled = value);
              setDialogState(() {});
            },
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Done'))],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Profile & settings', style: TextStyle(fontWeight: FontWeight.w800))),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(22)),
              child: Row(
                children: [
                  const CircleAvatar(radius: 31, backgroundColor: Color(0xFF174B62), child: Icon(Icons.person, color: cyan, size: 30)),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.studentName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                        const SizedBox(height: 3),
                        Text(widget.studentEmail, style: const TextStyle(color: muted), maxLines: 1, overflow: TextOverflow.ellipsis),
                        const Text('Student profile • Offline demo', style: TextStyle(color: muted, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _Setting(Icons.notifications_none, 'Practice reminders', onTap: _showPreferences),
            _Setting(Icons.tune, 'Simulation preferences', onTap: _showPreferences),
            _Setting(Icons.info_outline, 'About DentSim AI', onTap: _showAbout),
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed: widget.onLogout,
                icon: const Icon(Icons.logout),
                label: const Text('Log out'),
              ),
            ),
            const SizedBox(height: 28),
            const Center(child: Text('v1.1.0 • Built for DATANYX • Problem 1601', style: TextStyle(color: muted, fontSize: 12))),
          ],
        ),
      );
}

class _ResultBar extends StatelessWidget {
  final String label;
  final int score;
  const _ResultBar({required this.label, required this.score});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: const TextStyle(color: muted)),
                Text('$score/100', style: const TextStyle(fontWeight: FontWeight.w800, color: cyan)),
              ],
            ),
            const SizedBox(height: 7),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: score / 100,
                minHeight: 8,
                backgroundColor: panel2,
                valueColor: const AlwaysStoppedAnimation<Color>(cyan),
              ),
            ),
          ],
        ),
      );
}

class _FeedbackCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<String> lines;
  const _FeedbackCard({required this.title, required this.icon, required this.lines});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [Icon(icon, color: cyan, size: 19), const SizedBox(width: 9), Text(title, style: const TextStyle(fontWeight: FontWeight.w800))]),
            const SizedBox(height: 10),
            ...lines.map((line) => Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('•  ', style: TextStyle(color: cyan)),
                Expanded(child: Text(line, style: const TextStyle(color: muted, height: 1.4))),
              ]),
            )),
          ],
        ),
      );
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, message;
  const _EmptyState({required this.icon, required this.title, required this.message});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
        decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18)),
        child: Column(
          children: [
            Icon(icon, color: cyan, size: 28),
            const SizedBox(height: 9),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: muted, fontSize: 12, height: 1.4)),
          ],
        ),
      );
}

class _Logo extends StatelessWidget {
  final bool large;
  const _Logo({this.large = false});
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: large ? 52 : 38,
            height: large ? 52 : 38,
            decoration: BoxDecoration(
                color: cyan, borderRadius: BorderRadius.circular(15)),
            child: Icon(Icons.biotech, color: navy, size: large ? 29 : 22)),
        const SizedBox(width: 10),
        Text('DentSim',
            style: TextStyle(
                fontSize: large ? 28 : 20, fontWeight: FontWeight.w800)),
        Text(' AI',
            style: TextStyle(
                fontSize: large ? 28 : 20,
                fontWeight: FontWeight.w800,
                color: cyan))
      ]);
}

class _HeroButton extends StatelessWidget {
  final VoidCallback onTap;
  const _HeroButton({required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF126275), Color(0xFF173A68)]),
              borderRadius: BorderRadius.circular(24)),
          child: Row(children: [
            const Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('Ready for a focused drill?',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
                  SizedBox(height: 7),
                  Text('Class I Cavity Preparation',
                      style: TextStyle(color: Colors.white70))
                ])),
            Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                    color: cyan, borderRadius: BorderRadius.circular(15)),
                child: const Icon(Icons.arrow_forward, color: navy))
          ])));
}

class _Metric extends StatelessWidget {
  final String value, label;
  final IconData icon;
  const _Metric(this.value, this.label, this.icon);
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(14),
      decoration:
          BoxDecoration(color: panel, borderRadius: BorderRadius.circular(17)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: cyan, size: 19),
        const SizedBox(height: 12),
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19)),
        Text(label, style: const TextStyle(color: muted, fontSize: 11))
      ]));
}

class _Activity extends StatelessWidget {
  final Session s;
  const _Activity(this.s);
  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(14),
      decoration:
          BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: cyan.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(13)),
            child: const Icon(Icons.check, color: cyan)),
        const SizedBox(width: 13),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.title, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(s.date, style: const TextStyle(color: muted, fontSize: 12))
        ])),
        Text('${s.score}',
            style: const TextStyle(
                color: cyan, fontSize: 20, fontWeight: FontWeight.w800))
      ]));
}

class _ScenarioCard extends StatelessWidget {
  final String title, subtitle, tag;
  final IconData icon;
  final VoidCallback? onTap;
  final bool disabled;
  const _ScenarioCard(
      {required this.title,
      required this.subtitle,
      required this.tag,
      required this.icon,
      this.onTap,
      this.disabled = false});
  @override
  Widget build(BuildContext context) => InkWell(
      onTap: disabled ? null : onTap,
      borderRadius: BorderRadius.circular(20),
      child: Opacity(
          opacity: disabled ? .55 : 1,
          child: Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  color: panel,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: disabled
                          ? Colors.transparent
                          : cyan.withValues(alpha: .25))),
              child: Row(children: [
                Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                        color: blue.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(15)),
                    child: Icon(icon, color: blue)),
                const SizedBox(width: 15),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(tag,
                          style: const TextStyle(
                              color: cyan,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1)),
                      const SizedBox(height: 5),
                      Text(title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 4),
                      Text(subtitle,
                          style: const TextStyle(color: muted, fontSize: 12))
                    ])),
                Icon(disabled ? Icons.lock_outline : Icons.arrow_forward_ios,
                    color: muted, size: 17)
              ]))));
}

class _Pill extends StatelessWidget {
  final String text;
  const _Pill(this.text);
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration:
          BoxDecoration(color: panel2, borderRadius: BorderRadius.circular(30)),
      child: Text(text,
          style: const TextStyle(
              color: cyan, fontSize: 12, fontWeight: FontWeight.w600)));
}

class _Setting extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _Setting(this.icon, this.label, {this.onTap});
  @override
  Widget build(BuildContext context) => ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 2),
      leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: panel, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: cyan)),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right, color: muted),
      onTap: onTap);
}

class ToothPainter extends CustomPainter {
  final double pressure, depth;
  ToothPainter({required this.pressure, required this.depth});
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = const Color(0xFFEAF8F5)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(s.width * .22, s.height * .78)
      ..quadraticBezierTo(
          s.width * .18, s.height * .3, s.width * .5, s.height * .16)
      ..quadraticBezierTo(
          s.width * .82, s.height * .3, s.width * .78, s.height * .78)
      ..quadraticBezierTo(
          s.width * .5, s.height * .95, s.width * .22, s.height * .78);
    c.drawPath(path, p);
    final cavity = Paint()
      ..color = Color.lerp(const Color(0xFF174B62), Colors.orange, pressure)!;
    c.drawOval(
        Rect.fromCenter(
            center: Offset(s.width * .5, s.height * .43),
            width: 55 + depth * 20,
            height: 32 + depth * 12),
        cavity);
    final grid = Paint()
      ..color = navy.withValues(alpha: .16)
      ..strokeWidth = 2;
    for (int i = 0; i < 4; i++) {
      c.drawLine(Offset(s.width * .3 + i * 40, s.height * .28),
          Offset(s.width * .34 + i * 35, s.height * .76), grid);
    }
  }

  @override
  bool shouldRepaint(covariant ToothPainter old) =>
      old.pressure != pressure || old.depth != depth;
}
