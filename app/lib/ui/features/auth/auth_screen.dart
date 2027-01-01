import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/life_os_repository.dart';
import '../../../domain/models/enums_and_themes.dart';
import '../../core/widgets.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.repo});
  final LifeOsRepository repo;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegister = false;
  bool _useCloudBackend = false;
  bool _obscure = true;
  bool _showForm = false;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _apiUrlCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _apiUrlCtrl.text = widget.repo.apiBaseUrl;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _apiUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_useCloudBackend && _apiUrlCtrl.text.trim().isNotEmpty) {
      await widget.repo.updateApiBaseUrl(_apiUrlCtrl.text.trim());
    }
    if (_isRegister) {
      await widget.repo.register(
        name: _nameCtrl.text,
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
        useCloudBackend: _useCloudBackend,
      );
    } else {
      await widget.repo.login(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
        useCloudBackend: _useCloudBackend,
      );
    }
  }

  Future<void> _showForgotPassword() async {
    final ctrl = TextEditingController(text: _emailCtrl.text);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Password'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Account Email'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              String msg;
              try {
                msg = await widget.repo.requestPasswordReset(
                  ctrl.text,
                  useCloudBackend: _useCloudBackend,
                );
              } catch (e) {
                msg = e.toString();
              }
              if (ctx.mounted) {
                Navigator.pop(ctx);
              }
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
              }
            },
            child: const Text('Request Reset'),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lifeColors;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              c.accent.withValues(alpha: 0.22),
              c.background,
              c.background,
            ],
            stops: const [0, 0.35, 1],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: _showForm ? _buildAuthForm(c) : _buildWelcomeHero(c),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeHero(LifeOsColors c) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [c.accent, c.accentSecondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: c.accent.withValues(alpha: 0.45),
                blurRadius: 36,
                spreadRadius: 4,
              ),
            ],
          ),
          child: const Icon(Icons.task_alt_rounded, size: 50, color: Colors.white),
        ),
        const SizedBox(height: 24),
        Text(
          'LIFE OS AI',
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w900,
            color: c.textPrimary,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Build habits. Achieve goals.\nMeasure your life.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            color: c.textSecondary,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 28),
        LifeCard(
          child: Column(
            children: [
              _featureLine(c, Icons.track_changes_rounded, 'Goals, Habits & Life Score Engine'),
              const SizedBox(height: 12),
              _featureLine(c, Icons.analytics_rounded, 'Real Analytics & INR Finance Tracker'),
              const SizedBox(height: 12),
              _featureLine(c, Icons.auto_awesome_rounded, 'AI Assistant (Backend Gemini Ready)'),
              const SizedBox(height: 12),
              _featureLine(c, Icons.palette_rounded, '10 Themes · Offline-First + Cloud API'),
            ],
          ),
        ),
        const SizedBox(height: 28),
        GradientButton(
          label: 'Get Started (Create Account)',
          icon: Icons.arrow_forward_rounded,
          onPressed: () => setState(() {
            _isRegister = true;
            _showForm = true;
          }),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => setState(() {
              _isRegister = false;
              _showForm = true;
            }),
            icon: const Icon(Icons.login_rounded, size: 18),
            label: const Text('Sign In to Existing Account'),
          ),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: widget.repo.busy
              ? null
              : () => widget.repo.continueQuickLocalWorkspace(),
          icon: Icon(Icons.offline_bolt_rounded, size: 18, color: c.accentSecondary),
          label: Text(
            'Quick Start on This Device (Local Storage)',
            style: TextStyle(color: c.accentSecondary, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 16),
        const CreatorFooter(),
      ],
    );
  }

  Widget _featureLine(LifeOsColors c, IconData icon, String text) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: c.accent.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: c.accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: c.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }

  Widget _buildAuthForm(LifeOsColors c) {
    return LifeCard(
      padding: const EdgeInsets.all(22),
      child: ListenableBuilder(
        listenable: widget.repo,
        builder: (context, _) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => setState(() => _showForm = false),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      _isRegister ? 'Create Account' : 'Sign In',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.phone_android_rounded, size: 16),
                    label: Text('Local Device'),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.cloud_outlined, size: 16),
                    label: Text('Cloud API'),
                  ),
                ],
                selected: {_useCloudBackend},
                onSelectionChanged: (s) => setState(() {
                  _useCloudBackend = s.first;
                  widget.repo.clearError();
                }),
              ),
              const SizedBox(height: 8),
              Text(
                _useCloudBackend
                    ? 'Authenticates with your Node.js + PostgreSQL backend.'
                    : 'Stores data persistently on this device using salted password hashing. Cloud sync & email verification require the backend.',
                style: TextStyle(color: c.textMuted, fontSize: 11.5),
              ),
              if (_useCloudBackend) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _apiUrlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Backend API Base URL',
                    hintText: 'https://api.yourdomain.com',
                    prefixIcon: Icon(Icons.link_rounded),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (_isRegister) ...[
                TextField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordCtrl,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: 'Password (min. 8 characters)',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              if (widget.repo.error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: c.danger.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: c.danger.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline_rounded, color: c.danger, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.repo.error!,
                          style: TextStyle(color: c.danger, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              GradientButton(
                label: widget.repo.busy
                    ? 'Please wait...'
                    : (_isRegister ? 'Create Account' : 'Sign In'),
                onPressed: widget.repo.busy ? null : _submit,
                icon: _isRegister ? Icons.person_add_rounded : Icons.login_rounded,
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _showForgotPassword,
                    child: const Text('Forgot Password?'),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _isRegister = !_isRegister;
                      widget.repo.clearError();
                    }),
                    child: Text(_isRegister ? 'Already have an account?' : 'Create account'),
                  ),
                ],
              ),
              const Divider(height: 20),
              OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Google Sign-In requires selecting a Google Cloud project & configuring OAuth Client IDs (see docs/EXTERNAL_API_SETUP.md). Use Email or Local Device mode now.',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.g_mobiledata_rounded, size: 24),
                label: const Text('Google Sign-In (Setup Required)'),
              ),
              const SizedBox(height: 12),
              const CreatorFooter(padding: EdgeInsets.zero),
            ],
          );
        },
      ),
    );
  }
}
